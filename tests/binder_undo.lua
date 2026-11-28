local function tree() local p = io.popen("cd " .. TMP .. " && find TrackTemplates FXChains Binder/_Shredded -type f 2>/dev/null | sort"); local s = p:read("a"); p:close(); return s end
loadIndex(); refreshLoose()
binders = { { name = "G", color = 1, tabs = { newTab("T") } } }
local tt, fx = loose.tt[1], loose.fx[1]
addEntry(1, 1, tt); addEntry(1, 1, fx)
saveIndex()                                   -- step 1: filing
local e1 = binders[1].tabs[1].entries[1]
assert(moveFile(e1, "Guns/Rifle")); saveIndex()            -- step 2: move
assert(moveFile(binders[1].tabs[1].entries[1], nil, "Main")); saveIndex()   -- step 3: rename
assert(deleteFile(binders[1].tabs[1].entries[2])); saveIndex()            -- step 4: shred fx
local d = duplicateFile(binders[1].tabs[1].entries[1]); saveIndex()       -- step 5: duplicate
print("== after 5 steps\n" .. tree())
assert(#binders[1].tabs[1].entries == 1)
for i = 1, 4 do assert(undo()) end
print("== after 4 undos\n" .. tree())
assert(exists(TMP .. "/TrackTemplates/Guns/Rifle.RTrackTemplate") and exists(TMP .. "/FXChains/Verb.RfxChain"))
assert(#binders[1].tabs[1].entries == 2 and binders[1].tabs[1].entries[1].path == "Guns/Rifle.RTrackTemplate")
assert(undo() and #binders == 0)
print("undo ok, stack left:", #undoStack)
