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

- [`Win32Runtime`](Win32Runtime/) — UTF-16LE strings, memory/pointers, `Win32Failure`, `OwnedHandle`, `ComPtr`, threads, and callback trampolines.
- [`Foundation`](Foundation/) — shared Win32 constants and typedef aliases.
- [`WinRT`](WinRT/) — WinRT activation, `HString`, async helpers, and collection adapters ([WinRT API reference](https://learn.microsoft.com/uwp/api/)).
- [`Win32Async`](Win32Async/) — `wait_async` / `wait_async_with_progress`: await WinRT async operations from `moonbitlang/core/async` tasks (cancellation propagates).
- [`Winuser`](Winuser/) — windows, messages, and display metrics ([winuser.h](https://learn.microsoft.com/windows/win32/api/winuser/)).
- [`Winhttp`](Winhttp/) — HTTP client sessions and requests ([winhttp.h](https://learn.microsoft.com/windows/win32/api/winhttp/)).

## Examples

- [hello](examples/hello) — prints system time, processor count, and exercises handles/events.
- [sysmon_app](examples/sysmon_app) — a system monitor window (self-checks and exits by default).

## Documentation

- [BUILD.md](BUILD.md) — incremental generation, caches, WinRT metadata, and testing.
- [Win32Tools/TRANSLATOR.md](Win32Tools/TRANSLATOR.md) — winmd/RDL translator design and coverage.
- [AGENTS.md](AGENTS.md) — repository layout, Sys vs Typed conventions, and contribution rules.

## License

Apache-2.0 — see [LICENSE](LICENSE).