///|
/// Idiomatic ("Typed") wrappers derived from winmd metadata (`[typed]` table).
///
/// For each configured API the generator emits, next to the raw Sys extern, a
/// MoonBit-shaped wrapper whose signature is derived from the metadata:
/// - `[In]` `PWSTR` -> `String` (`name? : String` when `[Optional]`), passed through
///   the UTF-16 memcpy fast path (`@Win32Runtime.to_wide_cstr`);
/// - `BOOL` in -> `Bool`; `[Reserved]` params are dropped (pass 0);
/// - other `[Optional]` pointers and `*flags` integers -> labelled optional
///   args defaulting to 0;
/// - non-optional `[Out]` scalar pointers become return values;
/// - `BOOL` / `H*` handle returns with `SetLastError=true`, `HRESULT` and
///   `WIN32_ERROR` returns -> `raise @Win32Runtime.Win32Failure`; `BOOL` without
///   `SetLastError` -> `Bool`.
/// Names: `FooW` -> `foo`; a non-suffixed API keeps its snake name and the
/// raw extern moves to `<name>_sys` (the `[rename]` convention).

///|
priv struct TypedParam {
  /// Wrapper signature fragment (empty: not exposed).
  sig : String
  /// Wrapper parameter name (for host-stub `ignore`; empty when hidden).
  name : String
  /// Statements before the call.
  pre : Array[String]
  /// Argument passed to the Sys extern.
  arg : String
}

///|
priv struct TypedOut {
  read : String
  ty : String
}

///|
/// Default idiomatic name: `FooW` -> `foo`, otherwise `to_snake(api)`.
pub fn typed_default_name(api : String) -> String {
  let s = to_snake(api)
  if !is_wide_api(api) {
    s
  } else if s.has_suffix("_w") {
    s[:s.length() - 2].to_owned()
  } else {
    // `DsCrackSpn3W` -> `ds_crack_spn3w` (no underscore after a digit)
    s[:s.length() - 1].to_owned()
  }
}

///|
/// Wrapper name for `api` in `ir`: the explicit `[typed]` value, else
/// `typed_default_name`, falling back to the full snake name (keeping `_w`)
/// when the stripped name is another API's Sys name (`Module32FirstW` vs the
/// ANSI `Module32First`).
pub fn typed_name(ir : UnitIr, api : String, explicit : String) -> String {
  if !explicit.is_empty() {
    return explicit
  }
  let name = typed_default_name(api)
  if name == to_snake(api) {
    return name
  }
  for m in ir.methods {
    if m.name != api && to_snake(m.name) == name {
      return to_snake(api)
    }
  }
  name
}

///|
/// `CreateFileW`, `RegOpenKeyExW` (not `ShowWindow`).
pub fn is_wide_api(api : String) -> Bool {
  let n = api.length()
  n >= 2 &&
  api[n - 1] == 'W' &&
  (
    (api[n - 2] >= 'a' && api[n - 2] <= 'z') ||
    (api[n - 2] >= '0' && api[n - 2] <= '9')
  )
}

///|
/// ANSI twin of a W API: `CreateFileA`, `DnsValidateName_A`.
pub fn is_ansi_api(api : String) -> Bool {
  let n = api.length()
  n >= 2 &&
  api[n - 1] == 'A' &&
  (
    (api[n - 2] >= 'a' && api[n - 2] <= 'z') ||
    (api[n - 2] >= '0' && api[n - 2] <= '9') ||
    api[n - 2] == '_'
  )
}

///|
fn strip_hungarian(arg : String) -> String {
  match arg {
    "h_wnd" => return "hwnd"
    "w_param" | "l_param" => return arg
    _ => ()
  }
  let prefixes = [
    "lpsz_", "lpcsz_", "lpwstr_", "pwsz_", "pcwsz_", "pwz_", "pcwz_", "psz_", "pcsz_",
    "sz_", "lpc_", "lp_", "pdw_", "pc_", "p_", "dw_", "ul_", "b_", "f_", "u_", "n_",
    "w_", "h_",
  ]
  for p in prefixes {
    if arg.has_prefix(p) && arg.length() > p.length() {
      return arg[p.length():].to_owned()
    }
  }
  arg
}

