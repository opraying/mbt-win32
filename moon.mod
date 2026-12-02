// MoonBit Windows API bindings. Win32Tools reads winmd and emits
// package facades under generated/. No Python generator.
//
// Shipping notes: README.md. Packaging filter: .moonignore.

name = "opraying/win32"

version = "0.1.7"

readme = "README.md"

repository = "https://github.com/opraying/mbt-win32"

license = "Apache-2.0"

keywords = [ "win32", "windows", "moonbit" ]

preferred_target = "native"

supported_targets = "native"

description = "Generated Win32 bindings for MoonBit"

// Per-package MSVC link flags from generated/*/link.json (objc2 scripts/prebuild.py analogue).
// Uses Node.js (.mjs) so Windows hosts work without Python.

options(
  "--moonbit-unstable-prebuild": "scripts/prebuild.mjs",
)
