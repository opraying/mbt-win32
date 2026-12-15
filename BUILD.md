# Build & generate

How to regenerate bindings **without rebuilding the world**. For end-user Windows / WinUI 3 cross-compilation, self-contained `.zip` / `.msix` packaging, and Authenticode signing, use **`mx`** (`opraying/xtool`: `mx sdk install winappsdk --accept-ms-license`, `mx pack -t windows-x86_64`, `mx sign --win`).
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
| `_cache/win32-docs.tsv`, `_cache/winrt-docs.tsv` | API doc summaries + links (`scripts/fetch-api-docs.sh`); fingerprint is part of every emit stamp | `--force` refetch / pin bump |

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
`Windows_System`, `Windows_System_Profile`, `Windows_UI_Notifications`,
`Windows_Web_Http` (HTTP content types only). A
package's emit stamp covers its own config and every `deps` config, so editing
a dep's `types` regenerates its dependents. `Win32Async` (not generated)
bridges `AsyncOperation[T]` to `moonbitlang/core/async`; it needs
`options("allow-experimental-packages": [...])` for the core async packages.

`./scripts/win32-build.sh generate Windows_Data_Json` → `generated/Windows_Data_Json/winrt.generated.mbt`
+ `link.json` (stamp-cached like Win32 packages; bump `WINRT_EMIT_SCHEMA` on emitter changes).
Details: `Win32Tools/TRANSLATOR.md` § WinRT projection.

## Minimum OS target (`windows-target.toml`)

One setting: `min_build` (default **17763**, Windows 10 1809 = `NTDDI_WIN10_RS5`,
the Windows App SDK floor). It drives:

- **C glue**: `generated/Win32Runtime/win32_target.generated.h` (symlinked into
  `Win32Runtime/`) defines `WIN32_MIN_OS_BUILD` and, unless already set,
  `_WIN32_WINNT` / `WINVER` = `0x0A00` and `NTDDI_VERSION` = the newest
  `NTDDI_WIN10_*` at or below the floor. Every hand-written `.c` includes it
  before `<windows.h>`, so newer SDK declarations are hidden at compile time.
- **Generator**: every binding gets `/// - Since: …` from win32metadata
  `[SupportedOSPlatform]` or WinRT `[ContractVersion]` (UniversalApiContract /
  FoundationContract → first Windows build). A package's `[since]` table
  (`Api = 18362`) overrides / completes the metadata (it only tags Win10 APIs
  coarsely).
- **Guards above the floor**: a Win32 export newer than the floor is never
  imported statically: the Sys `pub fn` keeps its name and signature, binds a
  `lazy.generated.c` trampoline (`GetProcAddress` from System32 once, cached)
  and raises `Win32Failure::RequiresWindows(api, needed, running)` (code 1150,
  `ERROR_OLD_WIN_VERSION`) where the export is missing. WinRT types newer than
  the floor check `ApiInformation.IsApiContractPresent` (cached; ~8 ns per call
  after the first) in `query`, `_new` and factory / statics accessors. Runtime
  helpers: `@Win32Runtime.os_build()` (RtlGetVersion), `min_os_build()`,
  `require_os_build`, `export_available`, `api_contract_present`.
- **CI**: `./scripts/check-min-os.sh` (in `ci.sh`) fails when any generated
  extern, `[nogil]` trampoline, hand-written C glue or hand-written
  `extern "C"` binds an export the metadata / `[since]` places above the
  floor. `./scripts/check-min-os.sh --windows` (needs `WIN32_SSH_HOST` or a
  Windows host with vcvars64) also preprocesses every package header at the
  floor vs. the newest `NTDDI_VERSION` and reports statically bound APIs the
  SDK hides at the floor, with the `[since]` line to add.

Today (floor 17763): 7 Win32 APIs are bound lazily (`GetNetworkConnectivityHint`,
`GetNetworkConnectivityHintForInterface`, `NotifyNetworkConnectivityHintChange`
from metadata; `TdhLoadManifestFromMemory`, `TdhUnloadManifestFromMemory`,
`SslDeserializeCertificateStore`, `SslGetExtensions` from the header probe) and 4
WinRT interfaces are guarded (`ILanguageStatics3`, `IStorageFolderStatics2`,
`IStorageFileStatics2`, `IToastNotificationStatics`). Changing `min_build` and
running R2 regenerates everything (it is part of every emit stamp).
`examples/min_os_smoke` checks the guards on Windows.

