///|
/// Emit sys-layer MoonBit facades (objc2 emit.mbt analogue, Win32 shape).

///|
fn to_snake(name : String) -> String {
  let chars = name.to_array()
  let mut out = ""
  let n = chars.length()
  let mut i = 0
  while i < n {
    let ch = chars[i]
    let is_upper = ch >= 'A' && ch <= 'Z'
    if is_upper && i > 0 {
      let prev = chars[i - 1]
      let prev_lower = prev >= 'a' && prev <= 'z'
      let next_lower = i + 1 < n && chars[i + 1] >= 'a' && chars[i + 1] <= 'z'
      if prev != '_' && (prev_lower || next_lower) {
        out = out + "_"
      }
    }
    out = out + String::from_array([ch]).to_lower()
    i = i + 1
  }
  out
}

///|
/// Legacy name table for IR that did not come through winmd TypeDef resolution
/// (RDL fallback, hand-built test IR, pre-WIR5 caches). WIR5 from winmd already
/// resolves enums / `[NativeTypedef]`s / delegates to their ABI kind (keeping
/// the typedef name in `TypeIr.name`), so this only ever sees bare
/// `valuetype`/`class` names here. There is deliberately **no** `P*`/`LP*`
/// prefix heuristic: pointer-ness comes only from the signature.
fn normalize_type(ty : TypeIr) -> TypeIr {
  if ty.kind != "valuetype" {
    return ty
  }
  let n = ty.name
  match n {
    "PSTR"
    | "PCSTR"
    | "LPSTR"
    | "LPCSTR"
    | "PBYTE"
    | "LPBYTE"
    | "PUCHAR"
    | "PCHAR" => { kind: "ptr", name: n, inner: Some(ty_simple("u1")), }
    "PWSTR" | "PCWSTR" | "LPWSTR" | "LPCWSTR" | "BSTR" =>
      { kind: "ptr", name: n, inner: Some(ty_simple("u2")), }
    "PVOID" | "LPVOID" | "LPCVOID" | "PSID" | "PSECURITY_DESCRIPTOR" =>
      { kind: "ptr", name: n, inner: Some(ty_simple("void")), }
    "PDWORD" | "LPDWORD" | "PUINT" | "PULONG" =>
      { kind: "ptr", name: n, inner: Some(ty_simple("u4")), }
    "PBOOL" | "LPBOOL" =>
      { kind: "ptr", name: n, inner: Some(ty_simple("i4")), }
    "PHANDLE" | "LPHANDLE" =>
      { kind: "ptr", name: n, inner: Some(ty_simple("usize")), }
    "BOOL" | "HRESULT" | "NTSTATUS" => ty_named("i4", n)
    "BOOLEAN" => ty_named("u1", n)
    "DWORD" | "UINT" | "ULONG" | "WIN32_ERROR" | "ERROR_CODE" =>
      ty_named("u4", n)
    "DWORD64"
    | "ULONGLONG"
    | "ULONG_PTR"
    | "UINT_PTR"
    | "SIZE_T"
    | "DWORD_PTR" => ty_named("u8", n)
    "WPARAM" => ty_named("usize", n)
    "LPARAM" | "LRESULT" | "LONG_PTR" | "INT_PTR" | "SSIZE_T" =>
      ty_named("isize", n)
    "HANDLE"
    | "HMODULE"
    | "HINSTANCE"
    | "HWND"
    | "HGLOBAL"
    | "HLOCAL"
    | "FARPROC"
    | "PROC"
    | "HKEY"
    | "HDC"
    | "HFONT"
    | "HICON"
    | "HBITMAP"
    | "HINTERNET"
    | "SOCKET"
    | "HTHEME"
    | "SC_HANDLE"
    | "SERVICE_STATUS_HANDLE"
    | "BCRYPT_ALG_HANDLE"
    | "BCRYPT_HASH_HANDLE"
    | "BCRYPT_KEY_HANDLE"
    | "BCRYPT_SECRET_HANDLE"
    | "NCRYPT_HANDLE"
    | "NCRYPT_KEY_HANDLE"
    | "NCRYPT_PROV_HANDLE"
    | "HCRYPTPROV"
    | "HCRYPTHASH"
    | "HCRYPTKEY"
    | "HPCON"
    | "HMONITOR"
    | "HDESK"
    | "HWINSTA"
    | "HDWP"
    | "HIMAGELIST"
    | "HGLRC"
    | "HACCEL"
    | "HKL"
    | "HRGN"
    | "HPALETTE"
    | "HBRUSH"
    | "HPEN"
    | "HRSRC"
    | "HRAWINPUT"
    | "HSTRING" => ty_named("usize", n)
    _ => ty
  }
}

///|
/// Pointer-sized signed integer typedefs (`isize` with one of these names, or a
/// bare `nint`) map to `Int64`; every other `isize` typedef is a handle
/// (`HANDLE`, `HWND`, …) and maps to `UInt64` like `usize`.
fn isize_moon_type(name : String) -> String {
  match name {
    "" | "LPARAM" | "LRESULT" | "LONG_PTR" | "INT_PTR" | "SSIZE_T" => "Int64"
    _ => "UInt64"
  }
}

///|
/// Address-style pointers: pass as `UInt64` with `0` = NULL.
/// Covers C strings, `void*`, `*_ATTRIBUTES` and `OVERLAPPED*` (async IO keeps
/// using it after the call returns, so it must be a caller-managed address).
/// Other non-optional out-buffers (`SYSTEM_INFO*`, `DWORD*`, …) stay
/// `#borrow Bytes`; `[Optional]`/`[Reserved]` params are handled in `map_param`.
fn is_addr_ptr(ty : TypeIr) -> Bool {
  match ty.inner {
    None => true
    Some(inner) => {
      let inn = normalize_type(inner)
      match inn.kind {
        "u1" | "i1" | "u2" | "void" | "fnptr" => true
        "valuetype" =>
          inn.name == "SECURITY_ATTRIBUTES" ||
          inn.name.has_suffix("_ATTRIBUTES") ||
          inn.name == "OVERLAPPED"
        _ => false
      }
    }
  }
}

///|
/// Known POD structs that MSVC x64 passes/returns in a single integer register.
/// Layout is little-endian memory order packed into Int32/Int64 — see TRANSLATOR.md.
fn map_byval_struct(name : String) -> String? {
  match name {
    // COORD { SHORT X; SHORT Y; } → 4 bytes
    "COORD" => Some("Int32")
    // SMALL_RECT { SHORT L,T,R,B; } → 8 bytes
    "SMALL_RECT" => Some("Int64")
    // POINT { LONG x; LONG y; } → 8 bytes
    "POINT" => Some("Int64")
    _ => None
  }
}

///|
fn byval_struct_note(name : String) -> String {
  match name {
    "COORD" =>
      "COORD by-value (Int32; low16=X high16=Y; @Win32Runtime.coord_pack)"
    "SMALL_RECT" =>
      "SMALL_RECT by-value (Int64; 4×i16 LE: Left,Top,Right,Bottom)"
    "POINT" => "POINT by-value (Int64; low32=x high32=y)"
    _ => "\{name} by-value"
  }
}

///|
/// Integer register type for a by-value struct of `size` bytes, when MSVC
/// x64 passes/returns it in one integer register (sizes 1/2/4/8).
fn reg_struct_type(size : Int32) -> String? {
  match size {
    1 => Some("Byte")
    2 => Some("UInt16")
    4 => Some("UInt32")
    8 => Some("UInt64")
    _ => None
  }
}

///|
/// Generic (not hand-mapped like `COORD`) by-value struct: `Some((name, size))`
/// when `ty0` is a named valuetype whose x64 size is known.
fn generic_byval_struct(
  ty0 : TypeIr,
  sizes : Map[String, Int32],
) -> (String, Int32)? {
  let ty = normalize_type(ty0)
  if ty.kind != "valuetype" || ty.name.is_empty() {
    return None
  }
  if map_byval_struct(ty.name) is Some(_) {
    return None
  }
  match sizes.get(ty.name) {
    Some(sz) => if sz > 0 { Some((ty.name, sz)) } else { None }
    // `System.Guid` (winmd spelling of `GUID`) has no TypeDef row.
    None =>
      if ty.name == "Guid" || ty.name == "GUID" {
        Some((ty.name, 16))
      } else {
        None
      }
  }
}

///|
fn map_ret(ty0 : TypeIr) -> String {
  let ty = normalize_type(ty0)
  match ty.kind {
    "void" => "Unit"
    "u4" => "UInt32"
    "u8" => "UInt64"
    "i4" => "Int32"
    "i8" => "Int64"
    "u2" => "UInt16"
    "i2" => "Int16"
    "u1" | "i1" => "Byte"
    "r8" => "Double"
    "r4" => "Float"
    "bool" => "Byte"
    "usize" => "UInt64"
    "isize" => isize_moon_type(ty.name)
    // Raw pointers, COM interface pointers and callbacks are addresses.
    "ptr" | "class" | "fnptr" => "UInt64"
    "valuetype" =>
      match map_byval_struct(ty.name) {
        Some(m) => m
        None => "Int32"
      }
    _ => "Int64"
  }
}

///|
/// Returns (moon_type, needs_borrow).
fn map_param(p : ParamIr) -> (String, Bool) {
  let ty = normalize_type(p.ty)
  match ty.kind {
    "ptr" =>
      if p.nullable() || is_addr_ptr(ty) {
        ("UInt64", false)
      } else {
        ("Bytes", true)
      }
    _ => (map_ret(ty), false)
  }
}

