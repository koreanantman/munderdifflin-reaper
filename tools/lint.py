#!/usr/bin/env python3
"""Syntax + accidental-global check for every distributed script.

REAPER runs Lua 5.4. A typo'd or misplaced `local` turns into a global and
usually only fails at runtime inside REAPER, so we list every global each
script touches and flag anything that is not expected.
Needs luac5.4 (or luac) on PATH. Usage: python3 tools/lint.py
"""
import glob, os, re, shutil, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LUAC = shutil.which("luac5.4") or shutil.which("luac")
if not LUAC:
    sys.exit("luac (Lua 5.4) not found")

ALLOWED = {"gfx", "io", "ipairs", "math", "os", "pairs", "reaper", "string", "table", "tonumber",
           "tostring", "type", "utf8", "next", "debug",
           # optional hooks: shared/ui.lua checks them, a tool may or may not define them
           "TOOL_KEY", "TOOL_POST", "TOOL_THEME", "FONT_UP", "UI_SCALE"}

ok = True
for path in sorted(glob.glob(os.path.join(ROOT, "Munder Difflin", "*.lua"))):
    name = os.path.basename(path)
    p = subprocess.run([LUAC, "-p", path], capture_output=True, text=True)
    if p.returncode != 0:
        print("SYNTAX", name, p.stderr.strip()); ok = False; continue
    listing = subprocess.run([LUAC, "-l", "-p", path], capture_output=True, text=True).stdout
    used = set(re.findall(r'(?:GET|SET)TABUP.*_ENV "([A-Za-z_0-9]+)"', listing))
    extra = sorted(used - ALLOWED)
    if extra:
        print("GLOBALS", name, ", ".join(extra)); ok = False
    else:
        print("ok     ", name)
sys.exit(0 if ok else 1)
