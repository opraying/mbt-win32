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

## License

Apache-2.0. Copyright the opraying contributors.