///|
/// Opaque handle typedefs whose `Value` is `void*` (`HANDLE`, `HWND`, `PSID`…)
/// read like integers; only annotate them when NULL is semantically optional.
fn is_plain_handle_ptr(p : ParamIr, nt : TypeIr) -> Bool {
  if nt.name.is_empty() || p.nullable() {
    return false
  }
  match nt.inner {
    Some(inner) => inner.kind == "void"
    None => false
  }
}

///|
fn ptr_note(arg : String, p : ParamIr, addr : Bool) -> String {
  let tag = if !addr {
    "buffer"
  } else if (p.flags & PARAM_FLAG_RESERVED) != 0 {
    "addr; reserved, pass 0"
  } else if p.nullable() {
    "addr; optional, 0=NULL"
  } else {
    "addr; 0=NULL"
  }
  let nt = normalize_type(p.ty)
  let tname = if nt.name.is_empty() { p.ty.name } else { nt.name }
  match nt.inner {
    Some(inner) =>
      if (inner.kind == "valuetype" || inner.kind == "class") &&
        !inner.name.is_empty() {
        "/// - `\{arg}`: `*\{inner.name}` (\{tag})\n"
      } else if !tname.is_empty() {
        "/// - `\{arg}`: pointer typedef `\{tname}` (\{tag})\n"
      } else {
        "/// - `\{arg}`: ptr (\{tag})\n"
      }
    None =>
      if !tname.is_empty() {
        "/// - `\{arg}`: pointer typedef `\{tname}` (\{tag})\n"
      } else {
        "/// - `\{arg}`: ptr (\{tag})\n"
      }
  }
}

///|
fn byval_note(arg : String, ty0 : TypeIr) -> String {
  let ty = normalize_type(ty0)
  if ty.kind == "fnptr" {
    "/// - `\{arg}`: callback `\{ty.name}` (code address)\n"
  } else if ty.kind == "valuetype" && !ty.name.is_empty() {
    match map_byval_struct(ty.name) {
      Some(_) => "/// - `\{arg}`: \{byval_struct_note(ty.name)}\n"
      None =>
        "/// - `\{arg}`: `\{ty.name}` by-value (size unknown: Int32 fallback, do not rely on it)\n"
    }
  } else {
    ""
  }
}

///|
/// Per-package `[raw_ptr]` / `[raw_ptr_types]` selection (see TRANSLATOR.md).
pub struct RawPtrConfig {
  /// API name → winmd param names.
  params : Map[String, Array[String]]
  /// Struct names: every `*T` param is raw.
  types : Map[String, Bool]
}

///|
pub fn RawPtrConfig::new(
  params~ : Map[String, Array[String]] = Map([]),
  types~ : Array[String] = [],
) -> RawPtrConfig {
  let t : Map[String, Bool] = Map([])
  for n in types {
    t.set(n, true)
  }
  { params, types: t, }
}

///|
fn ptr_inner_struct_name(nt : TypeIr) -> String {
  match nt.inner {
    Some(inner) => {
      let inn = normalize_type(inner)
      if inn.kind == "valuetype" {
        inn.name
      } else {
        ""
      }
    }
    None => ""
  }
}

///|
/// A `[raw_ptr]` param name matches by winmd spelling (`pCertContext`) or
/// by the emitted MoonBit spelling (`p_cert_context`).
fn raw_param_matches(p : ParamIr, want : String) -> Bool {
  p.name == want || p.name == sanitize_param_name(want)
}

///|
fn is_raw_ptr_param(
  p : ParamIr,
  nt : TypeIr,
  raw_params : Array[String],
  raw_types : Map[String, Bool],
) -> Bool {
  if raw_params.iter().any(want => raw_param_matches(p, want)) {
    return true
  }
  let sname = ptr_inner_struct_name(nt)
  !sname.is_empty() && raw_types.contains(sname)
}

///|
fn raw_ptr_note(arg : String, nt : TypeIr) -> String {
  let sname = ptr_inner_struct_name(nt)
  let what = if sname.is_empty() {
    if nt.name.is_empty() {
      "ptr"
    } else {
      "pointer typedef `\{nt.name}`"
    }
  } else {
    "`*\{sname}`"
  }
  "/// - `\{arg}`: \{what} (raw addr; [raw_ptr]: pass the original pointer, pin buffers)\n"
}

///|
/// `[raw_ptr]` entries that do not name a pointer param of an emitted
/// method (`Method.param`), and `[raw_ptr_types]` structs that no
/// non-optional pointer param uses. Sorted, for a deterministic error.
pub fn raw_ptr_unknown(ir : UnitIr, raw : RawPtrConfig) -> Array[String] {
  let out : Array[String] = []
  let by_name : Map[String, MethodIr] = Map([])
  for m in ir.methods {
    by_name.set(m.name, m)
  }
  for mname, params in raw.params {
    match by_name.get(mname) {
      None => out.push(mname)
      Some(m) =>
        for want in params {
          let ok = m.params
            .iter()
            .any(p => {
              raw_param_matches(p, want) && normalize_type(p.ty).kind == "ptr"
            })
          if !ok {
            out.push("\{mname}.\{want}")
          }
        }
    }
  }
  for tname, _ in raw.types {
    let mut used = false
    for m in ir.methods {
      for p in m.params {
        let nt = normalize_type(p.ty)
        if nt.kind == "ptr" && ptr_inner_struct_name(nt) == tname {
          used = true
        }
      }
    }
    if !used {
      out.push(tname)
    }
  }
  sorted_strings(out)
}

///|
/// ABI-level shape of one emitted Sys extern (shared by the MoonBit extern
/// and the `[nogil]` C trampoline, so both always agree).
priv struct MethodSig {
  fn_name : String
  notes : String
  borrow_args : String
  params : Array[(String, String)] // (arg name, MoonBit type)
  ret : String
}

///|
fn method_sig(
  m : MethodIr,
  sizes : Map[String, Int32],
  renames : Map[String, String],
  raw : RawPtrConfig,
) -> MethodSig {
  let raw_params = match raw.params.get(m.name) {
    Some(xs) => xs
    None => []
  }
  let params : Array[(String, String)] = []
  let mut fn_name = match renames.get(m.name) {
    Some(r) => r
    None => to_snake(m.name)
  }
  if is_mbt_keyword(fn_name) {
    fn_name = fn_name + "_"
  }
  let mut notes = "///|\n/// Win32 API `\{m.name}` (`\{m.dll}`).\n" +
    doc_line(win32_summary(m.name))
  let mut borrow_args = ""
  let seen_params : Map[String, Bool] = Map([])
  // By-value struct return (MSVC x64): sizes 1/2/4/8 come back in RAX; any
  // other size is written through a hidden pointer passed as the 1st arg,
  // and RAX holds that pointer.
  let mut ret = map_ret(m.ret)
  match generic_byval_struct(m.ret, sizes) {
    Some((sname, sz)) =>
      match reg_struct_type(sz) {
        Some(t) => {
          ret = t
          notes = notes +
            "/// - returns: `\{sname}` by-value (\{sz} bytes in RAX; `@Win32Runtime.struct_from_bits(v, \{sz})`)\n"
        }
        None => {
          ret = "UInt64"
          seen_params.set("ret_buf", true)
          notes = notes +
            "/// - `ret_buf`: hidden return pointer for `\{sname}` by-value (pass a `SIZEOF_\{sname}` = \{sz} byte buffer; returns its address)\n"
          borrow_args = "ret_buf"
          params.push(("ret_buf", "Bytes"))
        }
      }
    None => ()
  }
  let ret_nt = normalize_type(m.ret)
  if ret_nt.kind == "valuetype" && !ret_nt.name.is_empty() {
    match map_byval_struct(ret_nt.name) {
      Some(_) =>
        notes = notes + "/// - returns: \{byval_struct_note(ret_nt.name)}\n"
      None => ()
    }
  }
  let mut i = 0
  for p in m.params {
    let base_arg = param_arg_name(p, i)
    let mut arg = base_arg
    let mut suffix = i
    while seen_params.contains(arg) {
      arg = "\{base_arg}_\{suffix}"
      suffix = suffix + 1
    }
    seen_params.set(arg, true)
    let (ty0, borrow0) = map_param(p)
    let mut ty = ty0
    let mut borrow = borrow0
    let nt = normalize_type(p.ty)
    if nt.kind == "ptr" {
      if borrow && is_raw_ptr_param(p, nt, raw_params, raw.types) {
        // [raw_ptr] / [raw_ptr_types]: the callee needs the caller's original
        // address (e.g. a PCCERT_CONTEXT returned by crypt32), not a copy.
        ty = "UInt64"
        borrow = false
        notes = notes + raw_ptr_note(arg, nt)
      } else if !is_plain_handle_ptr(p, nt) {
        notes = notes + ptr_note(arg, p, !borrow)
      }
    } else {
      match generic_byval_struct(p.ty, sizes) {
        Some((sname, sz)) =>
          match reg_struct_type(sz) {
            Some(t) => {
              ty = t
              notes = notes +
                "/// - `\{arg}`: `\{sname}` by-value (\{sz} bytes in an integer register; `@Win32Runtime.struct_arg(bytes, \{sz})`)\n"
            }
            None => {
              ty = "Bytes"
              borrow = true
              notes = notes +
                "/// - `\{arg}`: `\{sname}` by-value (\{sz} bytes, passed as a pointer to a caller copy: pass a `SIZEOF_\{sname}` buffer, the callee may modify it)\n"
            }
          }
        None => notes = notes + byval_note(arg, p.ty)
      }
    }
    if borrow {
      if !borrow_args.is_empty() {
        borrow_args = borrow_args + ", "
      }
      borrow_args = borrow_args + arg
    }
    params.push((arg, ty))
    i = i + 1
  }
  { fn_name, notes, borrow_args, params, ret, }
}

