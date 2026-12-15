#define _CRT_SECURE_NO_WARNINGS
// Atmos Object Player - AtmosObjectPlayer.cpp
// Copyright (c) 2026 CSOCSO (https://www.youtube.com/@CSOCSO). MIT License.
// Part of the Atmos Room Object Viewer. Atmos panning rules measured and modelled by azzy_mazzy (AudioScienceReview forum).
// Not made by, or connected to, Dolby. Dolby and Atmos are trademarks of Dolby Laboratories. Use only files from films you own.
//
// Plays the audio of a movie (audio.wav: the fixed channels such as LFE, and the objects) live to your receiver using
// the Windows spatial audio API (ISpatialAudioClient). Object positions come from atmos.metadata. It follows mpv's play
// position (play, pause, skip) through mpv's control pipe. mpv is muted while this program plays. The viewer page has a
// "Rest of the audio" slider (0 to 100%): the sound up high (the ceiling part of every object) always plays in full; the
// rest (ear-level sound and the fixed channels such as LFE) plays at the slider level. 0% = heights only, 100% = all audio.
// The page writes the slider value into a small text file that this program reads.
//
// Build: Visual Studio, Console App (C++), x64, Release, C++17 or later. Windows 10/11.
//        Keep objects_core.h in the same folder as this file.
//        C/C++ > Code Generation > Runtime Library: /MT.
// Run:   started by "2 - Start viewer" (tools\Start-Viewer.ps1). Put the .exe in the tools folder, next to mpv.exe.
//        Everything it does is written to %AppData%\Atmos Object Player\log.txt.
// Needs: Sound settings > your HDMI device > Spatial sound = "Dolby Atmos for home theater".
//
// Arguments: AtmosObjectPlayer.exe <mpv pipe name> <wav> <channel list txt> <atmos.metadata> <clip start seconds> [delay ms] [mode file]

#define NOMINMAX
#include <windows.h>
#include <objbase.h>
#include <propidl.h>
#include <shlobj.h>
#include <mmdeviceapi.h>
#include <audioclient.h>
#include <SpatialAudioClient.h>
#include <wrl/client.h>
#include <atomic>
#include <cstdarg>
#include <ctime>
#include <mutex>
#include <thread>
#include "objects_core.h"

#pragma comment(lib, "ole32.lib")
#pragma comment(lib, "shell32.lib")

using Microsoft::WRL::ComPtr;

// ---- settings you may want to change ------------------------------------------------
static const float SCALE = 1.0f;    // movie units -> Windows metres. Tune this by ear.
static const float GAINV = 1.0f;    // objects are played at the level in audio.wav
static const float UPPER = 0.52f;   // same two-layer trick as the Room Panner: how far the ceiling layer reaches sideways/back-forth
// Movie: x -1 left..+1 right, y -1 back..+1 front, z 0 ear level..1 top.
// Windows: +x right, +y up, +z toward the BACK (listener faces -z), metres from listener.

// ---------------- log --------------------------------------------------------------------
static std::mutex gLogMx; static FILE* gLog = nullptr;
static void Log(const char* fmt, ...) {
    char buf[1024]; va_list ap; va_start(ap, fmt); vsnprintf(buf, sizeof buf, fmt, ap); va_end(ap);
    std::lock_guard<std::mutex> lk(gLogMx);
    printf("%s\n", buf); fflush(stdout);
    if (gLog) { time_t t = time(nullptr); char ts[32]; strftime(ts, sizeof ts, "%H:%M:%S", localtime(&t)); fprintf(gLog, "%s  %s\n", ts, buf); fflush(gLog); }
}
static void InitLog() {
    char p[MAX_PATH];
    if (SUCCEEDED(SHGetFolderPathA(nullptr, CSIDL_APPDATA, nullptr, 0, p))) {
        std::string d = std::string(p) + "\\Atmos Object Player"; CreateDirectoryA(d.c_str(), nullptr);
        gLog = fopen((d + "\\log.txt").c_str(), "w");
    }
}

