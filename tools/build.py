#!/usr/bin/env python3
"""Builds the distributed scripts in "Munder Difflin/" from src/.

Stapler, Copier and Binder share code: each one is the concatenation
  head + shared/base + engine + shared/ui + frame + shared/run
Binder's frame + run are wrapped in a function (BINDER_MAIN) because the
main chunk would otherwise pass Lua's 200-local limit.
Shredder, Reception and Munder Difflin (the card) are single files.

Usage: python3 tools/build.py [--check]
  --check  build in memory and fail if anything differs from what is committed
"""
import os, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "src")
DIST = os.path.join(ROOT, "Munder Difflin")
PREFIX = "munderdifflin_"


def read(*p):
    with open(os.path.join(SRC, *p), encoding="utf-8") as f:
        return f.read()


def shared_tool(name, wrap=False):
    head, engine, frame = read(name, "head.lua"), read(name, "engine.lua"), read(name, "frame.lua")
    base, ui, run = read("shared", "base.lua"), read("shared", "ui.lua"), read("shared", "run.lua")
    if not wrap:
        return head + base + engine + ui + frame + run
    return (head + base + engine + ui + "local function BINDER_MAIN()\n" + frame + run
            + "end\nBINDER_MAIN()\n")


TARGETS = {
    "Stapler.lua": lambda: shared_tool("stapler"),
    "Copier.lua": lambda: shared_tool("copier"),
    "Binder.lua": lambda: shared_tool("binder", wrap=True),
    "Shredder.lua": lambda: read("shredder.lua"),
    "Reception.lua": lambda: read("reception.lua"),
    "MunderDifflin.lua": lambda: read("munderdifflin.lua"),
}


def main():
    check = "--check" in sys.argv
    bad = []
    for name, make in TARGETS.items():
        out = make()
        path = os.path.join(DIST, PREFIX + name)
        if check:
            with open(path, encoding="utf-8") as f:
                if f.read() != out:
                    bad.append(name)
        else:
            os.makedirs(DIST, exist_ok=True)
            with open(path, "w", encoding="utf-8", newline="\n") as f:
                f.write(out)
            print("built", PREFIX + name)
    if check:
        if bad:
            print("out of date:", ", ".join(bad), "(run tools/build.py)")
            sys.exit(1)
        print("dist is up to date")


if __name__ == "__main__":
    main()