///|
fn zero_literal(ty : String) -> String {
  match ty {
    "UInt32" | "UInt" => "0U"
    "UInt64" => "0UL"
    "Int64" => "0L"
    "Byte" => "b'\\x00'"
    "Double" => "0.0"
    "Float" => "(0.0 : Float)"
    "Bool" => "false"
    "Unit" => "()"
    _ => "0"
  }
}

///|
fn is_wide_string_param(p : ParamIr, nt : TypeIr) -> Bool {
  if nt.kind != "ptr" || (p.flags & PARAM_FLAG_OUT) != 0 {
    return false
  }
  match nt.name {
    "PWSTR" | "PCWSTR" | "LPWSTR" | "LPCWSTR" => true
    _ => false
  }
}

///|
/// `[Out] PWSTR` / `PSTR`: a caller-sized character buffer, never a scalar.
fn is_string_buffer(nt : TypeIr) -> Bool {
  match nt.name {
    "PWSTR" | "LPWSTR" | "PSTR" | "LPSTR" => true
    _ => false
  }
}

///|
fn is_ansi_string_param(p : ParamIr, nt : TypeIr) -> Bool {
  if nt.kind != "ptr" || (p.flags & PARAM_FLAG_OUT) != 0 {
    return false
  }
  match nt.name {
    "PSTR" | "PCSTR" | "LPSTR" | "LPCSTR" => true
    _ => false
  }
}

///|
/// `(MoonBit type, reader)` for a scalar behind an `[Out]` pointer.
fn out_scalar(nt : TypeIr) -> (String, String)? {
  match nt.inner {
    None => None
    Some(inner0) => {
      let inner = normalize_type(inner0)
      match inner.kind {
        "u4" => Some(("UInt32", "@Win32Runtime.read_u32_le"))
        "i4" =>
          if inner.name == "BOOL" {
            Some(("Bool", "@Win32Runtime.read_i32_le"))
          } else {
            Some(("Int32", "@Win32Runtime.read_i32_le"))
          }
        "u8" | "usize" => Some(("UInt64", "@Win32Runtime.read_u64_le"))
        "isize" =>
          if isize_moon_type(inner.name) == "Int64" {
            Some(("Int64", "@Win32Runtime.read_u64_le"))
          } else {
            Some(("UInt64", "@Win32Runtime.read_u64_le"))
          }
        "i8" => Some(("Int64", "@Win32Runtime.read_u64_le"))
        "u2" => Some(("UInt16", "@Win32Runtime.read_u16_le"))
        // Pointer-sized handle / address written by the callee (`PHKEY`, `void**`).
        "ptr" | "fnptr" | "class" =>
          Some(("UInt64", "@Win32Runtime.read_u64_le"))
        _ => None
      }
    }
  }
}

///|
fn is_handle_ret(nt : TypeIr) -> Bool {
  (nt.kind == "usize" || nt.kind == "isize" || nt.kind == "ptr") &&
  isize_moon_type(nt.name) == "UInt64" &&
  !nt.name.is_empty() &&
  (
    (nt.name.has_prefix("H") && nt.name != "HRESULT") ||
    nt.name.has_suffix("_HANDLE") ||
    nt.name == "SOCKET"
  )
}

