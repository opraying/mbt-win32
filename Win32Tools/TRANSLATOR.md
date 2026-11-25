# Translator status

Win32Tools: `Windows.Win32.winmd` (C) → **WIR2** (preferred) / JSON fallback → disk cache → MoonBit emit.

## Scope: Sys only

This tool emits the **Sys** layer (≈ `windows-sys`): `generated/<Pkg>/*.generated.mbt` + allowlist-driven raw FFI.

| Layer | ≈ windows-rs | Emitter may write? |
| --- | --- | --- |
| **Sys** | `windows-sys` | **Yes** — `generated/` (+ package symlink / stamps / IR cache) |
| **Typed** | `windows` / `windows-core` | **No** — hand-written package `*.mbt`, `Win32Runtime/`, `Foundation/` are never overwritten |

Typed helpers (`Result`, handles, strings) live outside the emitter for now; do not grow private Typed emit paths here — extend Sys ABI / IR first (`AGENTS.md` § Layers). Libraries consume Sys; apps may prefer Typed.

## Can

- Filter methods by `[allowlist]`
- Extract integer constants (`i32`/`u32`/`i64`/`u64`) and enum values from winmd `Field`/`Constant` tables via optional `[constants]` and `[enums]` sections in `translation-config.toml` (omitted = 100% backwards-compatible; emitted sorted as `pub const <NAME> : Int32/UInt32/Int64/UInt64 = <val>`)
- ImplMap DLL names
- Resolve every named signature type through winmd **TypeDef metadata** (WIR5), never through its spelling: enums → underlying integer, `[NativeTypedef]` single-field `Value` structs → the field type (`PSTR` → `ptr u1`, `HANDLE` → `ptr void`/`isize`, `BOOL` → `i4`, `LPARAM` → `isize`), delegates (`MulticastDelegate`) → `fnptr`; the typedef name rides along in `TypeIr.name`. Pointer-ness comes only from `ELEMENT_TYPE_PTR` / `BYREF` (no `P*`/`LP*` heuristic)
- Param flags from the winmd `Param` table (`In`/`Out`/`Optional`) plus `[Reserved]` (CustomAttribute) in `ParamIr.flags`
- `[Optional]` / `[Reserved]` pointers, strings, `void*`, `*_ATTRIBUTES` and `OVERLAPPED*` as `UInt64` (`0` = NULL) + `Win32Runtime.cstr_ptr` / `bytes_ptr`
- Other (non-optional) out-struct pointers as `#borrow Bytes` + `SIZEOF_*`; `[raw_ptr]` / `[raw_ptr_types]` switch selected ones to raw `UInt64` addresses (see "Raw struct pointers" below)
- Small by-value POD structs (`COORD`→`Int32`, `SMALL_RECT`/`POINT`→`Int64`) + `Win32Runtime.coord_pack` / `small_rect_pack` / `point_pack`
- Param names from winmd Param table / RDL (`lpBuffer`, not `arg0`; empty → `arg{i}`)
- Struct sizes (`SIZEOF_*`) and x64 field offsets (`OFF_<STRUCT>_<FIELD> : Int`) for structs in the package's type closure (handles sequential layout with exact nested-struct alignment, `ClassLayout.PackingSize`, explicit `FieldLayout` offsets, `MulticastDelegate` function-pointer fields like `WNDPROC`, and `ELEMENT_TYPE_ARRAY` fixed inline arrays; skips single-field `[NativeTypedef]` `Value` wrappers)
- COM interface auto-projection via optional `[interfaces]` in `translation-config.toml` (`names = ["IUnknown", "IDXGIObject", "IDXGIFactory", ...]` or `IFoo = true`; omitted = 100% backwards-compatible with no `@Win32Runtime` reference):
  - Extracts `[Guid(...)]` `CustomAttribute` → `pub fn iid_<snake>() -> @Win32Runtime.Guid`
  - Walks `InterfaceImpl` inheritance chain to compute exact 0-based vtable slot indices (`0=QueryInterface`, `1=AddRef`, `2=Release`, `3+=derived`)
  - Emits zero-box tuple-struct `pub struct <InterfaceName>(@Win32Runtime.ComPtr)` (the pointer is reached only through `as_com_ptr` / `raw_ptr`, plus `@Win32Runtime.AsComPtr::{tap}` when `tap` does not collide) with documented `from_com_ptr`, `from_raw`, `as_com_ptr`, `raw_ptr`, `release`, and vtable dispatch methods via `self.0.call0..call12(slot, ...)` for integer-only methods with 32-bit (or ignored) returns, and via the float-capable `self.0.callf_i64/f32/f64(slot, a0..a5, fp_mask)` (≤ 6 args) / `callf12_i64/f32/f64(slot, a0..a11, fp_mask)` (7..12 args) for methods with `r4`/`r8` params or `r4`/`r8`/64-bit/pointer returns; by-value struct params/returns are projected as `Bytes` (see "By-value structs"); methods with > 12 args or by-value structs of unknown size are skipped with a comment
