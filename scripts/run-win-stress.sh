#!/usr/bin/env bash
# Run the real Windows MSVC E2E stress suite + Win32Runtime stress tests.
#
# Modes:
#   1. Remote Windows host over SSH (when WIN32_SSH_HOST is set):
#      WIN32_SSH_HOST=user@win-host WIN32_REMOTE_DIR='C:\mbt-win32-stress' ./scripts/run-win-stress.sh
#   2. Local Windows MSVC host (run from a vcvars64 Developer Command Prompt / Git Bash):
#      ./scripts/run-win-stress.sh
#
# Env:
#   WIN32_ABORT_ON_RT_GIL=1  Abort if a real-time audio thread touches the GIL (enabled by default here)
#   WIN32_MSVC_ASAN=1        Optional MSVC /fsanitize=address build flag on Windows
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  sed -n '2,12p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
  exit 0
fi

export WIN32_ABORT_ON_RT_GIL="${WIN32_ABORT_ON_RT_GIL:-1}"

if [[ -n "${WIN32_SSH_HOST:-}" ]]; then
  : "${WIN32_REMOTE_DIR:=C:\\mbt-win32-stress}"
  export WIN32_REMOTE_DIR
  echo "==> Running Windows stress suite remotely on ${WIN32_SSH_HOST} (${WIN32_REMOTE_DIR})"
  exec ./scripts/win-remote.sh test:Win32Runtime test:WinRT test:Win32Async test:Audioclient test:Threadpoolapiset test:Consoleapi test:Winsqlite examples/stress_win_e2e examples/smoke/gil_scope_smoke examples/smoke/winrt_gen_smoke examples/smoke/winrt_enum_async_smoke examples/smoke/winrt_await_smoke examples/smoke/winrt_impl_smoke
fi

case "$(uname -s 2>/dev/null || echo unknown)" in
  MINGW*|MSYS*|CYGWIN*|Windows_NT)
    echo "==> Running local Windows MSVC stress suite (WIN32_ABORT_ON_RT_GIL=${WIN32_ABORT_ON_RT_GIL})"
    if [[ "${WIN32_MSVC_ASAN:-0}" == "1" ]]; then
      echo "==> MSVC AddressSanitizer enabled (CL=/fsanitize=address)"
      export CL="${CL:-} /fsanitize=address /Zi"
    fi
    moon test -p opraying/win32/Win32Runtime --target native --release
    moon test -p opraying/win32/WinRT --target native --release
    moon test -p opraying/win32/Audioclient --target native --release
    moon test -p opraying/win32/Threadpoolapiset --target native --release
    moon test -p opraying/win32/Consoleapi --target native --release
    moon test -p opraying/win32/Winsqlite --target native --release
    moon run examples/stress_win_e2e --target native --release
    moon run examples/smoke/gil_scope_smoke --target native --release
    moon run examples/smoke/winrt_gen_smoke --target native --release
    moon test -p opraying/win32/Win32Async --target native --release
    moon run examples/smoke/winrt_await_smoke --target native --release
    moon run examples/smoke/winrt_impl_smoke --target native --release
    ;;
  *)
    echo "Host is $(uname -s) (not Windows) and WIN32_SSH_HOST is not set."
    echo "To run on a real Windows MSVC machine:"
    echo "  Remote SSH:  WIN32_SSH_HOST=user@host WIN32_REMOTE_DIR='C:\\mbt-win32-stress' $0"
    echo "  Local Win64: Run '$0' inside a Visual Studio vcvars64 shell."
    echo ""
    echo "==> Running host-side stress tests (Win32Runtime) + checking examples/stress_win_e2e"
    moon test -p opraying/win32/Win32Runtime --target native --release
    moon check --deny-warn --warn-list -29 --target native examples/stress_win_e2e
    ;;
esac