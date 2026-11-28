# Release

## Normal release
```
python3 tools/release.py 1.1.0 "Copier: new mode X\nBinder: fix Y"
git push
```
It bumps `@version` / `@changelog` in `src/reception.lua`, builds, lints, tests, commits the
scripts, then writes `index.xml` with every source URL pinned to that commit and commits it.
Users get the update through ReaPack (Synchronize packages).

## How the ReaPack package is shaped
- One package: `munderdifflin_Reception.lua`, category "Munder Difflin".
- Its header `@provides` lists the other five scripts with `[main]`, so all six land in the same
  folder and all appear in the Actions list. Reception relies on that shared folder.
- The other scripts keep their own `@version` lines for reference; ReaPack only reads Reception's.
- To add a new script: put it in `src/`, add it to `TARGETS` in `tools/build.py` and to
  `@provides` in `src/reception.lua`.

## Pitfalls
- **Package description must be RTF.** Plain Markdown in `<description>` makes ReaPack show
  "Could not load RTF document". `tools/gen_index.py` converts the `@about` block to RTF.
- `reapack-index` (Ruby) is the official generator; it could not be installed in the original
  environment. If you have Ruby, it is fine to switch to it, but keep the RTF description and
  the single-package layout.
- Source URLs are pinned to a commit, so release in two commits (scripts, then index). The
  script does this; do not hand-edit index.xml.
- Bump the version for any script change, or ReaPack users will not get it.
- Never commit secrets; the repo is public.
