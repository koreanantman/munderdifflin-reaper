#!/usr/bin/env python3
"""Runs the engine tests without REAPER.

Each test is: mock environment + a tool's head/base/engine from src/ + assertions.
REAPER is replaced by small fakes (audio accessors return synthetic audio, the
file system is a temp folder). UI code is not tested here: check it in REAPER.

Needs Lua 5.4 on PATH as `lua5.4` or `lua`.
Usage: python3 tests/run_tests.py
"""
import os, re, shutil, subprocess, sys, tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
T = os.path.join(ROOT, "tests")
S = os.path.join(ROOT, "src")

LUA = shutil.which("lua5.4") or shutil.which("lua")
if not LUA:
    sys.exit("Lua 5.4 not found (lua5.4 / lua)")


def read(path):
    with open(path, encoding="utf-8") as f:
        return f.read()


def engine(tool):
    return read(f"{S}/{tool}/head.lua") + read(f"{S}/shared/base.lua") + read(f"{S}/{tool}/engine.lua")


# engine state the Binder tests poke at directly
BINDER_GLOBALS = [
    (r"^local binders = \{\}", "binders = {}"),
    (r"^local hidden = \{\}", "hidden = {}"),
    (r"^local loose = ", "loose = "),
    (r"^local undoStack, pendingFiles, lastState = ", "undoStack, pendingFiles, lastState = "),
]


def binder_fixture(tmp):
    os.makedirs(f"{tmp}/TrackTemplates/Guns", exist_ok=True)
    os.makedirs(f"{tmp}/FXChains", exist_ok=True)
    with open(f"{tmp}/TrackTemplates/Guns/Rifle.RTrackTemplate", "w") as f:
        f.write("<TRACK\nNAME A\n>\n")
    with open(f"{tmp}/FXChains/Verb.RfxChain", "w") as f:
        f.write("BYPASS 0 0 0\n<VST a\n>\nWAK 0 0\n")


TESTS = [
    ("copier: five modes", "copier", "copier_env.lua", "copier_modes.lua", None, []),
    ("binder: index, file ops, FX chains", "binder", "binder_env.lua", "binder_files.lua", binder_fixture, BINDER_GLOBALS),
    ("binder: undo (move, rename, shred, duplicate)", "binder", "binder_env.lua", "binder_undo.lua", binder_fixture, BINDER_GLOBALS),
]


def run(name, tool, env, body, fixture, subs):
    tmp = tempfile.mkdtemp(prefix="md_test_")
    try:
        if fixture:
            fixture(tmp)
        code = read(f"{T}/env/{env}") + engine(tool) + read(f"{T}/{body}")
        code = code.replace("local r = reaper\n", "")
        for pat, rep in subs:
            code = re.sub(pat, rep, code, flags=re.M)
        script = os.path.join(tmp, "test.lua")
        with open(script, "w", encoding="utf-8") as f:
            f.write(code)
        p = subprocess.run([LUA, script], capture_output=True, text=True,
                           env={**os.environ, "MD_TEST_TMP": tmp}, cwd=ROOT, timeout=300)
        ok = p.returncode == 0
        print(("PASS " if ok else "FAIL ") + name)
        if not ok:
            print((p.stdout + p.stderr).strip()[-1500:])
        return ok
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


if __name__ == "__main__":
    results = [run(*t) for t in TESTS]
    sys.exit(0 if all(results) else 1)