- `[rename]` in `translation-config.toml` (`EnumWindows = "enum_windows_sys"`): Win32 API name → emitted Sys extern name, so a hand-written Typed wrapper can own the natural snake_case name without a private raw extern (Winuser `enum_windows` / `enum_child_windows` wrap `enum_windows_sys` / `enum_child_windows_sys`)
- `[nogil]` in `translation-config.toml` (`WaitForSingleObject = true`): blocking APIs bind a generated GIL-releasing trampoline instead of the DLL export (see "GIL-releasing externs" below)
- `SIZEOF_*` / `OFF_*` cover structs referenced by flat **and** COM signatures (by value or under a pointer), plus opt-in `[struct_layouts]` names and a bounded `[struct_closure] depth` through struct fields (see "Nested struct layouts" below)
- emit-stamp (`EMIT_SCHEMA=30`) + WIR5 cache (`IR_CACHE_SCHEMA=wir9`, magic `WIR5`, schema `mbtwin-ir5`; carries methods with per-param flags, `struct_sizes`, `constants`, `struct_offsets`, `interfaces`, then trailing `doc_urls` and the `SetLastError` API set)
- `--with-deps` via `[required-crates]`

## Cannot (leave skipped)

- COM methods with > 12 args, by-value structs whose size is not in the struct table (COM: skipped; flat: `Int32` fallback with a `size unknown` comment), and automatic `Result` / `ComPtr` out-param wrapping per COM method
- Non-integer constants (`R4`/`R8`/`String` blobs in `Constant` table)
- Bitfields, `va_list`, true MSVC `#pragma pack` edge cases without ClassLayout, and multi-architecture duplicate TypeDefs with differing x86/x64 layouts (first matching TypeDef is used)
- x86 stdcall / ARM64EC (x64 only for now)

## Not yet

- ~~Parallel `-j` generate waves~~ **done** (`win32-build.sh generate -j N`)
- ~~Direct C→WIR2~~ **done** (`win32_winmd_ir_wir`; JSON only on WIR decode failure)
- ~~Automatic `required-crates` inference~~ **done** (`--print-deps` / `_cache/deps/*.required.txt`; `--with-inferred-deps` merges into generate closure; does not rewrite toml)
- **Full automatic** typed `Result` / `HRESULT` mapping in the emitter (COM ownership, generated `Result` wrappers per method — still ahead). Manual helpers exist: `@Win32Runtime.result_from_bool` / `result_from_handle` / `result_from_hresult` / `fail_last` / `Win32Error`
- ~~winmd MethodDef dedup / ImplMap preference~~ **done** (`winmd_ir.c`: one row per name, prefer non-empty ImplMap; early-stop only when every allowlist name has an ImplMap row)

## Done (typed layer start)

- `Win32Runtime` last-error helpers: `get_last_error` / `set_last_error` / `check_bool` / `expect_bool` (wrap `@Errhandlingapi`; non-Windows stubs remember `SetLastError` for `moon check` / tests)
- `Win32Runtime` manual `Result` API: `Win32Error`, `result_from_bool`, `result_from_handle` (`0` / `@Foundation.INVALID_HANDLE_VALUE` → `Err`), `fail_last`, `result_from_hresult`
- `Foundation` documented typedef aliases (`HANDLE` / `DWORD` / `BOOL` / `WIN32_ERROR` / `HRESULT`) + `INVALID_HANDLE_VALUE` + `GENERIC_*` access masks

## Emit ABI cheat sheet

Mapping is by resolved **kind** (see "Can"); names below are examples.

