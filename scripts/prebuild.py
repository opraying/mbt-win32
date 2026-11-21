#!/usr/bin/env python3
"""Emit per-package MSVC link flags (objc2 scripts/prebuild.py analogue).

Moon's unstable prebuild hook expects a small Python driver. The generator
itself is MoonBit (Win32Tools); this only forwards generated/link.json.
"""
from __future__ import annotations

import json
import os
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def main() -> None:
    if os.environ.get("MOON_BACKEND", "native") not in ("native", "llvm"):
        print(json.dumps({"vars": {}}))
        return
    # Only apply MSVC libs on Windows hosts; macOS check builds need none.
    if sys.platform != "win32":
        print(json.dumps({"vars": {"WIN32_HOST": sys.platform}}))
        return
    link_configs = []
    gen = ROOT / "generated"
    if gen.is_dir():
        for link in gen.glob("*/link.json"):
            try:
                doc = json.loads(link.read_text())
            except Exception:
                continue
            pkg = doc.get("package")
            libs = doc.get("msvc_libs") or []
            # kernel32.lib is already defaulted by moon+MSVC; skip empty/default-only
            extra = [x for x in libs if x.lower() not in ("kernel32.lib",)]
            if pkg and extra:
                link_configs.append(
                    {"package": pkg, "link_flags": " ".join(extra)}
                )
    print(json.dumps({"vars": {"WIN32_HOST": "windows"}, "link_configs": link_configs}))


if __name__ == "__main__":
    main()
