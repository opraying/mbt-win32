#!/usr/bin/env python3
import json, sys, os
if os.environ.get("MOON_BACKEND", "native") not in ("native", "llvm"):
    print(json.dumps({"vars": {}})); sys.exit(0)
print(json.dumps({
    "vars": {"SPIKE": "1"},
    "link_configs": [
        {"package": "spike/pkg_a", "link_flags": "-lz"},
    ],
}))