| Metadata (resolved kind) | MoonBit |
| --- | --- |
| `u1`/`i1` (BYTE, BOOLEAN, CHAR) | `Byte` |
| `u2` / `i2` (WORD, WCHAR / SHORT) | `UInt16` / `Int16` |
| `u4` (DWORD, enums such as `PROCESS_CREATION_FLAGS`, `WIN32_ERROR`) | `UInt32` |
| `i4` (BOOL, HRESULT, NTSTATUS, `int` enums) | `Int32` |
| `u8` / `i8` | `UInt64` / `Int64` |
| `r4` / `r8` (FLOAT / DOUBLE) | `Float` / `Double` (flat externs and COM via `callf_*`) |
| `usize` (WPARAM, SIZE_T, UINT_PTR) | `UInt64` |
| `isize` named LPARAM / LRESULT / LONG_PTR / INT_PTR / SSIZE_T, or bare `nint` | `Int64` |
| other `isize` typedefs (handles: HWND, HKEY, … when `nint`-backed) | `UInt64` |
| `fnptr` (delegates: WNDPROC, WNDENUMPROC, LPTHREAD_START_ROUTINE) | `UInt64` code address |
| `class` (COM interface pointer) | `UInt64` |
| `ptr` return | `UInt64` |
| `ptr` param: `[Optional]`/`[Reserved]`, `u1`/`u2`/`void`/`fnptr` target (PSTR, PWSTR, PVOID, HANDLE-as-`void*`), `*_ATTRIBUTES`, `OVERLAPPED*` | `UInt64` addr (0=NULL) |
| other `ptr` param (`*SYSTEM_INFO` / `*DWORD` / `HANDLE*` out) | `#borrow Bytes` |
| by-value struct, size 1/2/4/8 (flat) | `Byte`/`UInt16`/`UInt32`/`UInt64` raw LE bits (`@Win32Runtime.struct_arg(bytes, n)` / `struct_from_bits(v, n)`) |
| by-value struct, other size (flat param) | `#borrow Bytes` (pointer to the caller's copy; the callee may modify it) |
| by-value struct, other size (flat return) | leading `ret_buf : Bytes` hidden return pointer; returns its address (`UInt64`) |
| by-value struct (COM param / return) | `Bytes` (see "By-value structs") |
| by-value struct of unknown size (flat) | `Int32` fallback + `size unknown` comment (do not rely on it) |

`ptr` notes in the emitted comments say `addr; optional, 0=NULL` / `addr; reserved, pass 0`
when the winmd marks the param, and `callback NAME (code address)` for delegates.

### COM float trampolines

`ComPtr::callf_i64/f32/f64(slot, a0..a5, fp_mask)` and `callf12_*(slot, a0..a11, fp_mask)` (`Win32Runtime/runtime.c`): `a_i` are raw
argument bits (`@Win32Runtime.f32_arg` / `f64_arg`), bit `i` of `fp_mask` marks a FP arg.
MSVC x64 assigns registers by position (RCX=this, RDX|XMM1, R8|XMM2, R9|XMM3, then 8-byte
stack slots), so the trampoline dispatches over the 8 int/double combinations of `a0..a2`
and passes `a3..` as raw stack bits (a hidden struct return pointer counts as an argument
position); SysV / AAPCS64 hosts (mock tests) pack integer and FP args into their separate
register files (`callf12_*`: at most 8 FP args there). Integer-only methods with 7..12 args
use `call7..call12`.
| **by-value** `COORD` (2×`SHORT`) | `Int32` — low16=X, high16=Y; `@Win32Runtime.coord_pack` / `coord_x` / `coord_y` |
| **by-value** `SMALL_RECT` (4×`SHORT`) | `Int64` — LE `Left,Top,Right,Bottom`; `@Win32Runtime.small_rect_pack` |
| **by-value** `POINT` (2×`LONG`) | `Int64` — low32=x, high32=y; `@Win32Runtime.point_pack` |

### Small struct by-value (MSVC x64)

MSVC x64 passes/returns POD structs of size 1/2/4/8 in one integer register.
Emit maps the known console/GDI cases above to `Int32`/`Int64` with **little-endian
field order** (identical bit pattern to the in-memory struct). Pointer-to-struct
params are unchanged (`#borrow Bytes` + `SIZEOF_*`).

Other by-value structs follow the generic rules below.

### By-value structs (MSVC x64)

| Case | ABI | Projection |
| --- | --- | --- |
| param, size 1/2/4/8 | one integer register / stack slot holding the raw LE bytes (also for `FLOAT` fields) | flat: `Byte`/`UInt16`/`UInt32`/`UInt64`; COM: `Bytes` → `@Win32Runtime.struct_arg(b, n)` |
| param, other size | pointer to a caller-owned copy (callee may write it) | flat: `#borrow Bytes`; COM: `Bytes` → `struct_copy` + `bytes_ptr` + `keep_alive` |
| flat return, size 1/2/4/8 | `RAX` | integer of that size (`struct_from_bits`) |
| flat return, other size | hidden pointer as **1st** arg, `RAX` = that pointer | extra leading `ret_buf : Bytes`, returns `UInt64` |
| COM return (any size) | C++ member functions always use a hidden pointer as the **2nd** arg (after `this`) | method returns `Bytes` (`struct_alloc(SIZEOF)`) |

The hand-mapped `COORD` / `SMALL_RECT` / `POINT` params keep their packed
`Int32`/`Int64` projection. Validated on Windows by `examples/com_abi_smoke`
(`ID2D1RenderTarget::GetSize` / `GetPixelSize` / `GetPixelFormat`,
`CreateBitmap(D2D_SIZE_U)`, `DrawLine(D2D_POINT_2F × 2)`, flat
`D2D1MakeRotateMatrix(D2D_POINT_2F)`, 8-arg `IDWriteFactory::CreateTextFormat`,
7-arg `ID2D1RenderTarget::DrawText`).

Bump `IR_CACHE_SCHEMA` / `EMIT_SCHEMA` when layouts change.

### GIL-releasing externs (`[nogil]`)

After the first `@Win32Runtime.spawn_thread` / thread-pool object the calling
thread holds the MoonBit GIL; workers only run MoonBit while it is parked in a
call that releases it. A plain Sys extern that blocks (`WaitForSingleObject`,
`recv`, `GetMessageW`, …) would deadlock against them, so blocking APIs are
listed per package:

```toml
[nogil]
WaitForSingleObject = true
```

For each listed method (must also be in `[allowlist]`; unknown names abort
generate):

- The MoonBit extern keeps its name and signature but binds
  `win32_nogil_<Pkg>_<Name>` (package-qualified, so two packages can list the
  same API) and gets a `// nogil:` note. Typed code calling it needs no change.
- `generated/<Pkg>/nogil.generated.c` (+ `<Pkg>/nogil.generated.c` symlink)
  defines the trampoline: `win32_gil_release()` → real call →
  `err = GetLastError()` → `win32_gil_restore(tok)` → `SetLastError(err)`
  (also preserves `WSAGetLastError`, which shares the slot). The real export is
  re-declared with ABI-level C types mirroring the MoonBit extern exactly
  (`UInt64`→`uint64_t`, borrowed `Bytes`→`uint8_t *`, hidden by-value
  return pointer first, …), so no SDK headers are included and no prototypes
  clash. The body is `#ifdef _WIN32`; host builds compile an empty unit.
- Win32Tools never edits `moon.pkg`; it checks it and aborts unless the
  package has `"native-stub": [ …, "nogil.generated.c" ]` and imports
  `opraying/win32/Win32Runtime` (which defines `win32_gil_release/restore`).
- Borrowed `Bytes` / pinned buffers stay valid while other threads run: the
  caller's frame still owns them and MoonBit never moves objects.
- Release is a no-op before any thread exists, so single-threaded callers pay
  only two extra calls.

Applied (wave 8): Synchapi `Sleep`, `SleepEx`, `WaitForSingleObject(Ex)`,
`WaitForMultipleObjects(Ex)`; Ioapiset `GetQueuedCompletionStatus(Ex)`;
Fileapi `ReadFile`, `WriteFile`; Namedpipeapi `ConnectNamedPipe`; Winsock2
`accept`, `connect`, `recv`, `recvfrom`, `select`, `send`, `sendto`;
Winhttp `WinHttpSendRequest`, `WinHttpReceiveResponse`,
`WinHttpQueryDataAvailable`, `WinHttpReadData`; Winuser `GetMessageW`,
`MsgWaitForMultipleObjects(Ex)`, `WaitMessage`. Synchapi's hand-written
Windows wait stubs (`synch_gil.c`) were replaced by these (only the host
`sleep_ms` fallback remains); Winuser `run_message_loop` uses the generated
`get_message_w`. `examples/nogil_smoke` blocks in the generated
`wait_for_single_object` / `recv` while a `spawn_thread` worker signals /
sends.

### Raw struct pointers (`[raw_ptr]`, `[raw_ptr_types]`)

A non-optional `*STRUCT` param is emitted as a `#borrow Bytes` buffer (the
callee reads/writes a caller copy). That is wrong for APIs that need the
**original** pointer of a struct the system allocated, e.g. every
`PCCERT_CONTEXT` reader: crypt32 keeps the property list in hidden memory
next to the `CERT_CONTEXT` returned by `CertEnumCertificatesInStore`, so a
copied struct fails. (A second hand-written extern bound to the same DLL symbol
is a moonc link-time collision, which is why Wincrypt once needed a C shim.)

```toml
[raw_ptr_types]          # type-wide: every non-optional *CERT_CONTEXT param
CERT_CONTEXT = true

[raw_ptr]                # per API: param names (winmd `pCertContext` or snake `p_cert_context`)
CertGetCertificateContextProperty = ["pcbData"]
```

- Matching params become `UInt64` (no `#borrow`) with a
  `// p: *T (raw addr; [raw_ptr]: …)` note; the `[nogil]` trampoline uses the
  same `method_sig`, so it agrees (`uint64_t`). Returns of struct pointers and
  `[Optional]` pointers are already `UInt64`.
- Flat externs only (COM vtable methods already pass every pointer as `UInt64`).
- Generate aborts if a `[raw_ptr]` entry names no pointer param of an emitted
  method, or a `[raw_ptr_types]` struct is used by no pointer param (typo guard).
- Typed code passing a MoonBit buffer through a raw param must pin it
  (`bytes_ptr` + `defer keep_alive(buf)`).

Applied: Wincrypt `CERT_CONTEXT` (`CertGetNameStringW`,
`CertGetCertificateContextProperty`; `cert_shim.c` deleted).

### Nested struct layouts (`[struct_layouts]`, `[struct_closure]`)

`SIZEOF_*` / `OFF_*` are scoped to structs in signatures. Structs only
reachable through another struct (`CERT_CONTEXT.pCertInfo` → `CERT_INFO`)
are opt-in, so default output of every other package is unchanged:

```toml
[struct_layouts]         # explicit extra roots (no signature needed)
CERT_INFO = true

[struct_closure]         # follow struct fields N levels from every signature/layout struct
depth = 1
```

- `winmd_ir.c` (`expand_struct_closure`, both WIR and JSON paths) marks the
  extra TypeDefs before size/offset selection: instance fields that are a
  struct by value, behind `PTR` (any depth), or a fixed `ARRAY` element.
  Enums, classes/delegates and `[NativeTypedef]` `Value` wrappers are not
  followed; compiler-generated nested types (`_Anonymous_e__Union`) are walked
  through without consuming depth and never emitted. Depth is capped at 8.
- Emit then scopes `SIZEOF_*`/`OFF_*` to every struct that has offsets in the
  IR (= signature structs ∪ layouts ∪ closure) plus `[struct_layouts]` names.
- The IR cache key includes the layouts and depth (only when set).
- Known gap: structs containing `System.Guid` (`CERT_CHAIN_CONTEXT`) have no
  winmd size (Guid is a TypeRef to mscorlib) and are skipped as before.

Applied: Wincrypt `depth = 1` (`CERT_INFO`, `CRL_INFO`, `CTL_INFO`,
`CERT_SIMPLE_CHAIN`, `CERT_TRUST_STATUS`).

### Idiomatic wrappers (`[typed]`)

`[typed]` lists allowlisted APIs that get, next to the raw Sys extern, a
generated idiomatic wrapper whose signature comes from winmd metadata
(`Win32Tools/typed.mbt`; IR `wir9` carries ImplMap `SupportsLastError` and the
`[NativeArrayInfo]` / `[MemorySize]` param flag `PARAM_FLAG_ARRAY`):

| Metadata | Wrapper |
|---|---|
| `[In] PWSTR` | `String` (`name? : String` when `[Optional]`), via `to_wide_cstr` + `keep_alive` |
| `[In] PSTR` on an API with no `W` twin (`GetProcAddress`) | `String` as UTF-8; `*A` / W-twinned APIs are rejected |
| `BOOL` in | `Bool` |
| `[Reserved]` | dropped (passes 0) |
| other `[Optional]` pointer, `*flags` integer | labelled optional, default 0 |
| `[Out]` scalar / handle pointer (`DWORD*`, `PHKEY`, `LARGE_INTEGER*`) | returned (up to 6, as a tuple) |
| `[Out] PWSTR` / `PSTR` buffer, `[Out]` pointer with `[NativeArrayInfo]` / `[MemorySize]` | caller-sized `FixedArray[Byte]` (`name? : FixedArray[Byte]` when `[Optional]`; `@Win32Runtime.wide_buffer(units)` makes one, `from_wide_fixed` / `from_cstr_fixed` decode it), kept alive with `keep_alive_fixed(_opt)`; never decoded as a scalar. Optional out-scalar scratch is a `FixedArray` too. The Sys externs keep `UInt64` / `Bytes`. |
| `BOOL` / `BOOLEAN` / `H*` / pointer return + `SetLastError` | `raise Win32Failure` (`check_win32_bool` / `check_win32_handle`, or `@Win32Runtime.OwnedHandle::from_raw_checked` when `[RAIIFree("CloseHandle")]` applies without `[DoNotRelease]`) |
| `HANDLE` in-param with `[RAIIFree("CloseHandle")]` | `@Win32Runtime.OwnedHandle` (`@Win32Runtime.OwnedHandle?` if `[Optional]`; `CloseHandle` calls `unwrap_win32(object.close())`) |
| `HRESULT` / `WIN32_ERROR` / `NTSTATUS` / `CONFIGRET` | `raise Win32Failure` (`check_hresult` / `check_win32_error` / `check_ntstatus` / `check_configret`) |
| `BOOL` without `SetLastError` | `Bool`; with `[Out]` values: `T?` (`Some` when `TRUE`) |
| any other value with `[Out]` values | `(ret, outs…)` |

Names: `FooW` → `foo` (raw `foo_w` unchanged). A non-suffixed API keeps its
snake name and its raw extern moves to `<name>_sys` (the `[rename]`
convention); when the stripped name is another API's raw name (`Module32FirstW`
vs the ANSI `Module32First`) the wrapper keeps `_w`. `Api = "name"` picks an
explicit name. Positional parameters come first, labelled optional ones last
(the raw call order is unchanged). Parameter names drop Hungarian prefixes
(`lpsz_`, `sz_`, `pwz_`, `dw_`, `p_`, `h_`, …; `h_wnd` → `hwnd`, `w_param` kept)
unless that yields a keyword or a duplicate. Every wrapper has a non-Windows twin raising
`ERROR_CALL_NOT_IMPLEMENTED` (or returning a zero value when it cannot fail).
Unprojectable entries and name collisions stop the generator. Hand-written
`try_*` / `Result` / `path_z : Bytes` helpers that the wrappers supersede are
`#deprecated("use `name`")` for one release. `EMIT_SCHEMA` is 30 (`IR_CACHE_SCHEMA` is `wir12`).

