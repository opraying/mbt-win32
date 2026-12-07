#!/usr/bin/env bash
# Run host package tests under ASan+UBSan and/or TSan with separate target dirs.
#
# Usage:
#   ./scripts/sanitize.sh                      # both address and thread on default packages
#   ./scripts/sanitize.sh address [Pkg ...]    # ASan+UBSan only
#   ./scripts/sanitize.sh thread  [Pkg ...]    # TSan only
#   ./scripts/sanitize.sh all     [Pkg ...]    # both address and thread
#   ./scripts/sanitize.sh Pkg1 Pkg2 ...        # both address and thread on named packages
#
# Env:
#   WIN32_SANITIZE_TIMEOUT  Per-package timeout in seconds (default: 600)
#   WIN32_HOST_CC           Override host clang binary
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

usage() {
  sed -n '2,13p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
}

if [[ $# -gt 0 && ( "$1" == "-h" || "$1" == "--help" ) ]]; then
  usage
  exit 0
fi

modes=(address thread)
if [[ $# -gt 0 ]]; then
  case "$1" in
    address|asan)
      modes=(address)
      shift
      ;;
    thread|tsan)
      modes=(thread)
      shift
      ;;
    all)
      modes=(address thread)
      shift
      ;;
  esac
fi

pkgs=("$@")
if [[ ${#pkgs[@]} -eq 0 ]]; then
  pkgs=(
    Win32Runtime
    Audioclient
    Threadpoolapiset
    Synchapi
    Consoleapi
    Winsqlite
    D2d1
    Dwrite
    D3d12
    Icu
    WebView2
    Winuser
    Winsock2
    WinRT
    Winhttp
    Win32Async
    Dwmapi
    Shellapi
    Bcrypt
    Combaseapi
    Commdlg
    DirectComposition
    Dpapi
    Dxgi
    Fileapi
    Libloaderapi
    Ole
    Processthreadsapi
    Shobjidl_core
    Sysinfoapi
    Wincodec
    Wincred
    Windows_Storage
    Windows_Storage_Streams
    Winnls
    Winreg
  )
fi

limit=()
if command -v timeout >/dev/null 2>&1; then
  limit=(timeout -k 10 "${WIN32_SANITIZE_TIMEOUT:-600}")
fi

fail=0
for san in "${modes[@]}"; do
  pkg_pass=0
  pkg_fail=0
  tests_total=0
  tests_pass=0
  tests_fail=0
  total_reports=0

  echo "==> Sanitizer mode: ${san} (${#pkgs[@]} packages)"
  for p in "${pkgs[@]}"; do
    p="${p#opraying/win32/}"
    if [[ "$san" == "address" ]]; then
      out="$(WIN32_SANITIZE=address \
        ASAN_OPTIONS="detect_leaks=0:abort_on_error=1:halt_on_error=1" \
        UBSAN_OPTIONS="print_stacktrace=1:halt_on_error=1" \
        MOON_CC="$PWD/scripts/sanitize-cc/cc" \
        ${limit[@]+"${limit[@]}"} moon test -p "opraying/win32/$p" --target native --target-dir "_build/san-$san" 2>&1)"
      rc=$?
    else
      out="$(WIN32_SANITIZE=thread \
        TSAN_OPTIONS="halt_on_error=1:second_deadlock_stack=1" \
        MOON_CC="$PWD/scripts/sanitize-cc/cc" \
        ${limit[@]+"${limit[@]}"} moon test -p "opraying/win32/$p" --target native --target-dir "_build/san-$san" 2>&1)"
      rc=$?
    fi
    if [[ $rc -eq 124 ]]; then
      out+=$'\n'"timed out after ${WIN32_SANITIZE_TIMEOUT:-600}s"
    fi
    total="$(echo "$out" | grep -E 'Total tests:' | tail -1 || true)"
    reports="$(echo "$out" | grep -cE 'WARNING: ThreadSanitizer|ERROR: AddressSanitizer|SUMMARY: (Address|Thread|UndefinedBehavior)Sanitizer|runtime error:' || true)"
    reports="${reports:-0}"
    total_reports=$((total_reports + reports))

    if [[ -n "$total" ]]; then
      t_tot="$(echo "$total" | sed -n 's/.*Total tests: \([0-9]*\).*/\1/p')"
      t_pas="$(echo "$total" | sed -n 's/.*passed: \([0-9]*\).*/\1/p')"
      t_fai="$(echo "$total" | sed -n 's/.*failed: \([0-9]*\).*/\1/p')"
      tests_total=$((tests_total + ${t_tot:-0}))
      tests_pass=$((tests_pass + ${t_pas:-0}))
      tests_fail=$((tests_fail + ${t_fai:-0}))
    fi

    echo "  ${san} ${p}: ${total:-ERROR (rc=${rc})} reports=${reports}"
    if [[ $rc -ne 0 || -z "$total" || "$total" != *"failed: 0."* || "$reports" != "0" ]]; then
      echo "$out" | grep -E -A25 'WARNING: ThreadSanitizer|ERROR: AddressSanitizer|SUMMARY: (Address|Thread|UndefinedBehavior)Sanitizer|runtime error:|timed out after|Failure\(|Error:|FAILED|error:' | head -80
      pkg_fail=$((pkg_fail + 1))
      fail=1
    else
      pkg_pass=$((pkg_pass + 1))
    fi
  done
  echo "==> Summary [${san}]: packages ${pkg_pass}/${#pkgs[@]} passed (${pkg_fail} failed), tests ${tests_pass}/${tests_total} passed (${tests_fail} failed), sanitizer reports=${total_reports}"
done

exit "$fail"
