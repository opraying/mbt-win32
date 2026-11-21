# win32

MoonBit bindings to the Windows API.

Each header package links to that header in the [Win32 API reference](https://learn.microsoft.com/windows/win32/api/) when Microsoft publishes a page for it. WinRT namespaces link to the [WinRT API reference](https://learn.microsoft.com/uwp/api/). Generated code is the raw call. Hand-written wrappers add strings, handles, and errors that raise.

Generation runs on any machine. Linking and running need Windows. Common system, window, graphics, network, and WinRT APIs have working examples. The header list is not complete, and certificate chains and some struct sizes are still open.

## Examples

- [hello](examples/hello) — prints the system time and exercises a handle.
- [sysmon_app](examples/sysmon_app) — a system monitor window. By default it checks itself and exits.
