-- Objects WAV: the WAV file starts at the point of the movie where the Atmos data starts,
-- so while that track is playing, delay the audio by that many seconds. The normal tracks get no delay.
local delay = tonumber(mp.get_opt("atmos-delay")) or 0
local applied = 0

local function update()
    local cur = mp.get_property_native("current-tracks/audio")
    local want = (cur and cur.external) and delay or 0
    if want ~= applied then
        applied = want
        mp.set_property_number("audio-delay", want)
        -- a tiny exact seek makes the audio start again from the right place with the new delay
        mp.commandv("seek", "0", "relative+exact")
    end
end

-- mpv likes to pick an extra audio file by itself. Start on the movie's own default audio track instead;
-- the objects WAV is only played when you choose it in the Audio > Track menu.
mp.register_event("file-loaded", function()
    local list = mp.get_property_native("track-list") or {}
    local first
    for _, t in ipairs(list) do
        if t.type == "audio" and not t.external then
            if t.default then first = t.id break end
            if not first then first = t.id end
        end
    end
    if first then mp.set_property_number("aid", first) end
end)

mp.observe_property("current-tracks/audio", "native", update)