///|
/// C symbol of the `[nogil]` trampoline for `name` in package `group`
/// (package-qualified: two packages may allowlist the same API).
pub fn nogil_symbol(group : String, name : String) -> String {
  "win32_nogil_\{group}_\{name}"
}

///|
/// `nogil_group` non-empty: bind the extern to the package's generated
/// GIL-releasing C trampoline (`nogil_symbol`) instead of the DLL export.
fn emit_method(
  m : MethodIr,
  sizes~ : Map[String, Int32] = Map([]),
  renames~ : Map[String, String] = Map([]),
  nogil_group~ : String = "",
  raw~ : RawPtrConfig = RawPtrConfig::new(),
  doc_url~ : String = "",
  since~ : String = "",
) -> String {
  let sig = method_sig(m, sizes, renames, raw)
  let mut params_s = ""
  for p in sig.params {
    if !params_s.is_empty() {
      params_s = params_s + ", "
    }
    params_s = params_s + "\{p.0} : \{p.1}"
  }
  let mut notes = sig.notes
  ignore(since)
  if !doc_url.is_empty() {
    notes = notes + "/// - Docs: <\{doc_url}>\n"
  }
  let symbol = if nogil_group.is_empty() {
    m.name
  } else {
    notes = notes +
      "/// - nogil: releases the MoonBit GIL around the call (`GetLastError` preserved; `nogil.generated.c`)\n"
    nogil_symbol(nogil_group, m.name)
  }
  let mut attrs = "#cfg(platform=\"windows\")\n"
  if !sig.borrow_args.is_empty() {
    attrs = attrs + "#borrow(\{sig.borrow_args})\n"
  }
  "\{notes}\{attrs}pub extern \"C\" fn \{sig.fn_name}(\{params_s}) -> \{sig.ret} = \"\{symbol}\"\n"
}

///|
/// C symbol prefix of the deferred (`GetProcAddress`) binding of `name` in `group`.
pub fn lazy_symbol(group : String, name : String) -> String {
  "win32_lazy_\{group}_\{name}"
}

///|
/// API name → (first Windows build, `Since` label) from `[since]` overrides
/// or winmd `[SupportedOSPlatform]`; build 0 = before Windows 10.
pub fn method_since(
  ir : UnitIr,
  overrides : Map[String, Int32],
  name : String,
) -> (Int32, String)? {
  match overrides.get(name) {
    Some(b) => Some((b, "\{windows_release_name(b)} (build \{b}; `[since]`)"))
    None =>
      match ir.min_os.get(name) {
        Some(pl) => Some((os_platform_build(pl), os_platform_label(pl)))
        None => None
      }
  }
}

///|
/// APIs of `ir` newer than `min_build` (sorted): bound lazily.
pub fn lazy_methods(
  ir : UnitIr,
  min_build : Int32,
  overrides : Map[String, Int32],
) -> Array[String] {
  let out : Array[String] = []
  if min_build <= 0 {
    return out
  }
  for m in sorted_methods(ir.methods) {
    match method_since(ir, overrides, m.name) {
      Some((b, _)) if b > min_build => out.push(m.name)
      _ => ()
    }
  }
  out
}

///|
/// A Sys binding for an export newer than the floor: a `pub fn` with the
/// extern's name and parameters that resolves the export with
/// `GetProcAddress` on first use (`lazy.generated.c`; never a static
/// import, so the EXE still loads on the floor) and raises
/// `RequiresWindows` where it is missing.
fn emit_lazy_method(
  m : MethodIr,
  group : String,
  build : Int32,
  since : String,
  min_build : Int32,
  sizes~ : Map[String, Int32] = Map([]),
  renames~ : Map[String, String] = Map([]),
  raw~ : RawPtrConfig = RawPtrConfig::new(),
  doc_url~ : String = "",
  nogil~ : Bool = false,
) -> String {
  let sig = method_sig(m, sizes, renames, raw)
  let mut params_s = ""
  let mut args_s = ""
  for p in sig.params {
    if !params_s.is_empty() {
      params_s = params_s + ", "
      args_s = args_s + ", "
    }
    params_s = params_s + "\{p.0} : \{p.1}"
    args_s = args_s + p.0
  }
  let mut notes = sig.notes
  let since_head = if since.is_empty() {
    "Windows build \{build}"
  } else {
    since
  }
  notes = notes +
    "/// Since: \{since_head} (floor build \{min_build}); older systems raise Win32Failure (is_unavailable()).\n"
  if !doc_url.is_empty() {
    notes = notes + "/// - Docs: <\{doc_url}>\n"
  }
  if nogil {
    notes = notes +
      "/// - nogil: releases the MoonBit GIL around the call (`GetLastError` preserved)\n"
  }
  let sym = lazy_symbol(group, m.name)
  let raw_fn = "lazy_\{sig.fn_name}"
  let ready_fn = "lazy_\{sig.fn_name}_ready"
  let borrow = if sig.borrow_args.is_empty() {
    ""
  } else {
    "#borrow(\{sig.borrow_args})\n"
  }
  let buf = StringBuilder()
  buf.write_string(notes)
  buf.write_string("#cfg(platform=\"windows\")\n")
  buf.write_string(
    "pub fn \{sig.fn_name}(\{params_s}) -> \{sig.ret} raise @Win32Runtime.Win32Failure {\n",
  )
  buf.write_string("  if \{ready_fn}() == 0 {\n")
  buf.write_string(
    "    raise @Win32Runtime.requires_windows(\"\{m.name}\", \{build})\n",
  )
  buf.write_string("  }\n")
  buf.write_string("  \{raw_fn}(\{args_s})\n}\n\n")
  buf.write_string("///|\n#cfg(platform=\"windows\")\n")
  buf.write_string(
    "extern \"C\" fn \{ready_fn}() -> Int = \"\{sym}_ready\"\n\n",
  )
  buf.write_string("///|\n#cfg(platform=\"windows\")\n\{borrow}")
  buf.write_string(
    "extern \"C\" fn \{raw_fn}(\{params_s}) -> \{sig.ret} = \"\{sym}\"\n",
  )
  buf.write_string(
    "\n///|\n/// Whether `\{m.name}` is available on the running Windows.\n#cfg(platform=\"windows\")\npub fn \{sig.fn_name}_available() -> Bool {\n  \{ready_fn}() != 0\n}\n",
  )
  buf.to_string()
}

///|
/// `generated/<Pkg>/lazy.generated.c`: per API newer than the floor, a
/// cached `GetProcAddress` slot (`win32_lazy_resolve`, System32 only), a
/// `_ready` probe and a trampoline through the slot (GIL released around
/// the call for `[nogil]` APIs). Prototypes mirror the MoonBit extern
/// exactly, as in `nogil.generated.c`; no SDK headers.
pub fn emit_lazy_c(
  ir : UnitIr,
  group : String,
  deferred : Array[String],
  builds : Map[String, Int32],
  renames~ : Map[String, String] = Map([]),
  raw~ : RawPtrConfig = RawPtrConfig::new(),
  nogil~ : Array[String] = [],
) -> String {
  let want : Map[String, Bool] = Map([])
  for n in deferred {
    want.set(n, true)
  }
  let nogil_set : Map[String, Bool] = Map([])
  for n in nogil {
    nogil_set.set(n, true)
  }
  let buf = StringBuilder()
  buf.write_string(
    "// Generated by Win32Tools. Do not edit.\n// Lazy (GetProcAddress) bindings for opraying/win32/\{group} exports newer than\n// the windows-target.toml floor: never imported statically (see Win32Tools/TRANSLATOR.md).\n",
  )
  buf.write_string(
    "#include <moonbit.h>\n#include <stdint.h>\n#include <stddef.h>\n\n#ifdef _WIN32\n",
  )
  buf.write_string(
    "// Win32Runtime/availability.c, runtime.c\nvoid *win32_lazy_resolve(void *volatile *slot, const wchar_t *dll, const char *name);\n",
  )
  if nogil.length() > 0 {
    buf.write_string(
      "int32_t win32_gil_release(void);\nvoid win32_gil_restore(int32_t token);\n__declspec(dllimport) unsigned long __stdcall GetLastError(void);\n__declspec(dllimport) void __stdcall SetLastError(unsigned long code);\n",
    )
  }
  for m in sorted_methods(ir.methods) {
    if !want.contains(m.name) {
      continue
    }
    let sig = method_sig(m, ir.struct_sizes, renames, raw)
    let cret = moon_to_c_type(sig.ret)
    let mut decl_params = ""
    let mut def_params = ""
    let mut call_args = ""
    let mut i = 0
    for p in sig.params {
      let ct = moon_to_c_type(p.1)
      if i > 0 {
        decl_params = decl_params + ", "
        def_params = def_params + ", "
        call_args = call_args + ", "
      }
      decl_params = decl_params + ct
      def_params = def_params + "\{ct} a\{i}"
      call_args = call_args + "a\{i}"
      i = i + 1
    }
    if i == 0 {
      decl_params = "void"
      def_params = "void"
    }
    let sym = lazy_symbol(group, m.name)
    let build = builds.get(m.name).unwrap_or(0)
    buf.write_string("\n// \{m.name} (dll: \{m.dll}; since build \{build})\n")
    buf.write_string(
      "typedef \{cret} (__stdcall *\{sym}_fn)(\{decl_params});\n",
    )
    buf.write_string("static void *volatile \{sym}_slot;\n")
    buf.write_string("int32_t \{sym}_ready(void) {\n")
    buf.write_string("  void *p = \{sym}_slot;\n")
    buf.write_string(
      "  if (p == NULL) return win32_lazy_resolve(&\{sym}_slot, L\"\{m.dll}\", \"\{m.name}\") != NULL;\n",
    )
    buf.write_string("  return p != (void *)(uintptr_t)1;\n}\n")
    buf.write_string("\{cret} \{sym}(\{def_params}) {\n")
    let call = "((\{sym}_fn)\{sym}_slot)(\{call_args})"
    if nogil_set.contains(m.name) {
      buf.write_string("  int32_t tok = win32_gil_release();\n")
      if cret == "void" {
        buf.write_string("  \{call};\n")
      } else {
        buf.write_string("  \{cret} r = \{call};\n")
      }
      buf.write_string("  unsigned long err = GetLastError();\n")
      buf.write_string("  win32_gil_restore(tok);\n  SetLastError(err);\n")
      if cret != "void" {
        buf.write_string("  return r;\n")
      }
    } else if cret == "void" {
      buf.write_string("  \{call};\n")
    } else {
      buf.write_string("  return \{call};\n")
    }
    buf.write_string("}\n")
  }
  buf.write_string(
    "\n#else\ntypedef int win32_lazy_\{group}_host_empty_unit;\n#endif\n",
  )
  buf.to_string()
}

