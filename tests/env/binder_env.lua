local TMP = os.getenv("MD_TEST_TMP") or "tests/tmp"
local chunks = {}
local r = {
  GetOS = function() return "Linux" end,
  GetResourcePath = function() return TMP end,
  file_exists = function(p) local f = io.open(p, "rb"); if f then f:close(); return true end; return false end,
  RecursiveCreateDirectory = function(p) os.execute("mkdir -p '" .. p .. "'") end,
  GetTrackStateChunk = function(tr) return true, chunks[tr] end,
  SetTrackStateChunk = function(tr, s) chunks[tr] = s; return true end,
  GetMediaItemTake_Source = function() return {} end,
  GetMediaSourceSampleRate = function() return 48000 end,
  GetMediaSourceNumChannels = function() return 2 end,
  CreateTakeAudioAccessor = function() return {} end,
  GetAudioAccessorStartTime = function() return 5 end,
  new_array = function(n) local a = {}; a.clear = function() end; return a end,
  GetAudioAccessorSamples = function(acc, sr, ch, t, n, buf)
    for i = 0, n - 1 do local v = math.sin(2 * math.pi * 440 * (t - 5 + i / sr)) * 0.5
      for c = 1, ch do buf[i * ch + c] = v end end end,
  DestroyAudioAccessor = function() end,
  time_precise = os.clock,
}
r.EnumerateFiles = function(dir, i)
  if i < 0 then return nil end
  local p = io.popen("find '" .. dir .. "' -maxdepth 1 -type f -printf '%f\\n' 2>/dev/null | sort"); local t = {}
  for l in p:lines() do t[#t+1] = l end; p:close(); return t[i+1]
end
r.EnumerateSubdirectories = function(dir, i)
  if i < 0 then return nil end
  local p = io.popen("find '" .. dir .. "' -mindepth 1 -maxdepth 1 -type d -printf '%f\\n' 2>/dev/null | sort"); local t = {}
  for l in p:lines() do t[#t+1] = l end; p:close(); return t[i+1]
end

-- tool heads read shared settings through the global `reaper`
r.GetExtState = r.GetExtState or function() return "" end
r.time_precise = r.time_precise or os.clock
reaper = r
