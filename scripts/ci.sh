#!/usr/bin/env bash
# Release & PR gate for mbt-win32 (one moon process per check phase).
# Runs on any host (macOS / Linux / Windows):
#   1. Tree & link.json / gen-cache integrity
#   2. Host unit tests (./scripts/win32-build.sh test)
#   3. Whole-module 0-warning moon check (./scripts/win32-build.sh check)
#   4. Host type-check with #cfg(platform="windows") branches enabled
#      (./scripts/check-windows-cfg.sh)
#   5. Minimum-OS target: no static import newer than windows-target.toml
#      (./scripts/check-min-os.sh)
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

fail=0

echo "==> 1. tree & link.json integrity"
./scripts/check-tree.sh || fail=1
./scripts/check-gen-cache.sh || fail=1

echo "==> 2. host unit tests"
./scripts/win32-build.sh test || fail=1

echo "==> 3. whole-module moon check"
./scripts/win32-build.sh check || fail=1

echo "==> 4. moon check with Windows branches enabled (host type-check)"
./scripts/check-windows-cfg.sh || fail=1

echo "==> 5. minimum OS target (no static import above windows-target.toml)"
./scripts/check-min-os.sh || fail=1

echo "==> 6. C extern ABI lint (scripts/check-c-extern-abi.mjs)"
node ./scripts/check-c-extern-abi.mjs || fail=1

echo "==> 6b. MoonBit overlay idiom & ratchet gate (scripts/check-mbt-idioms.mjs)"
node ./scripts/check-mbt-idioms.mjs || fail=1

echo "==> 6c. moonfmt (tracked MoonBit sources)"
./scripts/check-fmt.sh || fail=1

if [[ -n "${API_BASELINE_DIR:-}" ]]; then
  BASELINE_DIR="${API_BASELINE_DIR}"
else
  BASELINE_ROOT="../../mbt-platforms/api-baselines/win32"
  BASELINE_DIR=""
  if [[ -d "${BASELINE_ROOT}" ]]; then
    latest_baseline="$(ls -1d "${BASELINE_ROOT}"/*/ 2>/dev/null | sort -V | tail -n 1 || true)"
    BASELINE_DIR="${latest_baseline%/}"
  fi
fi
if [[ -n "${BASELINE_DIR}" && -d "${BASELINE_DIR}" ]]; then
  echo "==> 5b. API snapshot diff against ${BASELINE_DIR}"
  ./scripts/api-snapshot.sh diff "${BASELINE_DIR}" || fail=1
fi

exit "${fail}"