# opraying/win32

MoonBit bindings to Win32 and WinRT APIs for `native` targets on Windows. Following the `windows-rs` layering model, `Win32Runtime` provides kernel handles, COM/WinRT lifetime management, wide-string interop, a scoped GIL, and `Win32Failure` error handling, while namespace packages combine generated raw bindings with typed MoonBit wrappers.

## Supported Targets & Environment

- **Target**: `native` (Windows x86_64 and ARM64 via MSVC or `lld-link`, minimum OS floor Windows 10 1809 / build 17763).
- **Target selection & linking**: Set `MBT_TARGET` (`windows*`) or `WIN32_TARGET=windows` (auto-detected on Windows hosts). Prebuild emits only the `.lib` flags required by imported packages (`ole32.lib`, `oleaut32.lib`, `user32.lib`, `gdi32.lib`, `advapi32.lib` for `Win32Runtime`, plus per-package `.lib` dependencies). Set `WIN32_LINK_GNU=1` to emit `-l<name>` flags for GNU/MinGW linkers.

## Packages

`opraying/win32` ships 468 consumer packages:

- **Core Runtime & Shared**: `Win32Runtime` (`OwnedHandle`, `ComPtr`, `ComObject`, `Bstr`, `HString`, `Guid`, `Win32Failure`, `AsyncOperation`, `MainThreadMarker`), `Foundation`, `WinRT`, `Win32Async`
- **Hand-Written Frameworks & Data**: `D3d12`, `WebView2`, `Winsqlite`
- **System, Windowing & File I/O**: `Winuser`, `Sysinfoapi`, `Synchapi`, `Handleapi`, `Fileapi`, `Errhandlingapi`, `Libloaderapi`, `Consoleapi`, `Shellapi`, `Combaseapi`
- **Graphics, Audio, Networking & WinRT**: `D2d1`, `Dwrite`, `Dxgi`, `D3d11`, `DirectComposition`, `Dwmapi`, `Audioclient`, `Endpointvolume`, `Winsock2`, `Winhttp`, `Http`, and `Windows_*` WinRT namespace packages (such as `Windows_Storage`)

## Usage

Add `opraying/win32` to `moon.mod`:

```json
{
  "deps": {
    "opraying/win32": "0.1.21"
  }
}
```

Example using typed Win32 wrappers (guarded by `#cfg(platform="windows")` so non-Windows hosts can still check shared code):

```moonbit
#cfg(platform="windows")
fn smoke() -> Unit {
  println("GetTickCount=\{@Sysinfoapi.tick_ms()}")
  try {
    let ev = @Synchapi.create_event(true, false)
    @Synchapi.set_event(ev)
    let _ = @Synchapi.wait(ev.raw(), 1000U)
    @Handleapi.close_handle(ev)
  } catch {
    e => println("win32 error: \{e}")
  }
}
```

## Runtime & Platform Notes

- **Sys vs. Typed Layering**: Namespace packages pair raw metadata-derived bindings with typed helpers that accept MoonBit `String`/`Bytes` and raise `@Win32Runtime.Win32Failure`. Prefer typed helpers in applications.
- **Handles, COM & Strings**: Kernel handles wrap into `OwnedHandle` (close explicitly with `close()` / `close_checked()`). Initialize COM via `@Win32Runtime.co_initialize_apartment()` before using COM/WinRT objects (`ComPtr`, `ComObject`, `Bstr`, `HString`).
- **Minimum OS Floor**: Default floor is Windows 10 1809 (build 17763). APIs and WinRT contracts introduced above that floor are guarded via `@Win32Runtime.require_os_build` and `@Win32Runtime.require_api_contract`, raising `Win32Failure` on older builds.
- **Threading & Real-Time Audio**: Use `@Win32Runtime.sleep_gil_released` / `MainThreadMarker` to avoid holding the MoonBit GIL across blocking waits, and never enter the GIL from real-time audio threads (`@Win32Runtime.is_realtime_thread()`).
- **App Cross-Build & WinUI 3 Packaging (`mx`)**: For end-user Windows / WinUI 3 applications (`.zip` self-contained or `framework-bootstrap`, Deflate `.msix` with `PackageDependency`, PE `RT_MANIFEST` embedding, and Authenticode signing), declare `mbt-app.toml` and use **`mx`** (`opraying/xtool`: `mx sdk install winappsdk --accept-ms-license`, `mx pack -t windows-x86_64|windows-arm64 [-f zip|msix]`, `mx sign --win`, `mx check`).

## Changelog & License

See [CHANGELOG.md](CHANGELOG.md) for release notes and [LICENSE](LICENSE) for license details (Apache-2.0).