### Minimum OS (`windows-target.toml`, `[since]`)

`method_since` = package `[since] Api = <build>` override, else winmd
`[SupportedOSPlatform]` (`windows10.0.N` → N; pre-Win10 → 0). APIs with a build
above `min_build` (`lazy_methods`) are emitted by `emit_lazy_method`: a `pub fn`
with the extern's name that raises `RequiresWindows` when
`lazy_<fn>_ready()` (generated `lazy.generated.c`, `win32_lazy_resolve`) finds
no export, then calls the trampoline; `[nogil]` lazies release the GIL in the
trampoline. The package `moon.pkg` must list `lazy.generated.c` as a
`native-stub` and import `Win32Runtime` (generate fails with the exact fix otherwise). Above-floor exports also get `<name>_available() -> Bool` twins and a `/// Since: ... (floor build N); older systems raise Win32Failure (is_unavailable()).` doc line. Typed wrappers over a lazy Sys fn raise and carry `<name>_available() -> Bool`. WinRT: `RtTypeDef.contract` / `contract_ver` from `[ContractVersion]`; `contract_above_floor` types get a `require_api_contract` guard in `query`, `_new`, and factory / statics accessors, plus `<name>_available() -> Bool` twins (`query_available()`, `foo_new_available()`, `foo_<factory>_available()`).

