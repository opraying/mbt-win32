#!/usr/bin/env bash
# Type-check #cfg(platform="windows") code on a non-Windows host.
#
# Typed wrappers and examples are mostly #cfg(platform="windows"), so a plain
# host `moon check` never compiles them. This script checks out HEAD plus the
# working-tree changes into a scratch worktree, swaps
# #cfg(platform="windows") <-> #cfg(not(platform="windows")) in every package
# (generated Sys stubs included), and runs `moon check --deny-warn` there, so
# the Windows branches are type-checked with the host compiler. It does not
# link or run anything: native C (runtime.c, nogil stubs) still needs MSVC.
#
# Usage: ./scripts/check-windows-cfg.sh [PKG_OR_EXAMPLE ...]
#        (default: the tier-1 packages and examples from scripts/ci.sh)
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
ROOT="$(pwd)"

if [[ $# -gt 0 ]]; then
  TARGETS=("$@")
else
  TARGETS=()
  while IFS= read -r t; do TARGETS+=("${t}"); done < <(
    sed -n '/^TIER1_PKGS=(/,/^)/p; /^EXAMPLES=(/,/^)/p' scripts/ci.sh |
      grep -vE '^(TIER1_PKGS|EXAMPLES)=\(|^\)' | awk '{print $1}'
  )
fi

WT="$(mktemp -d -t win32-cfgswap.XXXXXX)"
cleanup() {
  git -C "${ROOT}" worktree remove --force "${WT}" >/dev/null 2>&1 || rm -rf "${WT}"
}
trap cleanup EXIT

git worktree add -q --detach "${WT}" HEAD
# Carry uncommitted edits (tracked files only) into the scratch tree.
git diff HEAD --binary | (cd "${WT}" && git apply --allow-empty)
# New, not yet tracked sources are part of the working tree too.
git ls-files --others --exclude-standard -z -- '*.mbt' '*.c' '*.h' '*.pkg' '*.json' \
  | tar --null -T - -cf - | (cd "${WT}" && tar -xf -)

cd "${WT}"
# Package files only: the <Pkg>/*.generated.mbt symlinks point into generated/,
# so editing both would swap twice.
find . -name '*.mbt' -not -path './_build/*' -not -path './generated/*' -print0 |
  xargs -0 perl -0pi -e '
    s/#cfg\(platform="windows"\)/#cfg(__WIN_SWAP__)/g;
    s/#cfg\(not\(platform="windows"\)\)/#cfg(platform="windows")/g;
    s/#cfg\(__WIN_SWAP__\)/#cfg(not(platform="windows"))/g'

fail=0
for t in "${TARGETS[@]}"; do
  [[ -d "${t}" ]] || continue
  if ! out="$(moon check --deny-warn --warn-list -29 --no-mbti --target native "${t}" 2>&1)"; then
    echo "WINDOWS-CFG CHECK FAIL: ${t}"
    echo "${out}" | tail -20
    fail=1
  fi
done
echo "windows-cfg check: ${#TARGETS[@]} targets type-checked with Windows branches enabled"
exit "${fail}"
