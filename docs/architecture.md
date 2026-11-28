# Architecture

## Build

```
src/
  shared/base.lua   helpers: clamp, say, fmtN, setP (value rounding), load/save P to ExtState,
                    newTrackBelow (names "<track>_<SUFFIX> NN")
  shared/ui.lua     memo theme: palette, fonts, text(), widgets (row, knob, check, stamp),
                    header (INTEROFFICE MEMO / FROM / RE / SUBJ / ATTACHMENT), sticky-note help,
                    footer (cc: + Regional Manager), window border, main loop
  shared/run.lua    fit-to-screen, gfx.init at saved position/dock, atexit save, loop()
  <tool>/head.lua   ReaPack header, SEC/TOOL/W/H, P defaults, LIM/Q/QF, NAMES, HELP lines,
                    FONT_UP / UI_SCALE, forward-declared hooks (TOOL_FRAME, TOOL_INFO, ...)
  <tool>/engine.lua the actual work (no drawing)
  <tool>/frame.lua  TOOL_FRAME / TOOL_INFO / TOOL_ACTION (+ TOOL_POST, TOOL_KEY, TOOL_THEME)
  shredder.lua, reception.lua, munderdifflin.lua   standalone, own copies of the helpers
```

`tools/build.py` concatenates in this order: head, base, engine, ui, frame, run.
Binder: `... ui + "local function BINDER_MAIN()" + frame + run + "end BINDER_MAIN()"`.

### Hooks the shared loop calls
| Hook | When | Used by |
|---|---|---|
| `TOOL_INFO()` | every 0.25 s, text for the RE: line | all |
| `TOOL_FRAME()` | every frame, after the header | all |
| `TOOL_ACTION(mode)` | stamp button or Enter; mode "shift" with Shift | all |
| `TOOL_POST()` | after `gfx.update()`; safe place for modal dialogs/menus | Copier (mode menu), Binder |
| `TOOL_KEY(ch)` | before default key handling; return true to consume | Binder (search, Ctrl+Z/A, Del, Space) |
| `TOOL_THEME(dark)` | when the theme flips | Binder (dark variants of its colours) |

Hooks not declared as locals in a tool's head are read as globals (nil): that's intended,
`tools/lint.py` allows those names.

### Values (P / LIM / Q / QF)
`P` holds the persisted parameters (saved to `ExtState(SEC, key)`, booleans as "1"/"0").
`setP(k, v, fine)` clamps to `LIM[k]` and rounds to `Q[k]` decimals (`QF[k]` when fine:
shift-drag or typed). Widgets: drag vertically, Shift = fine, wheel nudges, double-click types.

## Scaling and HiDPI
- Layouts are in logical units (W x H per tool). `UI_SCALE` (default 1.265, set on the card,
  key `BK_Office/ui_scale`) multiplies everything; `FONT_UP = 1` adds 1 pt to every text size.
- Shared tools + Shredder: `S = ext_retina * UI_SCALE`; window opened at `W*UI_SCALE`, shrunk to
  fit the monitor work area (`my_getViewport`, 92% height).
- Reception and the card: `S = min(gfx.w / W, gfx.h / H)`, i.e. drawn at the real window pixel
  size. On Windows with `ext_retina > 1` the window is re-inited at real pixels. This was the
  fix for blurry/small text; the other tools have not been moved to it yet (see backlog).
- `sc(v) = floor(v*S + 0.5)`; all hit tests use `sc`, so scale is consistent.

## Settings (ExtState)

| Section / key | Values | Written by | Read by |
|---|---|---|---|
| `BK_Office/ui_scale` | 0.9-1.6 | card (Size) | all tools at open; card resizes live |
| `BK_Office/lettering` | `typewriter` (default) / `clean` | card | all tools (Courier New vs Consolas/Menlo) |
| `BK_Office/speed{5..9}_cmd` | command ID or `_named` ID | Reception (right-click hole) | Reception |
| `BK_Office/speed{5..9}_label` | up to 6 chars | Reception | Reception |
| `BK_Office/after_hours` | retired, ignored (theme forced to day) | - | - |
| `BK_<Tool>/<param>` | the tool's `P` | each tool | each tool |
| `BK_<Tool>/dock, wx, wy` | window state | atexit | run.lua; card "Reset positions" deletes |
| `BK_Binder/dir` | Binder folder, unset = default | Binder FOLDER menu | Binder |

## Binder storage
Default folder `<REAPER resource>/Binder` (movable, see tools/binder.md):

```
Binder/
  binder_index.txt     the filing (references only)
  Audio/<binder>/<tab>/*.wav   audio copies made by FILE IT / drops
  exports/binder_index_<date>.txt
  _Shredded/<type>/<date>_<file>   deleted files (Ctrl+Z restores, "Empty shredder" purges)
```
Track templates and FX chains stay in REAPER's `TrackTemplates/` and `FXChains/`.

### binder_index.txt (v2)
```
BINDER INDEX 2
H|<type>|<path>                      hidden from ALL
B|<binder name>|<colour 1-8>
T|<tab name>|<tint 0-8>|<page 0-8>   0 = default
S|<section name>|<open 1/0>
E|<type>|<relative path>|<label>|<section>
```
`type` is `tt` (TrackTemplates root), `fx` (FXChains root) or `au` (Binder/Audio root).
Paths use `/`. `|` is replaced in names. v1 files (no S lines, no tab colours) still load.

## REAPER API notes (things that bit or need care)
- Audio accessors: always read at `GetAudioAccessorStartTime(acc) + t`. Reading at plain `t`
  returned silence for items not at project start (Copier produced empty MIDI).
- Take envelopes are created by toggling actions on selected items: 40693 volume, 40694 pan,
  41612 pitch. Take reverse: 41051.
- Track template insert: `SetOnlyTrackSelected(anchor)` then `Main_openProject(path)`.
- FX chain insert/extract is done on the track state chunk (`<FXCHAIN` block, FXID lines dropped,
  new block inserted before the first `<ITEM`).
- `gfx.showmenu`: submenu headers (`>`) and separators are not counted in the returned index
  (Binder Move/Folder menus rely on this; unverified in REAPER, see backlog).
- `gfx.getchar`: Ctrl+Z = 26, Ctrl+A = 1, Ctrl+F = 6, Del = 6579564, F1 = 26161,
  unicode chars come as `0x75000000 + codepoint`.
- OS file drops onto a gfx window: `gfx.getdropfile(i)`, clear with `gfx.getdropfile(-1)`.
