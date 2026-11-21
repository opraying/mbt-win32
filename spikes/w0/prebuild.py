#!/usr/bin/env python3
"""W0: only declare kernel32 on Windows hosts."""
import json, os, sys

if os.environ.get("MOON_BACKEND", "native") not in ("native", "llvm"):
    print(json.dumps({"vars": {}}))
    sys.exit(0)

flags = "-lkernel32" if sys.platform == "win32" else ""
print(json.dumps({
    "vars": {"MBTW_PLATFORM": sys.platform},
    "link_configs": ([{"package": "mbtwindows/w0", "link_flags": flags}] if flags else []),
}))
