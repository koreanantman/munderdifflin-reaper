#!/usr/bin/env python3
"""Cuts a ReaPack release.

  python3 tools/release.py 1.1.0 "What changed, one line per change"

1. sets @version / @changelog in src/reception.lua (Reception is the package file;
   the other six scripts ship with it through @provides)
2. builds "Munder Difflin/" from src/ and runs lint + tests
3. commits the scripts, then writes index.xml pinned to that commit and commits it
Push afterwards with: git push
"""
import os, re, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def sh(*args):
    subprocess.run(args, cwd=ROOT, check=True)


def out(*args):
    return subprocess.run(args, cwd=ROOT, check=True, capture_output=True, text=True).stdout.strip()


def main():
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    version, changelog = sys.argv[1], sys.argv[2]
    if not re.fullmatch(r"\d+\.\d+\.\d+", version):
        sys.exit("version must look like 1.2.3")
    path = os.path.join(ROOT, "src", "reception.lua")
    src = open(path, encoding="utf-8").read()
    src = re.sub(r"^-- @version .*$", f"-- @version {version}", src, count=1, flags=re.M)
    lines = changelog.split("\\n") if "\\n" in changelog else changelog.splitlines()
    block = "-- @changelog\n" + "".join(f"--   {l.strip()}\n" for l in lines if l.strip())
    src = re.sub(r"^-- @changelog.*?(?=^-- @link)", block, src, count=1, flags=re.M | re.S)
    open(path, "w", encoding="utf-8", newline="\n").write(src)

    sh(sys.executable, "tools/build.py")
    sh(sys.executable, "tools/lint.py")
    sh(sys.executable, "tests/run_tests.py")
    sh("git", "add", "-A")
    sh("git", "commit", "-q", "-m", f"Munder Difflin {version}\n\n{changelog}")
    sha = out("git", "rev-parse", "HEAD")
    sh(sys.executable, "tools/gen_index.py", sha)
    sh("git", "add", "index.xml")
    sh("git", "commit", "-q", "-m", f"ReaPack index for {version}")
    print(f"\nreleased {version} (scripts at {sha[:7]}). Now: git push")


if __name__ == "__main__":
    main()
