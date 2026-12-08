#!/usr/bin/env bash
# Regression check: Win32Tools output must not depend on cache state.
#
# Generates the same packages three ways and diffs the emitted stubs:
#   1. cold, IR cache disabled (WIN32_IR_CACHE=0, no emit stamp)
#   2. cold, IR cache miss → store
#   3. warm, IR cache hit, emit stamp missing
# Wave 8 bug: (1)/(2) leaked winmd ClassLayout sizes into the explicit
# [struct_sizes] set, so ~180 packages emitted different SIZEOF_*/OFF_*.
#
# Usage: ./scripts/check-gen-cache.sh [Pkg ...]   (default: Winperf Fileapi Winsock2)
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

if [[ ! -f _cache/Windows.Win32.winmd ]]; then
  echo "check-gen-cache: skip (no _cache/Windows.Win32.winmd)"
  exit 0
fi

PKGS=("$@")
if [[ ${#PKGS[@]} -eq 0 ]]; then
  # Winperf: 0 methods (winmd → JSON → RDL fallback, the leaking path).
  PKGS=(Winperf Fileapi Winsock2)
fi

moon build Win32Tools --target native --quiet
EXE="_build/native/debug/build/Win32Tools/Win32Tools.exe"
TMP="$(mktemp -d -t win32-gencache.XXXXXX)"
trap 'rm -rf "$TMP"' EXIT

drop_stamps() {
  local p
  for p in "${PKGS[@]}"; do rm -f "_cache/emit-stamps/${p}.stamp"; done
}

snap() {
  local tag="$1" p
  mkdir -p "$TMP/$tag"
  for p in "${PKGS[@]}"; do
    cp -R "generated/${p}" "$TMP/$tag/${p}"
  done
}

drop_stamps
WIN32_IR_CACHE=0 "$EXE" generate "${PKGS[@]}" >"$TMP/1.log"
snap nocache

# Run once with the cache on (miss → store, or hit), then once more (hit).
drop_stamps
"$EXE" generate "${PKGS[@]}" >"$TMP/2.log"
snap first

drop_stamps
"$EXE" generate "${PKGS[@]}" >"$TMP/3.log"
grep -q "ir-cache hit=${#PKGS[@]} " "$TMP/3.log" || {
  echo "check-gen-cache: expected ${#PKGS[@]} IR cache hits:" >&2
  tail -1 "$TMP/3.log" >&2
  exit 1
}
snap warm

# The raw generator output above lands in generated/ in place; restore the
# canonical moonfmt form (as `win32-build.sh generate` does) so this check
# does not leave the tracked bindings un-formatted.
for p in "${PKGS[@]}"; do
  find "generated/${p}" -name '*.generated.mbt' -exec "${HOME}/.moon/bin/moonfmt" -w {} \;
done

rc=0
diff -r "$TMP/nocache" "$TMP/first" >/dev/null || { echo "check-gen-cache: nocache vs first differ" >&2; diff -r "$TMP/nocache" "$TMP/first" | head -20 >&2; rc=1; }
diff -r "$TMP/nocache" "$TMP/warm" >/dev/null || { echo "check-gen-cache: nocache vs warm differ" >&2; diff -r "$TMP/nocache" "$TMP/warm" | head -20 >&2; rc=1; }
if [[ $rc -eq 0 ]]; then
  echo "check-gen-cache ok: ${PKGS[*]} identical across cache states"
fi
exit $rc