///|
fn moon_to_c_type(t : String) -> String {
  match t {
    "Unit" => "void"
    "Byte" => "uint8_t"
    "Int16" => "int16_t"
    "UInt16" => "uint16_t"
    "Int32" | "Int" => "int32_t"
    "UInt32" | "UInt" => "uint32_t"
    "Int64" => "int64_t"
    "UInt64" => "uint64_t"
    "Float" => "float"
    "Double" => "double"
    "Bytes" => "uint8_t *" // #borrow Bytes: the buffer's data pointer
    _ => abort("nogil: no C type for MoonBit type \{t}")
  }
}

///|
struct NogilBytesPlan {
  min_len : Int32
  copy_sz : Int32
  copy_in : Bool
  copy_out : Bool
}

///|
fn nogil_bytes_plan(p : ParamIr, sizes : Map[String, Int32]) -> NogilBytesPlan {
  let nt = normalize_type(p.ty)
  if nt.kind != "ptr" || (p.flags & PARAM_FLAG_ARRAY) != 0 {
    return { min_len: 0, copy_sz: 0, copy_in: false, copy_out: false, }
  }
  let is_out = (p.flags & PARAM_FLAG_OUT) != 0
  let is_in = !is_out || (p.flags & 0x1) != 0
  match nt.inner {
    None => { min_len: 0, copy_sz: 0, copy_in: false, copy_out: false, }
    Some(inner) => {
      let in_nt = normalize_type(inner)
      if in_nt.kind == "valuetype" {
        if in_nt.name == "SOCKADDR" {
          { min_len: 16, copy_sz: 0, copy_in: false, copy_out: false, }
        } else {
          match sizes.get(in_nt.name) {
            Some(sz) =>
              if sz > 0 && sz <= 4096 {
                { min_len: sz, copy_sz: sz, copy_in: is_in, copy_out: is_out, }
              } else {
                { min_len: 0, copy_sz: 0, copy_in: false, copy_out: false, }
              }
            None => { min_len: 0, copy_sz: 0, copy_in: false, copy_out: false, }
          }
        }
      } else {
        let sz : Int32 = match in_nt.kind {
          "u1" | "i1" | "bool" => 1
          "u2" | "i2" => 2
          "u4" | "i4" | "f4" => 4
          "u8" | "i8" | "usize" | "isize" | "f8" | "ptr" => 8
          _ => 0
        }
        if sz > 0 {
          { min_len: sz, copy_sz: sz, copy_in: is_in, copy_out: is_out, }
        } else {
          { min_len: 0, copy_sz: 0, copy_in: false, copy_out: false, }
        }
      }
    }
  }
}

///|
/// `generated/<Pkg>/nogil.generated.c`: one GIL-releasing trampoline per
/// `[nogil]` method. The real export is re-declared with ABI-level C types
/// that mirror the MoonBit extern exactly (no SDK headers, so no prototype
/// clashes; x64 passes ints/pointers identically). Each trampoline:
/// validate/copy or pin Bytes buffers → release GIL → call → save GetLastError
/// → restore GIL → copy back / unpin → SetLastError.
/// Whole body is `#ifdef _WIN32` (host builds compile an empty unit).
pub fn emit_nogil_c(
  ir : UnitIr,
  group : String,
  nogil : Array[String],
  renames~ : Map[String, String] = Map([]),
  raw~ : RawPtrConfig = RawPtrConfig::new(),
) -> String {
  let want : Map[String, Bool] = Map([])
  for n in nogil {
    want.set(n, true)
  }
  let buf = StringBuilder()
  buf.write_string(
    "// Generated by Win32Tools. Do not edit.\n// [nogil] GIL-releasing trampolines for opraying/win32/\{group} (see Win32Tools/TRANSLATOR.md).\n",
  )
  buf.write_string(
    "#include <moonbit.h>\n#include <stdint.h>\n#include <stddef.h>\n#include <string.h>\n\n#ifdef _WIN32\n",
  )
  buf.write_string(
    "// Win32Runtime/runtime.c\nint32_t win32_gil_release(void);\nvoid win32_gil_restore(int32_t token);\n",
  )
  buf.write_string(
    "__declspec(dllimport) unsigned long __stdcall GetLastError(void);\n__declspec(dllimport) void __stdcall SetLastError(unsigned long code);\n",
  )
  for m in sorted_methods(ir.methods) {
    if !want.contains(m.name) {
      continue
    }
    let sig = method_sig(m, ir.struct_sizes, renames, raw)
    let cret = moon_to_c_type(sig.ret)
    let has_ret_buf = sig.params.length() > m.params.length()
    let ret_buf_sz : Int32 = if has_ret_buf {
      match generic_byval_struct(m.ret, ir.struct_sizes) {
        Some((_, sz)) => sz
        None => 0
      }
    } else {
      0
    }
    let param_offset = if has_ret_buf { 1 } else { 0 }
    let mut decl_params = ""
    let mut def_params = ""
    let mut call_args = ""
    let plans : Array[(Int32, NogilBytesPlan)] = []
    let mut i = 0
    for p in sig.params {
      let ct = moon_to_c_type(p.1)
      let mut call_arg = "a\{i}"
      if p.1 == "Bytes" {
        let plan = if has_ret_buf && i == 0 {
          {
            min_len: ret_buf_sz,
            copy_sz: ret_buf_sz,
            copy_in: false,
            copy_out: true,
          }
        } else {
          nogil_bytes_plan(m.params[i - param_offset], ir.struct_sizes)
        }
        plans.push((i, plan))
        if plan.copy_sz > 0 {
          call_arg = "tmp_\{i}"
        }
      }
      if i > 0 {
        decl_params = decl_params + ", "
        def_params = def_params + ", "
        call_args = call_args + ", "
      }
      decl_params = decl_params + ct
      def_params = def_params + "\{ct} a\{i}"
      call_args = call_args + call_arg
      i = i + 1
    }
    if i == 0 {
      decl_params = "void"
      def_params = "void"
    }
    let err_ret = if cret == "void" {
      "return;"
    } else if m.name == "GetMessageW" {
      "return -1;"
    } else {
      "return (\{cret})0;"
    }
    let sym = nogil_symbol(group, m.name)
    buf.write_string("\n// \{m.name} (dll: \{m.dll})\n")
    buf.write_string(
      "__declspec(dllimport) \{cret} __stdcall \{m.name}(\{decl_params});\n",
    )
    buf.write_string("\{cret} \{sym}(\{def_params}) {\n")
    for item in plans {
      let idx = item.0
      let plan = item.1
      if plan.min_len > 0 {
        buf.write_string(
          "  if (a\{idx} == NULL || (size_t)Moonbit_array_length(a\{idx}) < \{plan.min_len}u) {\n    SetLastError(122u);\n    \{err_ret}\n  }\n",
        )
      }
    }
    for item in plans {
      let idx = item.0
      let plan = item.1
      if plan.copy_sz > 0 {
        buf.write_string("  uint8_t tmp_\{idx}[\{plan.copy_sz}];\n")
        if plan.copy_in {
          buf.write_string("  memcpy(tmp_\{idx}, a\{idx}, \{plan.copy_sz}u);\n")
        } else {
          buf.write_string("  memset(tmp_\{idx}, 0, \{plan.copy_sz}u);\n")
        }
      } else {
        buf.write_string(
          "  if (a\{idx} != NULL) {\n    moonbit_incref(a\{idx});\n  }\n",
        )
      }
    }
    buf.write_string("  int32_t tok = win32_gil_release();\n")
    if cret == "void" {
      buf.write_string("  \{m.name}(\{call_args});\n")
    } else {
      buf.write_string("  \{cret} r = \{m.name}(\{call_args});\n")
    }
    buf.write_string("  unsigned long err = GetLastError();\n")
    buf.write_string("  win32_gil_restore(tok);\n")
    for item in plans {
      let idx = item.0
      let plan = item.1
      if plan.copy_sz > 0 {
        if plan.copy_out {
          buf.write_string("  memcpy(a\{idx}, tmp_\{idx}, \{plan.copy_sz}u);\n")
        }
      } else {
        buf.write_string(
          "  if (a\{idx} != NULL) {\n    moonbit_decref(a\{idx});\n  }\n",
        )
      }
    }
    buf.write_string("  SetLastError(err);\n")
    if cret != "void" {
      buf.write_string("  return r;\n")
    }
    buf.write_string("}\n")
  }
  buf.write_string(
    "\n#else\ntypedef int win32_nogil_\{group}_host_empty_unit;\n#endif\n",
  )
  buf.to_string()
}

