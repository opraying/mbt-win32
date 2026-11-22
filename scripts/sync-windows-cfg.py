#!/usr/bin/env python3
"""Incrementally mirror *.mbt files with #cfg(platform="windows") swapped, preserving mtimes."""
import os
import sys

SKIP_DIRS = {"_build", "_cache", "_release", ".git", ".direnv", ".worktrees"}
WIN = b'#cfg(platform="windows")'
NOT_WIN = b'#cfg(not(platform="windows"))'
TMP_TOK = b'#cfg(__WIN_SWAP__)'


def main():
    if len(sys.argv) == 2 and sys.argv[1] in ("-h", "--help"):
        print(f"Usage: {os.path.basename(sys.argv[0])} <repo-root> <worktree-dir>")
        sys.exit(0)
    if len(sys.argv) != 3:
        print(f"Usage: {os.path.basename(sys.argv[0])} <repo-root> <worktree-dir>", file=sys.stderr)
        sys.exit(2)
    root, wt = sys.argv[1], sys.argv[2]
    if not os.path.isdir(root):
        print(f"Error: repo root does not exist or is not a directory: {root}", file=sys.stderr)
        sys.exit(2)
    expected = set()

    for dirpath, dirnames, filenames in os.walk(root):
        rel_dir = os.path.relpath(dirpath, root)
        if rel_dir == ".":
            dirnames[:] = [d for d in dirnames if d not in SKIP_DIRS]
        for fn in filenames:
            if not fn.endswith(".mbt"):
                continue
            src = os.path.join(dirpath, fn)
            rel = fn if rel_dir == "." else os.path.join(rel_dir, fn)
            dst = os.path.join(wt, rel)
            expected.add(rel)
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            if os.path.islink(src):
                linkto = os.readlink(src)
                if os.path.islink(dst) and os.readlink(dst) == linkto:
                    continue
                if os.path.lexists(dst):
                    os.unlink(dst)
                os.symlink(linkto, dst)
                continue
            with open(src, "rb") as f:
                data = f.read()
            if WIN in data or NOT_WIN in data:
                swapped = (
                    data.replace(WIN, TMP_TOK)
                    .replace(NOT_WIN, WIN)
                    .replace(TMP_TOK, NOT_WIN)
                )
            else:
                swapped = data
            if os.path.isfile(dst) and not os.path.islink(dst):
                try:
                    if os.path.getsize(dst) == len(swapped):
                        with open(dst, "rb") as f:
                            if f.read() == swapped:
                                continue
                except OSError:
                    pass
            elif os.path.lexists(dst):
                os.unlink(dst)
            with open(dst, "wb") as f:
                f.write(swapped)

    for dirpath, dirnames, filenames in os.walk(wt):
        rel_dir = os.path.relpath(dirpath, wt)
        if rel_dir == ".":
            dirnames[:] = [d for d in dirnames if d not in SKIP_DIRS]
        for fn in filenames:
            if not fn.endswith(".mbt"):
                continue
            rel = fn if rel_dir == "." else os.path.join(rel_dir, fn)
            if rel not in expected:
                os.unlink(os.path.join(dirpath, fn))


if __name__ == "__main__":
    main()
