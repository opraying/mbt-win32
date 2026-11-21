#!/usr/bin/env bash
# Scaffold a new Windows example app under examples/<name>/.
# Usage: ./scripts/new-app.sh <name>
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

if [[ $# -ne 1 ]]; then
  echo "usage: $0 <name>" >&2
  exit 1
fi

name="$1"
if ! [[ "${name}" =~ ^[a-z][a-z0-9_]*$ ]]; then
  echo "error: app name must match ^[a-z][a-z0-9_]*$ (got: ${name})" >&2
  exit 1
fi

dir="examples/${name}"
if [[ -e "${dir}" ]]; then
  echo "error: ${dir} already exists" >&2
  exit 1
fi

mkdir -p "${dir}"

cat > "${dir}/moon.pkg" <<'EOF'
import {
  "opraying/win32/Win32Runtime",
  "opraying/win32/Sysinfoapi",
}

pkgtype(kind: "executable")
supported_targets = "native"
EOF

cat > "${dir}/main.mbt" <<EOF
///|
#cfg(platform="windows")
fn run_app() -> Unit {
  let _ = @Win32Runtime.to_wide_cstr("${name}")
  println("${name}: tick=\{@Sysinfoapi.tick_ms()} cpus=\{@Sysinfoapi.number_of_processors()}")
}

///|
#cfg(not(platform="windows"))
fn run_app() -> Unit {
  let _ = @Win32Runtime.to_wide_cstr("${name}")
  let _ = @Sysinfoapi.WIN32_PACKAGE
  println("${name}: generate/check on host; build and run on Windows (MSVC + vcvars64)")
}

///|
fn main {
  run_app()
}
EOF

echo "scaffolded ${dir} — check with: moon check --target native ${dir}"