///|
fn sanitize_const_name(raw : String) -> String {
  let chars = raw.to_array()
  if chars.length() == 0 {
    return ""
  }
  let mut out = ""
  for ch in chars {
    let ok = (ch >= 'a' && ch <= 'z') ||
      (ch >= 'A' && ch <= 'Z') ||
      (ch >= '0' && ch <= '9') ||
      ch == '_'
    if ok {
      out = out + String::from_array([ch])
    } else {
      out = out + "_"
    }
  }
  let c0 = out.to_array()[0]
  if c0 >= 'A' && c0 <= 'Z' {
    out
  } else if c0 >= 'a' && c0 <= 'z' {
    String::from_array([c0]).to_upper() + out[1:].to_owned()
  } else {
    "CONST_" + out
  }
}

///|
fn escape_mbt_str(s : String) -> String {
  let sb = StringBuilder()
  for ch in s {
    if ch == '\\' {
      sb.write_string("\\\\")
    } else if ch == '"' {
      sb.write_string("\\\"")
    } else if ch == '\n' {
      sb.write_string("\\n")
    } else if ch == '\r' {
      sb.write_string("\\r")
    } else if ch == '\t' {
      sb.write_string("\\t")
    } else {
      sb.write_char(ch)
    }
  }
  sb.to_string()
}

///|
fn emit_const_decl(c : ConstIr) -> String? {
  let cname = sanitize_const_name(c.name)
  if cname.is_empty() || c.value.is_empty() {
    return None
  }
  let doc = "///|\n/// Win32 constant `\{c.name}`.\n"
  match c.ty {
    "i32" => Some("\{doc}pub const \{cname} : Int32 = \{c.value}\n")
    "u32" => Some("\{doc}pub const \{cname} : UInt32 = \{c.value}U\n")
    "i64" => Some("\{doc}pub const \{cname} : Int64 = \{c.value}L\n")
    "u64" => Some("\{doc}pub const \{cname} : UInt64 = \{c.value}UL\n")
    "f32" => Some("\{doc}pub const \{cname} : Float = (\{c.value} : Float)\n")
    "f64" => Some("\{doc}pub const \{cname} : Double = \{c.value}\n")
    "str" =>
      Some(
        "\{doc}pub const \{cname} : String = \"\{escape_mbt_str(c.value)}\"\n",
      )
    _ => None
  }
}

///|
fn sorted_consts(xs : Array[ConstIr]) -> Array[ConstIr] {
  let ys = xs.copy()
  let n = ys.length()
  let mut i = 1
  while i < n {
    let key = ys[i]
    let mut j = i
    while j > 0 && ys[j - 1].name.lexical_compare(key.name) > 0 {
      ys[j] = ys[j - 1]
      j = j - 1
    }
    ys[j] = key
    i = i + 1
  }
  ys
}

///|
fn offset_cmp(a : FieldOffsetIr, b : FieldOffsetIr) -> Int32 {
  let sc = a.struct_name.lexical_compare(b.struct_name)
  if sc != 0 {
    return sc
  }
  if a.offset < b.offset {
    return -1
  }
  if a.offset > b.offset {
    return 1
  }
  a.field_name.lexical_compare(b.field_name)
}

///|
fn sorted_offsets(xs : Array[FieldOffsetIr]) -> Array[FieldOffsetIr] {
  let ys = xs.copy()
  let n = ys.length()
  let mut i = 1
  while i < n {
    let key = ys[i]
    let mut j = i
    while j > 0 && offset_cmp(ys[j - 1], key) > 0 {
      ys[j] = ys[j - 1]
      j = j - 1
    }
    ys[j] = key
    i = i + 1
  }
  ys
}

///|
pub fn emit_mbt(
  ir : UnitIr,
  group : String,
  explicit_sizes~ : Map[String, Int32] = Map([]),
  renames~ : Map[String, String] = Map([]),
  nogil~ : Array[String] = [],
  raw~ : RawPtrConfig = RawPtrConfig::new(),
  layouts~ : Array[String] = [],
  offset_scope~ : Bool = false,
  typed~ : Map[String, String] = Map([]),
  min_build~ : Int32 = 0,
  since~ : Map[String, Int32] = Map([]),
  typed_structs~ : Array[String] = [],
  implement~ : Array[String] = [],
) -> String {
  let renames = typed_renames(ir, typed, renames)
  let nogil_set : Map[String, Bool] = Map([])
  for n in nogil {
    nogil_set.set(n, true)
  }
  let deferred_set : Map[String, Bool] = Map([])
  for n in lazy_methods(ir, min_build, since) {
    deferred_set.set(n, true)
  }
  let mut out = "// Generated by Win32Tools. Do not edit.\n"
  out = out + "// schema=\{ir.schema} group=\{group}\n"
  out = out + "// source=\{ir.source}\n\n"
  out = out + "///|\n"
  out = out + "pub const WIN32_PACKAGE : String = \"\{group}\"\n\n"
  // Scope SIZEOF_* to structs referenced by this package's method closure
  // plus any explicit [struct_sizes] overrides in translation-config.toml.
  let referenced = collect_referenced_struct_names(ir)
  // [struct_layouts] / [struct_closure]: the IR's struct_offsets were
  // collected for exactly the signature structs plus the configured extra
  // layouts / field closure, so every struct with offsets is in scope.
  for name in layouts {
    referenced.set(name, true)
  }
  if offset_scope {
    for off in ir.struct_offsets {
      referenced.set(off.struct_name, true)
    }
  }
  let size_keys : Array[String] = []
  for k, _ in ir.struct_sizes {
    if referenced.contains(k) || explicit_sizes.contains(k) {
      size_keys.push(k)
    }
  }
  let sorted_keys = sort_strings(size_keys)
  for k in sorted_keys {
    match ir.struct_sizes.get(k) {
      Some(sz) => {
        let (ssum, slink) = win32_doc(k)
        out = out + "///|\n/// `sizeof(\{k})` (x64 bytes).\n" + doc_line(ssum)
        match ir.doc_urls.get(k) {
          Some(url) => out = out + "/// Docs: <\{url}>\n"
          None => if !slink.is_empty() { out = out + "/// Docs: <\{slink}>\n" }
        }
        out = out + "pub const SIZEOF_\{k} : Int = \{sz}\n"
      }
      None => ()
    }
  }
  if sorted_keys.length() > 0 {
    out = out + "\n"
  }
  // Scope OFF_<STRUCT>_<FIELD> to structs referenced by this package's method closure
  // plus any explicit [struct_sizes] overrides.
  let scoped_offsets : Array[FieldOffsetIr] = []
  let seen_offsets : Map[String, Bool] = Map([])
  for off in sorted_offsets(ir.struct_offsets) {
    if referenced.contains(off.struct_name) ||
      explicit_sizes.contains(off.struct_name) {
      let key = "\{off.struct_name}_\{off.field_name}"
      if !seen_offsets.contains(key) {
        seen_offsets.set(key, true)
        scoped_offsets.push(off)
      }
    }
  }
  for off in scoped_offsets {
    out = out +
      "///|\n/// `offsetof(\{off.struct_name}, \{off.field_name})` (x64 bytes).\n"
    out = out +
      "pub const OFF_\{off.struct_name}_\{off.field_name} : Int = \{off.offset}\n"
  }
  if scoped_offsets.length() > 0 {
    out = out + "\n"
  }
  out = out +
    emit_array_and_bitfield_consts(ir, referenced, explicit_sizes, seen_offsets)
  let iface_names : Map[String, Bool] = Map([])
  for iface in ir.interfaces {
    iface_names.set(iface.name, true)
  }
  let (typed_structs_code, emitted_structs) = emit_win32_typed_structs(
    ir, typed_structs, referenced, explicit_sizes, iface_names,
  )
  out = out + typed_structs_code
  // Emit allowlisted constants & enum values (sorted lexically, deduplicated).
  let seen_consts : Map[String, Bool] = Map([])
  let mut emitted_consts = 0
  for c in sorted_consts(ir.constants) {
    let cname = sanitize_const_name(c.name)
    if !cname.is_empty() && !seen_consts.contains(cname) {
      match emit_const_decl(c) {
        Some(decl) => {
          seen_consts.set(cname, true)
          out = out + decl
          emitted_consts = emitted_consts + 1
        }
        None => ()
      }
    }
  }
  if emitted_consts > 0 {
    out = out + "\n"
  }
  // Stable order: sort by Win32 API name (independent of winmd/RDL encounter order).
  for m in sorted_methods(ir.methods) {
    let nogil_group = if nogil_set.contains(m.name) { group } else { "" }
    let doc_url = match ir.doc_urls.get(m.name) {
      Some(u) => u
      None => win32_doc(m.name).1
    }
    match method_since(ir, since, m.name) {
      Some((b, label)) if min_build > 0 && b > min_build =>
        out = out +
          emit_lazy_method(
            m,
            group,
            b,
            label,
            min_build,
            sizes=ir.struct_sizes,
            renames~,
            raw~,
            doc_url~,
            nogil=nogil_set.contains(m.name),
          ) +
          "\n"
      found => {
        let since_s = match found {
          Some((_, label)) => label
          None => ""
        }
        out = out +
          emit_method(
            m,
            sizes=ir.struct_sizes,
            renames~,
            nogil_group~,
            raw~,
            doc_url~,
            since=since_s,
          ) +
          "\n"
      }
    }
  }
  // Idiomatic wrappers ([typed]), derived from the same metadata.
  for m in sorted_methods(ir.methods) {
    guard typed.get(m.name) is Some(explicit) else { continue }
    let name = typed_name(ir, m.name, explicit)
    let sys_name = method_sig(m, ir.struct_sizes, renames, raw).fn_name
    let doc_url = match ir.doc_urls.get(m.name) {
      Some(u) => u
      None => win32_doc(m.name).1
    }
    let c_symbol = if nogil_set.contains(m.name) {
      nogil_symbol(group, m.name)
    } else {
      m.name
    }
    match
      emit_typed_wrapper(
        m,
        name,
        sys_name,
        ir.sets_last_error(m.name),
        sizes=ir.struct_sizes,
        raw~,
        doc_url~,
        narrow_strings=!has_wide_twin(ir, m.name),
        sys_raises=deferred_set.contains(m.name),
        c_symbol~,
      ) {
      Ok(s) => out = out + s + "\n"
      Err(_) => () // reported by typed_problems before emitting
    }
  }
  let seen_guid_fns : Map[String, Bool] = Map([])
  out = out + emit_guid_consts_section(ir.guids, seen_guid_fns)
  out = out + emit_property_keys_section(ir.property_keys, seen_guid_fns)
  // Optional COM interface projections (only emitted when [interfaces] is configured).
  if ir.interfaces.length() > 0 {
    for iface in sorted_interfaces(ir.interfaces) {
      let doc_url = match ir.doc_urls.get(iface.name) {
        Some(u) => u
        None => win32_doc(iface.name).1
      }
      out = out +
        emit_interface(
          iface,
          sizes=ir.struct_sizes,
          doc_url~,
          iface_names~,
          emitted_structs~,
        ) +
        "\n"
    }
    out = out + emit_win32_com_implement(ir, implement, emitted_structs)
  }
  out
}

