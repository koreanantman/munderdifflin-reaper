---------------------------------------------------------------- paths
local IS_WIN = r.GetOS():match("Win") ~= nil
local SEP = IS_WIN and "\\" or "/"
local RES = r.GetResourcePath()
local function J(...) return table.concat({ ... }, SEP) end
local BINDIR = J(RES, "Binder")
local INDEX  = J(BINDIR, "binder_index.txt")
local ROOT = { tt = J(RES, "TrackTemplates"), fx = J(RES, "FXChains"), au = J(BINDIR, "Audio") }
local EXT = {
  tt = { rtracktemplate = true },
  fx = { rfxchain = true },
  au = { wav = true, flac = true, mp3 = true, ogg = true, aif = true, aiff = true, opus = true },
}

local function trim(s) return s:match("^%s*(.-)%s*$") end
local function clean(s) return (trim(s):gsub("|", "/")) end
local function sanitize(s) return (trim(s):gsub('[\\/:%*%?"<>|]', "_")) end
local function fullPath(e) return ROOT[e.type] .. SEP .. e.path:gsub("/", SEP) end
local function exists(p) return r.file_exists(p) end

local function splitLines(s)
  local t = {}
  s = s:gsub("\r", "")
  for l in (s .. "\n"):gmatch("([^\n]*)\n") do t[#t + 1] = l end
  return t
end

local function uniqueName(dir, base, ext)
  local name, n = base .. ext, 2
  while exists(dir .. SEP .. name) do name = ("%s %d%s"):format(base, n, ext); n = n + 1 end
  return name
end

local function readFile(p) local f = io.open(p, "rb"); if not f then return nil end; local s = f:read("a"); f:close(); return s end
local function writeFile(p, s) local f = io.open(p, "wb"); if not f then return false end; f:write(s); f:close(); return true end

---------------------------------------------------------------- loose papers (scan)
local loose = { tt = {}, fx = {}, au = {} }

local function scan(t)
  local out = {}
  local function walk(dir, rel)
    r.EnumerateFiles(dir, -1)
    r.EnumerateSubdirectories(dir, -1)
    local i = 0
    while true do
      local f = r.EnumerateFiles(dir, i); if not f then break end
      local ext = (f:match("%.([^%.]+)$") or ""):lower()
      if EXT[t][ext] then out[#out + 1] = { type = t, path = rel == "" and f or (rel .. "/" .. f) } end
      i = i + 1
    end
    i = 0
    while true do
      local d = r.EnumerateSubdirectories(dir, i); if not d then break end
      walk(dir .. SEP .. d, rel == "" and d or (rel .. "/" .. d))
      i = i + 1
    end
  end
  walk(ROOT[t], "")
  table.sort(out, function(a, b) return a.path:lower() < b.path:lower() end)
  return out
end

local function refreshLoose()
  loose = { tt = scan("tt"), fx = scan("fx"), au = scan("au") }
end

---------------------------------------------------------------- index (your filing)
-- binders = { { name, color, tabs = { { name, sections = { {name, open} }, entries = { {type, path, label, sec} } } } } }
local binders = {}
local hidden = {}     -- ["tt:path"] = true   (hidden from LOOSE only)

local function hkey(e) return e.type .. ":" .. e.path end
local function newTab(name) return { name = name, sections = {}, entries = {} } end

local function deepCopy(v)
  if type(v) ~= "table" then return v end
  local o = {}
  for k, x in pairs(v) do o[k] = deepCopy(x) end
  return o
end

local function serialize(list, hid)
  local o = { "BINDER INDEX 2" }
  local hk = {}
  for k in pairs(hid) do hk[#hk + 1] = k end
  table.sort(hk)
  for _, k in ipairs(hk) do
    local t, p = k:match("^(%w+):(.*)$")
    if t then o[#o + 1] = ("H|%s|%s"):format(t, p) end
  end
  for _, b in ipairs(list) do
    o[#o + 1] = ("B|%s|%d"):format(b.name, b.color)
    for _, t in ipairs(b.tabs) do
      o[#o + 1] = ("T|%s|%d|%d"):format(t.name, t.color or 0, t.page or 0)
      for _, s in ipairs(t.sections) do o[#o + 1] = ("S|%s|%d"):format(s.name, s.open and 1 or 0) end
      for _, e in ipairs(t.entries) do
        o[#o + 1] = ("E|%s|%s|%s|%s"):format(e.type, e.path, e.label or "", e.sec or "")
      end
    end
  end
  return table.concat(o, "\n") .. "\n"
end

local function parse(text)
  if not text or not text:match("^BINDER INDEX") then return nil end
  local out, hid, b, t = {}, {}, nil, nil
  for _, line in ipairs(splitLines(text)) do
    local f = {}
    for p in (line .. "|"):gmatch("([^|]*)|") do f[#f + 1] = p end
    if f[1] == "H" and ROOT[f[2] or ""] and f[3] and f[3] ~= "" then
      hid[f[2] .. ":" .. f[3]] = true
    elseif f[1] == "B" and f[2] then
      b = { name = f[2], color = tonumber(f[3]) or 1, tabs = {} }; out[#out + 1] = b; t = nil
    elseif f[1] == "T" and b then
      t = newTab(f[2] or "TAB"); b.tabs[#b.tabs + 1] = t
      local c, pg = tonumber(f[3] or ""), tonumber(f[4] or "")
      if c and c > 0 then t.color = c end
      if pg and pg > 0 then t.page = pg end
    elseif f[1] == "S" and t and f[2] and f[2] ~= "" then
      t.sections[#t.sections + 1] = { name = f[2], open = f[3] ~= "0" }
    elseif f[1] == "E" and t and ROOT[f[2] or ""] and f[3] and f[3] ~= "" then
      t.entries[#t.entries + 1] = { type = f[2], path = f[3],
        label = (f[4] and f[4] ~= "") and f[4] or nil, sec = (f[5] and f[5] ~= "") and f[5] or nil }
    end
  end
  -- entries pointing at a section that does not exist become unsectioned
  for _, bb in ipairs(out) do for _, tt in ipairs(bb.tabs) do
    local have = {}
    for _, s in ipairs(tt.sections) do have[s.name] = true end
    for _, e in ipairs(tt.entries) do if e.sec and not have[e.sec] then e.sec = nil end end
  end end
  return out, hid
end

-- undo: every saveIndex() pushes the previous state + the file operations done since
local undoStack, pendingFiles, lastState = {}, {}, nil
local function logFile(op, a, b) pendingFiles[#pendingFiles + 1] = { op = op, a = a, b = b } end

local function saveIndex(path)
  r.RecursiveCreateDirectory(BINDIR, 0)
  local now = serialize(binders, hidden)
  if path then return writeFile(path, now) end
  if lastState and (now ~= lastState or #pendingFiles > 0) then
    undoStack[#undoStack + 1] = { index = lastState, files = pendingFiles }
    if #undoStack > 60 then table.remove(undoStack, 1) end
  end
  pendingFiles, lastState = {}, now
  return writeFile(INDEX, now)
end

-- view-only changes (folding) should not become undo steps
local function saveQuiet()
  lastState = serialize(binders, hidden)
  writeFile(INDEX, lastState)
end

local function undo()
  local u = table.remove(undoStack)
  if not u then return false end
  for i = #u.files, 1, -1 do
    local f = u.files[i]
    if f.op == "mv" then
      local d = f.a:match("^(.*)[/\\]")
      if d then r.RecursiveCreateDirectory(d, 0) end
      os.rename(f.b, f.a)
    elseif f.op == "new" then
      os.remove(f.a)
    end
  end
  local l, h = parse(u.index)
  binders, hidden = l or {}, h or {}
  lastState, pendingFiles = u.index, {}
  writeFile(INDEX, u.index)
  return true
end

local function loadIndex()
  local list, hid = parse(readFile(INDEX))
  binders, hidden = list or {}, hid or {}
  lastState = serialize(binders, hidden)
end

local function byName(list, name) for _, v in ipairs(list) do if v.name == name then return v end end end

local function addEntry(bi, ti, e, sec)
  local b = binders[bi]
  if #b.tabs == 0 then b.tabs[1] = newTab("GENERAL") end
  local t = b.tabs[ti] or b.tabs[1]
  for _, x in ipairs(t.entries) do if x.type == e.type and x.path == e.path then return false, t.name end end
  t.entries[#t.entries + 1] = { type = e.type, path = e.path, label = e.label, sec = sec }
  return true, t.name
end

local function merge(list, hid)
  for k in pairs(hid or {}) do hidden[k] = true end
  for _, ib in ipairs(list) do
    local b = byName(binders, ib.name)
    if not b then b = { name = ib.name, color = ib.color, tabs = {} }; binders[#binders + 1] = b end
    for _, it in ipairs(ib.tabs) do
      local t = byName(b.tabs, it.name)
      if not t then t = newTab(it.name); t.color, t.page = it.color, it.page; b.tabs[#b.tabs + 1] = t end
      for _, s in ipairs(it.sections) do
        if not byName(t.sections, s.name) then t.sections[#t.sections + 1] = { name = s.name, open = s.open } end
      end
      for _, e in ipairs(it.entries) do
        local dup = false
        for _, x in ipairs(t.entries) do if x.type == e.type and x.path == e.path then dup = true end end
        if not dup then t.entries[#t.entries + 1] = e end
      end
    end
  end
end

---------------------------------------------------------------- file operations
local function relSplit(path)
  local dir, file = path:match("^(.*)/([^/]+)$")
  if not dir then return "", path end
  return dir, file
end

local function cleanDir(s)
  local parts = {}
  for seg in (s:gsub("\\", "/")):gmatch("[^/]+") do
    seg = sanitize(seg)
    if seg ~= "" and seg ~= "." and seg ~= ".." then parts[#parts + 1] = seg end
  end
  return table.concat(parts, "/")
end

local function absDir(t, rel)
  if rel == "" then return ROOT[t] end
  return ROOT[t] .. SEP .. (rel:gsub("/", SEP))
end

local function forEachRef(fn)
  for _, b in ipairs(binders) do
    for _, t in ipairs(b.tabs) do
      for i = #t.entries, 1, -1 do fn(t.entries, i, t.entries[i]) end
    end
  end
end

local function repath(t, old, new)
  forEachRef(function(_, _, x) if x.type == t and x.path == old then x.path = new end end)
  if hidden[t .. ":" .. old] then hidden[t .. ":" .. old] = nil; hidden[t .. ":" .. new] = true end
end

-- rename and/or move a file; newDir/newBase nil = keep
local function moveFile(e, newDir, newBase)
  local dir, file = relSplit(e.path)
  local ext = file:match("(%.[^%.]+)$") or ""
  local base = newBase or file:sub(1, #file - #ext)
  newDir = newDir or dir
  if newDir == dir and base .. ext == file then return true end
  local adir = absDir(e.type, newDir)
  r.RecursiveCreateDirectory(adir, 0)
  local target = base .. ext
  if exists(adir .. SEP .. target) then target = uniqueName(adir, base, ext) end
  local from, to = fullPath(e), adir .. SEP .. target
  if not os.rename(from, to) then return false end
  logFile("mv", from, to)
  local newRel = newDir == "" and target or (newDir .. "/" .. target)
  local old = e.path
  repath(e.type, old, newRel)
  e.path = newRel
  return true
end

local function duplicateFile(e)
  local dir, file = relSplit(e.path)
  local ext = file:match("(%.[^%.]+)$") or ""
  local adir = absDir(e.type, dir)
  local target = uniqueName(adir, file:sub(1, #file - #ext) .. " copy", ext)
  local data = readFile(fullPath(e))
  if not data or not writeFile(adir .. SEP .. target, data) then return nil end
  logFile("new", adir .. SEP .. target)
  return { type = e.type, path = dir == "" and target or (dir .. "/" .. target) }
end

-- "delete" = into the shredder bin, so Ctrl+Z can bring it back
local TRASH = J(BINDIR, "_Shredded")
local function deleteFile(e)
  local src = fullPath(e)
  local _, file = relSplit(e.path)
  local dir = J(TRASH, e.type)
  r.RecursiveCreateDirectory(dir, 0)
  local dst, n = dir .. SEP .. os.date("%Y%m%d-%H%M%S_") .. file, 2
  while exists(dst) do dst = dir .. SEP .. os.date("%Y%m%d-%H%M%S_") .. n .. "_" .. file; n = n + 1 end
  if not os.rename(src, dst) then return false end
  logFile("mv", src, dst)
  local t, p = e.type, e.path
  forEachRef(function(list, i, x) if x.type == t and x.path == p then table.remove(list, i) end end)
  hidden[t .. ":" .. p] = nil
  return true
end

---------------------------------------------------------------- chunks
-- top-level <FXCHAIN ... > of a track chunk (line indices)
local function fxBlock(L)
  local depth, s = 0, nil
  for i, l in ipairs(L) do
    local tl = trim(l)
    if tl:sub(1, 1) == "<" then
      depth = depth + 1
      if depth == 2 and tl == "<FXCHAIN" then s = i end
    elseif tl == ">" then
      if s and depth == 2 then return s, i end
      depth = depth - 1
    end
  end
end

local function stripItems(chunk)
  local out, skip = {}, 0
  for _, l in ipairs(splitLines(chunk)) do
    local tl = trim(l)
    if skip > 0 then
      if tl:sub(1, 1) == "<" then skip = skip + 1 elseif tl == ">" then skip = skip - 1 end
    elseif tl:match("^<ITEM") then skip = 1
    elseif tl ~= "" then out[#out + 1] = l end
  end
  return table.concat(out, "\n")
end

local HEADER_KEYS = { WNDRECT = true, SHOW = true, LASTSEL = true, DOCKED = true }

local function extractChain(tr)
  local _, ch = r.GetTrackStateChunk(tr, "", false)
  local L = splitLines(ch)
  local s, e = fxBlock(L)
  if not s then return nil end
  local out, depth = {}, 0
  for i = s + 1, e - 1 do
    local tl = trim(L[i])
    local top = depth == 0
    if tl:sub(1, 1) == "<" then depth = depth + 1 elseif tl == ">" then depth = depth - 1 end
    local key = tl:match("^(%S+)")
    if tl ~= "" and not (top and HEADER_KEYS[key]) and key ~= "FXID" then out[#out + 1] = L[i] end
  end
  if #out == 0 then return nil end
  return table.concat(out, "\n")
end

-- split chain text into one block per plugin (each starts with a top-level BYPASS line)
local function chainSegments(text)
  local segs, cur, depth = {}, nil, 0
  for _, l in ipairs(splitLines(text)) do
    local tl = trim(l)
    if depth == 0 and tl:match("^BYPASS") then cur = {}; segs[#segs + 1] = cur end
    if cur and tl ~= "" then cur[#cur + 1] = l end
    if tl:sub(1, 1) == "<" then depth = depth + 1 elseif tl == ">" then depth = depth - 1 end
  end
  return segs
end

local function addChain(tr, text)
  local cl = {}
  for _, l in ipairs(splitLines(text)) do
    local tl = trim(l)
    if tl ~= "" and not tl:match("^FXID ") then cl[#cl + 1] = l end
  end
  if #cl == 0 then return false end
  local _, ch = r.GetTrackStateChunk(tr, "", false)
  local L = splitLines(ch)
  while #L > 0 and trim(L[#L]) == "" do table.remove(L) end
  local s, e = fxBlock(L)
  local out = {}
  if s then
    for i = 1, e - 1 do out[#out + 1] = L[i] end
    for _, l in ipairs(cl) do out[#out + 1] = l end
    for i = e, #L do out[#out + 1] = L[i] end
  else
    -- new FXCHAIN goes before the first item (or before the track's closing ">")
    local at, depth = #L, 0
    for i, l in ipairs(L) do
      local tl = trim(l)
      if tl:sub(1, 1) == "<" then
        depth = depth + 1
        if depth == 2 and tl:match("^<ITEM") then at = i; break end
      elseif tl == ">" then depth = depth - 1 end
    end
    for i = 1, at - 1 do out[#out + 1] = L[i] end
    for _, l in ipairs({ "<FXCHAIN", "SHOW 0", "LASTSEL 0", "DOCKED 0" }) do out[#out + 1] = l end
    for _, l in ipairs(cl) do out[#out + 1] = l end
    out[#out + 1] = ">"
    for i = at, #L do out[#out + 1] = L[i] end
  end
  return r.SetTrackStateChunk(tr, table.concat(out, "\n"), false)
end

-- selected tracks + every child of selected folders, in project order
local function selectedTrackSet()
  local idx, n = {}, r.CountTracks(0)
  for i = 0, r.CountSelectedTracks(0) - 1 do
    local tr = r.GetSelectedTrack(0, i)
    local k = math.floor(r.GetMediaTrackInfo_Value(tr, "IP_TRACKNUMBER")) - 1
    idx[k] = true
    if r.GetMediaTrackInfo_Value(tr, "I_FOLDERDEPTH") == 1 then
      local depth, j = 1, k + 1
      while depth > 0 and j < n do
        idx[j] = true
        depth = depth + r.GetMediaTrackInfo_Value(r.GetTrack(0, j), "I_FOLDERDEPTH")
        j = j + 1
      end
    end
  end
  local list = {}
  for k in pairs(idx) do list[#list + 1] = k end
  table.sort(list)
  return list
end

---------------------------------------------------------------- audio copy (24-bit wav of the item as heard at take level)
local function writeWav(path, take, len)
  local src = r.GetMediaItemTake_Source(take)
  local sr = math.floor(r.GetMediaSourceSampleRate(src) or 0)
  if sr <= 0 then sr = 48000 end
  local ch = clamp(r.GetMediaSourceNumChannels(src) or 2, 1, 8)
  local frames = math.floor(len * sr + 0.5)
  local data = frames * ch * 3
  local pad = data % 2
  local f = io.open(path, "wb"); if not f then return false end
  f:write(string.pack("<c4I4c4c4I4I2I2I4I4I2I2c4I4",
    "RIFF", 36 + data + pad, "WAVE", "fmt ", 16, 1, ch, sr, sr * ch * 3, ch * 3, 24, "data", data))
  local acc = r.CreateTakeAudioAccessor(take)
  local t0 = r.GetAudioAccessorStartTime(acc)
  local block = 4096
  local buf = r.new_array(block * ch)
  local pack, pos = string.pack, 0
  while pos < frames do
    local n = math.min(block, frames - pos)
    buf.clear()
    r.GetAudioAccessorSamples(acc, sr, ch, t0 + pos / sr, n, buf)
    local parts = {}
    for i = 1, n * ch do
      local v = buf[i]
      if v > 1 then v = 1 elseif v < -1 then v = -1 end
      local q = math.floor(v * 8388607 + 0.5)
      if q < 0 then q = q + 16777216 end
      parts[i] = pack("<I3", q)
    end
    f:write(table.concat(parts))
    pos = pos + n
  end
  if pad == 1 then f:write("\0") end
  r.DestroyAudioAccessor(acc)
  f:close()
  return true
end

---------------------------------------------------------------- use a paper
local function entryName(e, full)
  if e.label and e.label ~= "" then return e.label end
  local p = full and e.path or (e.path:match("([^/]+)$") or e.path)
  return (p:gsub("%.[^%.]+$", ""))
end

-- tracks: list of target tracks (may be empty); pos: timeline position for audio (nil = edit cursor)
local function useEntry(e, tracks, pos)
  local fp = fullPath(e)
  if not exists(fp) then return say("that file is missing") end
  local name = entryName(e)
  r.Undo_BeginBlock()
  if e.type == "fx" then
    if #tracks == 0 then r.Undo_EndBlock("Binder", -1); return say("drop FX chains on a track") end
    local txt = readFile(fp) or ""
    local n = 0
    for _, tr in ipairs(tracks) do if addChain(tr, txt) then n = n + 1 end end
    say(("FX chain '%s' -> %d track%s"):format(name, n, n == 1 and "" or "s"))
  elseif e.type == "tt" then
    local anchor = tracks[1]
    local cnt = r.CountTracks(0)
    if not anchor and cnt > 0 then anchor = r.GetTrack(0, cnt - 1) end
    if anchor then r.SetOnlyTrackSelected(anchor) end
    r.Main_openProject(fp)
    say(("template '%s' inserted"):format(name))
  else
    local tr = tracks[1]
    if not tr then
      r.InsertTrackAtIndex(r.CountTracks(0), true)
      tr = r.GetTrack(0, r.CountTracks(0) - 1)
    end
    r.SetOnlyTrackSelected(tr)
    local cur = r.GetCursorPosition()
    if pos then r.SetEditCurPos(pos, false, false) end
    r.InsertMedia(fp, 0)
    r.SetEditCurPos(cur, false, false)
    say(("audio '%s' placed"):format(name))
  end
  r.Undo_EndBlock("Binder: use " .. name, -1)
  r.UpdateArrange()
end

local function selectedTracks()
  local t = {}
  for i = 0, r.CountSelectedTracks(0) - 1 do t[#t + 1] = r.GetSelectedTrack(0, i) end
  return t
end

-- drop at a screen point (outside the Binder window)
local function dropAt(e, sx, sy)
  local tr = r.GetTrackFromPoint(sx, sy)
  if tr == r.GetMasterTrack(0) and e.type ~= "fx" then tr = nil end
  local pos
  if e.type == "au" and r.BR_GetMouseCursorContext then
    r.BR_GetMouseCursorContext()
    local p = r.BR_GetMouseCursorContext_Position()
    if p and p >= 0 then pos = p end
  end
  useEntry(e, tr and { tr } or {}, pos)
end

local IS_MAC = r.GetOS():match("OSX") ~= nil or r.GetOS():match("mac") ~= nil
local LOCATE = IS_MAC and "Show in Finder" or (IS_WIN and "Show in Explorer" or "Show in folder")
local function locate(e)
  local fp = fullPath(e)
  if r.CF_LocateInExplorer then r.CF_LocateInExplorer(fp)
  elseif IS_MAC then os.execute('open -R "' .. fp .. '"')
  elseif IS_WIN then os.execute('explorer /select,"' .. fp .. '"')
  else r.ShowMessageBox(fp, "Binder", 0) end
end

local function emptyShredder()
  local n = 0
  local function walk(dir)
    r.EnumerateFiles(dir, -1); r.EnumerateSubdirectories(dir, -1)
    local files, i = {}, 0
    while true do local f = r.EnumerateFiles(dir, i); if not f then break end; files[#files + 1] = f; i = i + 1 end
    for _, f in ipairs(files) do if os.remove(dir .. SEP .. f) then n = n + 1 end end
    i = 0
    while true do local d = r.EnumerateSubdirectories(dir, i); if not d then break end; walk(dir .. SEP .. d); i = i + 1 end
  end
  walk(TRASH)
  undoStack = {}
  return n
end

