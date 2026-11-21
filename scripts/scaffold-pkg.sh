#!/usr/bin/env bash
# Usage: ./scripts/scaffold-pkg.sh <rdl-stem> [API ...]
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
stem="$1"; shift
pkg="$(python3 -c "import sys; s=sys.argv[1]; print(s[:1].upper()+s[1:])" "$stem")"
mkdir -p "$pkg" "generated/$pkg" metadata/win32
if [[ ! -f "metadata/win32/${stem}.rdl" ]]; then
  curl -fsSL "https://raw.githubusercontent.com/microsoft/windows-rs/master/metadata/win32/${stem}.rdl" \
    -o "metadata/win32/${stem}.rdl"
fi
echo 'supported_targets = "native"' > "$pkg/moon.pkg"
{
  echo "[unit]"
  echo "framework = \"$pkg\""
  echo "rdl = \"metadata/win32/${stem}.rdl\""
  echo "winmd = \"_cache/Windows.Win32.winmd\""
  echo "stub = \"${stem}.generated\""
  echo
  echo "[allowlist]"
  if [[ $# -eq 0 ]]; then
    echo "# TODO: fill allowlist"
  else
    for a in "$@"; do echo "$a = true"; done
  fi
  echo
  echo "[link]"
  echo 'msvc_libs = "kernel32.lib"'
} > "$pkg/translation-config.toml"
echo "scaffolded $pkg — edit allowlist then: moon run Win32Tools --target native -- generate $pkg"