///|
fn sorted_interfaces(xs : Array[InterfaceIr]) -> Array[InterfaceIr] {
  let ys = xs.copy()
  let n = ys.length()
  let mut i = 1
  while i < n {
    let key = ys[i]
    let mut j = i
    while j > 0 && ys[j - 1].name.lexical_compare(key.name) > 0 {
      ys[j] = ys[j - 1]
      j = j - 1
    }
    ys[j] = key
    i = i + 1
  }
  ys
}

///|
fn hex_digits(v : UInt32, width : Int32, upper : Bool) -> String {
  let alphabet = if upper { "0123456789ABCDEF" } else { "0123456789abcdef" }
  let chars = alphabet.to_array()
  let mut out = ""
  let mut i = 0
  while i < width {
    let shift = (width - 1 - i) * 4
    let nib = ((v >> shift) & 15U).reinterpret_as_int()
    out = out + String::from_array([chars[nib]])
    i = i + 1
  }
  out
}

///|
fn format_guid_uuid(g : GuidIr) -> String {
  let d1 = hex_digits(g.data1, 8, false)
  let d2 = hex_digits(g.data2.to_int().reinterpret_as_uint(), 4, false)
  let d3 = hex_digits(g.data3.to_int().reinterpret_as_uint(), 4, false)
  let mut d4a = ""
  let mut d4b = ""
  let mut i = 0
  while i < 8 {
    let b = if i < g.data4.length() {
      g.data4[i].to_int().reinterpret_as_uint()
    } else {
      0U
    }
    let s = hex_digits(b, 2, false)
    if i < 2 {
      d4a = d4a + s
    } else {
      d4b = d4b + s
    }
    i = i + 1
  }
  "\{d1}-\{d2}-\{d3}-\{d4a}-\{d4b}"
}

///|
fn com_type_desc(ty : TypeIr) -> String {
  if ty.name.is_empty() {
    ty.kind
  } else {
    "\{ty.kind}:\{ty.name}"
  }
}

///|
/// Map a COM vtable return type to (moonbit_type, wrap_kind).
/// 32-bit integer returns go through `ComPtr::call0..call6`; 64-bit integer /
/// pointer returns (`i64`/`u64`) and `r4`/`r8` (`f32`/`f64`) go through the
/// float-capable `ComPtr::callf_*` trampolines. By-value struct returns use a
/// hidden return pointer under MSVC C++ and stay skipped.
fn com_map_ret(ty0 : TypeIr) -> (String, String)? {
  let ty = normalize_type(ty0)
  match ty.kind {
    "void" => Some(("Unit", "unit"))
    "i4" | "i2" | "i1" => Some(("Int32", "i32"))
    "u4" | "u2" | "u1" => Some(("UInt32", "u32"))
    "bool" => Some(("Bool", "bool"))
    "r4" => Some(("Float", "f32"))
    "r8" => Some(("Double", "f64"))
    "u8" | "usize" | "ptr" | "class" | "fnptr" => Some(("UInt64", "u64"))
    "i8" => Some(("Int64", "i64"))
    "isize" =>
      if isize_moon_type(ty.name) == "Int64" {
        Some(("Int64", "i64"))
      } else {
        Some(("UInt64", "u64"))
      }
    _ => None
  }
}

///|
/// Map a COM vtable parameter type to (moonbit_type, to_u64_kind).
/// `class` is a COM interface pointer (`UInt64`); `ptr` is any pointer (`UInt64`).
/// `r4`/`r8` map to `Float`/`Double` (kinds `f32`/`f64`, passed in XMM registers
/// via `ComPtr::callf_*`).
fn com_map_param(ty0 : TypeIr) -> (String, String)? {
  let ty = normalize_type(ty0)
  match ty.kind {
    "ptr" | "class" | "fnptr" | "u8" | "usize" => Some(("UInt64", "id"))
    "isize" =>
      if isize_moon_type(ty.name) == "Int64" {
        Some(("Int64", "i64"))
      } else {
        Some(("UInt64", "id"))
      }
    "i8" => Some(("Int64", "i64"))
    "u4" => Some(("UInt32", "u32"))
    "i4" | "i1" => Some(("Int32", "i32"))
    "u2" => Some(("UInt16", "u16"))
    "i2" => Some(("Int16", "i16"))
    "u1" => Some(("Byte", "u8"))
    "bool" => Some(("Bool", "bool"))
    "r4" => Some(("Float", "f32"))
    "r8" => Some(("Double", "f64"))
    "valuetype" =>
      match map_byval_struct(ty.name) {
        Some("Int32") => Some(("Int32", "i32"))
        Some("Int64") => Some(("Int64", "i64"))
        _ => None
      }
    _ => None
  }
}

///|
fn com_arg_to_u64(arg : String, conv : String) -> String {
  match conv {
    "id" => arg
    "i64" => "\{arg}.reinterpret_as_uint64()"
    "u32" => "\{arg}.to_uint64()"
    "i32" => "\{arg}.to_int64().reinterpret_as_uint64()"
    "u16" => "\{arg}.to_uint64()"
    "i16" => "\{arg}.to_int64().reinterpret_as_uint64()"
    "u8" => "\{arg}.to_uint64()"
    "bool" => "if \{arg} { 1UL } else { 0UL }"
    "f32" => "@Win32Runtime.f32_arg(\{arg})"
    "f64" => "@Win32Runtime.f64_arg(\{arg})"
    _ => arg
  }
}

///|
/// How one COM argument reaches the trampoline.
priv enum ComArg {
  /// Plain register/stack value: the `UInt64` expression to pass.
  Val(String)
  /// By-value struct of size 1/2/4/8 given as `Bytes`: integer register bits.
  RegStruct(String, Int32)
  /// By-value struct of any other size given as `Bytes`: pointer to a fresh
  /// caller copy (`copy` local name, size).
  CopyStruct(String, String, Int32)
}