### API docs

`docs.mbt` looks names up in `_cache/win32-docs.tsv` (`Name`, `IFoo`,
`IFoo.Method`) and `_cache/winrt-docs.tsv` (`T:` / `M:` / `P:` / `E:` / `F:`
keys, interface → runtime class fallback) through the C binary search in
`winmd_ir.c` (`win32_docs_lookup`). Lookups are off unless `generate` called
`enable_docs()`, so unit tests do not depend on `_cache/`. The table
fingerprints are part of the Win32 and WinRT emit stamps.

### Cache-state determinism

Output must not depend on `_cache/` state. IR builders copy the
`[struct_sizes]` config map (`copy_struct_sizes`): it doubles as emit's
`explicit_sizes`, and aliasing it once leaked every winmd ClassLayout size into
~180 packages on an IR-cache miss only. `scripts/check-gen-cache.sh [Pkg …]`
generates with the IR cache off, cold and warm (no emit stamp) and diffs.

## WinRT projection (`[winrt]`)

GUID literals are emitted as `winrt_guid(d1, d2, d3, d4)` integers (never a
string parsed per call); `@Win32Runtime.winrt_parameterized_iid` memoizes
pinterface IIDs. Bump `WINRT_EMIT_SCHEMA` (now 27) on emitter changes. Every WinRT interface wrapper also implements `@Win32Runtime.AsComPtr` (`pub extend ... with @Win32Runtime.AsComPtr::{tap}` unless `tap` collides), `@Win32Runtime.IsComInterface`, and `@Win32Runtime.ComInterface`, and exposes `pub fn[T : @Win32Runtime.AsComPtr] IFoo::cast(x : T) -> IFoo?` (`E_NOINTERFACE` → `None`).

