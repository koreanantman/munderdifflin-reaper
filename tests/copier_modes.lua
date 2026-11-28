-- Copier analysis on synthetic audio (env: tests/env/copier_env.lua)
-- tonal track: E2 (40) | C4 E4 G4 (60 64 67) | gap | G6 (91) | A4 (69)
local function pitches(notes)
  local set = {}
  for _, n in ipairs(notes) do set[n.pitch] = true end
  return set
end
local function count(notes, p) local c = 0; for _, n in ipairs(notes) do if n.pitch == p then c = c + 1 end end; return c end

local x, n = readMono({}, 2.4, SR2, WINS // 2)

local chords = tonalNotes(x, n, "CHORDS")
local s = pitches(chords)
for _, p in ipairs({ 40, 60, 64, 67, 91, 69 }) do assert(s[p], "CHORDS missed pitch " .. p) end
assert(#chords <= 8, "CHORDS should not return overtones, got " .. #chords)

local bass = tonalNotes(x, n, "BASS")
s = pitches(bass)
for _, p in ipairs({ 40, 60, 91, 69 }) do assert(s[p], "BASS missed lowest pitch " .. p) end
assert(not s[64] and not s[67], "BASS returned upper chord tones")

local all = tonalNotes(x, n, "ALL")
assert(#all >= #chords, "ALL should find at least as many notes as CHORDS")

local xm, nm = readMono({}, 2.4, SR, 0)
local mel = pitches(melodyNotes(xm, nm))
for _, p in ipairs({ 40, 91, 69 }) do assert(mel[p], "MELODY missed pitch " .. p) end

SAMPLE = drums
local xh, nh = readMono({}, 1.9, SR2, HWIN // 2)
local hits = hitNotes(xh, nh)
local expect = { 0.10, 0.35, 0.60, 0.85, 1.10, 1.22, 1.60 }
assert(#hits == #expect, ("HITS found %d hits, expected %d"):format(#hits, #expect))
table.sort(hits, function(a, b) return a.t0 < b.t0 end)
for i, h in ipairs(hits) do
  assert(math.abs(h.t0 - expect[i]) < 0.02, ("HITS #%d at %.3f, expected %.2f"):format(i, h.t0, expect[i]))
  assert(h.pitch == 36, "HITS should use note 36")
end
assert(count(chords, 40) >= 1)
print("copier modes ok")
