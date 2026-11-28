os.rename = os.rename
refreshLoose()
assert(#loose.tt == 1 and loose.tt[1].path == "Guns/Rifle.RTrackTemplate" and #loose.fx == 1)
binders = { { name = "G", color = 2, tabs = { { name = "T1", color = 4, page = 2, sections = { { name = "Close", open = false } },
  entries = { { type = "tt", path = "Guns/Rifle.RTrackTemplate", sec = "Close" }, { type = "fx", path = "Verb.RfxChain" } } } } } }
hidden["fx:Verb.RfxChain"] = true
saveIndex()
local l, h = parse(readFile(INDEX))
local t = l[1].tabs[1]
assert(t.color == 4 and t.page == 2 and t.sections[1].open == false and t.entries[1].sec == "Close" and h["fx:Verb.RfxChain"])
-- copy
local d = deepCopy(binders[1]); d.tabs[1].entries[1].path = "x"
assert(binders[1].tabs[1].entries[1].path ~= "x")
-- move + references
local e = binders[1].tabs[1].entries[1]
assert(moveFile(e, "Guns/Rifle", "Rifle Main"))
assert(e.path == "Guns/Rifle/Rifle Main.RTrackTemplate" and exists(fullPath(e)))
-- duplicate
local dup = duplicateFile(binders[1].tabs[1].entries[2])
assert(dup and exists(fullPath(dup)) and dup.path == "Verb copy.RfxChain")
-- rename moves hidden flag
assert(moveFile(binders[1].tabs[1].entries[2], nil, "Verb Big"))
assert(hidden["fx:Verb Big.RfxChain"] and not hidden["fx:Verb.RfxChain"])
-- delete removes refs
assert(deleteFile(binders[1].tabs[1].entries[2]))
assert(#binders[1].tabs[1].entries == 1)
-- segments
local segs = chainSegments("BYPASS 0 0 0\n<VST a\nX\n>\nWAK 0 0\nBYPASS 1 0 0\n<JS b\n>\nWAK 0 0")
assert(#segs == 2 and segs[2][1] == "BYPASS 1 0 0")
print("engine v1.2 ok")