`winrt_ir.c` (self-contained ECMA-335 reader; every table sized) reads
`_cache/Windows.winmd` → JSON; `winrt.mbt` parses it (`RtUnit`) and emits
`generated/<Pkg>/winrt.generated.mbt`. The Win32 path (`winmd_ir.c`, WIR cache)
is untouched.

**Closure:** requested types (short = in `namespace`, or full names) + each
runtime class's default / `[Activatable(factory)]` / `[Static]` interfaces +
same-namespace enums referenced by emitted methods.

**Emit per interface** (non-generic, `[Guid]`): `pub struct IFoo(@Win32Runtime.ComPtr)`,
`IFoo::iid()`, `from_com` (adopt), `query` (QI, new ref), `as_com`, `release`,
and one method per vtable slot. Other packages reach the pointer only through
`as_com()` (wrapper arguments are passed as `arg.as_com().raw()`). Slot = 6 + declaration index (WinRT interfaces
never inherit vtables; slots 0–5 are IUnknown + IInspectable). Names:
`[SpecialName] get_X` → `x`, `put_X` → `set_x`, `add_X`/`remove_X` → `add_x`/`remove_x`,
`[Overload("N")]` → snake(N) (a method whose metadata name is unique in the interface keeps it: `GetFilesAsyncOverloadDefaultOptionsStartAndCount` → `get_files_async`); collisions with the helpers get `_`.

**Overload families** (same metadata name, each overload's parameters a strict
prefix-extension of the previous one with the same types and the same return
type, no array / byref params) become one public method: shared parameters
positional, the extras labelled optional (`rename_async(desired_name, option? : NameCollisionOption)`).
The overloads stay as private `<name>_slot<N>`; the dispatcher matches on which
optionals are given and raises `E_INVALIDARG` for a combination no overload has.