///|
/// Emit the Windows wrapper + host stub for `m` named `name`, calling the Sys
/// extern `sys_name`. `Err(reason)` when the signature cannot be projected.
pub fn emit_typed_wrapper(
  m : MethodIr,
  name : String,
  sys_name : String,
  set_last_error : Bool,
  sizes~ : Map[String, Int32] = Map([]),
  raw~ : RawPtrConfig = RawPtrConfig::new(),
  doc_url~ : String = "",
  narrow_strings~ : Bool = true,
  sys_raises~ : Bool = false,
  c_symbol~ : String = "",
) -> Result[String, String] {
  let sig = method_sig(m, sizes, Map([]), raw)
  if sig.params.length() != m.params.length() {
    return Err("by-value struct return (hidden return buffer)")
  }
  let params : Array[TypedParam] = []
  let outs : Array[TypedOut] = []
  let used : Map[String, Bool] = Map([])
  let fixed_out_indices : Map[Int32, Bool] = Map([])
  for i, p in m.params {
    let (arg, sys_ty) = sig.params[i]
    let nt = normalize_type(p.ty)
    let mut pname = strip_hungarian(arg)
    if pname.is_empty() ||
      is_mbt_keyword(pname) ||
      pname == "inherit" ||
      used.contains(pname) {
      pname = arg
    }
    if is_mbt_keyword(pname) || used.contains(pname) {
      pname = pname + "_"
    }
    used.set(pname, true)
    if (p.flags & PARAM_FLAG_RESERVED) != 0 && sys_ty != "Bytes" {
      params.push({ sig: "", name: "", pre: [], arg: zero_literal(sys_ty), })
    } else if is_ansi_string_param(p, nt) {
      // Narrow strings: only for APIs without a W twin (`GetProcAddress`,
      // OIDs, DNS names), encoded as UTF-8 (ASCII-safe).
      if is_ansi_api(m.name) || !narrow_strings {
        return Err("ANSI string parameter `\{arg}` (use the W variant)")
      }
      let a = "\{pname}_a"
      if p.nullable() {
        params.push({
          sig: "\{pname}? : String",
          name: pname,
          pre: [
            "let \{a} = \{pname}.map(@Win32Runtime.to_cstr)",
            "defer @Win32Runtime.keep_alive_opt(\{a})",
          ],
          arg: "@Win32Runtime.cstr_ptr_opt(\{a})",
        })
      } else {
        params.push({
          sig: "\{pname} : String",
          name: pname,
          pre: [
            "let \{a} = @Win32Runtime.to_cstr(\{pname})",
            "defer @Win32Runtime.keep_alive(\{a})",
          ],
          arg: "@Win32Runtime.cstr_ptr(\{a})",
        })
      }
    } else if is_wide_string_param(p, nt) {
      let w = "\{pname}_w"
      if p.nullable() {
        params.push({
          sig: "\{pname}? : String",
          name: pname,
          pre: [
            "let \{w} = \{pname}.map(@Win32Runtime.to_wide_cstr)",
            "defer @Win32Runtime.keep_alive_opt(\{w})",
          ],
          arg: "@Win32Runtime.wide_cstr_ptr_opt(\{w})",
        })
      } else {
        params.push({
          sig: "\{pname} : String",
          name: pname,
          pre: [
            "let \{w} = @Win32Runtime.to_wide_cstr(\{pname})",
            "defer @Win32Runtime.keep_alive(\{w})",
          ],
          arg: "@Win32Runtime.wide_cstr_ptr(\{w})",
        })
      }
    } else if (sys_ty == "Bytes" || sys_ty == "UInt64") &&
      nt.kind == "ptr" &&
      (p.flags & PARAM_FLAG_OUT) != 0 &&
      (p.flags & 0x1) == 0 &&
      (p.flags & PARAM_FLAG_ARRAY) == 0 &&
      !is_string_buffer(nt) &&
      out_scalar(nt) is Some((oty, reader)) {
      let v = "\{pname}_out"
      let use_fixed_extern = sys_ty == "Bytes" && !sys_raises
      let use_fixed = sys_ty != "Bytes" || use_fixed_extern
      let reader = if use_fixed { reader + "_fixed" } else { reader }
      let read = if oty == "Bool" {
        "\{reader}(\{v}, 0) != 0"
      } else if oty == "Int64" {
        "\{reader}(\{v}, 0).reinterpret_as_int64()"
      } else {
        "\{reader}(\{v}, 0)"
      }
      let pre = []
      let arg = if use_fixed_extern {
        fixed_out_indices.set(i, true)
        pre.push("let \{v} = FixedArray::make(8, b'\\x00')")
        v
      } else if sys_ty == "Bytes" {
        pre.push("let \{v} = Bytes::make(8, b'\\x00')")
        v
      } else {
        // [Optional] out pointer (Sys takes an address): always pass a buffer.
        pre.push("let \{v} = FixedArray::make(8, b'\\x00')")
        pre.push("defer @Win32Runtime.keep_alive_fixed(\{v})")
        "@Win32Runtime.fixed_bytes_ptr(\{v})"
      }
      params.push({ sig: "", name: "", pre, arg, })
      outs.push({ read, ty: oty, })
    } else if nt.kind == "i4" && nt.name == "BOOL" {
      params.push({
        sig: "\{pname} : Bool",
        name: pname,
        pre: [],
        arg: "if \{pname} { 1 } else { 0 }",
      })
    } else if sys_ty == "UInt64" &&
      nt.kind == "ptr" &&
      (p.flags & PARAM_FLAG_OUT) != 0 &&
      ((p.flags & PARAM_FLAG_ARRAY) != 0 || is_string_buffer(nt)) {
      // Caller-sized [Out] buffer passed by address in Sys: take a mutable
      // `FixedArray[Byte]` (the callee writes into it) and keep it alive
      // across the call instead of a raw address.
      if p.nullable() {
        params.push({
          sig: "\{pname}? : FixedArray[Byte]",
          name: pname,
          pre: ["defer @Win32Runtime.keep_alive_fixed_opt(\{pname})"],
          arg: "@Win32Runtime.fixed_bytes_ptr_opt(\{pname})",
        })
      } else {
        params.push({
          sig: "\{pname} : FixedArray[Byte]",
          name: pname,
          pre: ["defer @Win32Runtime.keep_alive_fixed(\{pname})"],
          arg: "@Win32Runtime.fixed_bytes_ptr(\{pname})",
        })
      }
    } else if sys_ty == "UInt64" &&
      (p.flags & PARAM_FLAG_OUT) == 0 &&
      (p.flags & PARAM_FLAG_RAII_CLOSE_HANDLE) != 0 &&
      (p.flags & PARAM_FLAG_DO_NOT_RELEASE) == 0 &&
      m.name != "FindClose" &&
      m.name != "SetStdHandle" &&
      m.name != "CreateIoCompletionPort" {
      if p.nullable() {
        params.push({
          sig: "\{pname}? : @Win32Runtime.OwnedHandle",
          name: pname,
          pre: ["defer @Win32Runtime.keep_alive_handle_opt(\{pname})"],
          arg: "@Win32Runtime.owned_handle_raw_opt(\{pname})",
        })
      } else {
        params.push({
          sig: "\{pname} : @Win32Runtime.OwnedHandle",
          name: pname,
          pre: ["defer @Win32Runtime.keep_alive_handle(\{pname})"],
          arg: "\{pname}.raw()",
        })
      }
    } else if p.nullable() && sys_ty == "UInt64" && nt.kind == "ptr" {
      params.push({
        sig: "\{pname}? : UInt64 = 0UL",
        name: pname,
        pre: [],
        arg: pname,
      })
    } else if (pname == "flags" || pname.has_suffix("_flags")) &&
      (sys_ty == "UInt32" || sys_ty == "Int32" || sys_ty == "UInt64") {
      params.push({
        sig: "\{pname}? : \{sys_ty} = \{zero_literal(sys_ty)}",
        name: pname,
        pre: [],
        arg: pname,
      })
    } else {
      params.push({
        sig: "\{pname} : \{sys_ty}",
        name: pname,
        pre: [],
        arg: pname,
      })
    }
  }
  if outs.length() > 6 {
    return Err("more than 6 [Out] scalars")
  }
  // Return projection.
  let rt = normalize_type(m.ret)
  let (ret_kind, ret_ty) = if rt.kind == "void" {
    ("unit", "Unit")
  } else if rt.name == "BOOL" || rt.name == "BOOLEAN" {
    if set_last_error {
      ("bool_raise", "Unit")
    } else {
      ("bool", "Bool")
    }
  } else if rt.name == "HRESULT" {
    ("hresult", "Unit")
  } else if rt.name == "WIN32_ERROR" {
    ("win32_error", "Unit")
  } else if rt.name == "NTSTATUS" {
    ("ntstatus", "Unit")
  } else if rt.name == "CONFIGRET" {
    ("configret", "Unit")
  } else if set_last_error &&
    sig.ret == "UInt64" &&
    (is_handle_ret(rt) || rt.kind == "ptr" || rt.kind == "fnptr") {
    ("handle", "UInt64")
  } else {
    ("raw", sig.ret)
  }
  let is_raii_handle_ret = ret_kind == "handle" &&
    (m.ret_flags & PARAM_FLAG_RAII_CLOSE_HANDLE) != 0 &&
    (m.ret_flags & PARAM_FLAG_DO_NOT_RELEASE) == 0 &&
    m.name != "GetStdHandle"
  let ret_ty = if is_raii_handle_ret {
    "@Win32Runtime.OwnedHandle"
  } else {
    ret_ty
  }
  // `sys_raises`: the Sys binding is lazy (newer than the floor) and raises
  // `RequiresWindows` itself, so the wrapper raises too.
  let raises = sys_raises ||
    ret_kind == "bool_raise" ||
    ret_kind == "hresult" ||
    ret_kind == "ntstatus" ||
    ret_kind == "configret" ||
    ret_kind == "win32_error" ||
    ret_kind == "handle"
  // With [Out] scalars: status returns yield the outs; a BOOL without
  // SetLastError yields `Some(outs)` / `None`; any other value is returned
  // first in a tuple with the outs.
  let outs_ty = match outs.length() {
    0 => ""
    1 => outs[0].ty
    _ => "(\{outs.map(o => o.ty).join(", ")})"
  }
  let shape = if outs.length() == 0 {
    "plain"
  } else if ret_ty == "Unit" {
    "outs"
  } else if ret_kind == "bool" {
    "option"
  } else {
    "tuple"
  }
  let final_ty = match shape {
    "plain" => ret_ty
    "outs" => outs_ty
    "option" => "\{outs_ty}?"
    _ => "(\{ret_ty}, \{outs.map(o => o.ty).join(", ")})"
  }
  // Positional parameters first, then labelled optional ones (call order of
  // the raw extern is unchanged: labelled args bind by name).
  let sigs = params.filter(p => !p.sig.is_empty()).map(p => p.sig)
  let sig_s = [
    ..sigs.filter(s => !s.contains("? :")),
    ..sigs.filter(s => s.contains("? :")),
  ].join(", ")
  let ret_s = if raises {
    "\{final_ty} raise @Win32Runtime.Win32Failure"
  } else {
    final_ty
  }
  // Windows body.
  let body : Array[String] = []
  for p in params {
    for s in p.pre {
      body.push(s)
    }
  }
  let out_ffi_name = "\{name}_out_ffi"
  let call_target = if fixed_out_indices.is_empty() {
    sys_name
  } else {
    out_ffi_name
  }
  let call = "\{call_target}(\{params.map(p => p.arg).join(", ")})"
  let out_expr : String = match outs.length() {
    0 => ""
    1 => outs[0].read
    _ => "(\{outs.map(o => o.read).join(", ")})"
  }
  match ret_kind {
    "unit" => body.push(call)
    "bool_raise" =>
      if rt.name == "BOOLEAN" {
        body.push("@Win32Runtime.check_win32_bool(\{call}.to_int())")
      } else {
        body.push("@Win32Runtime.check_win32_bool(\{call})")
      }
    "bool" => {
      let truth = if rt.name == "BOOLEAN" {
        "\{call} != b'\\x00'"
      } else {
        "\{call} != 0"
      }
      if shape == "option" {
        body.push("let ok = \{truth}")
      } else {
        body.push(truth)
      }
    }
    "hresult" => body.push("@Win32Runtime.check_hresult(\{call})")
    "win32_error" => body.push("@Win32Runtime.check_win32_error(\{call})")
    "ntstatus" => body.push("@Win32Runtime.check_ntstatus(\{call})")
    "configret" => body.push("@Win32Runtime.check_configret(\{call})")
    "handle" =>
      if is_raii_handle_ret {
        if shape == "tuple" {
          body.push(
            "let r = @Win32Runtime.OwnedHandle::from_raw_checked(\{call})",
          )
        } else {
          body.push("@Win32Runtime.OwnedHandle::from_raw_checked(\{call})")
        }
      } else if shape == "tuple" {
        body.push("let r = @Win32Runtime.check_win32_handle(\{call})")
      } else {
        body.push("@Win32Runtime.check_win32_handle(\{call})")
      }
    _ =>
      if shape == "tuple" {
        body.push("let r = \{call}")
      } else {
        body.push(call)
      }
  }
  match shape {
    "outs" => body.push(out_expr)
    "option" => body.push("if ok { Some(\{out_expr}) } else { None }")
    "tuple" => body.push("(r, \{outs.map(o => o.read).join(", ")})")
    _ => ()
  }
  // Docs.
  let mut doc = "///|\n/// `\{m.name}` (`\{m.dll}`), idiomatic form of the raw `\{sys_name}`.\n" +
    doc_line(win32_summary(m.name))
  match ret_kind {
    "bool_raise" | "handle" =>
      doc = doc +
        "/// Raises `Win32Failure::Win32ErrorCode(GetLastError())` on failure.\n"
    "hresult" =>
      doc = doc +
        "/// Raises `Win32Failure::HResultError(hr)` when `FAILED(hr)`.\n"
    "ntstatus" =>
      doc = doc +
        "/// Raises `Win32Failure::HResultError(HRESULT_FROM_NT(status))` when `!NT_SUCCESS(status)`.\n"
    "configret" =>
      doc = doc +
        "/// Raises `Win32Failure::Win32ErrorCode` (mapped from the `CR_*` code) unless `CR_SUCCESS`.\n"
    "win32_error" =>
      doc = doc +
        "/// Raises `Win32Failure::Win32ErrorCode(code)` unless it returns `ERROR_SUCCESS`.\n"
    _ => ()
  }
  match shape {
    "outs" =>
      doc = doc +
        "/// Returns the `[Out]` value\{if outs.length() > 1 { "s" } else { "" }}.\n"
    "option" =>
      doc = doc +
        "/// Returns the `[Out]` value\{if outs.length() > 1 { "s" } else { "" }} when the call returns `TRUE`, else `None`.\n"
    "tuple" => doc = doc + "/// Returns `(return value, [Out] values…)`.\n"
    _ => ()
  }
  doc = doc +
    (if raises {
      "/// Off Windows: raises `ERROR_CALL_NOT_IMPLEMENTED`.\n"
    } else {
      "/// Off Windows: returns a zero value.\n"
    })
  if !doc_url.is_empty() {
    doc = doc + "/// Docs: <\{doc_url}>\n"
  }
  let body = if m.name == "CloseHandle" &&
    params.length() == 1 &&
    !params[0].name.is_empty() {
    ["@Win32Runtime.unwrap_win32(\{params[0].name}.close())"]
  } else {
    body
  }
  let out_ffi_decl = if fixed_out_indices.is_empty() {
    ""
  } else {
    let eff_sym = if c_symbol.is_empty() { m.name } else { c_symbol }
    let ffi_params : Array[String] = []
    for j, sp in sig.params {
      let ty_s = if fixed_out_indices.contains(j) {
        "FixedArray[Byte]"
      } else {
        sp.1
      }
      ffi_params.push("\{sp.0} : \{ty_s}")
    }
    let mut attrs = "#cfg(platform=\"windows\")\n"
    if !sig.borrow_args.is_empty() {
      attrs = attrs + "#borrow(\{sig.borrow_args})\n"
    }
    "///|\n\{attrs}extern \"C\" fn \{out_ffi_name}(\{ffi_params.join(", ")}) -> \{sig.ret} = \"\{eff_sym}\"\n\n"
  }
  let win = "\{out_ffi_decl}\{doc}#cfg(platform=\"windows\")\npub fn \{name}(\{sig_s}) -> \{ret_s} {\n  \{body.join("\n  ")}\n}\n"
  // Host stub.
  let host_body : Array[String] = []
  for p in params {
    if !p.name.is_empty() {
      host_body.push("ignore(\{p.name})")
    }
  }
  let host_ret = if raises {
    "@Win32Runtime.raise_not_implemented()"
  } else {
    match shape {
      "option" => "None"
      "outs" =>
        if outs.length() == 1 {
          zero_literal(outs[0].ty)
        } else {
          "(\{outs.map(o => zero_literal(o.ty)).join(", ")})"
        }
      "tuple" =>
        "(\{zero_literal(ret_ty)}, \{outs.map(o => zero_literal(o.ty)).join(", ")})"
      _ => zero_literal(final_ty)
    }
  }
  let host_ret_s = ret_s
  host_body.push(host_ret)
  let host = "///|\n#cfg(not(platform=\"windows\"))\npub fn \{name}(\{sig_s}) -> \{host_ret_s} {\n  \{host_body.join("\n  ")}\n}\n"
  let avail = if sys_raises && name != sys_name {
    "\n///|\n/// Whether `\{m.name}` is available on the running OS.\n#cfg(platform=\"windows\")\npub fn \{name}_available() -> Bool {\n  \{sys_name}_available()\n}\n\n///|\n#cfg(not(platform=\"windows\"))\npub fn \{name}_available() -> Bool {\n  false\n}\n"
  } else {
    ""
  }
  Ok(win + "\n" + host + avail)
}

