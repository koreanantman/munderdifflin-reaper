# Backlog

## Not yet verified in REAPER
Built and tested with fakes only. Ask Byungkyu, or check when touching the code.
- Binder: dragging a paper outside the window onto a track (needs gfx mouse capture outside
  the window). Double-click works as the fallback.
- Binder: `gfx.showmenu` index mapping with submenus (Move ▸ binder ▸ tab ▸ section).
- Binder: track template insert position after `Main_openProject`; audio copy includes item
  fades or not; FX chain chunk insert on tracks with existing chains/items.
- Binder: FOLDER move/copy/merge flow end to end.
- Shredder: stretch markers on reversed takes; whether accessor peaks include pitch/stretch.
- Stapler: onset on slow attacks.
- Reception: window position on macOS (screen coordinates), borderless mode with js_ReaScriptAPI,
  `gfx.init("", w, h)` resize behaviour (also used by the card's Size buttons).
- HiDPI: confirm text is sharp on 125/150% Windows scaling.
- ReaPack install end to end after the RTF fix (user reported only the RTF error).

## Known gaps
- Shared tools + Shredder still scale with `ext_retina * UI_SCALE`; Reception and the card use
  the newer real-pixel method. Moving the others over is the likely fix if he reports blur again.
- Binder's main chunk is close to Lua's 200-local limit (see CLAUDE.md).
- Shredder has its own copy of the memo UI; consider moving it onto `src/shared` like the others.

## Ideas mentioned (not committed to)
- Binder: favourites/pins, per-paper notes, auto-filing rules (name contains "Rifle" → Guns/Rifle),
  linking external library files without copying.
- Hole Punch (stutter/gate holes), Inbox (random files from a library folder), Rubber Band
  (fit sound to N frames at 30/60 fps), Label Maker (regions + asset naming).
- Copier: configurable HITS note; Stapler: sensitivity or "item start" alignment.
- Submit to ReaTeam/ReaScripts later if people like it.
