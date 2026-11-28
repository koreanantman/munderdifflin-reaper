# Binder

A filing system for track templates, FX chains and audio. Source: `src/binder/` (largest tool).
ExtState: `BK_Binder` (+ `dir`). Storage format: see architecture.md.

## Layout (top to bottom)
Memo header (+ FOLDER / IMPORT / EXPORT) · shelf of binder spines (ALL first, `+` last) ·
index tabs · lined page with search bar, SORT, `+ SECTION` · rows · FILE IT stamp · footer.
A waveform strip appears inside the page only while exactly one audio paper is selected.

## Concepts
- **ALL** (was "LOOSE"): everything in REAPER's TrackTemplates / FXChains and in Binder/Audio,
  shown as-is; its sections are the real subfolders. Hidden papers are skipped unless
  "Show hidden" (ALL spine right-click).
- **Binder > Tab > Section > paper**: user binders hold references only. Removing a paper never
  touches the file; Delete does (moves it to `_Shredded`).
- Binder colours: 8 spine colours. Tab tints: 8. Page styles: White, Legal yellow, Ivory,
  Legal white, Pastel blue/pink/green, Orchid (per tab; ALL uses its own setting).

## Actions
- FILE IT: selected items → 24-bit WAV copies named after the take, into `Audio/<binder>/<tab>`;
  selected tracks → menu: track template (selected tracks + folder children, items stripped)
  or FX chain (checklist of the track's FX).
- Drop files from the OS (file browser, samplers) onto the window: audio/templates/chains are
  copied in and filed where the mouse is (spine, tab, section or current tab). Temp-looking names
  become `Capture yymmdd-hhmmss`.
- Drag papers: onto a spine/tab/section header = file there (move when it came from a binder);
  onto another paper = reorder (SORT MANUAL); onto a REAPER track (outside the window) = use it:
  template inserted below, FX chain appended, audio placed (mouse position with SWS, else cursor).
- Double-click = use on selected track(s). Right-click paper: Use, Rename, Label, Duplicate,
  Move ▸ binder ▸ tab ▸ section, Folder ▸ existing folders, Unsection, Unfile, Hide, Delete,
  Show in Finder/Explorer. Works on multi-selection (Shift range, Ctrl/Cmd toggle, Ctrl+A).
- Search (click or Ctrl+F) across the current binder or all of ALL; matching sections/folders show
  first and jump there on click. SORT: MANUAL / A-Z / Z-A / TYPE.
- Ctrl+Z: up to 60 steps, including file operations (moves, renames, deletes, duplicates,
  filed copies are reversed). Moving the Binder folder clears the history.
- Audio preview: Space or ▶ in the waveform strip; click the waveform to play from there.
  In place with SWS (`CF_CreatePreview`), else Media Explorer.
- FOLDER: change / open / reset the Binder folder; copy or merge when moving.
- EXPORT writes `exports/binder_index_<date>.txt`; IMPORT merges or replaces.

## Tests
`tests/binder_files.lua` (index v2 round trip, hidden flags, move/duplicate/delete with
reference updates, FX chain split), `tests/binder_undo.lua` (undo of every file op).

## Unverified in REAPER (see backlog)
Drag to a track outside the window, submenu index mapping, template insert position,
audio copy includes item fades or not.
