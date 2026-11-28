---------------------------------------------------------------- engine
-- first transient of an item, seconds from item start
local function onset(item)
  local tk = r.GetActiveTake(item)
  if not tk or r.TakeIsMIDI(tk) then return 0 end
  local len = math.min(r.GetMediaItemInfo_Value(item, "D_LENGTH"), 10)
  local src = r.GetMediaItemTake_Source(tk)
  local sr = r.GetMediaSourceSampleRate(src); if not sr or sr <= 0 then sr = 48000 end
  local ch = clamp(r.GetMediaSourceNumChannels(src) or 1, 1, 8)
  local acc = r.CreateTakeAudioAccessor(tk)
  local block = 4096
  local buf = r.new_array(block * ch)
  local total = math.floor(len * sr)

  local function scan(fn)
    local pos = 0
    while pos < total do
      local n = math.min(block, total - pos)
      buf.clear()
      r.GetAudioAccessorSamples(acc, sr, ch, r.GetAudioAccessorStartTime(acc) + pos / sr, n, buf)
      for i = 0, n - 1 do
        local v = 0
        for c = 1, ch do local a = math.abs(buf[i * ch + c]); if a > v then v = a end end
        if fn(pos + i, v) then return end
      end
      pos = pos + n
    end
  end

  local pk = 0
  scan(function(_, v) if v > pk then pk = v end end)
  local hit = 0
  if pk > 1e-5 then
    local thr = pk * 0.3                      -- ~ -10 dB under the item's own peak
    scan(function(i, v) if v >= thr then hit = i; return true end end)
  end
  r.DestroyAudioAccessor(acc)
  return hit / sr
end

local function selectedItems()
  local items = {}
  for i = 0, r.CountSelectedMediaItems(0) - 1 do
    local it = r.GetSelectedMediaItem(0, i)
    items[#items + 1] = {
      it = it,
      tr = r.GetMediaTrackInfo_Value(r.GetMediaItem_Track(it), "IP_TRACKNUMBER"),
      pos = r.GetMediaItemInfo_Value(it, "D_POSITION"),
    }
  end
  table.sort(items, function(a, b) if a.tr ~= b.tr then return a.tr < b.tr end return a.pos < b.pos end)
  return items
end

local function staple()
  local items = selectedItems()
  if #items < 2 then return say("select 2+ items first") end
  r.Undo_BeginBlock()
  r.PreventUIRefresh(1)
  local anchor = items[1].pos + onset(items[1].it)
  for i = 2, #items do
    local p = anchor + (i - 1) * P.offset / 1000 - onset(items[i].it)
    r.SetMediaItemInfo_Value(items[i].it, "D_POSITION", math.max(0, p))
  end
  r.PreventUIRefresh(-1)
  r.UpdateArrange()
  r.Undo_EndBlock("Stapler: " .. #items .. " layers", -1)
  say(("%d layers stapled  /  %s ms"):format(#items, fmtN(P.offset)))
end

