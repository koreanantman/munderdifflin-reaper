# Munder Difflin: working notes for Claude

Office-themed REAPER (ReaScript, Lua 5.4) tools by Byungkyu Lee, distributed through ReaPack
from this repository. Start with `docs/overview.md`, then read the doc for the tool you touch.

## Talking to Byungkyu
- Korean, casual (반말). He is a game sound designer; skip basic audio explanations.
- UI text in the tools stays **English**. Korean UI was tried and removed (see `docs/decisions.md`).
- He tests in REAPER on a Windows PC (1920x1080, 100% scale in his screenshots). Anything you
  could not run in REAPER, say so plainly and tell him what to look at.

## Never edit `Munder Difflin/` by hand
`Munder Difflin/*.lua` is build output. Edit `src/`, then rebuild:

```
python3 tools/build.py          # src/ -> Munder Difflin/
python3 tools/build.py --check  # fails if dist is stale
python3 tools/lint.py           # luac syntax + accidental globals (needs luac 5.4)
python3 tests/run_tests.py      # engine tests with a fake REAPER (needs lua 5.4)
```

- Stapler, Copier, Binder = `head + shared/base + engine + shared/ui + frame + shared/run`.
  A change to `src/shared/*` changes all three.
- Shredder, Reception, Munder Difflin (the card) are single files in `src/`.
- Binder's frame+run are wrapped in `BINDER_MAIN()` because its main chunk is near Lua's
  200-local limit. Add new Binder locals in `frame.lua` (inside the function), not in head/engine.
- Order matters in Lua: a `local function` used before it is defined becomes a nil global.
  `tools/lint.py` catches this; run it.

## Releasing
`python3 tools/release.py X.Y.Z "change one\nchange two"` then `git push`.
Details and pitfalls in `docs/release.md` (the ReaPack description must be RTF).

## Design rules (short version, full in `docs/design-guide.md`)
- No AI-slop look: no rounded cards, gradients, glossy blobs, generic dark dashboards,
  tracked-out uppercase everywhere, cute microcopy on every element.
- UI words short and common. No invented terms, no explanatory sentences in the UI.
  Help lives in the sticky-note "ATTACHMENT", not on the controls.
- Sizes: he repeatedly found text too small. Design in layout units, keep body text >= 11 pt
  at UI_SCALE 1.0, and check readability at 1920x1080 / 100%.
- Before proposing something, check `docs/decisions.md`: several directions were tried and dropped.

## When you change behaviour
Update the tool's doc in `docs/tools/`, add a line to `docs/decisions.md` if it was a choice,
and move items in `docs/backlog.md` when they are done or confirmed in REAPER.
