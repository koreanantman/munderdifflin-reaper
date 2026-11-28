---------------------------------------------------------------- base
local status, statusT = "", 0
local function clamp(v, lo, hi) return v < lo and lo or (v > hi and hi or v) end
local function say(s) status, statusT = s, r.time_precise() end
local function fmtN(v)
  local s = string.format("%.3f", v):gsub("0+$", ""):gsub("%.$", "")
  return s
end

local function setP(k, v, fine)
  v = clamp(v, LIM[k][1], LIM[k][2])
  local q = 10 ^ ((fine and QF[k]) or Q[k] or 0)
  P[k] = math.floor(v * q + 0.5) / q
end

local function load()
  for k, v in pairs(P) do
    local s = r.GetExtState(SEC, k)
    if s ~= "" then
      if type(v) == "boolean" then P[k] = (s == "1") else P[k] = tonumber(s) or v end
    end
  end
end

local function save()
  for k, v in pairs(P) do
    if type(v) == "boolean" then v = v and "1" or "0" end
    r.SetExtState(SEC, k, tostring(v), true)
  end
end

-- new track right below tr0, named "<tr0 name>_<SUFFIX> NN"
local function newTrackBelow(tr0, suffix)
  local tidx = math.floor(r.GetMediaTrackInfo_Value(tr0, "IP_TRACKNUMBER"))
  local _, base = r.GetSetMediaTrackInfo_String(tr0, "P_NAME", "", false)
  if base == "" then base = "Track " .. tidx end
  local pat = "^" .. base:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0") .. "_" .. suffix .. " (%d+)$"
  local num = 0
  for i = 0, r.CountTracks(0) - 1 do
    local _, nm = r.GetSetMediaTrackInfo_String(r.GetTrack(0, i), "P_NAME", "", false)
    local d = tonumber(nm:match(pat))
    if d and d > num then num = d end
  end
  r.InsertTrackAtIndex(tidx, true)
  local tr = r.GetTrack(0, tidx)
  r.GetSetMediaTrackInfo_String(tr, "P_NAME", ("%s_%s %02d"):format(base, suffix, num + 1), true)
  return tr
end

