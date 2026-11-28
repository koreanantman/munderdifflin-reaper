# Overview

**Munder Difflin** is a set of small REAPER tools for sound design, themed after a 2000s
paper-company office (a fan parody of *The Office*; the name is a deliberate twist so nothing
official is used). Each tool is a separate ReaScript window drawn with `gfx`.

| Tool | File | One line |
|---|---|---|
| Reception | `munderdifflin_Reception.lua` | Launcher. Rotary dial: 1-4 tools, 5-9 custom dials, 0 operator (opens the card). |
| Shredder | `munderdifflin_Shredder.lua` | Random slices of selected audio, each with pitch/speed/gain/pan automation. |
| Stapler | `munderdifflin_Stapler.lua` | Aligns first transients of selected layers, optional stagger offset. |
| Copier | `munderdifflin_Copier.lua` | Audio to MIDI, five modes (ALL, CHORDS, MELODY, BASS, HITS). |
| Binder | `munderdifflin_Binder.lua` | Organizer for track templates, FX chains and audio; drag onto tracks. |
| Munder Difflin | `munderdifflin_MunderDifflin.lua` | The business card: credits, orientation, shared settings. |

Author/credit: **Byungkyu Lee** (`@author` in every script). In the UI the footer reads
"Regional Manager: Michael Scott"; the card says "Assistant to the Regional Manager".
Credit line: *Built with Claude. I mostly said "make it bigger."*

## Repository layout

```
CLAUDE.md            rules for Claude Code
README.md            public page (English, no theme jokes in the workflow section)
index.xml            ReaPack index (generated)
Munder Difflin/      distributed scripts (build output, do not edit)
src/                 sources (see architecture.md)
tests/               engine tests with a fake REAPER
tools/               build.py, lint.py, gen_index.py, release.py
docs/                this folder
  architecture.md    build, shared UI, settings keys, file formats
  tools/*.md         one page per tool
  design-guide.md    look, type, copy rules
  decisions.md       what was tried, kept, dropped, and why
  release.md         ReaPack release steps and pitfalls
  backlog.md         ideas and things not yet verified in REAPER
```

## Naming
- Files: `munderdifflin_<Tool>.lua`. ReaPack installs all of them in one folder; Reception
  finds the others next to itself.
- ExtState sections: `BK_Office` (shared), `BK_Shredder`, `BK_Stapler`, `BK_Copier`, `BK_Binder`.

## History (short)
- 2026-11-18: Shredder first (clean UI), then memo theme, Stapler, Copier, Binder, Reception.
- 2026-11-18/19: sizing passes, Copier rewrite (5 modes), Binder grows (sections, undo,
  multi-select, drop-in files, waveform + preview, folder location), card, GitHub + ReaPack.
- 2026-11-19: RTF description fix in index.xml after a user report ("Could not load RTF document").
- 2026-11-28: sources, build, tests and these docs moved into the repo for Claude Code.
