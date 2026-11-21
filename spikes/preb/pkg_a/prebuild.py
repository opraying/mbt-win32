#!/usr/bin/env python3
import json
print(json.dumps({"link_configs": [{"package": "spike/pkg_a", "link_flags": "-lz"}]}))
