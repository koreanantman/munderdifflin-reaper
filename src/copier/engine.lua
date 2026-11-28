---------------------------------------------------------------- engine
local MAXLEN = 180                              -- seconds analysed per item

-- mono read at `sr`, with `pad` zeros in front (so frame centres line up with time 0)
local function readMono(take, len, sr, pad)
  local acc = r.CreateTakeAudioAccessor(take)
  local t0 = r.GetAudioAccessorStartTime(acc)
  local src = r.GetMediaItemTake_Source(take)
  local ch = clamp(r.GetMediaSourceNumChannels(src) or 1, 1, 8)
  local total = math.floor(len * sr)
  local x, block = {}, 4096
  for i = 1, pad do x[i] = 0 end
  local buf = r.new_array(block * ch)
  local pos = 0
  while pos < total do
    local n = math.min(block, total - pos)
    buf.clear()
    r.GetAudioAccessorSamples(acc, sr, ch, t0 + pos / sr, n, buf)
    for i = 0, n - 1 do
      local s = 0
      for c = 1, ch do s = s + buf[i * ch + c] end
      x[pad + pos + i + 1] = s / ch
    end
    pos = pos + n
  end
  r.DestroyAudioAccessor(acc)
  for i = pad + total + 1, pad + total + 8192 do x[i] = 0 end
  return x, total
end

---------------------------------------------------------------- spectral analysis (shared by ALL / CHORDS / BASS / HITS)
local SR2, WINS, NFFT, HOP2 = 11025, 2048, 4096, 256    -- tonal modes: 186 ms window, 23 ms hop
local HWIN, HNFFT, HHOP = 1024, 1024, 128                -- HITS: 93 ms window, 12 ms hop

local function makeFFT(n)
  local bits = math.floor(math.log(n, 2) + 0.5)
  local rev = {}
  for i = 0, n - 1 do
    local rv, v = 0, i
    for _ = 1, bits do rv = rv * 2 + v % 2; v = v // 2 end
    rev[i] = rv
  end
  local cs, sn = {}, {}
  for i = 0, n // 2 - 1 do cs[i] = math.cos(-2 * math.pi * i / n); sn[i] = math.sin(-2 * math.pi * i / n) end
  return function(re, im)
    for i = 0, n - 1 do
      local j = rev[i]
      if j > i then re[i], re[j] = re[j], re[i]; im[i], im[j] = im[j], im[i] end
    end
    local size = 2
    while size <= n do
      local half, step = size // 2, n // size
      for i = 0, n - 1, size do
        local k = 0
        for j = i, i + half - 1 do
          local l = j + half
          local c, s = cs[k], sn[k]
          local tr = re[l] * c - im[l] * s
          local ti = re[l] * s + im[l] * c
          re[l], im[l] = re[j] - tr, im[j] - ti
          re[j], im[j] = re[j] + tr, im[j] + ti
          k = k + step
        end
      end
      size = size * 2
    end
  end
end

