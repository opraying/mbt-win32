# opraying/win32 — Consumer Guide

## Architecture

`opraying/win32` exposes Win32 and WinRT APIs on `native` Windows targets using a two-layer model: generated per-header/per-namespace bindings (`Sys`) and ergonomic wrappers (`Typed`) built over `Win32Runtime`. `Win32Runtime` provides `OwnedHandle`, `ComPtr`/`ComObject`, `Bstr`/`HString` string interop, `AsyncOperation[T]` WinRT async bridging, `Win32Failure` errors, and a scoped GIL. Module prebuild emits per-package MSVC `.lib` flags (or `-l` when `WIN32_LINK_GNU=1`).

## Packages

- Core & WinRT runtime: `Win32Runtime`, `Foundation`, `WinRT`, `Win32Async`
- Hand-written engines: `D3d12`, `WebView2`, `Winsqlite`
- Core Win32 APIs: `Winuser`, `Sysinfoapi`, `Synchapi`, `Handleapi`, `Fileapi`, `Errhandlingapi`, `Libloaderapi`, `Consoleapi`, `Shellapi`, `Combaseapi`
- Graphics, audio, net & WinRT: `D2d1`, `Dwrite`, `Dxgi`, `D3d11`, `DirectComposition`, `Dwmapi`, `Audioclient`, `Endpointvolume`, `Winsock2`, `Winhttp`, `Windows_*`

## Common Usage Patterns

```moonbit
#cfg(platform="windows")
fn win32_demo() -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.co_initialize_apartment()
  let k32 = @Libloaderapi.get_module_handle(module_name="kernel32.dll")
  let _ = @Libloaderapi.get_proc_address(k32, "GetTickCount")

  let ev = @Synchapi.create_event(true, false)
  @Synchapi.set_event(ev)
  let _ = @Synchapi.wait(ev.raw(), 1000U)
  @Handleapi.close_handle(ev)
}
```

- Guard Windows-only code with `#cfg(platform="windows")` in cross-platform modules.
- Check COM/Win32 status codes cleanly with `@Win32Runtime.check_hresult`, `check_win32_bool`, or `check_win32_error`.

## Consumer Invariants & Pitfalls

- **COM apartment initialization**: Call `@Win32Runtime.co_initialize_apartment()` on threads using COM/WinRT objects (`ComPtr`, `WebView2`, `Audioclient`, `Windows_*`).
- **Keep owners alive across raw pointers**: When passing raw pointers from `OwnedHandle`, `ComPtr`, or `Bytes`, retain the owner with `@Win32Runtime.keep_alive_handle`, `keep_alive_com`, or `keep_alive`.
- **OS build floor**: Default target is Windows 10 1809 (build 17763). Newer APIs check `@Win32Runtime.require_os_build` / `require_api_contract` and raise `Win32Failure` on older systems.
- **Real-time thread GIL ban**: Never enter MoonBit callbacks or acquire the GIL from real-time audio threads (`@Win32Runtime.is_realtime_thread()`).
- **Windows symlinks on checkout**: When developing directly on Windows with local checkouts, ensure `core.symlinks` is enabled in Git so generated package files resolve properly.
- **App packaging (`mx`)**: Use **`mx`** (`opraying/xtool`) with `mbt-app.toml` to cross-compile and package Windows / WinUI 3 apps (`mx sdk install winappsdk --accept-ms-license`, `mx pack -t windows-x86_64|windows-arm64 [-f zip|msix]`, `mx sign --win`, `mx check`).
