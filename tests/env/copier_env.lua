local segs = {
  {{82.41}, .6, .4}, {{261.63, 329.63, 392.0}, .8, .2}, {{}, .2, 0}, {{1567.98}, .5, .15}, {{440}, .3, .25},
}
local function tone(t)
  for _, s in ipairs(segs) do
    if t < s[2] then
      local v = 0
      for _, f in ipairs(s[1]) do v = v + math.sin(2*math.pi*f*t) + 0.4*math.sin(4*math.pi*f*t) + 0.2*math.sin(6*math.pi*f*t) end
      return s[3]*v + (math.random()*2-1)*0.003
    end
    t = t - s[2]
  end
  return (math.random()*2-1)*0.003
end
local HITT = {0.1, 0.35, 0.6, 0.85, 1.1, 1.22, 1.6}
local function drums(t)
  local v = (math.random()*2-1)*0.002
  for _, h in ipairs(HITT) do
    local d = t - h
    if d >= 0 and d < 0.25 then v = v + math.exp(-d*30) * (math.sin(2*math.pi*55*d) * 0.8 + (math.random()*2-1)*0.4) end
  end
  return v
end
SAMPLE = tone
local START = 10.0
local r = {
  CreateTakeAudioAccessor = function() return {} end,
  GetAudioAccessorStartTime = function() return START end,
  GetMediaItemTake_Source = function() return {} end,
  GetMediaSourceNumChannels = function() return 1 end,
  new_array = function(n) local a = {}; a.clear = function() end; return a end,
  GetAudioAccessorSamples = function(acc, sr, ch, t, n, buf) for i = 0, n-1 do buf[i+1] = SAMPLE(t - START + i/sr) end; return 1 end,
  DestroyAudioAccessor = function() end,
  time_precise = os.clock,
}

-- tool heads read shared settings through the global `reaper`
r.GetExtState = r.GetExtState or function() return "" end
r.time_precise = r.time_precise or os.clock
reaper = r
