#!/usr/bin/env bash
# End-to-end external SDK consumer verification (macOS / Linux / Windows host).
#
# Steps:
#   1. Runs ./scripts/pack-sdk.sh to build _release/win32-<ver>.tar.gz
#   2. Unpacks the tarball into a clean temp directory (no repo files, no Win32Tools)
#   3. Creates a minimal standalone MoonBit consumer project wired via moon.work
#      importing opraying/win32/Win32Runtime, opraying/win32/Winuser, and opraying/win32/Combaseapi
#   4. Runs `moon check --target native`, `moon build --target native`, and runs the binary
#
# Usage:
#   ./scripts/test-sdk-consumer.sh             # host verification (macOS/Linux/Windows)
#   ./scripts/test-sdk-consumer.sh --windows   # delegate to remote Windows MSVC test
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

for arg in "$@"; do
  case "${arg}" in
    --windows)
      exec ./scripts/test-sdk-consumer-win.sh
      ;;
    -h|--help)
      sed -n '2,13p' "$0"
      exit 0
      ;;
    *)
      echo "unknown arg: ${arg}" >&2
      exit 1
      ;;
  esac
done

VERSION="$(python3 - <<'PY'
import re
text = open("moon.mod").read()
m = re.search(r'version\s*=\s*"([^"]+)"', text)
print(m.group(1) if m else "0.0.0")
PY
)"
NAME="win32-${VERSION}"
TARBALL="_release/${NAME}.tar.gz"

echo "==> 1. Packing SDK tarball"
./scripts/pack-sdk.sh

if [[ ! -f "${TARBALL}" ]]; then
  echo "error: expected tarball ${TARBALL} not found" >&2
  exit 1
fi

TMP="$(mktemp -d "${TMPDIR:-/tmp}/win32-sdk-consumer.XXXXXX")"
trap 'rm -rf "${TMP}"' EXIT

echo "==> 2. Unpacking ${TARBALL} into ${TMP}"
tar -xzf "${TARBALL}" -C "${TMP}"

SDK_DIR="${TMP}/${NAME}"
for required in \
  "${SDK_DIR}/moon.mod" \
  "${SDK_DIR}/scripts/prebuild.mbtx" \
  "${SDK_DIR}/generated/Winuser/link.json" \
  "${SDK_DIR}/generated/Combaseapi/link.json" \
  "${SDK_DIR}/Winuser/winuser.generated.mbt" \
  "${SDK_DIR}/Combaseapi/combaseapi.generated.mbt"; do
  if [[ ! -e "${required}" ]]; then
    echo "error: unpacked SDK missing required file: ${required}" >&2
    exit 1
  fi
done
if [[ -d "${SDK_DIR}/Win32Tools" ]]; then
  echo "error: unpacked SDK should not include Win32Tools/" >&2
  exit 1
fi

echo "==> 3. Scaffolding standalone external consumer project"
CONSUMER_DIR="${TMP}/consumer"
mkdir -p "${CONSUMER_DIR}"

cat > "${TMP}/moon.work" <<EOF
members = [
  "${NAME}",
  "consumer",
]
EOF

cat > "${CONSUMER_DIR}/moon.mod" <<EOF
import {
  "opraying/win32@${VERSION}",
}

name = "win32_sdk_consumer"

version = "0.1.0"

preferred_target = "native"

supported_targets = "native"
EOF

cat > "${CONSUMER_DIR}/moon.pkg" <<'EOF'
import {
  "opraying/win32/Win32Runtime",
  "opraying/win32/Winuser",
  "opraying/win32/Combaseapi",
}

supported_targets = "native"

options(
  "is-main": true,
)
EOF

cat > "${CONSUMER_DIR}/main.mbt" <<'EOF'
///|
#cfg(platform="windows")
fn run_consumer() -> Unit {
  let _ = @Winuser.WIN32_PACKAGE
  let _ = @Combaseapi.WIN32_PACKAGE

  // Win32Runtime UTF-16LE roundtrip + callback trampoline address
  let wide = @Win32Runtime.to_wide_cstr("win32-sdk-consumer")
  let back = @Win32Runtime.from_wide_cstr(wide)
  if back != "win32-sdk-consumer" {
    abort("UTF-16 roundtrip mismatch: \{back}")
  }
  let wndproc = @Win32Runtime.wndproc_addr()
  if wndproc == 0UL {
    abort("wndproc_addr() returned 0")
  }

  // Winuser (auto-links user32.lib via prebuild.mbtx)
  let cx = @Winuser.system_metrics(0)
  let cy = @Winuser.system_metrics(1)
  if cx <= 0 || cy <= 0 {
    abort("GetSystemMetrics failed: \{cx}x\{cy}")
  }

  // Combaseapi (auto-links ole32.lib via prebuild.mbtx)
  try {
    @Combaseapi.co_init_mta()
    let iid = @Win32Runtime.iid_iunknown()
    let s = @Combaseapi.guid_to_string(iid)
    if s.length() == 0 {
      abort("StringFromGUID2 returned empty string")
    }
    let parsed = @Combaseapi.parse_iid(s)
    if parsed != iid {
      abort("IIDFromString roundtrip mismatch: \{s}")
    }
    @Combaseapi.co_uninit()
    println(
      "sdk consumer ok (windows): metrics=\{cx}x\{cy} iid=\{s} wndproc=\{wndproc}",
    )
  } catch {
    err => abort("COM call failed: \{err}")
  }
}

///|
#cfg(not(platform="windows"))
fn run_consumer() -> Unit {
  let _ = @Winuser.WIN32_PACKAGE
  let _ = @Combaseapi.WIN32_PACKAGE

  let wide = @Win32Runtime.to_wide_cstr("win32-sdk-consumer")
  let back = @Win32Runtime.from_wide_cstr(wide)
  if back != "win32-sdk-consumer" {
    abort("UTF-16 roundtrip mismatch: \{back}")
  }
  let wndproc = @Win32Runtime.wndproc_addr()
  if wndproc == 0UL {
    abort("wndproc_addr() returned 0")
  }

  // Exercise host-safe stubs from Winuser + Combaseapi
  let _ = @Winuser.system_metrics(0)
  let _ = @Combaseapi.guid_to_string(@Win32Runtime.iid_iunknown())
  println("sdk consumer ok (host): wide=\{back} wndproc=\{wndproc}")
}

///|
fn main {
  run_consumer()
}
EOF

echo "==> 4. Verifying prebuild.mbtx resolution (as moon runs it: cwd=SDK root, MOON_MOD=SDK moon.mod)"
(
  cd "${SDK_DIR}"
  prebuild_out="$(MOON_MOD="${SDK_DIR}/moon.mod" WIN32_TARGET=windows moon run --target wasm scripts/prebuild.mbtx 2>/dev/null)"
  echo "prebuild.mbtx output: ${prebuild_out}"
  printf '%s' "${prebuild_out}" | grep -q '"opraying/win32/Winuser"'
)

echo "==> 5. Running moon check --target native ."
(
  cd "${CONSUMER_DIR}"
  check_out="$(moon check --target native . 2>&1)"
  echo "${check_out}"
  if echo "${check_out}" | grep -q "Warning:"; then
    echo "error: moon check produced warnings" >&2
    exit 1
  fi
)

echo "==> 6. Running moon build --target native . & executing consumer binary"
(
  cd "${CONSUMER_DIR}"
  moon build --target native .
  moon run . --target native
)

echo "==> External SDK consumer test PASSED"