| WinRT | MoonBit | ABI |
| --- | --- | --- |
| `String` (HSTRING) | `String` | in: `HString::from_string` + `defer delete`; out: adopt + delete |
| Boolean / UInt8 / Int16 / UInt16 / Char16 / Int32 / UInt32 / Int64 / UInt64 | `Bool` / `Byte` / `Int` / `UInt16` / `UInt16` / `Int` / `UInt` / `Int64` / `UInt64` | integer register |
| Single / Double | `Float` / `Double` | `callf_i64` / `callf12_i64` with `fp_mask` |
| enum (Int32) | generated `pub(all) enum Foo { A; B; Unrecognized(Int) }` with `to_int` / `from_int` / `name` / `Show`, `Eq` + `Hash` + `Debug`; `pub const FOO_A : Int` kept for `Int` interop | integer |
| `[Flags]` enum (UInt32) | generated `pub(all) struct Foo(UInt)` with `Foo::a()` per member, `bits` / `from_bits` / `contains` / `is_empty`, `\|` / `&`, `Show` (`"ReadOnly \| Archive"`, unknown bits `0x…`); `pub const FOO_A : UInt` kept | integer |
| async (`IAsyncAction`, `IAsyncOperation<T>`) result | `@Win32Runtime.AsyncOperation[T]` (`Unit` for actions); see below | `put_Completed` / `GetResults` at slots 6 / 8 |
| `IAsyncOperationWithProgress<T, P>` / `IAsyncActionWithProgress<P>`, P an integer (`UInt32` / `UInt64` / `Int32` / `Int64`) | `@Win32Runtime.AsyncOperationWithProgress[T, P]` (other P: `AsyncOperation[T]`, progress not exposed) | `put_Progress` / `put_Completed` / `GetResults` at slots 6 / 8 / 10; the progress value is the handler's second integer argument |
| 1-field primitive struct (DateTime, TimeSpan, EventRegistrationToken) | that primitive | same register class |
| `Guid` | `@Win32Runtime.Guid` | in: pointer to a pinned 16-byte copy (x64: > 8 bytes); out / retval: 16-byte buffer |
| multi-field plain-data struct (Point, Size, Rect, …) | generated `pub(all) struct` (natural x64 layout, `Eq` + `Debug`, `Hash` when no `Float`/nested-struct field; the package's `moon.pkg` must import `moonbitlang/core/debug`) | in: size 1/2/4/8 → raw bits in an integer register (`struct_arg_fixed`, even for float fields), else pointer to a pinned `FixedArray` copy; out: size-byte buffer |
| `[in] ref T` (plain data) | `T` | pointer to a pinned copy |
| pass-array `T[]` | `Array[T]` (`Bytes` for UInt8) | `UInt32 length, T*` (packed copy; HSTRING elements created + deleted) |
| fill-array `[out] T[]` | `Array[T]` (`Array[T?]` for interfaces), overwritten in place; its length is the capacity | `UInt32 capacity, T*` |
| receive-array `[out] T[]&` / `T[]` return | `Array[T]` (`Bytes` for UInt8, `Array[T?]` for interfaces) | `UInt32*, T**`; elements adopted, buffer `CoTaskMemFree`d (ole32.lib in link.json) |
| interface / runtime class in package | wrapper (`IFoo` / class default interface) | `ptr.raw()`; out: adopt |
| configured generic instance (`[winrt] generics`) | its wrapper (`IVector_String`, …) | same |
| other interface / Object / delegate / generic instance | `@Win32Runtime.ComPtr` | |

Scalar, GUID and struct out params / retvals and fill arrays are decoded
straight from the `FixedArray[Byte]` out buffer (`read_*_le_fixed`,
`winrt_guid_at_fixed`, `winrt_read_<struct>_fixed`; no per-call
`Bytes::from_array`); pinned `[in]`
copies and pass-arrays are `FixedArray`s kept alive with `keep_alive_fixed`.
`IVector<T>` / `IVectorView<T>` instances also get `to_array()` and `iter()`
(snapshot over `Size()` + `GetAt(i)`).

Out params + return value → result (tuple when several), except the WinRT
"Try" convention: `TryX(…, out T) -> Boolean` and `IndexOf(v, out UInt32) -> Boolean`
return `T?` (`None` when the flag is false; an interface out is adopted first, so
nothing leaks). **Null interfaces
(rule):** interface-typed `[out]` params (e.g. `TryParse(…, out JsonObject)`)
and `[propget]` results (`get_X` properties: `Completed`, `FileTypeFilter`,
`QueryParsed`, …) are `T?` (null → `None`); every other interface result
(method retvals: factories, `GetAt`, `GetResults`, async starters) raises
`E_POINTER` on null. Array elements of interface type are always `T?`. Structs holding strings or references are not
projected (`// skipped … unsupported …: struct …`).

Generic-instance results also get `<method>_result_iid()` (`winrt_parameterized_iid` over the
metadata signature) and, for `IAsyncOperation<T>`, `IAsyncOperationWithProgress<T, P>`,
`IAsyncActionWithProgress<P>` and `IAsyncAction`, `<method>_completed_handler_iid()`
(kept for the deprecated `@WinRT.await_async`).

**Async:** `AsyncOperation[T]` (`Win32Runtime/winrt_async.mbt`) owns the
operation pointer: `wait(timeout_ms?)` (native completion handler + kernel
event, GIL released), `wait_poll(timeout_ms?)`, `on_completed(cb)` (a
`WinRtDelegate`; `cb` gets `Result[T, Win32Failure]` on the completing thread
under the GIL, the delegate is closed first), `status` (`AsyncStatus`), `id`,
`error_code`, `cancel`, `get_results`, `release` (idempotent; drops a pending
callback). Errors raise `HResultError`: the operation's `ErrorCode`,
`E_ASYNC_CANCELED` (`0x800704C7`) when canceled, `E_ASYNC_TIMEOUT`
(`0x800705B4`) when the wait times out (the operation is canceled first).
`live_winrt_async_handlers()` / `live_winrt_delegates()` count leaks; a fake
`IAsyncOperation` in `winrt_async.c` drives the host unit tests.
`AsyncOperationWithProgress[T, P]` adds `on_progress(cb)` (a `WinRtDelegate`,
like `on_completed`) and `attach_progress_waker` (native, GIL-free; used by
`@Win32Async`); one progress consumer per operation.

**Awaiting from `moonbitlang/core/async`** (`@Win32Runtime.wait_async` / `@Win32Runtime.wait_async_with_progress`; `Win32Async` is a `#deprecated` shim): generated WinRT `*_async` methods emit an `async fn -> T` (optional `on_progress?` for `*WithProgress`) wrapping `*_op` (`AsyncOperation` / `AsyncOperationWithProgress`). The completion (and progress) handler is native and never enters MoonBit: it writes one byte to a private OS pipe (`AsyncWaker`) that the task reads through `@raw_fd.RawFdStream`, so the event loop never needs the GIL and other tasks keep running. Cancelling the task (`with_timeout`, a failing sibling in a task group) calls `IAsyncInfo::Cancel` before the cancellation propagates; closing the waker drops late signals. Progress runs on the awaiting task, coalesced to the newest report. Calling `*_op` directly still requires `release()` on the returned operation; `*_async` releases it with `defer`. `live_winrt_async_wakers()` counts leaks; WinRT may release a cancelled operation's handlers (and their waker refs) a few ms after `Cancel`.

**Cross-namespace types (`[winrt] deps`):** `deps = ["Windows_Foundation", "Windows_Storage_Streams"]`
lists packages whose `translation-config.toml` `types` this package may
reference: their enums become `@Pkg.Enum` (typed, not `Int`), their interfaces
`@Pkg.IFoo`, their runtime classes `@Pkg.<default interface>`. The dep configs
are part of the emit stamp; the package's `moon.pkg` must import the deps.

**Runtime classes:** `FOO_CLASS`, `FOO_SIG`,
`foo_default_iid()`, `foo_new()` (RoActivateInstance → QI default),
`foo_<factory|statics>()` (RoGetActivationFactory).

**Generic instantiations:**

```toml
[winrt]
generics = [
  "Windows.Foundation.IAsyncOperation`1<Windows.Storage.StorageFolder>",
  "Windows.Foundation.Collections.IVector`1<String>",
]
```

Arguments: WinRT builtins (`String Object Guid Boolean UInt8 Int16 UInt16 Char16
Int32 UInt32 Int64 UInt64 Single Double`), full type names (resolved by the
reader as `=Full.Name` refs, not emitted), or nested instantiations. Each entry
emits a wrapper named `<Def>_<Arg>…` (`IVector_String`,
`IAsyncOperation_StorageFolder`) with `iid()` = `winrt_parameterized_iid(def IID,
[arg sigs])`, `completed_handler_iid()` for async definitions, and every method of
the definition with `T` substituted (nested instances get recomputed signatures).
Any method in the package returning/taking that exact instance (matched by WinRT
signature) uses the wrapper; unconfigured instances stay `ComPtr`. Unresolvable
entries are emitted as a `// generic instantiation …: unresolved` comment.

