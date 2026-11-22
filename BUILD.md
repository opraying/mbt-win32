# Build & generate

How to regenerate bindings **without rebuilding the world**.  
Translator: `Win32Tools/TRANSLATOR.md`.

## Sys vs Typed (generate boundary)

| Layer | On disk | Who writes it |
| --- | --- | --- |
| **Sys** ≈ `windows-sys` | `generated/<Pkg>/*.generated.mbt` (+ `link.json`) and the package symlink | `Win32Tools` / `win32-build.sh generate` **only** |
| **Typed** ≈ `windows` / `windows-core` start | Hand-written `*.mbt` in the package, `Win32Runtime/`, `Foundation/` | Humans only — **never** regenerated |

`generate` must not create, rewrite, or delete Typed files. Allowlist / emit tweaks only refresh Sys stubs under `generated/`.

Consumers: **libraries → Sys**; **apps may prefer Typed** helpers (`@Win32Runtime`, `@Foundation`). See `AGENTS.md` § Layers.

## Two different jobs

| Job | Command | What it does | Cost (this machine) |
| --- | --- | --- | --- |
| **Generate (Sys)** | `win32-build.sh generate …` / `moon run Win32Tools` | winmd → WIR2 cache → `generated/<Pkg>/*.generated.mbt` | See table |
| **Compile / test** | `moon build examples/hello` (Windows MSVC) | Link **import closure** only | seconds |

`moon build examples/hello` does **not** compile every Win32 package—only what it imports.  
A bare `generate` with no args walks every package that has `translation-config.toml`.

## Generate: single / deps / full

```bash
# Single package (day to day)
./scripts/win32-build.sh generate WebSocket --with-deps   # when that pkg exists
./scripts/win32-build.sh generate Synchapi --with-deps    # + Handleapi via required-crates

# Batch
./scripts/win32-build.sh generate Sysinfoapi Errhandlingapi Fileapi

# Full configured set (defaults to -j 8 waves; pass -j 1 for serial)
./scripts/win32-build.sh generate

# Full / selected, parallel by required-crates topo waves (objc2 style)
./scripts/win32-build.sh generate -j 4
./scripts/win32-build.sh generate -j 4 Synchapi --with-deps
WIN32_GEN_JOBS=4 ./scripts/win32-build.sh generate

# moon form (note `--` before tool flags)
moon run Win32Tools --target native -- generate Synchapi --with-deps
moon run Win32Tools --target native -- --print-waves
moon run Win32Tools --target native -- --print-deps Namedpipeapi Winreg
```

| Mode | When | Measured wall (this machine) |
| --- | --- | --- |
| `./scripts/win32-build.sh check` (warm, 1 moon process) | Inner-loop type-check (R3) | **~0.41s** (named subset: **~0.11s**) |
| `./scripts/win32-build.sh generate Winuser --force` (WIR warm, stamp cold) | Single-pkg allowlist/emit tweak (R1/R14) | **~0.91s** |
| `./scripts/win32-build.sh generate -j 8` (all pkgs, stamp hit) | Full generate default (R2) | **~0.59s** (full `--force`: **~1.51s**) |
| `./scripts/check-windows-cfg.sh` (persistent `_build/win32-cfgswap` mirror via `scripts/sync-windows-cfg.py`) | Host check of Windows branches | **~0.96s** warm (cold: ~14s once) |
| `./scripts/win32-build.sh test` (host unit tests) | Unit test gate (R4) | **~1.18s** |
| `./scripts/win32-build.sh pack --check` (stage + tar + check) | Consumer SDK tarball (R7) | **~2.37s** |
| `./scripts/ci.sh` (tree + 161 tests + 1 check + 1 windows-cfg check) | PR gate once at end (R6) | **~3–4s** warm |
| Cold winmd parse (no WIR cache) | New allowlist / new machine | seconds–tens of s per pkg |

`--with-deps` is **forward** only (Pkg → `[required-crates]`). It does **not** rebuild dependents. Pass `--force` (R14) to ignore `_cache/emit-stamps/` without deleting `_cache/win32-ir/` or `_cache/Windows.Win32.winmd`. When no packages are named, `./scripts/win32-build.sh generate` defaults to `-j 8` waves. `--print-deps` lists toml + type-inferred deps (`*FOO` → owner pkg) and writes `_cache/deps/<Pkg>.required.txt` (never rewrites toml); `--with-inferred-deps` optionally merges inferred into the generate closure.

`-j N` / `WIN32_GEN_JOBS`: build `Win32Tools` once → `--print-waves` (Kahn from `[required-crates]`) → per wave, split packages into ≤N batches and run `_build/.../Win32Tools.exe generate Pkg...` in parallel (one process per batch; avoids repeated `moon run` / `_build` races).

### Caches (`_cache/`, gitignored)

| Cache | Role | Bust when |
| --- | --- | --- |
| `_cache/win32-ir/vwir2/*.hir` | Compact `UnitIr` (no `@json.parse` on hit); key = winmd/RDL fingerprint + allowlist + **package name** (empty allowlists must not share a key across pkgs). Bust after ClassLayout/`struct_sizes` selection changes in `winmd_ir.c`. | winmd change; bump `IR_CACHE_SCHEMA` |
| `_cache/emit-stamps/*.stamp` | Skip emit/write if inputs unchanged | Emitter change; bump `EMIT_SCHEMA` |
| `_cache/Windows.Win32.winmd` | NuGet Win32 metadata | SDK / NuGet upgrade |

