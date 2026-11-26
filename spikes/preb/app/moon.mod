name = "spike/app"

version = "0.1.0"

preferred_target = "native"

import {
  "spike/pkg_b@0.1.0",
}

options(
  "--moonbit-unstable-prebuild": "prebuild.py",
)