///|
/// `renames` plus `<snake>_sys` for every non-`W` `[typed]` API whose
/// wrapper takes over the snake name (explicit `[rename]`s win).
pub fn typed_renames(
  ir : UnitIr,
  typed : Map[String, String],
  renames : Map[String, String],
) -> Map[String, String] {
  if typed.is_empty() {
    return renames
  }
  let out : Map[String, String] = Map([])
  for k, v in renames {
    out.set(k, v)
  }
  for m in ir.methods {
    guard typed.get(m.name) is Some(explicit) else { continue }
    let name = typed_name(ir, m.name, explicit)
    if !out.contains(m.name) && name == to_snake(m.name) {
      out.set(m.name, to_snake(m.name) + "_sys")
    }
  }
  out
}

///|
/// `[typed]` problems: unknown APIs, signatures that cannot be projected and
/// name collisions with Sys externs or other wrappers.
pub fn typed_problems(
  ir : UnitIr,
  typed : Map[String, String],
  renames : Map[String, String],
  raw~ : RawPtrConfig = RawPtrConfig::new(),
) -> Array[String] {
  let out : Array[String] = []
  if typed.is_empty() {
    return out
  }
  let eff = typed_renames(ir, typed, renames)
  let by_name : Map[String, MethodIr] = Map([])
  let taken : Map[String, String] = Map([])
  for m in ir.methods {
    by_name.set(m.name, m)
    taken.set(method_sig(m, ir.struct_sizes, eff, raw).fn_name, m.name)
  }
  for api, explicit in typed {
    match by_name.get(api) {
      None =>
        out.push("\{api}: not in this package's methods (add to [allowlist]?)")
      Some(m) => {
        let name = typed_name(ir, api, explicit)
        match taken.get(name) {
          Some(other) =>
            out.push("\{api}: wrapper name `\{name}` collides with `\{other}`")
          None => taken.set(name, api)
        }
        let sys_name = method_sig(m, ir.struct_sizes, eff, raw).fn_name
        match
          emit_typed_wrapper(
            m,
            name,
            sys_name,
            ir.sets_last_error(api),
            sizes=ir.struct_sizes,
            raw~,
            narrow_strings=!has_wide_twin(ir, api),
          ) {
          Ok(_) => ()
          Err(e) => out.push("\{api}: \{e}")
        }
      }
    }
  }
  out
}

///|
/// `api` has a `<api>W` twin in `ir` (so `api` itself is the ANSI form).
pub fn has_wide_twin(ir : UnitIr, api : String) -> Bool {
  let w = api + "W"
  ir.methods.iter().any(m => m.name == w)
}