// ---------------- mpv clock --------------------------------------------------------------
static HANDLE gPipe = INVALID_HANDLE_VALUE;
static std::atomic<bool> gQuit{false};
static std::mutex gClkMx;
static double gMpvT = 0; static bool gPaused = true;
static std::atomic<int> gRest{100};   // 0..100: how loud everything except the heights plays (0 = heights only, 100 = all audio)
static std::string gModeFile;      // small text file with that number; the viewer page writes it
static bool gHaveT = false; static LONGLONG gStamp = 0;   // mpv time-pos and the moment we read it
static LONGLONG gFreq = 1;
static double Now() { LARGE_INTEGER c; QueryPerformanceCounter(&c); return (double)c.QuadPart / (double)gFreq; }

static bool PipeWrite(const std::string& s) { DWORD w = 0; return WriteFile(gPipe, s.data(), (DWORD)s.size(), &w, nullptr) && w == s.size(); }
// Sends one command and waits for its answer (events from mpv in between are skipped). Returns the whole answer line.
static bool PipeAsk(const std::string& cmd, int id, std::string& answer) {
    if (!PipeWrite("{\"command\":" + cmd + ",\"request_id\":" + std::to_string(id) + "}\n")) return false;
    static std::string carry;
    for (;;) {
        size_t nl;
        while ((nl = carry.find('\n')) != std::string::npos) {
            std::string line = carry.substr(0, nl); carry.erase(0, nl + 1);
            if (line.find("\"request_id\":" + std::to_string(id)) != std::string::npos) { answer = line; return true; }
        }
        char b[4096]; DWORD n = 0;
        if (!ReadFile(gPipe, b, sizeof b, &n, nullptr) || n == 0) return false;
        carry.append(b, n);
    }
}
static bool ParseNum(const std::string& a, double& v) {
    if (a.find("\"error\":\"success\"") == std::string::npos) return false;
    size_t p = a.find("\"data\":"); if (p == std::string::npos) return false;
    p += 7; if (a.compare(p, 4, "null") == 0) return false;
    v = atof(a.c_str() + p); return true;
}
static void ClockThread() {
    int id = 1000; std::string a; int applied = -1, seen = -1, stable = 0; bool muted = false;
    while (!gQuit) {
        double t = 0; bool haveT = false, paused = true;
        if (!PipeAsk("[\"get_property\",\"time-pos\"]", ++id, a)) break;
        haveT = ParseNum(a, t); LONGLONG stamp; { LARGE_INTEGER c; QueryPerformanceCounter(&c); stamp = c.QuadPart; }
        if (!PipeAsk("[\"get_property\",\"pause\"]", ++id, a)) break;
        paused = a.find("\"data\":false") == std::string::npos;
        if (!gModeFile.empty()) {   // the viewer page writes the slider value (0..100) into this small file
            FILE* f = fopen(gModeFile.c_str(), "rb");
            if (f) { char b[16] = {0}; size_t n = fread(b, 1, 15, f); fclose(f); if (n > 0) { int v = atoi(b); gRest = v < 0 ? 0 : v > 100 ? 100 : v; } }
        }
        if (!muted) { if (!PipeAsk("[\"set_property\",\"mute\",true]", ++id, a)) break; muted = true; }   // mpv stays muted: the player is the only sound
        const int rest = gRest.load();
        if (rest != seen) { seen = rest; stable = 0; }
        else if (stable < 1000 && ++stable == 20 && rest != applied) { applied = rest; Log("Rest of the audio: %d%% (%s).", rest, rest == 0 ? "heights only" : rest == 100 ? "all audio" : "heights in full, the rest lower"); }   // logged once the slider has stopped moving
        { std::lock_guard<std::mutex> lk(gClkMx); gMpvT = t; gHaveT = haveT; gPaused = paused; gStamp = stamp; }
        Sleep(40);
    }
    Log("mpv was closed. Bye.");
    gQuit = true;
}

// ---------------- audio ------------------------------------------------------------------
struct Slot { int idx; bool bed; AudioObjectType btype; ComPtr<ISpatialAudioObject> fl, up; float gain = 0.f, gainUp = 0.f; };