///|
fn emit_com_method(
  iface_name : String,
  m : ComMethodIr,
  seen_names : Map[String, Bool],
  sizes~ : Map[String, Int32] = Map([]),
) -> String {
  if m.slot == 2 && m.name == "Release" {
    return "// vtable[2]: Release -> see \{iface_name}::release()\n"
  }
  let np = m.params.length()
  // By-value struct return: MSVC C++ member functions always return a
  // user-defined type through a hidden pointer passed right after `this`
  // (RAX = that pointer), whatever its size.
  let ret_struct : (String, Int32)? = {
    let rt = normalize_type(m.ret)
    if rt.kind == "valuetype" && !rt.name.is_empty() {
      match sizes.get(rt.name) {
        Some(sz) if sz > 0 => Some((rt.name, sz))
        _ =>
          return "// skipped \{iface_name}::\{m.name} (vtable[\{m.slot}]): unsupported return type \{com_type_desc(m.ret)}\n"
      }
    } else {
      None
    }
  }
  let nargs = np + (if ret_struct is Some(_) { 1 } else { 0 })
  if nargs > 12 {
    return "// skipped \{iface_name}::\{m.name} (vtable[\{m.slot}]): \{np} params (>12)\n"
  }
  let (ret_ty, ret_wrap) = match ret_struct {
    Some(_) => ("Bytes", "struct")
    None =>
      match com_map_ret(m.ret) {
        None =>
          return "// skipped \{iface_name}::\{m.name} (vtable[\{m.slot}]): unsupported return type \{com_type_desc(m.ret)}\n"
        Some(pair) => pair
      }
  }
  let param_decls : Array[String] = []
  let call_args : Array[ComArg] = []
  let docs : Array[String] = []
  let seen_params : Map[String, Bool] = Map([])
  let mut fp_mask = 0
  let mut pos = 0
  match ret_struct {
    Some((sname, sz)) => {
      seen_params.set("struct_ret", true)
      call_args.push(Val("@Win32Runtime.bytes_ptr(struct_ret)"))
      docs.push(
        "/// Returns `\{sname}` by value (\{sz} bytes, via the MSVC hidden return pointer).\n",
      )
      pos = 1
    }
    None => ()
  }
  let mut i = 0
  while i < np {
    let p = m.params[i]
    let base_arg = param_arg_name(p, i)
    let mut arg = base_arg
    let mut suffix = i
    while seen_params.contains(arg) {
      arg = "\{base_arg}_\{suffix}"
      suffix = suffix + 1
    }
    seen_params.set(arg, true)
    match com_map_param(p.ty) {
      Some((mbt_ty, conv)) => {
        if conv == "f32" || conv == "f64" {
          fp_mask = fp_mask | (1 << pos)
        }
        param_decls.push("\{arg} : \{mbt_ty}")
        call_args.push(Val(com_arg_to_u64(arg, conv)))
      }
      None =>
        match generic_byval_struct(p.ty, sizes) {
          Some((sname, sz)) => {
            param_decls.push("\{arg} : Bytes")
            match reg_struct_type(sz) {
              Some(_) => {
                call_args.push(RegStruct(arg, sz))
                docs.push(
                  "/// `\{arg}`: `\{sname}` by value (\{sz} bytes, passed in an integer register).\n",
                )
              }
              None => {
                let mut copy = "\{arg}_copy"
                while seen_params.contains(copy) {
                  copy = copy + "_"
                }
                seen_params.set(copy, true)
                call_args.push(CopyStruct(arg, copy, sz))
                docs.push(
                  "/// `\{arg}`: `\{sname}` by value (\{sz} bytes, passed as a pointer to a fresh copy).\n",
                )
              }
            }
          }
          None =>
            return "// skipped \{iface_name}::\{m.name} (vtable[\{m.slot}]): unsupported param \{arg} (\{com_type_desc(p.ty)})\n"
        }
    }
    pos = pos + 1
    i = i + 1
  }
  let mut fn_name = to_snake(m.name)
  if fn_name.is_empty() {
    fn_name = "vtable_\{m.slot}"
  }
  if is_mbt_keyword(fn_name) {
    fn_name = fn_name + "_"
  }
  if seen_names.contains(fn_name) {
    let base = fn_name
    fn_name = "\{base}_v\{m.slot}"
    let mut k = 2
    while seen_names.contains(fn_name) {
      fn_name = "\{base}_v\{m.slot}_\{k}"
      k = k + 1
    }
  }
  seen_names.set(fn_name, true)
  let mut sig_params = "self : \{iface_name}"
  for pd in param_decls {
    sig_params = sig_params + ", " + pd
  }
  // Statements around the call: hidden return buffer, by-value struct copies.
  let pre : Array[String] = []
  let post : Array[String] = []
  match ret_struct {
    Some((_, sz)) =>
      pre.push("let struct_ret = @Win32Runtime.struct_alloc(\{sz})")
    None => ()
  }
  let arg_exprs : Array[String] = []
  for ca in call_args {
    match ca {
      Val(s) => arg_exprs.push(s)
      RegStruct(a, sz) =>
        arg_exprs.push("@Win32Runtime.struct_arg(\{a}, \{sz})")
      CopyStruct(a, copy, sz) => {
        pre.push("let \{copy} = @Win32Runtime.struct_copy(\{a}, \{sz})")
        post.push("@Win32Runtime.keep_alive(\{copy})")
        arg_exprs.push("@Win32Runtime.bytes_ptr(\{copy})")
      }
    }
  }
  match ret_struct {
    Some(_) => post.push("@Win32Runtime.keep_alive(struct_ret)")
    None => ()
  }
  // Integer-only methods with 32-bit (or ignored) returns use call0..call12;
  // anything with r4/r8 params or a 64-bit / floating return uses callf_*
  // (<= 6 args) or callf12_* (7..12 args).
  let use_callf = fp_mask != 0 ||
    ret_wrap == "f32" ||
    ret_wrap == "f64" ||
    ret_wrap == "u64" ||
    ret_wrap == "i64"
  let n = arg_exprs.length()
  let call_s = if use_callf {
    let (width, prefix) = if n > 6 { (12, "callf12") } else { (6, "callf") }
    let tramp = match ret_wrap {
      "f32" => "\{prefix}_f32"
      "f64" => "\{prefix}_f64"
      _ => "\{prefix}_i64"
    }
    let mut s = "self.0.\{tramp}(\{m.slot}"
    let mut k = 0
    while k < width {
      s = s + ", " + (if k < n { arg_exprs[k] } else { "0UL" })
      k = k + 1
    }
    s + ", \{fp_mask})"
  } else {
    let mut s = "self.0.call\{n}(\{m.slot}"
    for ca in arg_exprs {
      s = s + ", " + ca
    }
    s + ")"
  }
  let wrap = fn(v : String) -> String {
    if use_callf {
      match ret_wrap {
        "unit" | "struct" => "ignore(\{v})"
        "i32" => "\{v}.to_int()"
        "u32" => "\{v}.to_int().reinterpret_as_uint()"
        "bool" => "(\{v} & 0xFFL) != 0L"
        "u64" => "\{v}.reinterpret_as_uint64()"
        _ => v
      }
    } else {
      match ret_wrap {
        "unit" | "struct" => "ignore(\{v})"
        "u32" => "\{v}.reinterpret_as_uint()"
        "bool" => "\{v} != 0"
        _ => v
      }
    }
  }
  let body = if pre.is_empty() && post.is_empty() {
    wrap(call_s)
  } else {
    let lines : Array[String] = pre.copy()
    let tail = if ret_wrap == "unit" || ret_wrap == "struct" {
      lines.push(wrap(call_s))
      if ret_wrap == "struct" {
        Some("struct_ret")
      } else {
        None
      }
    } else {
      lines.push("let result = \{wrap(call_s)}")
      Some("result")
    }
    for l in post {
      lines.push(l)
    }
    match tail {
      Some(t) => lines.push(t)
      None => ()
    }
    lines.join("\n  ")
  }
  let mut doc = ""
  for d in docs {
    doc = doc + d
  }
  let (msum, mlink) = win32_doc("\{iface_name}.\{m.name}")
  let mdocs = doc_line(msum) +
    (if mlink.is_empty() { "" } else { "/// Docs: <\{mlink}>\n" })
  "///|\n/// vtable[\{m.slot}]: `\{iface_name}::\{m.name}`\n\{mdocs}\{doc}pub fn \{iface_name}::\{fn_name}(\{sig_params}) -> \{ret_ty} {\n  \{body}\n}\n"
}

