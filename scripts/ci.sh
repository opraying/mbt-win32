#!/usr/bin/env bash
# Release & PR gate for mbt-win32 (objc2 scripts/ci.sh analogue).
# Runs on any host (macOS / Linux / Windows):
#   1. Win32Tools unit tests (0 warnings)
#   2. Win32Runtime unit tests (0 warnings; covers strings, mem, errors, OwnedHandle, ComPtr)
#   3. Tree integrity check (symlinks + link.json manifests)
#   4. Type-check tier-1 Win32 packages + examples
#   5. Type-check the same set with #cfg(platform="windows") branches enabled
#      (scripts/check-windows-cfg.sh; catches Windows-only Typed/example code)
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

TIER1_PKGS=(
  Win32Tools
  Win32Runtime
  Foundation
  Errhandlingapi
  Handleapi
  Sysinfoapi
  Fileapi
  Synchapi
  Libloaderapi
  Memoryapi
  Processenv
  Processthreadsapi
  Stringapiset
  Winuser
  Winreg
  Winsock2
  Consoleapi
  Shellapi
  Combaseapi
  Commctrl
  Roapi
  Dxgi
  D2d1
  Dwrite
  Wincodec
  D3d11
  Dwmapi
  Winhttp
  Bcrypt
  Ioapiset
  Namedpipeapi
  Threadpoolapiset
  Shobjidl_core
  Shlobj_core
  Knownfolders
  Shlwapi
  Objidl
  Mmdeviceapi
  Audioclient
  WinRT
  Endpointvolume
  Tlhelp32
  Psapi
  Securitybaseapi
  Winbase
  Windows_Data_Json
  Windows_Foundation
  Windows_Storage
  Windows_Data_Xml_Dom
  Windows_Globalization
  Windows_Networking
  Windows_Security_Cryptography
  Windows_System_Profile
  Wingdi
  Wincrypt
  Dpapi
  Wincred
  Winsvc
  Winevt
  Pdh
  Windows_Foundation_Collections
  Windows_Storage_Streams
  Windows_Networking_Connectivity
  Windows_System
  Windows_UI_Notifications
  Win32Async
)

EXAMPLES=(
  examples/hello
  examples/file_smoke
  examples/error_smoke
  examples/ptr_smoke
  examples/typed_smoke
  examples/runtime_smoke
  examples/window_smoke
  examples/com_smoke
  examples/winrt_smoke
  examples/gfx_smoke
  examples/desktop_smoke
  examples/d2d_offscreen
  examples/net_smoke
  examples/system_smoke
  examples/iocp_smoke
  examples/d2d_png_demo
  examples/callback_smoke
  examples/com_abi_smoke
  examples/winui_smoke
  examples/threadpool_smoke
  examples/shell_smoke
  examples/audio_smoke
  examples/winrt_async_smoke
  examples/nogil_smoke
  examples/audio_capture_smoke
  examples/procinfo_smoke
  examples/winrt_coll_smoke
  examples/winrt_gen_smoke
  examples/winrt_ns_smoke
  examples/winrt_enum_async_smoke
  examples/winrt_await_smoke
  examples/winrt_impl_smoke
  examples/gdi_smoke
  examples/security_smoke
  examples/gil_scope_smoke
  examples/admin_smoke
  examples/http_smoke
  examples/sysmon_app
  examples/stress_win_e2e
)

# 0-warning gate. unused_package (0029) is exempt on the host: Typed code is
# #cfg(platform="windows")-gated, so an import used only on Windows is "unused"
# on macOS. The Windows run (scripts/win-remote.sh) denies all warnings.
CHECK_FLAGS=(--deny-warn --warn-list -29)

fail=0

echo "==> 1. unit tests (Win32Tools, Win32Runtime, Winsock2, WinRT, Winhttp, Win32Async)"
for p in Win32Tools Win32Runtime Winsock2 WinRT Winhttp Win32Async; do
  out="$(moon test -p "opraying/win32/${p}" --target native 2>&1 || true)"
  line="$(echo "${out}" | grep -E 'Total tests' | tail -1)"
  echo "test ${p}: ${line:-ERROR}"
  if [[ -z "${line}" || "${line}" != *"failed: 0."* ]]; then
    echo "${out}" | tail -30
    fail=1
  fi
done

echo "==> 2. tree & link.json integrity"
./scripts/check-tree.sh || fail=1
./scripts/check-gen-cache.sh || fail=1

echo "==> 3. moon check (tier-1 packages)"
for p in "${TIER1_PKGS[@]}"; do
  if ! out="$(moon check "${CHECK_FLAGS[@]}" --target native "${p}" 2>&1)"; then
    echo "CHECK FAIL: ${p}"
    echo "${out}" | tail -20
    fail=1
  fi
done
echo "checked ${#TIER1_PKGS[@]} tier-1 packages"

echo "==> 4. moon check (examples)"
for ex in "${EXAMPLES[@]}"; do
  if [[ -d "${ex}" ]]; then
    if ! out="$(moon check "${CHECK_FLAGS[@]}" --target native "${ex}" 2>&1)"; then
      echo "EXAMPLE CHECK FAIL: ${ex}"
      echo "${out}" | tail -20
      fail=1
    fi
  fi
done
echo "checked ${#EXAMPLES[@]} examples"

echo "==> 5. moon check with Windows branches enabled (host type-check)"
./scripts/check-windows-cfg.sh || fail=1

exit "${fail}"