// Windows speaker type for a bed channel name (as written by truehdd). 0 = no match.
static bool BedType(const std::string& n, AudioObjectType& t) {
    struct M { const char* n; AudioObjectType t; };
    static const M tab[] = {
        {"L", AudioObjectType_FrontLeft}, {"R", AudioObjectType_FrontRight}, {"C", AudioObjectType_FrontCenter},
        {"LFE", AudioObjectType_LowFrequency}, {"Ls", AudioObjectType_SideLeft}, {"Rs", AudioObjectType_SideRight},
        {"Lrs", AudioObjectType_BackLeft}, {"Rrs", AudioObjectType_BackRight},
        {"Ltf", AudioObjectType_TopFrontLeft}, {"Rtf", AudioObjectType_TopFrontRight},
        {"Ltr", AudioObjectType_TopBackLeft}, {"Rtr", AudioObjectType_TopBackRight}};
    for (const M& m : tab) if (n == m.n) { t = m.t; return true; }
    return false;
}

int main(int argc, char** argv) {
    InitLog();
    QueryPerformanceFrequency((LARGE_INTEGER*)&gFreq);
    Log("Atmos Object Player (part of the Atmos Room Object Viewer). Not made by, or connected to, Dolby.");
    if (argc < 6) { Log("Not started the right way. Use '2 - Start viewer' from the main folder."); Sleep(8000); return 1; }
    const std::string pipeName = argv[1], wavPath = argv[2], listPath = argv[3], metaPath = argv[4];
    const double clipStart = atof(argv[5]);
    const double delay = argc > 6 ? atof(argv[6]) / 1000.0 : 0.0;
    if (argc > 7) gModeFile = argv[7];

    std::string err; core::WavFile wav;
    if (!wav.Open(wavPath, err)) { Log("%s", err.c_str()); Sleep(8000); return 1; }
    std::vector<core::Chan> chans; if (!core::LoadChans(listPath, chans)) { Log("Could not read the channel list: %s", listPath.c_str()); Sleep(8000); return 1; }
    if ((int)chans.size() != wav.ch) { Log("The channel list has %zu entries but the WAV has %d channels. Make the files again with step 1.", chans.size(), wav.ch); Sleep(8000); return 1; }
    std::map<int, core::Obj> meta; if (!core::LoadMeta(metaPath, meta, err)) { Log("%s", err.c_str()); Sleep(8000); return 1; }
    const int N = wav.ch;
    std::vector<const core::Obj*> obj(N, nullptr);
    int nBed = 0, nObj = 0;
    for (int i = 0; i < N; ++i) {
        if (chans[i].bed) { ++nBed; continue; }
        auto it = meta.find(chans[i].id);
        if (it != meta.end() && it->second.hasPos) obj[i] = &it->second;
        ++nObj;
    }
    Log("Channels: %d (WAV %u Hz, %.1f s): %d fixed, %d objects.", N, (unsigned)wav.rate, wav.frames / (double)std::max<uint32_t>(wav.rate, 1), nBed, nObj);
    // Channel check: how loud each channel is, how much of it is bass, and how much of the time its object is up high.
    // (Looks at 24 short pieces spread over the movie. This shows which channel is really which.)
    {
        const int pieces = 24, len = 24000;
        std::vector<double> en(N, 0.0), lo(N, 0.0), lp(N, 0.0), inact(N, 0.0); std::vector<float> tmp;
        for (int k = 0; k < pieces; ++k) {
            const int64_t at = (int64_t)((double)wav.frames * (k + 0.5) / pieces) - len / 2;
            wav.Read(at < 0 ? 0 : at, len, tmp);
            if ((int)tmp.size() < len * N) continue;
            for (int c = 0; c < N; ++c) for (int i = 0; i < len; ++i) {
                const double x = tmp[(size_t)i * N + c]; lp[c] += 0.0155 * (x - lp[c]);   // low-pass, about 120 Hz at 48 kHz
                en[c] += x * x; lo[c] += lp[c] * lp[c];
                if (obj[c] && !core::ActiveAt(*obj[c], (double)(at + i) / 48000.0)) inact[c] += x * x;   // sound while marked inactive
            }
        }
        Log("Channel check (level, bass share, time up high, sound while the data says inactive):");
        for (int c = 0; c < N; ++c) {
            const double tot = (double)pieces * len;
            const double db = en[c] > 0 ? 10.0 * std::log10(en[c] / tot) : -99.0;
            const double bass = en[c] > 0 ? std::min(100.0, 100.0 * lo[c] / en[c]) : 0.0;
            int act = 0, up = 0;
            if (obj[c]) for (const core::Snap& sn : obj[c]->sn) if (sn.a) { ++act; if (sn.p[2] > 0.5f) ++up; }
            char nm[40]; if (chans[c].bed) snprintf(nm, sizeof nm, "%s", chans[c].name.c_str()); else snprintf(nm, sizeof nm, "ID %d", chans[c].id);
            Log("  channel %2d  %-6s level %6.1f dB   bass %3.0f%%   up high %3.0f%%   inactive-sound %3.0f%%", c + 1, nm, db, bass, act ? 100.0 * up / act : 0.0, en[c] > 0 ? 100.0 * inact[c] / en[c] : 0.0);
        }
    }
    if (wav.rate != 48000) Log("Warning: the WAV is %u Hz, not 48000. Make it again with step 1.", (unsigned)wav.rate);

    // --- Windows spatial audio ---
    CoInitializeEx(nullptr, COINIT_MULTITHREADED);
    ComPtr<IMMDeviceEnumerator> en; ComPtr<IMMDevice> dev; ComPtr<ISpatialAudioClient> sac;
    HRESULT hr = CoCreateInstance(__uuidof(MMDeviceEnumerator), nullptr, CLSCTX_ALL, IID_PPV_ARGS(&en));
    if (SUCCEEDED(hr)) hr = en->GetDefaultAudioEndpoint(eRender, eConsole, &dev);
    if (SUCCEEDED(hr)) hr = dev->Activate(__uuidof(ISpatialAudioClient), CLSCTX_INPROC_SERVER, nullptr, reinterpret_cast<void**>(sac.GetAddressOf()));
    if (FAILED(hr)) { Log("Could not open spatial audio on the default sound device (0x%08lX).", (unsigned long)hr); Sleep(8000); return 1; }
    WAVEFORMATEX fmt = {}; fmt.wFormatTag = WAVE_FORMAT_IEEE_FLOAT; fmt.nChannels = 1; fmt.nSamplesPerSec = 48000;
    fmt.wBitsPerSample = 32; fmt.nBlockAlign = 4; fmt.nAvgBytesPerSec = 48000 * 4;
    hr = sac->IsAudioObjectFormatSupported(&fmt);
    if (FAILED(hr)) { Log("The sound format is not supported (0x%08lX).", (unsigned long)hr); Sleep(8000); return 1; }
    UINT32 maxDyn = 0; sac->GetMaxDynamicObjectCount(&maxDyn);
    if (maxDyn == 0) { Log("Spatial sound is off for the default sound device. Set Windows Sound settings > your HDMI device > Spatial sound = Dolby Atmos for home theater, then start again."); Sleep(10000); return 1; }
    AudioObjectType nativeMask = AudioObjectType_None; sac->GetNativeStaticObjectTypeMask(&nativeMask);

    // Fixed (bed) channels: one static speaker object each, where the sound device offers that speaker.
    std::vector<Slot> slots; UINT32 staticMask = 0;
    for (int i = 0; i < N; ++i) {
        if (!chans[i].bed) continue;
        AudioObjectType t;
        if (!BedType(chans[i].name, t)) { Log("Fixed channel %s has no matching speaker in Windows, so it stays silent.", chans[i].name.c_str()); continue; }
        if (!((UINT32)nativeMask & (UINT32)t)) { Log("Fixed channel %s is not offered by this sound device, so it stays silent.", chans[i].name.c_str()); continue; }
        staticMask |= (UINT32)t;
        Slot s; s.idx = i; s.bed = true; s.btype = t; slots.push_back(s);
    }
    // Moving/static objects: every object gets a floor object; the ones that spend time up high get a ceiling object too.
    std::vector<int> order; for (int i = 0; i < N; ++i) if (obj[i]) order.push_back(i);
    std::stable_sort(order.begin(), order.end(), [&](int a, int b) { return obj[a]->sn.size() > obj[b]->sn.size(); });
    std::vector<int> floorIdx; for (int i : order) if (floorIdx.size() < maxDyn) floorIdx.push_back(i);
    std::vector<int> upOrder = floorIdx;
    std::stable_sort(upOrder.begin(), upOrder.end(), [&](int a, int b) { return obj[a]->upCount > obj[b]->upCount; });
    std::vector<bool> wantUp(N, false); size_t left = maxDyn - floorIdx.size();
    for (int i : upOrder) { if (!left) break; if (obj[i]->upCount > 0) { wantUp[i] = true; --left; } }
    UINT32 totalDyn = (UINT32)floorIdx.size(); for (int i : floorIdx) if (wantUp[i]) ++totalDyn;
    for (int i : floorIdx) { Slot s; s.idx = i; s.bed = false; s.btype = AudioObjectType_None; slots.push_back(s); }
    Log("Windows offers %u dynamic objects. Using %u (%zu objects, %u with an extra height layer) and %zu fixed speaker channels.", (unsigned)maxDyn, (unsigned)totalDyn, floorIdx.size(), (unsigned)(totalDyn - floorIdx.size()), slots.size() - floorIdx.size());
    if (floorIdx.size() < order.size()) Log("Some objects do not fit in the objects Windows offers; they stay silent.");

    HANDLE ev = CreateEventW(nullptr, FALSE, FALSE, nullptr);
    SpatialAudioObjectRenderStreamActivationParams p = {};
    p.ObjectFormat = &fmt; p.StaticObjectTypeMask = (AudioObjectType)staticMask;
    p.MinDynamicObjectCount = 0; p.MaxDynamicObjectCount = totalDyn;
    p.Category = AudioCategory_Movie; p.EventHandle = ev; p.NotifyObject = nullptr;
    PROPVARIANT pv; PropVariantInit(&pv); pv.vt = VT_BLOB; pv.blob.cbSize = sizeof(p); pv.blob.pBlobData = reinterpret_cast<BYTE*>(&p);
    ComPtr<ISpatialAudioObjectRenderStream> stream;
    hr = sac->ActivateSpatialAudioStream(&pv, __uuidof(ISpatialAudioObjectRenderStream), reinterpret_cast<void**>(stream.GetAddressOf()));
    if (FAILED(hr)) { Log("Could not start the spatial audio stream (0x%08lX).", (unsigned long)hr); Sleep(8000); return 1; }
    hr = stream->Start();
    if (FAILED(hr)) { Log("Could not start playback (0x%08lX).", (unsigned long)hr); Sleep(8000); return 1; }
    Log("Connected: spatial audio is running.");

    // --- mpv's control pipe ---
    const std::string pipePath = "\\\\.\\pipe\\" + pipeName;
    for (int i = 0; i < 60 && gPipe == INVALID_HANDLE_VALUE; ++i) {
        gPipe = CreateFileA(pipePath.c_str(), GENERIC_READ | GENERIC_WRITE, 0, nullptr, OPEN_EXISTING, 0, nullptr);
        if (gPipe == INVALID_HANDLE_VALUE) Sleep(500);
    }
    if (gPipe == INVALID_HANDLE_VALUE) { Log("Could not connect to mpv (%s).", pipePath.c_str()); Sleep(8000); return 1; }
    std::thread clk(ClockThread);
    Log("Connected to mpv. Press the space bar in mpv to start the movie. Choose what to hear with the Playback choice on the viewer page. Keep this window open.");

    bool activated = false; double P = 0; bool wasPlaying = false; std::vector<float> buf;
    while (!gQuit) {
        if (WaitForSingleObject(ev, 500) != WAIT_OBJECT_0) continue;
        UINT32 avail = 0, frames = 0;
        hr = stream->BeginUpdatingAudioObjects(&avail, &frames);
        if (FAILED(hr)) { Log("Audio update failed (0x%08lX). The sound device may have changed. Close this and start again.", (unsigned long)hr); break; }
        if (!activated) {
            for (Slot& s : slots) {
                if (s.bed) { if (SUCCEEDED(stream->ActivateSpatialAudioObject(s.btype, &s.fl))) {} else Log("Could not open fixed channel %s.", chans[s.idx].name.c_str()); continue; }
                if (!avail) continue;
                if (SUCCEEDED(stream->ActivateSpatialAudioObject(AudioObjectType_Dynamic, &s.fl))) --avail;
                if (wantUp[s.idx] && avail && SUCCEEDED(stream->ActivateSpatialAudioObject(AudioObjectType_Dynamic, &s.up))) --avail;
            }
            activated = true; Log("Sound objects created.");
        }
        // where is the movie now? (mpv time, moved forward by the time since we read it, minus the clip start and your delay)
        double t = 0; bool play = false;
        { std::lock_guard<std::mutex> lk(gClkMx); if (gHaveT && !gPaused) { t = gMpvT + (Now() - (double)gStamp / (double)gFreq); play = true; } }
        double want = t - clipStart - delay;
        if (play) {
            if (!wasPlaying || std::fabs(want - P) > 0.06) P = want;   // first start, skip, or drifted: jump to mpv's position
            wav.Read((int64_t)std::floor(P * 48000.0), (int)frames, buf);
        } else buf.assign((size_t)frames * N, 0.f);
        wasPlaying = play;
        const double Pc = P + (double)frames / 96000.0;   // middle of this block, for positions
        for (Slot& s : slots) {
            float pos[3] = {0, 0, 0};
            const bool on = play; const float rest = (float)gRest.load() / 100.f;   // the heights always play in full; everything else is scaled by the slider
            if (!s.bed) core::At(*obj[s.idx], Pc, pos);
            const float g0 = s.gain, g1 = on ? rest : 0.f; s.gain = g1;
            const float u0 = s.gainUp, u1 = on ? 1.f : 0.f; s.gainUp = u1;
            const float x = std::max(-1.f, std::min(1.f, pos[0])), y = std::max(-1.f, std::min(1.f, pos[1])), z = std::max(0.f, std::min(1.f, pos[2]));
            const bool two = (bool)s.up;
            const float gUp = two ? std::sin(z * 1.5707963f) : 0.f, gDn = two ? std::cos(z * 1.5707963f) : 1.f;
            auto fill = [&](ComPtr<ISpatialAudioObject>& ob, float mul, float a0, float a1, bool setPos, float px, float py, float pz) {
                if (!ob) return;
                BYTE* bf = nullptr; UINT32 by = 0;
                if (FAILED(ob->GetBuffer(&bf, &by)) || !bf) return;
                float* o = reinterpret_cast<float*>(bf); UINT32 c = std::min<UINT32>(frames, by / 4);
                for (UINT32 i = 0; i < c; ++i) {
                    const float g = a0 + (a1 - a0) * (float)(i + 1) / (float)c;   // short fade, so switching does not click
                    o[i] = buf[(size_t)i * N + s.idx] * mul * g * GAINV;
                }
                if (setPos) ob->SetPosition(px, py, pz);
                ob->SetVolume(1.0f);
            };
            if (s.bed) fill(s.fl, 1.f, g0, g1, false, 0, 0, 0);
            else if (two) {
                fill(s.fl, gDn, g0, g1, true, x * SCALE, 0.f, -y * SCALE);
                fill(s.up, gUp, u0, u1, true, x * UPPER * SCALE, SCALE, -y * UPPER * SCALE);
            } else fill(s.fl, 1.f, g0, g1, true, x * SCALE, z * SCALE, -y * SCALE);
        }
        if (play) P += (double)frames / 48000.0;
        stream->EndUpdatingAudioObjects();
    }
    gQuit = true; stream->Stop();
    if (gPipe != INVALID_HANDLE_VALUE) CancelIoEx(gPipe, nullptr);
    clk.join();
    return 0;
}