///|
fn emit_interface(
  iface : InterfaceIr,
  sizes~ : Map[String, Int32] = Map([]),
  doc_url~ : String = "",
  iface_names~ : Map[String, Bool] = Map([]),
  emitted_structs~ : Map[String, Int32] = Map([]),
) -> String {
  let mut out = ""
  let snake = to_snake(iface.name)
  match iface.guid {
    Some(g) => {
      let uuid = format_guid_uuid(g)
      let d1 = "0x" + hex_digits(g.data1, 8, true) + "U"
      let d2 = "0x" +
        hex_digits(g.data2.to_int().reinterpret_as_uint(), 4, true)
      let d3 = "0x" +
        hex_digits(g.data3.to_int().reinterpret_as_uint(), 4, true)
      out = out + "///|\n"
      out = out + "/// `IID_\{iface.name}` = `{\{uuid}}`.\n"
      out = out + "pub fn iid_\{snake}() -> @Win32Runtime.Guid {\n"
      out = out + "  @Win32Runtime.Guid::new(\n"
      out = out + "    \{d1},\n"
      out = out + "    \{d2},\n"
      out = out + "    \{d3},\n"
      let mut i = 0
      while i < 8 {
        let b = if i < g.data4.length() {
          g.data4[i].to_int().reinterpret_as_uint()
        } else {
          0U
        }
        let bh = hex_digits(b, 2, true)
        out = out + "    b'\\x\{bh}',\n"
        i = i + 1
      }
      out = out + "  )\n}\n\n"
    }
    None => ()
  }
  let inherits = if iface.base.is_empty() {
    ""
  } else {
    " (inherits `\{iface.base}`)"
  }
  out = out + "///|\n"
  out = out +
    "/// COM interface `\{iface.name}`\{inherits}.\n" +
    doc_line(win32_summary(iface.name))
  if !doc_url.is_empty() {
    out = out + "/// Docs: <\{doc_url}>\n"
  }
  out = out + "pub struct \{iface.name}(@Win32Runtime.ComPtr)\n\n"
  out = out + "///|\n"
  out = out +
    "/// Adopt an owned `ComPtr` that already is a `\{iface.name}` (no QueryInterface).\n"
  out = out +
    "pub fn \{iface.name}::from_com_ptr(ptr : @Win32Runtime.ComPtr) -> \{iface.name} {\n"
  out = out + "  \{iface.name}(ptr)\n"
  out = out + "}\n\n"
  out = out + "///|\n"
  out = out + "/// Adopt a raw `+1` interface pointer (`None` for NULL).\n"
  out = out +
    "pub fn \{iface.name}::from_raw(raw : UInt64) -> \{iface.name}? {\n"
  out = out + "  match @Win32Runtime.ComPtr::from_raw(raw) {\n"
  out = out + "    Some(ptr) => Some(\{iface.name}(ptr))\n"
  out = out + "    None => None\n"
  out = out + "  }\n"
  out = out + "}\n\n"
  out = out + "///|\n"
  out = out + "/// The underlying `ComPtr` (still owned by `self`).\n"
  out = out +
    "pub fn \{iface.name}::as_com_ptr(self : \{iface.name}) -> @Win32Runtime.ComPtr {\n"
  out = out + "  self.0\n"
  out = out + "}\n\n"
  out = out + "///|\n"
  out = out +
    "/// Raw interface address (`0` once released); keep `self` alive while it is used.\n"
  out = out +
    "pub fn \{iface.name}::raw_ptr(self : \{iface.name}) -> UInt64 {\n"
  out = out + "  self.0.raw()\n"
  out = out + "}\n\n"
  out = out + "///|\n"
  out = out +
    "/// `IUnknown::Release` (idempotent; returns the new reference count).\n"
  out = out +
    "pub fn \{iface.name}::release(self : \{iface.name}) -> UInt32 {\n"
  out = out + "  self.0.release()\n"
  out = out + "}\n"
  let seen_names : Map[String, Bool] = Map([
    ("from_com_ptr", true),
    ("from_raw", true),
    ("as_com_ptr", true),
    ("raw_ptr", true),
    ("release", true),
    ("query_interface", true),
    ("cast", true),
    ("query_as", true),
    ("cast_as", true),
  ])
  if iface.guid is Some(_) {
    seen_names.set("iid", true)
    seen_names.set("query", true)
    out = out + "\n///|\n/// IID of `\{iface.name}`.\n"
    out = out +
      "pub fn \{iface.name}::iid() -> @Win32Runtime.Guid {\n  iid_\{snake}()\n}\n"
    out = out + "\n///|\n/// `QueryInterface` `obj` for `\{iface.name}`.\n"
    out = out +
      "pub fn \{iface.name}::query(obj : @Win32Runtime.ComPtr) -> \{iface.name} raise @Win32Runtime.Win32Failure {\n  \{iface.name}(obj.query_interface(\{iface.name}::iid()))\n}\n"
    out = out +
      "\n///|\npub impl @Win32Runtime.ComInterface for \{iface.name} with com_iid(_) {\n  \{iface.name}::iid()\n}\n"
    out = out +
      "\n///|\npub impl @Win32Runtime.ComInterface for \{iface.name} with com_from_ptr(p) {\n  \{iface.name}::from_com_ptr(p)\n}\n"
    out = out +
      "\n///|\n#deprecated(\"use \{iface.name}::iid / \{iface.name}::from_com_ptr\")\npub extend \{iface.name} with @Win32Runtime.ComInterface::{com_iid, com_from_ptr}\n"
    out = out +
      "\n///|\npub impl @Win32Runtime.IsComInterface for \{iface.name} with iid() {\n  \{iface.name}::iid()\n}\n"
    out = out +
      "\n///|\npub impl @Win32Runtime.IsComInterface for \{iface.name} with from_com_ptr(p) {\n  \{iface.name}::from_com_ptr(p)\n}\n"
    out = out +
      "\n///|\npub impl @Win32Runtime.IsComInterface for \{iface.name} with as_com_ptr(self) {\n  self.0\n}\n"
    out = out +
      "\n///|\npub impl @Win32Runtime.AsComPtr for \{iface.name} with as_com_ptr(self) {\n  self.0\n}\n"
  } else {
    out = out +
      "\n///|\npub impl @Win32Runtime.AsComPtr for \{iface.name} with as_com_ptr(self) {\n  self.0\n}\n"
  }
  out = out + "\n///|\n/// `IUnknown::QueryInterface` for an arbitrary IID.\n"
  out = out +
    "pub fn \{iface.name}::query_interface(self : \{iface.name}, iid : @Win32Runtime.Guid) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {\n  self.0.query_interface(iid)\n}\n"
  out = out +
    "\n///|\n/// Query this COM object for another typed COM interface `T`.\n"
  out = out +
    "pub fn[T : @Win32Runtime.ComInterface] \{iface.name}::cast(self : \{iface.name}) -> T raise @Win32Runtime.Win32Failure {\n  self.0.query_as()\n}\n"
  out = out +
    "\n///|\n/// Query this COM object for another typed COM interface `T : IsComInterface`.\n"
  out = out +
    "pub fn[T : @Win32Runtime.IsComInterface] \{iface.name}::query_as(self : \{iface.name}) -> T raise @Win32Runtime.Win32Failure {\n  self.0.query_interface_as()\n}\n"
  out = out +
    "\n///|\n/// Try querying this COM object for `T : IsComInterface`; returns `None` if unsupported.\n"
  out = out +
    "pub fn[T : @Win32Runtime.IsComInterface] \{iface.name}::cast_as(self : \{iface.name}) -> T? {\n  try Some(self.0.query_interface_as()) catch {\n    _ => None\n  }\n}\n"
  if !iface.base.is_empty() && iface_names.contains(iface.base) {
    let base_fn = "to_" + to_snake(iface.base)
    seen_names.set(base_fn, true)
    out = out +
      "\n///|\n/// Upcast `\{iface.name}` to its base interface `\{iface.base}` (increments refcount).\n"
    out = out +
      "pub fn \{iface.name}::\{base_fn}(self : \{iface.name}) -> \{iface.base} {\n  \{iface.base}::from_com_ptr(self.0.clone())\n}\n"
  }
  for m in iface.methods {
    let before_names = seen_names.keys().collect()
    let raw_emitted = emit_com_method(iface.name, m, seen_names, sizes~)
    out = out + "\n" + raw_emitted
    if m.slot >= 3 && !raw_emitted.has_prefix("// skipped") {
      // Find the newly added raw method name in seen_names.
      let mut raw_fn = ""
      for k, _ in seen_names {
        if !before_names.contains(k) {
          raw_fn = k
          break
        }
      }
      if !raw_fn.is_empty() {
        out = out +
          emit_com_checked_method(
            iface.name,
            m,
            raw_fn,
            seen_names,
            sizes,
            iface_names,
            emitted_structs,
          )
      }
    }
  }
  if !seen_names.contains("tap") {
    out = out +
      "\n///|\npub extend \{iface.name} with @Win32Runtime.AsComPtr::{tap}\n"
  }
  out
}

///|
fn sorted_methods(xs : Array[MethodIr]) -> Array[MethodIr] {
  let ys = xs.copy()
  let n = ys.length()
  let mut i = 1
  while i < n {
    let key = ys[i]
    let mut j = i
    // lexical_compare: String::compare is length-first, not dictionary order.
    while j > 0 && ys[j - 1].name.lexical_compare(key.name) > 0 {
      ys[j] = ys[j - 1]
      j = j - 1
    }
    ys[j] = key
    i = i + 1
  }
  ys
}

///|
/// Map a Win32 ImplMap DLL name to its MSVC import library (`.lib`), if standard.
/// API-set DLLs (`api-ms-win-*` / `ext-ms-win-*`) are omitted here so package
/// `[link]` configs choose the umbrella import lib (`windowsapp.lib`, etc.).
fn dll_to_msvc_lib(dll : String) -> String? {
  let d = dll.to_lower()
  if d.is_empty() || d.has_prefix("api-ms-win-") || d.has_prefix("ext-ms-win-") {
    return None
  }
  match d {
    "winspool.drv" => Some("winspool.lib")
    "hhctrl.ocx" => Some("htmlhelp.lib")
    "bthprops.cpl" | "bluetoothapis.dll" => Some("bthprops.lib")
    "dsparse.dll" => Some("ntdsapi.lib")
    _ =>
      if d.has_suffix(".dll") {
        let stem = d[:d.length() - 4].to_owned()
        Some("\{stem}.lib")
      } else {
        None
      }
  }
}

///|
fn sort_strings(xs : Array[String]) -> Array[String] {
  let ys = xs.copy()
  let n = ys.length()
  let mut i = 1
  while i < n {
    let key = ys[i]
    let mut j = i
    while j > 0 && ys[j - 1].lexical_compare(key) > 0 {
      ys[j] = ys[j - 1]
      j = j - 1
    }
    ys[j] = key
    i = i + 1
  }
  ys
}

///|
pub fn emit_link_json(
  ir : UnitIr,
  pkg_name : String,
  libs : Array[String],
) -> String {
  let seen_dlls : Map[String, Bool] = Map([])
  let dll_list : Array[String] = []
  let seen_libs : Map[String, Bool] = Map([])
  let lib_list : Array[String] = []
  // Explicit [link] msvc_libs first
  for lib in libs {
    let l = lib.to_lower()
    if !l.is_empty() && !seen_libs.contains(l) {
      seen_libs.set(l, true)
      lib_list.push(l)
    }
  }
  // Collect DLLs and auto-infer any missing standard MSVC import libs
  for m in ir.methods {
    let d = m.dll.to_lower()
    if !d.is_empty() && !seen_dlls.contains(d) {
      seen_dlls.set(d, true)
      dll_list.push(d)
    }
    match dll_to_msvc_lib(d) {
      Some(inferred) =>
        if !seen_libs.contains(inferred) {
          seen_libs.set(inferred, true)
          lib_list.push(inferred)
        }
      None => ()
    }
  }
  if lib_list.length() == 0 {
    lib_list.push("kernel32.lib")
  }
  let sorted_dlls = sort_strings(dll_list)
  let sorted_libs = sort_strings(lib_list)
  let mut dlls = ""
  let mut i = 0
  while i < sorted_dlls.length() {
    if i > 0 {
      dlls = dlls + ", "
    }
    dlls = dlls + "\"\{sorted_dlls[i]}\""
    i = i + 1
  }
  let mut lib_s = ""
  let mut j = 0
  while j < sorted_libs.length() {
    if j > 0 {
      lib_s = lib_s + ", "
    }
    lib_s = lib_s + "\"\{sorted_libs[j]}\""
    j = j + 1
  }
  "{\n  \"package\": \"\{pkg_name}\",\n  \"dlls\": [\{dlls}],\n  \"msvc_libs\": [\{lib_s}]\n}\n"
}
