# opraying/win32 (mbt-win32)

MoonBit bindings to Win32 and WinRT APIs. **No Rust dependency.**  
`Windows.Win32.winmd` + optional RDL are the metadata inputs; MSVC is required to link/run.

Twin of the Apple bindings repo (`opraying/objc2`): same packaging habits, different ABI.

## Layers (align with windows-rs)

| Layer | What | ≈ windows-rs |
| --- | --- | --- |
| **Sys** | `*.generated.mbt` + `[allowlist]` in `translation-config.toml` — raw FFI, no ownership / no auto `Result` | `windows-sys` |
| **Typed** | Hand-written `*.mbt` in the same package and/or `@Win32Runtime` / `@Foundation` helpers — `raise Win32Failure`, handles, strings, constants | `windows` / `windows-core` (starter) |

| windows-rs | This repo |
| --- | --- |
| `windows-sys` | Sys packages (`Sysinfoapi/`, `Handleapi/`, …) + `generated/<Pkg>/` |
| `windows` / `windows-core` | Typed: package-local hand-written `*.mbt` + `Win32Runtime/` + `Foundation/` |
| `windows-bindgen` | `Win32Tools/` |
| `metadata/win32/*.rdl` | Same stems → one PascalCase package per header group |

**Executable rules**

1. **Generate never touches hand-written code.** `Win32Tools` may write `generated/<Pkg>/*.generated.mbt` (Sys externs plus the metadata-derived idiomatic wrappers listed in `[typed]`, see `Win32Tools/TRANSLATOR.md`), `link.json`, IR/emit caches, and the package symlink to the stub. It must **never** overwrite Typed hand-written `*.mbt` (e.g. `Foundation/constants.mbt`, `Fileapi/typed.mbt`). New Typed code should prefer a `[typed]` entry over a hand-written wrapper.
2. **Libraries consume Sys** (`@Sysinfoapi.get_tick_count`, …). Keep published crates free of Typed sugar unless they own that API surface.
3. **Applications may prefer Typed** (`@Win32Runtime.check_win32_bool`, `@Foundation.INVALID_HANDLE_VALUE`, …). Prefer `raise Win32Failure` for new Typed wrappers (aligned with `CocoaError` / `JniError`).
4. Put new Typed wrappers next to the Sys stub in the same package, or in `Win32Runtime` / `Foundation` when shared.
5. **Do not hand-edit `<Pkg>/README.md`.** `Win32Tools` writes it (`moon run Win32Tools -- --readmes`, and again when that package is generated). The root `README.md` is the human introduction.

## Layout

| Path | Role |
| --- | --- |
| `Win32Runtime/` | **Typed** helpers: pointers (`null_ptr` / `cstr_ptr` / …), `raise Win32Failure` (`check_win32_bool` / `check_win32_handle` / `check_hresult`), legacy `Result` helpers, `OwnedHandle`, `ComPtr`, threads, LE readers |
| `Win32Tools/` | winmd → WIR2 → emit **Sys** only; `moon run Win32Tools -- generate` |
| `Foundation/` | **Typed** shared constants (`WAIT_*`, `INVALID_HANDLE_VALUE`, `GENERIC_*`, `FILE_SHARE_*`, …) + typedef aliases (hand-written; not generated) |
| `Sysinfoapi/` `Errhandlingapi/` … | One package per windows-rs `metadata/win32/*.rdl` stem (PascalCase). **Sys** = `*.generated.mbt`; optional Typed = other `*.mbt` |
| `generated/<Pkg>/` | Single copy of **Sys** stubs; package dirs hold symlinks |
| `metadata/win32/*.rdl` | Optional / fallback authoring (windows-rs) |
| `scripts/win32-build.sh` | generate / build / run front end |
| `scripts/new-app.sh` | scaffold a new `examples/<name>/` app importing `opraying/win32/...` |
| `scripts/prebuild.mjs` | Extra `.lib` flags via Node.js on Windows |
| `scripts/check-windows-cfg.sh` | Host type-check of `#cfg(platform="windows")` code (cfg-swapped scratch worktree); part of `scripts/ci.sh` |

MoonBit never links DLLs by name from `moon.pkg` for the common case: MSVC already pulls `kernel32.lib`. Extra libs go through prebuild `link_configs` (objc2 `-framework` pattern).

## Port loop

What the translator can / cannot / has not yet done: `Win32Tools/TRANSLATOR.md`.  
Build/generate costs: `BUILD.md`.

`/* skip */` / empty allowlist is a **triage list**, not permission to ignore the API forever.

## Build

```bash
# Mac (or any host): generate
./scripts/win32-build.sh generate Sysinfoapi --with-deps
./scripts/win32-build.sh generate              # all configured packages
moon run Win32Tools --target native -- --readmes   # refresh <Pkg>/README.md only

# Windows + vcvars64: compile/run
moon build examples/hello --target native
```

**Generate on Mac; link/run on Windows.** There is no cross native target.