**Implementing interfaces in MoonBit (`[winrt] implement`):**
`implement = ["IStringable", "IIterable_String"]` (wrapper names; generic
instances included) adds `pub(all) struct <Wrapper>Impl` (one closure per
implementable method, named like the client method) and
`<Wrapper>::implement(impl_) -> @Win32Runtime.ComObject`. The object is the
generic `com_object.c` type: one shared vtable of 64 thunks after
QueryInterface / AddRef / Release, a built-in IInspectable (GetIids,
GetRuntimeClassName = the interface name, GetTrustLevel), QI for the IID,
IUnknown, IInspectable and IAgileObject; each thunk forwards (method index, six
integer argument slots) under the GIL to the object's closure table (looked up
by slot id, never a raw MoonBit pointer). Supported per method: integer / bool /
enum / `[Flags]` / string / interface parameters (interfaces borrowed for the
call; async results and unconfigured generic instances are `ComPtr`) and one
such retval (strings and interfaces handed to the caller), at most
six slots; anything else (floats, structs, arrays, extra `[out]`s) answers
`E_NOTIMPL`. A raised `HResultError(hr)` becomes the returned HRESULT.
`ComObject::close()` detaches the closures (calls then fail with
`RO_E_CLOSED`, the GIL source is released); `into_com()` instead hands the
reference to COM and unregisters the closures on the final Release (for objects
returned from methods, e.g. `IIterable::First`). Counters:
`live_com_objects()`, `live_com_object_handlers()`. `@WinRT.string_iterable`
is the hand-written `IIterable<String>` built on it (`examples/winrt_impl_smoke`:
Calendar iterates it).

**Not yet:** structs with string / reference fields, by-ref in params of
non-plain-data types, composable/derived classes, events beyond raw
`add_x`/`remove_x` (delegates are `ComPtr`). Example:
`examples/winrt_gen_smoke`. Tests: `winrt_wbtest.mbt` (JSON fixtures always; real
winmd when present).

## WIN-02 External .winmd Audit (`D3d12` / `WebView2`)

Audited on 2026-11-23 against `_cache/Windows.Win32.winmd` and local dependency caches:

- **`D3d12`**: `_cache/Windows.Win32.winmd` includes only 39 `ID3D12*` interop/video types (`ID3D12Device`, `ID3D12CommandQueue`, `ID3D12Resource`, `ID3D12Fence`, `ID3D12Video*`) and **0** `D3D12*` DLL exports (`D3D12CreateDevice`, `D3D12GetDebugInterface`, `D3D12SerializeRootSignature`, `d3d12.dll` are all absent), and lacks core graphics interfaces such as `ID3D12GraphicsCommandList`, `ID3D12PipelineState`, `ID3D12RootSignature`, and `ID3D12DescriptorHeap`.
  - **Wave 22 typed lazy package**: `D3d12/` (`D3d12/d3d12.mbt`, `D3d12/d3d12_stub.c`) now provides lazy-loaded `d3d12.dll` entry points (`d3d12_available`, `create_device`, `get_debug_interface`, `serialize_root_signature`) with zero static `d3d12.lib` dependency plus typed COM wrappers for `ID3D12Device`, `ID3D12CommandQueue`, `ID3D12CommandAllocator`, `ID3D12GraphicsCommandList`, `ID3D12Resource`, `ID3D12DescriptorHeap`, `ID3D12Fence`, `ID3D12PipelineState`, `ID3D12RootSignature`, `ID3D12Debug`, and `ID3DBlob` (including x64 hidden-`RetVal` ABI helpers).
  - Full auto-projection from metadata would still require the external NuGet `Microsoft.Direct3D.D3D12` `.winmd` (not present in `_cache/` or `/Users/kee/Workspace/mbt-platforms/deps/`).
- **`WebView2`**: `_cache/Windows.Win32.winmd` has **0** `WebView2` / `CoreWebView2` types or exports. Generation requires the external NuGet `Microsoft.Web.WebView2` `.winmd` (`WebView2.winmd`), which is likewise not vendored locally.
- **Next step when vendored**: Place the external `.winmd` files under `_cache/` (offline, no network fetch during build) and extend `Win32Tools` `[unit] winmd = ...` to support multiple/layered winmd inputs alongside `_cache/Windows.Win32.winmd`.