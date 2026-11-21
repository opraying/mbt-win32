#!/usr/bin/env bash
# Build a consumer-facing source SDK tarball that includes generated/ Sys stubs
# with relative symlinks preserved (objc2 scripts/pack-sdk.sh analogue).
#
# Consumers should NOT need to run Win32Tools or download Windows.Win32.winmd.
# They still need a Windows host + MSVC (vcvars64) to link Win32 native binaries.
#
# Usage:
#   ./scripts/pack-sdk.sh                 # pack current tree (requires generated/)
#   ./scripts/pack-sdk.sh --generate      # generate -j8 first, then pack
#   ./scripts/pack-sdk.sh --dereference   # dereference symlinks (Windows-friendly)
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

DO_GENERATE=0
DEREFERENCE=0
JOBS="${WIN32_PACK_JOBS:-8}"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --generate) DO_GENERATE=1; shift ;;
    --dereference|-L) DEREFERENCE=1; shift ;;
    -j|--jobs) JOBS="$2"; shift 2 ;;
    -h|--help)
      sed -n '2,13p' "$0"
      exit 0
      ;;
    *)
      echo "unknown arg: $1" >&2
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
OUT_ROOT="_release"
TARBALL="${OUT_ROOT}/${NAME}.tar.gz"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/win32-pack.XXXXXX")"
STAGE="${TMP}/${NAME}"
trap 'rm -rf "${TMP}"' EXIT

if [[ "${DO_GENERATE}" -eq 1 ]]; then
  echo "==> generate -j ${JOBS}"
  ./scripts/win32-build.sh generate -j "${JOBS}"
fi

if [[ ! -d generated/Sysinfoapi ]]; then
  echo "error: generated/ missing; run with --generate or: ./scripts/win32-build.sh generate -j ${JOBS}" >&2
  exit 1
fi

echo "==> staging ${STAGE}"
mkdir -p "${STAGE}"

# Copy top-level metadata, docs, scripts, runtime, foundation, and all packages
for top_file in moon.mod .moonignore README.md LICENSE* AGENTS.md BUILD.md; do
  if [[ -e "${top_file}" ]]; then
    cp -a "${top_file}" "${STAGE}/"
  fi
done
cp -a scripts Win32Runtime Foundation generated "${STAGE}/"

# Copy every package directory (preserving symlinks to ../generated/<Pkg>/)
for pkg_file in */moon.pkg; do
  pkg="${pkg_file%%/*}"
  case "${pkg}" in
    Win32Tools|Win32Runtime|Foundation|examples) continue ;;
  esac
  cp -a "${pkg}" "${STAGE}/"
done

mkdir -p "${OUT_ROOT}"
if [[ "${DEREFERENCE}" -eq 1 ]]; then
  tar -chzf "${TARBALL}" -C "${TMP}" "${NAME}"
else
  tar -czf "${TARBALL}" -C "${TMP}" "${NAME}"
fi
SIZE="$(du -h "${TARBALL}" | awk '{print $1}')"
echo "==> packed ${TARBALL} (${SIZE})"
