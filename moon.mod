// MoonBit Windows API bindings. Win32Tools reads winmd and emits
// package facades under generated/. No Python generator.
//
// Shipping notes: README.md. Packaging filter: .moonignore.

name = "opraying/win32"

version = "0.1.19"

readme = "README.md"

repository = "https://github.com/opraying/mbt-win32"

license = "Apache-2.0"

keywords = [ "win32", "windows", "moonbit" ]

preferred_target = "native"

supported_targets = "native"

description = "Win32 and WinRT bindings for MoonBit, generated from Windows metadata, with a typed layer on top"

// Per-package MSVC link flags from generated/*/link.json (objc2 prebuild analogue).
// Pure MoonBit (.mbtx) run by moon itself: no Node.js or Python on any host.

options(
  "--moonbit-unstable-prebuild": "scripts/prebuild.mbtx",
)
