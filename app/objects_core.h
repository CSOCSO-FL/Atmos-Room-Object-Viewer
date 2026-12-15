// objects_core.h - the part of the Atmos Object Player that does not depend on Windows:
// reads atmos.metadata (object positions over time), audio.txt (which channel is which)
// and audio.wav (all channels). Copyright (c) 2026 CSOCSO. MIT License.
// Panning/metadata understanding follows the Viewer (index.html); Atmos rules by azzy_mazzy (AudioScienceReview forum).
#pragma once
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <fstream>
#include <map>
#include <string>
#include <vector>

namespace core {

struct Snap { double t; bool a; float p[3]; };          // time in seconds from the clip start, active?, x y z
struct Obj  { int id = 0; int ch = -1; bool hasPos = false; std::vector<Snap> sn; int upCount = 0; };

static inline bool StartsWithAfterSpaces(const std::string& s, const char* key, size_t& after) {
    size_t i = 0; while (i < s.size() && (s[i] == ' ' || s[i] == '\t')) ++i;
    size_t k = strlen(key);
    if (s.compare(i, k, key) != 0) return false;
    after = i + k; return true;
}

// Reads the .atmos.metadata text file (same format the Viewer reads).
static bool LoadMeta(const std::string& path, std::map<int, Obj>& out, std::string& err) {
    std::ifstream in(path, std::ios::binary);
    if (!in) { err = "Could not open " + path; return false; }
    struct Ev { int id; long long s = -1; int act = -1; bool pos = false; float p[3] = {0, 0, 0}; };
    std::vector<Ev> evs; double rate = 48000; std::string line; bool inEv = false;
    while (std::getline(in, line)) {
        if (!line.empty() && line.back() == '\r') line.pop_back();
        size_t a;
        if (line.compare(0, 11, "sampleRate:") == 0) { rate = atof(line.c_str() + 11); continue; }
        if (StartsWithAfterSpaces(line, "- ID:", a)) { Ev e; e.id = atoi(line.c_str() + a); evs.push_back(e); inEv = true; continue; }
        if (!inEv) continue;
        Ev& e = evs.back();
        if (StartsWithAfterSpaces(line, "samplePos:", a)) e.s = atoll(line.c_str() + a);
        else if (StartsWithAfterSpaces(line, "active:", a)) e.act = line.find("true", a) != std::string::npos ? 1 : 0;
        else if (StartsWithAfterSpaces(line, "pos:", a)) {
            size_t b = line.find('[', a);
            if (b != std::string::npos && sscanf(line.c_str() + b, "[%f , %f , %f", &e.p[0], &e.p[1], &e.p[2]) == 3) e.pos = true;
            else if (b != std::string::npos && sscanf(line.c_str() + b, "[%f,%f,%f", &e.p[0], &e.p[1], &e.p[2]) == 3) e.pos = true;
        }
    }
    if (rate < 1000) rate = 48000;
    std::map<int, bool> curA; std::map<int, std::vector<float>> curP;
    for (const Ev& e : evs) {
        if (e.s < 0) continue;
        Obj& o = out[e.id]; o.id = e.id;
        if (!curP.count(e.id)) { curP[e.id] = {0, 0, 0}; curA[e.id] = false; }
        if (e.act >= 0) curA[e.id] = e.act == 1;
        if (e.pos) { curP[e.id] = {e.p[0], e.p[1], e.p[2]}; o.hasPos = true; }
        if (e.act < 0 && !e.pos) continue;
        Snap s; s.t = (double)e.s / rate; s.a = curA[e.id];
        for (int k = 0; k < 3; ++k) s.p[k] = curP[e.id][k];
        o.sn.push_back(s);
        if (s.a && s.p[2] > 0.05f) ++o.upCount;
    }
    if (out.empty()) { err = "No events found in " + path; return false; }
    return true;
}

struct Chan { std::string name; bool bed = false; int id = -1; };   // one channel of the WAV, in order

// audio.txt: bed channels first ("- channel: LFE" lines), then the objects ("- ID: 10" lines), in the same order as the WAV channels.
static bool LoadChans(const std::string& path, std::vector<Chan>& out) {
    std::ifstream in(path, std::ios::binary); if (!in) return false;
    std::string line;
    while (std::getline(in, line)) {
        size_t a; Chan c;
        if (StartsWithAfterSpaces(line, "- channel:", a)) {
            while (a < line.size() && line[a] == ' ') ++a;
            c.name = line.substr(a); while (!c.name.empty() && (c.name.back() == '\r' || c.name.back() == ' ')) c.name.pop_back();
            c.bed = true; out.push_back(c);
        } else if (StartsWithAfterSpaces(line, "- ID:", a)) { c.id = atoi(line.c_str() + a); c.name = "ID " + std::to_string(c.id); out.push_back(c); }
    }
    return !out.empty();
}

// Is the object marked active at time t (seconds from clip start)? Only used for the Channel check printout.
static inline bool ActiveAt(const Obj& o, double t) {
    const std::vector<Snap>& sn = o.sn;
    if (sn.empty() || t < sn[0].t) return false;
    size_t lo = 0, hi = sn.size() - 1;
    while (lo < hi) { size_t mid = (lo + hi + 1) >> 1; if (sn[mid].t <= t) lo = mid; else hi = mid - 1; }
    return sn[lo].a;
}

// Where the object is at time t (seconds from clip start), with the same short smoothing as the Viewer (30 ms).
// The sound is always played: the "active" mark in the data is NOT used to mute it, because the audio itself is silent when
// nothing plays, and muting by the mark could cut real sound (such as speech). While not active, the last position is kept.
static inline void At(const Obj& o, double t, float p[3]) {
    const std::vector<Snap>& sn = o.sn;
    if (sn.empty()) return;
    if (t < sn[0].t) { for (int k = 0; k < 3; ++k) p[k] = sn[0].p[k]; return; }
    size_t lo = 0, hi = sn.size() - 1;
    while (lo < hi) { size_t mid = (lo + hi + 1) >> 1; if (sn[mid].t <= t) lo = mid; else hi = mid - 1; }
    const Snap& c = sn[lo];
    for (int k = 0; k < 3; ++k) p[k] = c.p[k];
    if (c.a && lo > 0 && sn[lo - 1].a) {
        float f = 1.f - (float)std::exp(-(t - c.t) / 0.03);
        for (int k = 0; k < 3; ++k) p[k] = sn[lo - 1].p[k] + (c.p[k] - sn[lo - 1].p[k]) * f;
    }
}

// audio.wav reader (PCM 16/24/32-bit or float, WAV or RF64). Streams from disk, nothing is loaded whole.
struct WavFile {
    std::ifstream f; int ch = 0, bits = 0, tag = 0; uint32_t rate = 0; uint64_t dataOff = 0, frames = 0;
    std::vector<unsigned char> raw;
    bool Open(const std::string& path, std::string& err) {
        f.open(path, std::ios::binary);
        if (!f) { err = "Could not open " + path; return false; }
        f.seekg(0, std::ios::end); uint64_t size = (uint64_t)f.tellg(); f.seekg(0);
        unsigned char h[12]; f.read((char*)h, 12);
        if (!f || (memcmp(h, "RIFF", 4) && memcmp(h, "RF64", 4)) || memcmp(h + 8, "WAVE", 4)) { err = "Not a WAV file: " + path; return false; }
        uint64_t ds64Data = 0; uint64_t pos = 12; bool gotFmt = false;
        while (pos + 8 <= size) {
            unsigned char c[8]; f.clear(); f.seekg((std::streamoff)pos); f.read((char*)c, 8); if (!f) break;
            uint64_t len = (uint32_t)c[4] | ((uint32_t)c[5] << 8) | ((uint32_t)c[6] << 16) | ((uint32_t)c[7] << 24);
            if (!memcmp(c, "ds64", 4)) {
                unsigned char d[16]; f.read((char*)d, 16);
                for (int k = 0; k < 8; ++k) ds64Data |= (uint64_t)d[8 + k] << (8 * k);
            } else if (!memcmp(c, "fmt ", 4)) {
                unsigned char d[40] = {0}; f.read((char*)d, (std::streamsize)std::min<uint64_t>(len, 40));
                tag = d[0] | (d[1] << 8); ch = d[2] | (d[3] << 8);
                rate = (uint32_t)d[4] | ((uint32_t)d[5] << 8) | ((uint32_t)d[6] << 16) | ((uint32_t)d[7] << 24);
                bits = d[14] | (d[15] << 8);
                if (tag == 0xFFFE && len >= 26) tag = d[24] | (d[25] << 8);
                gotFmt = true;
            } else if (!memcmp(c, "data", 4)) {
                dataOff = pos + 8;
                uint64_t dl = len;
                if (dl == 0xFFFFFFFFull || dl == 0) dl = ds64Data ? ds64Data : size - dataOff;
                dl = std::min<uint64_t>(dl, size - dataOff);
                if (!gotFmt || !ch || !bits) { err = "The WAV header is incomplete."; return false; }
                frames = dl / ((uint64_t)ch * (bits / 8));
                if (!(tag == 1 && (bits == 16 || bits == 24 || bits == 32)) && !(tag == 3 && bits == 32)) { err = "Unsupported WAV sample format."; return false; }
                return true;
            }
            pos += 8 + len + (len & 1);
        }
        err = "No audio data found in " + path; return false;
    }
    // Reads n frames starting at frame 'start' into out[frame*ch + channel]; anything outside the file is silence.
    void Read(int64_t start, int n, std::vector<float>& out) {
        out.assign((size_t)n * ch, 0.f);
        int64_t from = std::max<int64_t>(start, 0), to = std::min<int64_t>(start + n, (int64_t)frames);
        if (to <= from) return;
        size_t bps = (size_t)bits / 8; size_t cnt = (size_t)(to - from);
        raw.resize(cnt * ch * bps);
        f.clear(); f.seekg((std::streamoff)(dataOff + (uint64_t)from * ch * bps));
        f.read((char*)raw.data(), (std::streamsize)raw.size());
        size_t got = (size_t)f.gcount() / (ch * bps);
        for (size_t i = 0; i < got; ++i) for (int c = 0; c < ch; ++c) {
            const unsigned char* q = &raw[(i * ch + c) * bps]; float v;
            if (tag == 3) { float x; memcpy(&x, q, 4); v = x; }
            else if (bits == 16) v = (int16_t)(q[0] | (q[1] << 8)) / 32768.f;
            else if (bits == 24) v = (int32_t)(((uint32_t)q[0] << 8) | ((uint32_t)q[1] << 16) | ((uint32_t)q[2] << 24)) / 2147483648.f;
            else v = (int32_t)((uint32_t)q[0] | ((uint32_t)q[1] << 8) | ((uint32_t)q[2] << 16) | ((uint32_t)q[3] << 24)) / 2147483648.f;
            out[(size_t)(from - start + (int64_t)i) * ch + c] = v;
        }
    }
};

} // namespace core
