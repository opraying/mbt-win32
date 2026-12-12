# opraying/win32

Windows for MoonBit. Generated packages cover Win32 and WinRT. A hand-written runtime supplies handles, COM, wide strings, and a scoped lock. The typed layer adds MoonBit strings and `Win32Failure` on top of the raw calls.

Linking a consumer pulls in only the system libraries the imported packages need.

## Scripts

`./scripts/win32-build.sh` is the entry point: `generate`, `check`, and `test`. `./scripts/ci.sh` is the full gate. `./scripts/new-app.sh` scaffolds an example. Commands and invariants are in `AGENTS.md`.

## Design

Win32 metadata comes from the Windows SDK winmd, in the same split as [windows-rs](https://github.com/microsoft/windows-rs): a generated sys layer and a smaller typed layer. WinRT uses the SDK union metadata. The metadata cache is local to a machine. The generator records which file it read.

## Example

`examples/hello` reads the tick count, opens a module, and signals an event. On a non-Windows host it only checks that the packages are linked:

```moonbit
#cfg(platform="windows")
fn smoke() -> Unit {
  println("GetTickCount=\{@Sysinfoapi.tick_ms()}")
  let ev = @Synchapi.create_event(true, false) catch { e => { println(e); return } }
  @Synchapi.set_event(ev) catch { e => println(e) }
  @Handleapi.close_handle(ev) catch { e => println(e) }
}
```

`examples/showcase` is a window. `examples/counter` and `examples/habits` are small apps. Run the windowed examples on Windows. `scripts/win-remote.sh` targets a remote machine.

## Layers

The runtime is handles, COM initialization, and the lock around calls. Generated packages are one Win32 header or one WinRT namespace each. Typed wrappers in those packages are the functions an application should call.

## Hand-written sources

Most top-level Win32/WinRT namespace directories are generated bindings linked from the [`generated/`](generated/) submodule (`opraying/mbt-generated`, branch `win32`). Focus edits on the hand-written core and generator:

- [Win32Runtime/](Win32Runtime/) — handles, COM, wide strings, callbacks, availability guards, and `Win32Failure`.
- [Win32Tools/](Win32Tools/) — winmd metadata parser and MoonBit/C stub generator.
- [Foundation/](Foundation/), [WinRT/](WinRT/), [Win32Async/](Win32Async/), [D3d12/](D3d12/), [WebView2/](WebView2/), and [Winsqlite/](Winsqlite/) — hand-written foundation, WinRT, async, graphics, WebView2, and SQLite packages.
- Primary typed overlays (non-`*.generated.*` files): [Winuser/](Winuser/), [Audioclient/](Audioclient/), [Consoleapi/](Consoleapi/), [D2d1/](D2d1/), [Dwrite/](Dwrite/), [Shellapi/](Shellapi/).
- [scripts/](scripts/) — build/Windows-remote/CI entry points ([`win32-build.sh`](scripts/win32-build.sh), [`prebuild.mbtx`](scripts/prebuild.mbtx), [`win-remote.sh`](scripts/win-remote.sh)).

## License

Apache-2.0. Copyright the opraying contributors.
