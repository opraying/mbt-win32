#!/usr/bin/env bash
# Type-check #cfg(platform="windows") code on a non-Windows host.
#
# Typed wrappers and examples are mostly #cfg(platform="windows"), so a plain
# host `moon check` never compiles them. This script maintains a persistent
# incremental mirror under `_build/win32-cfgswap`, swaps
# #cfg(platform="windows") <-> #cfg(not(platform="windows")) only when a file's
# contents change (preserving mtimes for incremental `moon check`), and runs
# ONE `moon check --deny-warn` there. It does not link or run anything: native
# C (runtime.c, nogil stubs) still needs MSVC.
#
# Usage: ./scripts/check-windows-cfg.sh [PKG_OR_EXAMPLE ...]
#        (default: whole module in one moon check process)
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
ROOT="$(pwd)"

TARGETS=("$@")
WT="${ROOT}/_build/win32-cfgswap"
mkdir -p "${WT}"

# Mirror non-.mbt files (moon.mod, moon.pkg, C/H, scripts, symlinks) incrementally,
# preserving ${WT}/_build so `moon check` stays warm across runs.
rsync -a --delete \
  --exclude '/_build/' \
  --exclude '/_cache/' \
  --exclude '/_release/' \
  --exclude '/.git/' \
  --exclude '/.direnv/' \
  --exclude '/.worktrees/' \
  --exclude '*.mbt' \
  "${ROOT}/" "${WT}/"

python3 "${ROOT}/scripts/sync-windows-cfg.py" "${ROOT}" "${WT}"

cd "${WT}"
if [[ ${#TARGETS[@]} -eq 0 ]]; then
  moon check --deny-warn --warn-list -29 --no-mbti --target native
  echo "windows-cfg check: whole module type-checked with Windows branches enabled"
else
  moon check --deny-warn --warn-list -29 --no-mbti --target native "${TARGETS[@]}"
  echo "windows-cfg check: ${#TARGETS[@]} target(s) type-checked with Windows branches enabled"
fi