```bash
WIN32_IR_CACHE=0 …     # disable IR cache
WIN32_GEN_TIMING=1 …   # per-pkg: winmd_ms json_ms hir_ms emit_ms (source=cache|winmd-json|rdl|stamp)
rm -rf _cache/win32-ir _cache/emit-stamps
# cold emit, warm WIR2 — good for -j vs serial timing:
rm -rf _cache/emit-stamps && time ./scripts/win32-build.sh generate
rm -rf _cache/emit-stamps && time ./scripts/win32-build.sh generate -j 4
# prove hot path skips JSON:
WIN32_GEN_TIMING=1 ./scripts/win32-build.sh generate Synchapi   # expect source=cache json_ms=0
```

## WinRT metadata (`_cache/Windows.winmd`)

WinRT packages (`Windows_Data_Json`, `Windows_Foundation`, `Windows_Storage`, …)
are generated from the Windows SDK **union metadata** `Windows.winmd`, which is
not on NuGet next to `Windows.Win32.winmd`. Fetch it once (untracked, like the
Win32 winmd):

```bash
./scripts/fetch-winrt-winmd.sh             # Windows host: newest SDK UnionMetadata/<ver>/
WIN32_SSH_HOST=user@host ./scripts/fetch-winrt-winmd.sh   # copy from a Windows machine
WINRT_WINMD=/path/Windows.winmd ./scripts/fetch-winrt-winmd.sh   # explicit file
```

Source on Windows: `C:\Program Files (x86)\Windows Kits\10\UnionMetadata\<ver>\Windows.winmd`
(10.0.26100.0 today, ~7.4 MB). Without it, `generate` prints a note and keeps the
checked-in `generated/Windows_*/winrt.generated.mbt`; the Win32Tools reader test
skips. A WinRT package's `translation-config.toml`:

```toml
[unit]
framework = "Windows_Data_Json"
stub = "winrt.generated"

[winrt]
namespace = "Windows.Data.Json"
types = ["JsonObject", "JsonArray", "JsonValue", "IJsonValue"]
generics = ["Windows.Foundation.Collections.IVector`1<Windows.Data.Json.IJsonValue>"]
# Optional, single-line arrays (see Windows_Storage, Windows_Foundation):
# deps = ["Windows_Foundation"]      # reference that package's types as @Pkg.Type
# implement = ["IStringable"]        # IStringable::implement over MoonBit closures
```

Generated WinRT packages: `Windows_Data_Json`, `Windows_Data_Xml_Dom`,
`Windows_Foundation`, `Windows_Foundation_Collections`, `Windows_Globalization`,
`Windows_Networking`, `Windows_Networking_Connectivity`,
`Windows_Security_Cryptography`, `Windows_Storage`, `Windows_Storage_Streams`,
`Windows_System`, `Windows_System_Profile`, `Windows_UI_Notifications`. A
package's emit stamp covers its own config and every `deps` config, so editing
a dep's `types` regenerates its dependents. `Win32Async` (not generated)
bridges `AsyncOperation[T]` to `moonbitlang/core/async`; it needs
`options("allow-experimental-packages": [...])` for the core async packages.

`./scripts/win32-build.sh generate Windows_Data_Json` → `generated/Windows_Data_Json/winrt.generated.mbt`
+ `link.json` (stamp-cached like Win32 packages; bump `WINRT_EMIT_SCHEMA` on emitter changes).
Details: `Win32Tools/TRANSLATOR.md` § WinRT projection.

## Test / check (forced recipes)

| # | Situation | Command |
| --- | --- | --- |
| R1 | Inner loop (one package) | `./scripts/win32-build.sh generate <Pkg> --with-deps` then `./scripts/win32-build.sh check` |
| R2 | Regenerate all | `./scripts/win32-build.sh generate -j 8` then `./scripts/win32-build.sh check` |
| R3 | Whole-module type-check (1 moon process) | `./scripts/win32-build.sh check` |
| R4 | Host unit tests (`Win32Tools`, `Win32Runtime`, `Winsock2`, `WinRT`, `Winhttp`, `Win32Async`) | `./scripts/win32-build.sh test` |
| R5 | Tree invariants | `./scripts/check-tree.sh` |
| R6 | PR gate (once; includes `check-windows-cfg.sh`) | `./scripts/ci.sh` |
| R7 | Consumer SDK tarball | `./scripts/win32-build.sh pack --check` |
| R11 | Windows link/run | `./scripts/win-remote.sh` |
| R14 | Ignore generate stamps | `./scripts/win32-build.sh generate … --force` |
| R15 | Refresh package READMEs only | `moon run Win32Tools --target native -- --readmes` |

Scaffold a new example app: `./scripts/new-app.sh my_app`. On Windows + vcvars64: `./scripts/win32-build.sh build examples/hello`.

## Error style (Typed wrappers)

Prefer `raise Win32Failure` (aligned with `CocoaError` / `JniError`) for new Typed wrappers in `@Win32Runtime` and package-local `typed.mbt` files.

## Shipping

Published module identity: `opraying/win32` (`https://github.com/opraying/mbt-win32`, Apache-2.0). Pack a consumer tarball with `./scripts/pack-sdk.sh` and verify with `./scripts/test-sdk-consumer.sh`.