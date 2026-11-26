name = "spike/app_a"

version = "0.1.0"

preferred_target = "native"

import {
  "spike/pkg_a@0.1.0",
}

options(
  "--moonbit-unstable-prebuild": "prebuild.py",
)
