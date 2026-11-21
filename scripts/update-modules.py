#!/usr/bin/env python3
"""Refresh MODULES.md 'Done' table and 'Full backlog' checkboxes from the tree.

A package counts as Sys-done when <Pkg>/translation-config.toml exists; it has
Typed when the dir holds a hand-written *.mbt (not *.generated.mbt / *_test.mbt).
Run from anywhere: python3 scripts/update-modules.py
"""
import glob, os, re

root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
os.chdir(root)
md = open("MODULES.md").read()

pkgs = []
for cfg in sorted(glob.glob("*/translation-config.toml")):
    d = os.path.dirname(cfg)
    if d in ("Win32Tools", "Win32Runtime"):
        continue
    typed = any(not f.endswith(".generated.mbt") and not f.endswith("_test.mbt")
                for f in glob.glob(f"{d}/*.mbt"))
    pkgs.append((d.lower(), d, typed))
pkgs.sort(key=lambda p: p[0])
n_typed = sum(1 for p in pkgs if p[2])

table = [f"## Done ({len(pkgs)}; typed={n_typed})", "", "| RDL | Package | Typed |", "| --- | --- | --- |"]
table += [f"| `{s}` | `{d}` | {'yes' if t else ''} |" for s, d, t in pkgs]
done_re = re.compile(r"## Done \([^)]*\)\n.*?(?=\n## Full backlog)", re.S)
md = done_re.sub("\n".join(table) + "\n", md)

have = {s for s, _, _ in pkgs}
def tick(m):
    stem = m.group(2)
    return f"- [{'x' if stem in have else ' '}] `{stem}`"
head, sep, tail = md.partition("## Full backlog")
tail = re.sub(r"- \[( |x)\] `([^`]+)`", tick, tail)
open("MODULES.md", "w").write(head + sep + tail)
print(f"MODULES.md: {len(pkgs)} packages, typed={n_typed}")
