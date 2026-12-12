#!/usr/bin/env bash
# External SDK consumer verification on remote Windows 11 x64 MSVC over SSH.
#
# Packs the SDK tarball via ./scripts/pack-sdk.sh --dereference, unpacks it
# into a clean temp workspace alongside a standalone consumer project (moon.work),
# uploads the workspace to the Windows MSVC host, and verifies that:
#   - scripts/prebuild.mbtx resolves generated/*/link.json from the win32 dep dir
#   - user32.lib (Winuser) and ole32.lib (Combaseapi) auto-link cleanly
#   - the consumer binary runs and passes real Win32/COM assertions on Windows.
#
# Env (same conventions as scripts/win-remote.sh):
#   WIN32_SSH_HOST            (required: user@host)
#   WIN32_SSH_PASS            (optional; uses sshpass if set)
#   WIN32_CONSUMER_REMOTE_DIR (required: Windows directory, no trailing slash)
#   WIN32_VCVARS              (default: C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat)
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

: "${WIN32_SSH_HOST:?set WIN32_SSH_HOST to user@host}"
: "${WIN32_CONSUMER_REMOTE_DIR:?set WIN32_CONSUMER_REMOTE_DIR to a Windows directory}"
HOST="${WIN32_SSH_HOST}"
RDIR="${WIN32_CONSUMER_REMOTE_DIR}"
VCVARS="${WIN32_VCVARS:-C:\\Program Files (x86)\\Microsoft Visual Studio\\2022\\BuildTools\\VC\\Auxiliary\\Build\\vcvars64.bat}"

SSH_CMD=(ssh -o StrictHostKeyChecking=no)
SCP_CMD=(scp -o StrictHostKeyChecking=no)
if [[ -n "${WIN32_SSH_PASS:-}" ]]; then
  SSH_CMD=(sshpass -p "${WIN32_SSH_PASS}" "${SSH_CMD[@]}")
  SCP_CMD=(sshpass -p "${WIN32_SSH_PASS}" "${SCP_CMD[@]}")
fi

VERSION="$(python3 - <<'PY'
import re
text = open("moon.mod").read()
m = re.search(r'version\s*=\s*"([^"]+)"', text)
print(m.group(1) if m else "0.0.0")
PY
)"
NAME="win32-${VERSION}"
TARBALL="_release/${NAME}.tar.gz"

echo "==> 1. Packing dereferenced SDK tarball for Windows"
./scripts/pack-sdk.sh --dereference

TMP="$(mktemp -d "${TMPDIR:-/tmp}/win32-sdk-consumer-win.XXXXXX")"
TMP_TGZ="${TMP}/sdk-consumer-ws.tgz"
WS="${TMP}/ws"
trap 'rm -rf "${TMP}"' EXIT

mkdir -p "${WS}/consumer"
tar -xzf "${TARBALL}" -C "${WS}"

cat > "${WS}/moon.work" <<EOF
members = [
  "${NAME}",
  "consumer",
]
EOF

cat > "${WS}/consumer/moon.mod" <<EOF
import {
  "opraying/win32@${VERSION}",
}

name = "win32_sdk_consumer"

version = "0.1.0"

preferred_target = "native"

supported_targets = "native"
EOF

cat > "${WS}/consumer/moon.pkg" <<'EOF'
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

cat > "${WS}/consumer/main.mbt" <<'EOF'
///|
#cfg(platform="windows")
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
  abort("expected windows platform")
}

///|
fn main {
  run_consumer()
}
EOF

echo "==> 2. Bundling external consumer workspace (${NAME} + consumer)"
tar -czf "${TMP_TGZ}" -C "${WS}" moon.work "${NAME}" consumer

RNAME="${RDIR##*\\}"
RPARENT="${RDIR%\\*}"
RTGZ_WIN="${RPARENT}\\${RNAME}.tgz"
RTGZ_POSIX="${RTGZ_WIN//\\//}"

echo "==> 3. Uploading workspace to ${HOST}"
"${SCP_CMD[@]}" "${TMP_TGZ}" "${HOST}:${RTGZ_POSIX}"

echo "==> 4. Building and running external SDK consumer on ${HOST} (MSVC x64)"
"${SSH_CMD[@]}" "${HOST}" \
  "rmdir /s /q ${RDIR} 2>nul & mkdir ${RDIR} && tar -xzf ${RTGZ_WIN} -C ${RDIR} && call \"${VCVARS}\" >nul && cd /d ${RDIR}\consumer && echo === CHECK consumer === && moon check --target native . && echo === BUILD AND RUN consumer === && moon run . --target native"

echo "==> Remote Windows SDK consumer test PASSED"
