# opraying/win32

MoonBit bindings to the Windows API (Win32 and WinRT).

Each header package links to that header in the [Win32 API reference](https://learn.microsoft.com/windows/win32/api/) when Microsoft publishes a page for it. WinRT namespaces link to the [WinRT API reference](https://learn.microsoft.com/uwp/api/). Generated code is the raw Sys FFI; hand-written Typed wrappers add strings, handles, and `raise Win32Failure` errors.

## Platform requirements

- **Generate & host tests**: macOS, Linux, or Windows (no Rust or Python generator required).
- **Link & run**: Windows with MSVC (`vcvars64.bat`) and Node.js (for `scripts/prebuild.mjs` auto-linking).

## Quick Start

Wire `opraying/win32` into a workspace (`moon.work`) and depend on it in `moon.mod`:

```moonbit
// moon.mod
import {
  "opraying/win32@0.1.0",
}
```

Or run inside this repository:

```bash
# Regenerate Sys bindings (optional; generated stubs are checked in)
./scripts/win32-build.sh generate Sysinfoapi --with-deps

# Scaffold a new Windows example app
./scripts/new-app.sh my_app

# Build and run on Windows (with vcvars64)
moon run examples/hello --target native
```

## Key packages

- [`Win32Runtime`](Win32Runtime/) — UTF-16LE strings, memory/pointers, `Win32Failure`, `OwnedHandle`, `ComPtr`, `Subscription`, `MainThreadMarker`, async kit (`run_async`, `wait_async`, `with_timeout*`, `all_async`, `any_async`), threads, and callback trampolines.
- [`Foundation`](Foundation/) — shared Win32 constants and typedef aliases.
- [`WinRT`](WinRT/) — WinRT activation, `HString`, async helpers, and collection adapters ([WinRT API reference](https://learn.microsoft.com/uwp/api/)).
- [`Win32Async`](Win32Async/) — deprecated forwarding shim to `@Win32Runtime.{wait_async,wait_async_with_progress}`.
- [`Winuser`](Winuser/) — windows, `@Winuser.run_app`, `Control` (`add_label`/`add_button`), `on_message`, and display metrics ([winuser.h](https://learn.microsoft.com/windows/win32/api/winuser/)).
- [`Winhttp`](Winhttp/) — HTTP client sessions and requests ([winhttp.h](https://learn.microsoft.com/windows/win32/api/winhttp/)).

## Habits

Cross-platform idioms shared with the sibling `mbt-platforms` SDKs (`API_CONSISTENCY.md`):

- **Window & controls**: `@Winuser.run_app("Hello", on_create=win => { ... })`, `win.add_label(...)`, `win.add_button(..., on_click=fn() { ... })`, `ignore(win.show())`.
- **Subscriptions**: `win.on_message(msg, handler)` and `MapChangedRegistration::to_subscription()` return `@Win32Runtime.Subscription` (`cancel()` is idempotent).
- **Async**: `@Win32Runtime.run_async(async fn() { ... })`, `sleep_ms`, `yield_now`, `with_timeout_ms`, `with_timeout`, `all_async`, `any_async`, and `wait_async` (generated WinRT `*_async` methods are `async fn`; raw `AsyncOperation`-returning forms are `*_op`).
- **Casting**: `IFoo::cast(x) -> IFoo?` (`E_NOINTERFACE` → `None`); `IFoo::query` raises `Win32Failure`.
- **Availability**: APIs newer than the Windows 10 1809 (`17763`) floor include `<name>_available() -> Bool` twins and raise `RequiresWindows` when unavailable.
- **Examples**: [habits](examples/habits) compiles every §3 snippet cleanly.

## Errors

Typed wrappers raise `@Win32Runtime.Win32Failure` (`pub(all) suberror` with `Win32ErrorCode(UInt32)`, `HResultError(Int32)`, `RequiresWindows(String, Int, Int)`):

- `e.domain()` returns `"win32"`, `"hresult"`, or `"requires-windows"`.
- `e.code()` / `e.message()` expose the native error code and `FormatMessageW` text.
- `e.is_unavailable()` checks `RequiresWindows`, `ERROR_CALL_NOT_IMPLEMENTED` (120), `ERROR_PROC_NOT_FOUND` (127), and `E_NOTIMPL`.
- `e.is_timeout()` checks `WAIT_TIMEOUT`, `ERROR_TIMEOUT`, `ERROR_WINHTTP_TIMEOUT`, `E_ASYNC_TIMEOUT`, and `RPC_E_TIMEOUT`.
- `e.is_cancelled()` checks `ERROR_CANCELLED`, `ERROR_OPERATION_ABORTED`, `E_ABORT`, and `E_ASYNC_CANCELED`.

## Examples

- [hello](examples/hello) — prints system time, processor count, and exercises handles/events.
- [counter](examples/counter) — counter window using `@Winuser.run_app`, `add_label`, and `add_button` (`--smoke`).
- [habits](examples/habits) — §3 cross-platform habit snippets.
- [showcase](examples/showcase) — system monitor window (self-checks and exits by default).
- [smoke/](examples/smoke) — per-area Windows smoke tests (`./scripts/win-remote.sh`).

## Documentation

- [BUILD.md](BUILD.md) — incremental generation, caches, WinRT metadata, and testing.
- [Win32Tools/TRANSLATOR.md](Win32Tools/TRANSLATOR.md) — winmd/RDL translator design and coverage.
- [AGENTS.md](AGENTS.md) — repository layout, Sys vs Typed conventions, and contribution rules.

## License

Apache-2.0 — see [LICENSE](LICENSE).