## API docs (`/// <summary>` + learn.microsoft.com links)

`generate` puts the first sentence(s) of the official documentation and a
`Docs:` link on Sys externs, `[typed]` wrappers, `SIZEOF_*` structs, COM
interfaces / methods, and WinRT interfaces, methods, runtime classes, enums,
enum values and structs. Sources (fetched once into `_cache/`, sorted TSV,
binary-searched by Win32Tools):

```bash
./scripts/fetch-api-docs.sh --win32   # NuGet Microsoft.Windows.SDK.Win32Docs (WIN32_DOCS_VERSION, default 0.1.42-alpha); win32-build.sh generate runs it when missing
./scripts/fetch-api-docs.sh --winrt   # Windows SDK IntelliSense XML (UniversalApiContract + FoundationContract); fetch-winrt-winmd.sh runs it
```

WinRT members documented only on the runtime class (`IStorageFileStatics2` →
`StorageFile`) fall back to it. Coverage today: Sys 88% summaries / 90%
links, typed 92% / 94%, SIZEOF 86% / 86%, COM interfaces 100%, COM methods 74% /
75%, WinRT interfaces 96% / 100%, WinRT methods 79% / 100%, runtime classes,
enums and structs 100% (6634 declarations: 86.6% summaries, 90.1% links).

## Runtime overhead (`examples/runtime_bench`)

Median ns/op, Windows 11 26200 x64, MSVC debug build, `./scripts/win-remote.sh examples/runtime_bench`:

| Operation | ns/op |
| --- | --- |
| Static Win32 extern (`GetTickCount64`, `GetCurrentProcessId`) | 1 |
| Typed wrapper + error check (`SetEvent`, a syscall) | 92 |
| `[nogil]` trampoline (`WaitForSingleObject(signaled, 0)`), no / with GIL held | 127 / 149 |
| Lazily bound export above the floor (`GetNetworkConnectivityHint`) | 405 (the API itself; the guard is one cached C call) |
| `ComPtr` AddRef + Release | 51 |
| `HString::from_string` + `delete` (51 chars) / `to_string` | 97 / 40 |
| WinRT `iid()` / `query_interface` | 81 / 286 (was 1368 / 1616) |
| `winrt_parameterized_iid` (pinterface IID) | 99 (was 4660) |
| `RoActivateInstance` / activation + default-interface QI / statics accessor | 2355 / 2819 / 1022 (was – / 4299 / 2401) |
| WinRT method call (`IRandomAccessStream::size`) | 118 |
| Async op create + release (`FlushAsync`) | 1280 (was 7356) |
| Await an already-complete op: `wait_async` / blocking `wait` | 3261 / 2986 (was 9522 / 9225) |
| Contract guard (`require_api_contract`, cached) | 8 (was 386) |

The two optimized hotspots: generated WinRT GUID literals are integer
arguments (`winrt_guid(0x905A0FE1U, 0xBC53, …)`) instead of a string parsed on
every `iid()`, and parameterized (pinterface) IIDs are memoized instead of
hashing (SHA-1) the signature on every async call.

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

## Windowed apps (no console window)

A MoonBit native executable is a console program by default, so Windows opens a console window next to the app. Link windowed apps as GUI programs (`moon.pkg`; `/link` is already in front of these flags):

```moonbit
options(
  link: {
    "native": {
      "cc-link-flags": "/SUBSYSTEM:WINDOWS /ENTRY:mainCRTStartup",
    },
  },
)
```

`Microsoft_UI_Xaml.run_application` calls `Win32Runtime.prepare_gui_console`: started from a terminal, a GUI build attaches to it, so `println` still shows there; a console build started from Explorer drops its console window. Call it at the top of `main` when the app prints before `run_application`.

## Shipping

Published module identity: `opraying/win32` (`https://github.com/opraying/mbt-win32`, Apache-2.0). Pack a consumer tarball with `./scripts/pack-sdk.sh` and verify with `./scripts/test-sdk-consumer.sh`.