-- frames = { t, peaks = { {m, db}... sorted loud->soft }, fmax, flux }
local function spectralFrames(x, total, win, nfft, hop, range)
  local fft = makeFFT(nfft)
  local hann = {}
  for i = 0, win - 1 do hann[i] = 0.5 - 0.5 * math.cos(2 * math.pi * i / (win - 1)) end
  local kmin = math.max(2, math.floor(30 * nfft / SR2))
  local kmax = math.min(nfft // 2 - 2, math.floor(5000 * nfft / SR2))
  local re, im, db, mag, prev = {}, {}, {}, {}, {}
  local frames, gmax = {}, -300
  local nfr = math.floor(total / hop) + 1
  for f = 0, nfr - 1 do
    local st = f * hop
    for i = 0, win - 1 do re[i] = (x[st + i + 1] or 0) * hann[i]; im[i] = 0 end
    for i = win, nfft - 1 do re[i] = 0; im[i] = 0 end
    fft(re, im)
    local fmax, flux = -300, 0
    for b = kmin - 1, kmax + 1 do
      local p = re[b] * re[b] + im[b] * im[b]
      local v = 10 * math.log(p + 1e-20, 10)
      db[b] = v
      if v > fmax then fmax = v end
      local m = math.sqrt(p)
      local d = m - (prev[b] or 0)
      if d > 0 then flux = flux + d end
      mag[b] = m
    end
    prev, mag = mag, prev
    local peaks = {}
    for b = kmin, kmax do
      local v = db[b]
      if v > db[b - 1] and v >= db[b + 1] and v > fmax - range then
        local a, c = db[b - 1], db[b + 1]
        local den = a - 2 * v + c
        local off = den ~= 0 and 0.5 * (a - c) / den or 0
        local freq = (b + off) * SR2 / nfft
        peaks[#peaks + 1] = { m = 69 + 12 * math.log(freq / 440, 2), db = v - 0.25 * (a - c) * off }
      end
    end
    table.sort(peaks, function(p, q) return p.db > q.db end)
    for i = #peaks, 25, -1 do peaks[i] = nil end
    frames[f + 1] = { t = st / SR2, peaks = peaks, fmax = fmax, flux = flux }
    if fmax > gmax then gmax = fmax end
  end
  return frames, gmax
end

-- harmonic grouping: pick fundamentals that explain the most partials
local LOG2 = {}
for h = 1, 8 do LOG2[h] = 12 * math.log(h, 2) end
local function fundamentals(peaks, maxV, gate)
  local P_ = {}
  for _, p in ipairs(peaks) do if p.db > gate then P_[#P_ + 1] = { m = p.m, db = p.db, a = 10 ^ (p.db / 20) } end end
  local used, picks = {}, {}
  for _ = 1, maxV do
    local best, bestS
    for i, p in ipairs(P_) do
      if not used[i] then
        local s = 0
        for h = 1, 6 do
          local target, amax = p.m + LOG2[h], 0
          for j, q in ipairs(P_) do
            if not used[j] and math.abs(q.m - target) < 0.45 and q.a > amax then amax = q.a end
          end
          s = s + amax / math.sqrt(h)
        end
        if not bestS or s > bestS then best, bestS = i, s end
      end
    end
    if not best or (picks[1] and bestS < picks[1].s * 0.22) then break end
    local p = P_[best]
    picks[#picks + 1] = { m = p.m, db = p.db, s = bestS }
    for h = 1, 8 do
      local target = p.m + LOG2[h]
      for j, q in ipairs(P_) do if math.abs(q.m - target) < 0.45 then used[j] = true end end
    end
  end
  return picks
end

-- turn per-frame pitch sets into notes (a pitch survives short gaps)
local function trackSets(frames, setOf, gate, gmax, dt)
  local HOLD = 2
  local active, notes = {}, {}
  local function close(p, a)
    local t1 = a.t1 + dt
    if t1 - a.t0 >= P.minnote / 1000 then
      local v = clamp((a.db - gate) / math.max(1, gmax - gate), 0, 1) ^ 0.7
      notes[#notes + 1] = { t0 = math.max(0, a.t0 - dt / 2), t1 = t1, pitch = p,
                            vel = clamp(math.floor(1 + 126 * v + 0.5), 1, 127) }
    end
  end
  for _, fr in ipairs(frames) do
    local seen = {}
    for _, pk in ipairs(setOf(fr)) do
      if pk.db > gate then
        local p = math.floor(pk.m + 0.5)
        if p >= 0 and p <= 127 and (not seen[p] or seen[p] < pk.db) then seen[p] = pk.db end
      end
    end
    for p, v in pairs(seen) do
      local a = active[p]
      if a then a.t1, a.miss = fr.t, 0; if v > a.db then a.db = v end
      else active[p] = { t0 = fr.t, t1 = fr.t, db = v, miss = 0 } end
    end
    for p, a in pairs(active) do
      if not seen[p] then
        a.miss = a.miss + 1
        if a.miss > HOLD then close(p, a); active[p] = nil end
      end
    end
  end
  for p, a in pairs(active) do close(p, a) end
  return notes
end

local function tonalNotes(x, total, mode)
  local k = (P.sens - 1) / 9
  local range = 15 + 30 * k
  local gateR = 30 + 30 * k
  local maxV  = 3 + math.floor(9 * k + 0.5)
  local frames, gmax = spectralFrames(x, total, WINS, NFFT, HOP2, mode == "ALL" and range or 60)
  local gate = gmax - gateR
  local dt = HOP2 / SR2
  local setOf
  if mode == "ALL" then
    setOf = function(fr)
      local out = {}
      for i = 1, math.min(maxV, #fr.peaks) do out[i] = fr.peaks[i] end
      return out
    end
  elseif mode == "CHORDS" then
    local voices = 1 + math.floor(5 * k + 0.5)
    setOf = function(fr) return fundamentals(fr.peaks, voices, gate) end
  else -- BASS
    setOf = function(fr)
      local f = fundamentals(fr.peaks, 4, gate)
      local low
      for _, p in ipairs(f) do if not low or p.m < low.m then low = p end end
      return low and { low } or {}
    end
  end
  return trackSets(frames, setOf, gate, gmax, dt)
end

-- HITS: spectral-flux onsets -> one trigger note each (note 36 = GM kick)
local HIT_NOTE = 36
local function hitNotes(x, total)
  local k = (P.sens - 1) / 9
  local frames, gmax = spectralFrames(x, total, HWIN, HNFFT, HHOP, 1)
  local gate = gmax - (24 + 36 * k)
  local n = #frames
  local fmaxFlux = 0
  for _, f in ipairs(frames) do if f.flux > fmaxFlux then fmaxFlux = f.flux end end
  if fmaxFlux <= 0 then return {} end
  local mult = 2.2 - 1.1 * k                      -- how far above the local average a hit must be
  local floor_ = fmaxFlux * (0.10 - 0.08 * k)
  local dt = HHOP / SR2
  local gap = math.max(0.03, P.minnote / 1000)
  local hits, last = {}, -1
  for i = 2, n - 1 do
    local f = frames[i]
    if f.flux > frames[i - 1].flux and f.flux >= frames[i + 1].flux and f.fmax > gate then
      local sum, c = 0, 0
      for j = math.max(1, i - 10), math.min(n, i + 10) do sum = sum + frames[j].flux; c = c + 1 end
      if f.flux > floor_ and f.flux > (sum / c) * mult and f.t - last >= gap then
        hits[#hits + 1] = { t = f.t, v = f.flux / fmaxFlux }
        last = f.t
      end
    end
  end
  local notes = {}
  for i, h in ipairs(hits) do
    local nxt = hits[i + 1] and hits[i + 1].t or (h.t + 0.2)
    notes[#notes + 1] = { t0 = h.t + dt * 1.5, t1 = h.t + dt * 1.5 + math.min(0.12, math.max(0.03, nxt - h.t - 0.005)),
                          pitch = HIT_NOTE, vel = clamp(math.floor(20 + 107 * h.v ^ 0.6 + 0.5), 1, 127) }
  end
  return notes
end

---------------------------------------------------------------- melody only (YIN)
local SR, HOP, WIN = 16000, 160, 512
local FMIN, FMAX = 40, 2000
local TMIN, TMAX = math.floor(SR / FMAX), math.ceil(SR / FMIN)

local d = {}
local function yin(x, st, thr)
  for tau = 1, TMAX do
    local s = 0
    for j = st, st + WIN - 1 do local df = x[j] - x[j + tau]; s = s + df * df end
    d[tau] = s
  end
  local run = 0
  for tau = 1, TMAX do
    run = run + d[tau]
    d[tau] = run > 0 and d[tau] * tau / run or 1
  end
  local tau = TMIN
  while tau < TMAX do
    if d[tau] < thr then
      while tau + 1 < TMAX and d[tau + 1] < d[tau] do tau = tau + 1 end
      local a, b, c = d[tau - 1] or d[tau], d[tau], d[tau + 1]
      local den = a - 2 * b + c
      return tau + (den ~= 0 and 0.5 * (a - c) / den or 0)
    end
    tau = tau + 1
  end
end

local function melodyNotes(x, total)
  local k = (P.sens - 1) / 9
  local thr = 0.10 + 0.25 * k
  local frames, maxdb = {}, -200
  local st = 1
  while st <= total do
    local e = 0
    for j = st, st + WIN - 1 do e = e + x[j] * x[j] end
    local db = 10 * math.log(e / WIN + 1e-12, 10)
    frames[#frames + 1] = { st = st, db = db, t = (st - 1 + WIN / 2) / SR }
    if db > maxdb then maxdb = db end
    st = st + HOP
  end
  local gate = maxdb - (24 + 36 * k)
  for _, f in ipairs(frames) do
    if f.db > gate then
      local tau = yin(x, f.st, thr)
      if tau then f.midi = 69 + 12 * math.log(SR / tau / 440, 2) end
    end
  end
  local sm = {}
  for i, f in ipairs(frames) do
    if f.midi then
      local w = {}
      for j = i - 2, i + 2 do if frames[j] and frames[j].midi then w[#w + 1] = frames[j].midi end end
      table.sort(w)
      sm[i] = w[math.floor((#w + 1) / 2)]
    end
  end
  local notes, cur, gap, pend, pendN = {}, nil, 0, nil, 0
  local hop = HOP / SR
  local function close()
    if not cur then return end
    if cur.t1 + hop - cur.t0 >= P.minnote / 1000 then
      local v = clamp((cur.db - gate) / math.max(1, maxdb - gate), 0, 1) ^ 0.7
      notes[#notes + 1] = { t0 = cur.t0, t1 = cur.t1 + hop,
                            pitch = clamp(math.floor(cur.sum / cur.n + 0.5), 0, 127),
                            vel = clamp(math.floor(1 + 126 * v + 0.5), 1, 127) }
    end
    cur = nil
  end
  for i, f in ipairs(frames) do
    local m = sm[i]
    if not m then
      gap = gap + 1
      if gap > 3 then close() end
    else
      gap = 0
      if not cur then
        cur = { p = math.floor(m + 0.5), t0 = f.t, t1 = f.t, sum = m, n = 1, db = f.db }
        pendN = 0
      elseif math.abs(m - cur.p) > 0.6 then
        local p = math.floor(m + 0.5)
        pendN = (pend == p) and pendN + 1 or 1; pend = p
        if pendN >= 3 then
          local t0 = frames[i - 2].t
          cur.t1 = t0 - hop; close()
          cur = { p = p, t0 = t0, t1 = f.t, sum = m * 3, n = 3, db = f.db }
          pendN = 0
        end
      else
        pendN = 0
        cur.t1, cur.sum, cur.n = f.t, cur.sum + m, cur.n + 1
        if f.db > cur.db then cur.db = f.db end
      end
    end
  end
  close()
  return notes
end

---------------------------------------------------------------- action
local function audioItems()
  local list = {}
  for i = 0, r.CountSelectedMediaItems(0) - 1 do
    local it = r.GetSelectedMediaItem(0, i)
    local tk = r.GetActiveTake(it)
    if tk and not r.TakeIsMIDI(tk) then list[#list + 1] = { it = it, tk = tk } end
  end
  return list
end

local function copy()
  local list = audioItems()
  if #list == 0 then return say("select audio item(s) first") end

  r.Undo_BeginBlock()
  r.PreventUIRefresh(1)
  local outTrack, made, total = {}, 0, 0
  for _, s in ipairs(list) do
    local tr0 = r.GetMediaItem_Track(s.it)
    outTrack[tr0] = outTrack[tr0] or newTrackBelow(tr0, "COPY")
    local pos = r.GetMediaItemInfo_Value(s.it, "D_POSITION")
    local len = math.min(r.GetMediaItemInfo_Value(s.it, "D_LENGTH"), MAXLEN)

    local notes
    local mode = MODES[P.mode] and MODES[P.mode].key or "ALL"
    if mode == "MELODY" then
      local x, n = readMono(s.tk, len, SR, 0)
      notes = melodyNotes(x, n)
    elseif mode == "HITS" then
      local x, n = readMono(s.tk, len, SR2, HWIN // 2)
      notes = hitNotes(x, n)
    else
      local x, n = readMono(s.tk, len, SR2, WINS // 2)
      notes = tonalNotes(x, n, mode)
    end

    local mi = r.CreateNewMIDIItemInProj(outTrack[tr0], pos, pos + len, false)
    local mt = r.GetActiveTake(mi)
    local _, nm = r.GetSetMediaItemTakeInfo_String(s.tk, "P_NAME", "", false)
    r.GetSetMediaItemTakeInfo_String(mt, "P_NAME", (nm ~= "" and nm or "audio") .. "_copy_" .. mode:lower(), true)
    for _, nt in ipairs(notes) do
      local a = r.MIDI_GetPPQPosFromProjTime(mt, pos + nt.t0)
      local b = r.MIDI_GetPPQPosFromProjTime(mt, pos + math.min(nt.t1, len))
      if b > a then r.MIDI_InsertNote(mt, false, false, a, b, 0, nt.pitch, nt.vel, true) end
    end
    r.MIDI_Sort(mt)
    made, total = made + 1, total + #notes
  end
  r.PreventUIRefresh(-1)
  r.UpdateArrange()
  r.Undo_EndBlock("Copier: " .. total .. " notes", -1)
  local mname = MODES[P.mode] and MODES[P.mode].key or "ALL"
  say(total == 0 and "nothing heard. try more SENSITIVITY"
      or ("%d notes from %d item%s  /  %s"):format(total, made, made > 1 and "s" or "", mname))
end

