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
| `scripts/win32-build.sh` | unified generate / check / test / build / run / pack front end |
| `scripts/new-app.sh` | scaffold a new `examples/<name>/` app importing `opraying/win32/...` |
| `scripts/prebuild.mjs` | Extra `.lib` flags via Node.js on Windows |
| `scripts/check-windows-cfg.sh` | Host type-check of `#cfg(platform="windows")` code (persistent `_build/win32-cfgswap` mirror via `scripts/sync-windows-cfg.py`); part of `scripts/ci.sh` |
| `windows-target.toml` | The one minimum-OS setting (`min_build`, default 17763); BUILD.md § Minimum OS target |
| `scripts/check-min-os.sh` | No static import above the floor (host; part of `scripts/ci.sh`); `--windows` adds the SDK header probe |
| `scripts/fetch-api-docs.sh` | `_cache/win32-docs.tsv` / `_cache/winrt-docs.tsv` doc summaries for generated `///` docs |

MoonBit never links DLLs by name from `moon.pkg` for the common case: MSVC already pulls `kernel32.lib`. Extra libs go through prebuild `link_configs` (objc2 `-framework` pattern).

## Port loop

What the translator can / cannot / has not yet done: `Win32Tools/TRANSLATOR.md`.  
Build/generate costs: `BUILD.md`.

`/* skip */` / empty allowlist is a **triage list**, not permission to ignore the API forever.

## Forced recipes (pick the closest row; do not invent moon loops)

| # | Situation | Command (run from repo root) | Forbidden substitutes |
| --- | --- | --- | --- |
| R1 | Inner loop: one package after a translator / allowlist / `translation-config.toml` edit | `./scripts/win32-build.sh generate <Pkg> --with-deps` then `./scripts/win32-build.sh check` | `for p in …; generate $p`; `ci.sh` |
| R2 | Emitter schema bump, IR schema bump, or regenerate everything | `./scripts/win32-build.sh generate -j 8` then `./scripts/win32-build.sh check` | serial `generate` with no `-j`; per-package generate; `rm -rf _cache` unless schema changed |
| R3 | “Did I break types?” after a small MoonBit edit, no generate | `./scripts/win32-build.sh check` | per-package `moon check` loop; whole `ci.sh` |
| R4 | Host unit tests (`Win32Tools`, `Win32Runtime`, `Winsock2`, `WinRT`, `Winhttp`, `Win32Async`) | `./scripts/win32-build.sh test` | — |
| R5 | Tree / symlink / import invariants | `./scripts/check-tree.sh` | — |
| R6 | PR / release gate (**once**, at the end; includes `check-windows-cfg.sh`) | `./scripts/ci.sh` | `ci.sh` after every file save; chaining `ci.sh && test-sdk-consumer.sh` repeatedly |
| R7 | Consumer SDK tarball | `./scripts/win32-build.sh pack --check` | packing without `--check` when preparing a release |
| R11 | Windows link/run | `./scripts/win-remote.sh` (needs `WIN32_SSH_HOST` + `WIN32_REMOTE_DIR`) | expecting `moon run` on macOS to link Win32 |
| R14 | Ignore generate stamps (debug skip logic) | `./scripts/win32-build.sh generate … --force` | deleting `_cache/` as the first move |
| R15 | README-only refresh | `moon run Win32Tools --target native -- --readmes` | a full generate |

### Loop bans (do not)

- Do **not** loop `for p in …; generate "$p"` or `for p in …; moon check "$p"`. `win32-build.sh check` is ONE `moon check` process, and `win32-build.sh generate` defaults to `-j 8` waves for all packages.
- Do **not** wrap commands in `direnv exec <repo>` when `.envrc` is already allowed.
- Do **not** `rm -rf _build` or `_cache` to “make sure”.
- Do **not** run `ci.sh` in a watch/save loop (run once at the end of a change).

### Emitter & performance guardrails (ongoing development)

- **Write-if-changed & symlink preservation**: `Win32Tools` and `scripts/sync-windows-cfg.py` must only write files when content differs and must check `readlink` before touching symlinks so warm `moon check` (~0.41s) and `check-windows-cfg.sh` (~0.96s) stay incremental.
- **Prebuilt wave Tools & caches**: `scripts/win32-build.sh generate` (default `-j 8` on full runs) builds `Win32Tools` once (`moon build Win32Tools --target native --quiet`) and runs wave batches directly against the built executable; keep WIR2 + emit-stamp caches intact.
- **Regression check**: After editing `scripts/{win32-build,ci,pack-sdk,check-windows-cfg}.sh`, `scripts/sync-windows-cfg.py`, or `Win32Tools/` emitters/caches, run `../../mbt-platforms/verify-script-ux.sh` and `../../mbt-platforms/bench-platforms.py --only win32 --compare ../../mbt-platforms/.bench/after-opt.json`.
- **Integration sessions**: Follow R1–R15 strictly; keep `WIN32_SSH_HOST`, `WIN32_SSH_PASS`, and machine-local paths out of this repo.

**Generate on Mac; link/run on Windows.** There is no cross native target.