///|
/// Extensions for Win32 emitter:
/// - WIN-05: Static GUID (`CLSID_*`, `FOLDERID_*`, `GUID_*`) and PropertyKey
///   (`PKEY_*`, `DEVPKEY_*`) emitters.
/// - WIN-08: Fixed inline array (`LEN_*`, `ELEM_SIZE_*`) and `[NativeBitfield]`
///   (`BITOFF_*`, `BITLEN_*`) constants.
/// - WIN-04: Opt-in typed Win32 struct codecs (`pub(all) struct`, `from_buf`,
///   `to_buf`, `size`, `zero`), typed COM helpers (`query`, `cast`, `to_<base>`,
///   `*_checked`), and Win32 COM `[implement]` codegen (`<IFoo>Impl`,
///   `<IFoo>::vtable_spec`, `<IFoo>::implement`).

///|
fn guid_literal_expr(g : GuidIr) -> String {
  let d1 = "0x" + hex_digits(g.data1, 8, true) + "U"
  let d2 = "0x" + hex_digits(g.data2.to_int().reinterpret_as_uint(), 4, true)
  let d3 = "0x" + hex_digits(g.data3.to_int().reinterpret_as_uint(), 4, true)
  let sb = StringBuilder()
  sb.write_string("@Win32Runtime.Guid::new(\{d1}, \{d2}, \{d3}")
  let mut i = 0
  while i < 8 {
    let b = if i < g.data4.length() {
      g.data4[i].to_int().reinterpret_as_uint()
    } else {
      0U
    }
    let bh = hex_digits(b, 2, true)
    sb.write_string(", b'\\x\{bh}'")
    i = i + 1
  }
  sb.write_string(")")
  sb.to_string()
}

///|
fn emit_guid_consts_section(
  guids : Array[GuidConstIr],
  seen_fns : Map[String, Bool],
) -> String {
  if guids.is_empty() {
    return ""
  }
  let sorted = guids.copy()
  sorted.sort_by((a, b) => a.name.lexical_compare(b.name))
  let sb = StringBuilder()
  for g in sorted {
    let mut fn_name = to_snake(g.name)
    if fn_name.is_empty() {
      continue
    }
    if is_mbt_keyword(fn_name) {
      fn_name = fn_name + "_"
    }
    if seen_fns.contains(fn_name) {
      continue
    }
    seen_fns.set(fn_name, true)
    let uuid = format_guid_uuid(g.guid)
    sb.write_string("///|\n/// `\{g.name}` = `{\{uuid}}`.\n")
    sb.write_string("pub fn \{fn_name}() -> @Win32Runtime.Guid {\n")
    sb.write_string("  \{guid_literal_expr(g.guid)}\n")
    sb.write_string("}\n\n")
  }
  sb.to_string()
}

///|
fn emit_property_keys_section(
  pkeys : Array[PropertyKeyIr],
  seen_fns : Map[String, Bool],
) -> String {
  if pkeys.is_empty() {
    return ""
  }
  let sorted = pkeys.copy()
  sorted.sort_by((a, b) => a.name.lexical_compare(b.name))
  let sb = StringBuilder()
  for pk in sorted {
    let mut fn_name = to_snake(pk.name)
    if fn_name.is_empty() {
      continue
    }
    if is_mbt_keyword(fn_name) {
      fn_name = fn_name + "_"
    }
    if seen_fns.contains(fn_name) {
      continue
    }
    seen_fns.set(fn_name, true)
    let uuid = format_guid_uuid(pk.guid)
    sb.write_string("///|\n/// `\{pk.name}` = `{\{uuid}}, \{pk.pid}`.\n")
    sb.write_string("pub fn \{fn_name}() -> @Win32Runtime.PropertyKey {\n")
    sb.write_string(
      "  @Win32Runtime.PropertyKey::new(\{guid_literal_expr(pk.guid)}, \{pk.pid}U)\n",
    )
    sb.write_string("}\n\n")
  }
  sb.to_string()
}

///|
fn emit_array_and_bitfield_consts(
  ir : UnitIr,
  referenced : Map[String, Bool],
  explicit_sizes : Map[String, Int32],
  seen_offsets : Map[String, Bool],
) -> String {
  let sb = StringBuilder()
  let seen_arr : Map[String, Bool] = Map([])
  let fields = ir.struct_fields.copy()
  fields.sort_by((a, b) => {
    let sc = a.struct_name.lexical_compare(b.struct_name)
    if sc != 0 {
      sc
    } else {
      a.field_name.lexical_compare(b.field_name)
    }
  })
  for sf in fields {
    if sf.array_len <= 0 {
      continue
    }
    if !referenced.contains(sf.struct_name) &&
      !explicit_sizes.contains(sf.struct_name) {
      continue
    }
    let key = "\{sf.struct_name}_\{sf.field_name}"
    if seen_arr.contains(key) {
      continue
    }
    seen_arr.set(key, true)
    sb.write_string(
      "///|\n/// Fixed inline array length of `\{sf.struct_name}.\{sf.field_name}`.\n",
    )
    sb.write_string("pub const LEN_\{key} : Int = \{sf.array_len}\n")
    sb.write_string(
      "///|\n/// Element byte size of `\{sf.struct_name}.\{sf.field_name}`.\n",
    )
    sb.write_string("pub const ELEM_SIZE_\{key} : Int = \{sf.elem_size}\n")
  }
  let bfs = ir.bitfields.copy()
  bfs.sort_by((a, b) => {
    let sc = a.struct_name.lexical_compare(b.struct_name)
    if sc != 0 {
      sc
    } else if a.byte_offset != b.byte_offset {
      a.byte_offset - b.byte_offset
    } else if a.bit_offset != b.bit_offset {
      a.bit_offset - b.bit_offset
    } else {
      a.field_name.lexical_compare(b.field_name)
    }
  })
  let seen_bf : Map[String, Bool] = Map([])
  for bf in bfs {
    if !referenced.contains(bf.struct_name) &&
      !explicit_sizes.contains(bf.struct_name) {
      continue
    }
    let key = "\{bf.struct_name}_\{bf.field_name}"
    if seen_bf.contains(key) {
      continue
    }
    seen_bf.set(key, true)
    if !seen_offsets.contains(key) {
      seen_offsets.set(key, true)
      sb.write_string(
        "///|\n/// `offsetof(\{bf.struct_name}, \{bf.field_name})` backing field (x64 bytes).\n",
      )
      sb.write_string("pub const OFF_\{key} : Int = \{bf.byte_offset}\n")
    }
    sb.write_string(
      "///|\n/// Bit offset of `\{bf.struct_name}.\{bf.field_name}`.\n",
    )
    sb.write_string("pub const BITOFF_\{key} : Int = \{bf.bit_offset}\n")
    sb.write_string(
      "///|\n/// Bit length of `\{bf.struct_name}.\{bf.field_name}`.\n",
    )
    sb.write_string("pub const BITLEN_\{key} : Int = \{bf.bit_length}\n")
  }
  if sb.to_string().length() > 0 {
    sb.write_char('\n')
  }
  sb.to_string()
}

///|
priv struct StructFieldCodec {
  mbt_name : String
  mbt_ty : String
  zero_expr : String
  read_fixed_expr : String // takes (buf_var, off_expr)
  write_expr : String // takes (buf_var, off_expr, val_expr)
  array_len : Int32
  elem_size : Int32
}

///|
fn sanitize_struct_field_name(raw : String) -> String {
  let mut s = to_snake(raw)
  s = s.trim_start(chars="_").to_owned()
  if s.is_empty() {
    return "field"
  }
  if is_mbt_keyword(s) ||
    s == "size" ||
    s == "zero" ||
    s == "from_buf" ||
    s == "from_fixed" ||
    s == "to_buf" ||
    s == "to_bytes" {
    s = s + "_"
  }
  s
}

///|
fn struct_scalar_codec(
  ty0 : TypeIr,
  emitted_structs : Map[String, Int32],
) -> (String, String, String, String)? {
  let ty = normalize_type(ty0)
  match ty.kind {
    "u1" | "i1" =>
      Some(
        (
          "Byte",
          "b'\\x00'",
          "\{ty_read_fixed_placeholder}[0]",
          "\{ty_write_placeholder}",
        ),
      )
    "bool" =>
      Some(
        (
          "Bool",
          "false",
          "(\{ty_read_fixed_placeholder}[0] != b'\\x00')",
          "if \{ty_val_placeholder} { b'\\x01' } else { b'\\x00' }",
        ),
      )
    "u2" =>
      Some(
        (
          "UInt16", "(0 : UInt16)", "@Win32Runtime.read_u16_le_fixed", "@Win32Runtime.write_u16_le",
        ),
      )
    "i2" => Some(("Int16", "(0 : Int16)", "I16", "I16"))
    "u4" =>
      Some(
        (
          "UInt32", "0U", "@Win32Runtime.read_u32_le_fixed", "@Win32Runtime.write_u32_le",
        ),
      )
    "i4" =>
      if ty.name == "BOOL" {
        Some(("Bool", "false", "BOOL", "BOOL"))
      } else {
        Some(
          (
            "Int32", "0", "@Win32Runtime.read_i32_le_fixed", "@Win32Runtime.write_i32_le",
          ),
        )
      }
    "u8" | "usize" | "ptr" | "class" | "fnptr" =>
      Some(
        (
          "UInt64", "0UL", "@Win32Runtime.read_u64_le_fixed", "@Win32Runtime.write_u64_le",
        ),
      )
    "i8" =>
      Some(
        (
          "Int64", "0L", "@Win32Runtime.read_i64_le_fixed", "@Win32Runtime.write_i64_le",
        ),
      )
    "isize" =>
      if isize_moon_type(ty.name) == "Int64" {
        Some(
          (
            "Int64", "0L", "@Win32Runtime.read_i64_le_fixed", "@Win32Runtime.write_i64_le",
          ),
        )
      } else {
        Some(
          (
            "UInt64", "0UL", "@Win32Runtime.read_u64_le_fixed", "@Win32Runtime.write_u64_le",
          ),
        )
      }
    "r4" =>
      Some(
        (
          "Float", "(0.0 : Float)", "@Win32Runtime.read_f32_le_fixed", "@Win32Runtime.write_f32_le",
        ),
      )
    "r8" =>
      Some(
        (
          "Double", "0.0", "@Win32Runtime.read_f64_le_fixed", "@Win32Runtime.write_f64_le",
        ),
      )
    "valuetype" =>
      if ty.name == "Guid" || ty.name == "GUID" {
        Some(
          (
            "@Win32Runtime.Guid", "@Win32Runtime.Guid::new(0U, (0 : UInt16), (0 : UInt16), b'\\x00', b'\\x00', b'\\x00', b'\\x00', b'\\x00', b'\\x00', b'\\x00', b'\\x00')",
            "GUID", "GUID",
          ),
        )
      } else if emitted_structs.contains(ty.name) {
        Some(
          (
            ty.name,
            "\{ty.name}::zero()",
            "STRUCT:\{ty.name}",
            "STRUCT:\{ty.name}",
          ),
        )
      } else {
        None
      }
    _ => None
  }
}

///|
let ty_read_fixed_placeholder : String = "__BYTE_READ__"

///|
let ty_write_placeholder : String = "__BYTE_WRITE__"

///|
let ty_val_placeholder : String = "__VAL__"

///|
fn render_field_read(tag : String, buf : String, off : String) -> String {
  if tag.has_prefix("__BYTE_READ__") {
    "\{buf}[\{off}]"
  } else if tag.has_prefix("(__BYTE_READ__") {
    "(\{buf}[\{off}] != b'\\x00')"
  } else if tag == "BOOL" {
    "(@Win32Runtime.read_i32_le_fixed(\{buf}, \{off}) != 0)"
  } else if tag == "I16" {
    "Int16::from_int(@Win32Runtime.read_i16_le_fixed(\{buf}, \{off}))"
  } else if tag == "GUID" {
    "@Win32Runtime.Guid::from_fixed(\{buf}, offset=\{off}).unwrap()"
  } else if tag.has_prefix("STRUCT:") {
    let sn = tag[7:].to_owned()
    "\{sn}::from_fixed(\{buf}, off=\{off})"
  } else {
    "\{tag}(\{buf}, \{off})"
  }
}

///|
fn render_field_write(
  tag : String,
  buf : String,
  off : String,
  val : String,
) -> String {
  if tag == "__BYTE_WRITE__" {
    "\{buf}[\{off}] = \{val}"
  } else if tag.contains("__VAL__") {
    "\{buf}[\{off}] = if \{val} { b'\\x01' } else { b'\\x00' }"
  } else if tag == "BOOL" {
    "@Win32Runtime.write_i32_le(\{buf}, \{off}, if \{val} { 1 } else { 0 })"
  } else if tag == "I16" {
    "@Win32Runtime.write_i16_le(\{buf}, \{off}, \{val}.to_int())"
  } else if tag == "GUID" {
    "let g_bytes = \{val}.to_bytes(); for gi in 0..<16 { \{buf}[\{off} + gi] = g_bytes[gi] }"
  } else if tag.has_prefix("STRUCT:") {
    "\{val}.to_buf(\{buf}, off=\{off})"
  } else {
    "\{tag}(\{buf}, \{off}, \{val})"
  }
}

///|
fn off_expr(base : String, delta : Int32) -> String {
  if delta == 0 {
    base
  } else {
    "\{base} + \{delta}"
  }
}

///|
fn emit_win32_typed_structs(
  ir : UnitIr,
  typed_structs : Array[String],
  referenced : Map[String, Bool],
  explicit_sizes : Map[String, Int32],
  iface_names : Map[String, Bool],
) -> (String, Map[String, Int32]) {
  if typed_structs.is_empty() {
    return ("", Map([]))
  }
  let emit_all = typed_structs.contains("*")
  let want_set : Map[String, Bool] = Map([])
  for s in typed_structs {
    if s != "*" {
      want_set.set(s, true)
    }
  }
  let by_struct : Map[String, Array[StructFieldIr]] = Map([])
  for sf in ir.struct_fields {
    // Only consider direct fields (or non-overlapping fields); skip raw union members.
    match by_struct.get(sf.struct_name) {
      Some(arr) => arr.push(sf)
      None => by_struct.set(sf.struct_name, [sf])
    }
  }
  let candidates : Array[String] = []
  for sname, fields in by_struct {
    if fields.is_empty() || iface_names.contains(sname) {
      continue
    }
    let want = want_set.contains(sname) ||
      (
        emit_all &&
        (referenced.contains(sname) || explicit_sizes.contains(sname))
      )
    if !want {
      continue
    }
    guard ir.struct_sizes.get(sname) is Some(sz) && sz > 0 else { continue }
    // Check non-overlapping offsets (exclude unions).
    let sorted = fields.copy()
    sorted.sort_by((a, b) => a.offset - b.offset)
    let mut overlap = false
    let mut prev_end = 0
    for f in sorted {
      if f.offset < prev_end {
        overlap = true
        break
      }
      prev_end = f.offset + f.size
    }
    if !overlap {
      candidates.push(sname)
    }
  }
  let sorted_cands = sort_strings(candidates)
  // Fixpoint: keep structs whose field types are primitives or other emitted structs.
  let emitted : Map[String, Int32] = Map([])
  let mut changed = true
  while changed {
    changed = false
    for sname in sorted_cands {
      if emitted.contains(sname) {
        continue
      }
      let fields = by_struct.get(sname).unwrap_or([])
      let ok = fields
        .iter()
        .all(f => struct_scalar_codec(f.ty, emitted) is Some(_))
      if ok {
        emitted.set(sname, ir.struct_sizes.get(sname).unwrap_or(0))
        changed = true
      }
    }
  }
  let sb = StringBuilder()
  for sname in sorted_cands {
    if !emitted.contains(sname) {
      continue
    }
    let sz = emitted.get(sname).unwrap_or(0)
    let raw_fields = by_struct.get(sname).unwrap_or([]).copy()
    raw_fields.sort_by((a, b) => a.offset - b.offset)
    let seen_fnames : Map[String, Bool] = Map([])
    let codecs : Array[(StructFieldIr, StructFieldCodec)] = []
    for f in raw_fields {
      guard struct_scalar_codec(f.ty, emitted) is Some((ety, ezero, rtag, wtag)) else {
        continue
      }
      let mut fnm = sanitize_struct_field_name(f.field_name)
      let mut k = 2
      while seen_fnames.contains(fnm) {
        fnm = "\{fnm}_\{k}"
        k = k + 1
      }
      seen_fnames.set(fnm, true)
      let (mbt_ty, zero_expr) = if f.array_len > 0 {
        ("FixedArray[\{ety}]", "FixedArray::make(\{f.array_len}, \{ezero})")
      } else {
        (ety, ezero)
      }
      codecs.push(
        (
          f,
          {
            mbt_name: fnm,
            mbt_ty,
            zero_expr,
            read_fixed_expr: rtag,
            write_expr: wtag,
            array_len: f.array_len,
            elem_size: f.elem_size,
          },
        ),
      )
    }
    sb.write_string(
      "///|\n/// Typed Win32 struct `\{sname}` (\{sz} bytes, x64 layout).\n",
    )
    sb.write_string("pub(all) struct \{sname} {\n")
    for pair in codecs {
      let c = pair.1
      sb.write_string("  \{c.mbt_name} : \{c.mbt_ty}\n")
    }
    sb.write_string("}\n\n")
    sb.write_string("///|\npub fn \{sname}::size() -> Int {\n  \{sz}\n}\n\n")
    sb.write_string("///|\npub fn \{sname}::zero() -> \{sname} {\n  {\n")
    for pair in codecs {
      let c = pair.1
      sb.write_string("    \{c.mbt_name}: \{c.zero_expr},\n")
    }
    sb.write_string("  }\n}\n\n")
    sb.write_string(
      "///|\npub fn \{sname}::from_fixed(b : FixedArray[Byte], off? : Int = 0) -> \{sname} {\n  {\n",
    )
    for pair in codecs {
      let (f, c) = pair
      let base = off_expr("off", f.offset)
      if c.array_len > 0 {
        sb.write_string(
          "    \{c.mbt_name}: FixedArray::makei(\{c.array_len}, fi => \{render_field_read(c.read_fixed_expr, "b", "\{base} + fi * \{c.elem_size}")}),\n",
        )
      } else {
        sb.write_string(
          "    \{c.mbt_name}: \{render_field_read(c.read_fixed_expr, "b", base)},\n",
        )
      }
    }
    sb.write_string("  }\n}\n\n")
    sb.write_string(
      "///|\npub fn \{sname}::from_buf(b : Bytes, off? : Int = 0) -> \{sname} {\n",
    )
    sb.write_string(
      "  let tmp = FixedArray::makei(\{sz}, i => if off + i < b.length() { b[off + i] } else { b'\\x00' })\n",
    )
    sb.write_string("  \{sname}::from_fixed(tmp)\n}\n\n")
    sb.write_string(
      "///|\npub fn \{sname}::to_buf(self : \{sname}, buf : FixedArray[Byte], off? : Int = 0) -> Unit {\n",
    )
    for pair in codecs {
      let (f, c) = pair
      let base = off_expr("off", f.offset)
      if c.array_len > 0 {
        sb.write_string(
          "  let n_\{c.mbt_name} = if self.\{c.mbt_name}.length() < \{c.array_len} { self.\{c.mbt_name}.length() } else { \{c.array_len} }\n",
        )
        sb.write_string("  for fi in 0..<n_\{c.mbt_name} {\n")
        sb.write_string(
          "    \{render_field_write(c.write_expr, "buf", "\{base} + fi * \{c.elem_size}", "self.\{c.mbt_name}[fi]")}\n",
        )
        sb.write_string("  }\n")
      } else {
        sb.write_string(
          "  \{render_field_write(c.write_expr, "buf", base, "self.\{c.mbt_name}")}\n",
        )
      }
    }
    sb.write_string("}\n\n")
    sb.write_string(
      "///|\npub fn \{sname}::to_bytes(self : \{sname}) -> Bytes {\n",
    )
    sb.write_string("  let buf = FixedArray::make(\{sz}, b'\\x00')\n")
    sb.write_string("  self.to_buf(buf)\n")
    sb.write_string("  Bytes::from_array(buf)\n}\n\n")
  }
  (sb.to_string(), emitted)
}

///|
fn is_com_wide_str_in(p : ParamIr, nt : TypeIr) -> Bool {
  nt.kind == "ptr" &&
  (p.flags & PARAM_FLAG_OUT) == 0 &&
  (
    nt.name == "PWSTR" ||
    nt.name == "PCWSTR" ||
    nt.name == "LPWSTR" ||
    nt.name == "LPCWSTR"
  )
}

///|
fn is_guid_ptr_param(p : ParamIr) -> Bool {
  let nt = normalize_type(p.ty)
  if nt.kind != "ptr" || (p.flags & PARAM_FLAG_OUT) != 0 {
    return false
  }
  match nt.inner {
    Some(inner0) => {
      let inner = normalize_type(inner0)
      inner.kind == "valuetype" &&
      (inner.name == "GUID" || inner.name == "Guid")
    }
    None => false
  }
}

///|
fn com_checked_out_kind(
  p : ParamIr,
  nt : TypeIr,
  iface_names : Map[String, Bool],
  emitted_structs : Map[String, Int32],
  has_prior_guid_ptr : Bool,
) -> (String, String, Int32)? {
  // Returns (mbt_out_ty, kind_tag, buf_size)
  if nt.kind != "ptr" ||
    (p.flags & PARAM_FLAG_OUT) == 0 ||
    (p.flags & 0x1) != 0 ||
    (p.flags & PARAM_FLAG_ARRAY) != 0 {
    return None
  }
  guard nt.inner is Some(inner0) else { return None }
  let inner = normalize_type(inner0)
  if p.nullable() &&
    inner.kind != "class" &&
    inner.kind != "valuetype" &&
    !(inner.kind == "ptr" &&
    inner.inner is Some(t2) &&
    normalize_type(t2).kind == "void") {
    return None
  }
  match inner.kind {
    "class" =>
      if iface_names.contains(inner.name) {
        Some((inner.name, "iface:\{inner.name}", 8))
      } else {
        Some(("@Win32Runtime.ComPtr", "comptr", 8))
      }
    "ptr" if inner.inner is Some(t2) && normalize_type(t2).kind == "void" =>
      if (p.flags & PARAM_FLAG_COM_OUT_PTR) != 0 || has_prior_guid_ptr {
        Some(("@Win32Runtime.ComPtr", "comptr", 8))
      } else {
        Some(("UInt64", "u64", 8))
      }
    "u4" => Some(("UInt32", "u32", 8))
    "i4" =>
      if inner.name == "BOOL" {
        Some(("Bool", "bool", 8))
      } else {
        Some(("Int32", "i32", 8))
      }
    "u8" | "usize" => Some(("UInt64", "u64", 8))
    "i8" => Some(("Int64", "i64", 8))
    "isize" =>
      if isize_moon_type(inner.name) == "Int64" {
        Some(("Int64", "i64", 8))
      } else {
        Some(("UInt64", "u64", 8))
      }
    "r4" => Some(("Float", "f32", 8))
    "r8" => Some(("Double", "f64", 8))
    "u2" => Some(("UInt16", "u16", 8))
    "i2" => Some(("Int16", "i16", 8))
    "valuetype" =>
      match emitted_structs.get(inner.name) {
        Some(sz) if sz > 0 => Some((inner.name, "struct:\{inner.name}", sz))
        _ => None
      }
    _ => None
  }
}

///|
fn emit_com_checked_method(
  iface_name : String,
  m : ComMethodIr,
  raw_fn_name : String,
  seen_names : Map[String, Bool],
  sizes : Map[String, Int32],
  iface_names : Map[String, Bool],
  emitted_structs : Map[String, Int32],
) -> String {
  let rt = normalize_type(m.ret)
  if rt.kind != "i4" || rt.name != "HRESULT" {
    return ""
  }
  let checked_name = "\{raw_fn_name}_checked"
  if seen_names.contains(checked_name) {
    return ""
  }
  // Check that raw method was not skipped.
  let np = m.params.length()
  if np > 12 {
    return ""
  }
  let sig_params : Array[String] = []
  let pre : Array[String] = []
  let call_args : Array[String] = []
  let outs : Array[(String, String)] = [] // (ty, decode_expr)
  let used : Map[String, Bool] = Map([])
  let mut seen_guid_ptr = false
  for i, p in m.params {
    let base_arg = param_arg_name(p, i)
    let mut arg = base_arg
    let mut suffix = i
    while used.contains(arg) {
      arg = "\{base_arg}_\{suffix}"
      suffix = suffix + 1
    }
    used.set(arg, true)
    let nt = normalize_type(p.ty)
    match
      com_checked_out_kind(p, nt, iface_names, emitted_structs, seen_guid_ptr) {
      Some((oty, okind, osz)) => {
        let b = "w_out_\{outs.length()}"
        if okind.has_prefix("struct:") {
          let sn = okind[7:].to_owned()
          pre.push("let \{b} = FixedArray::make(\{osz}, b'\\x00')")
          pre.push("defer @Win32Runtime.keep_alive_fixed(\{b})")
          call_args.push("@Win32Runtime.fixed_bytes_ptr(\{b})")
          outs.push((oty, "\{sn}::from_fixed(\{b})"))
        } else {
          pre.push("let \{b} = @Win32Runtime.com_out_slot_alloc()")
          pre.push("defer @Win32Runtime.com_out_slot_free(\{b})")
          call_args.push(b)
          let dec = if okind.has_prefix("iface:") {
            let cls = okind[6:].to_owned()
            "match @Win32Runtime.ComPtr::from_raw(@Win32Runtime.com_out_slot_read_u64(\{b})) { Some(p) => \{cls}::from_com_ptr(p); None => @Win32Runtime.raise_hresult(0x80004003) }"
          } else if okind == "comptr" {
            "match @Win32Runtime.ComPtr::from_raw(@Win32Runtime.com_out_slot_read_u64(\{b})) { Some(p) => p; None => @Win32Runtime.raise_hresult(0x80004003) }"
          } else {
            match okind {
              "u32" => "@Win32Runtime.com_out_slot_read_u32(\{b})"
              "i32" => "@Win32Runtime.com_out_slot_read_i32(\{b})"
              "bool" => "(@Win32Runtime.com_out_slot_read_i32(\{b}) != 0)"
              "u64" => "@Win32Runtime.com_out_slot_read_u64(\{b})"
              "i64" => "@Win32Runtime.com_out_slot_read_i64(\{b})"
              "f32" => "@Win32Runtime.com_out_slot_read_f32(\{b})"
              "f64" => "@Win32Runtime.com_out_slot_read_f64(\{b})"
              "u16" => "@Win32Runtime.com_out_slot_read_u16(\{b})"
              "i16" => "@Win32Runtime.com_out_slot_read_i16(\{b})"
              _ => "@Win32Runtime.com_out_slot_read_u64(\{b})"
            }
          }
          outs.push((oty, dec))
        }
        continue
      }
      None => ()
    }
    if is_guid_ptr_param(p) {
      seen_guid_ptr = true
    }
    if is_com_wide_str_in(p, nt) {
      let w = "w_str_\{i}"
      if p.nullable() {
        sig_params.push("\{arg}? : String")
        pre.push("let \{w} = \{arg}.map(@Win32Runtime.to_wide_cstr)")
        pre.push("defer @Win32Runtime.keep_alive_opt(\{w})")
        call_args.push("@Win32Runtime.wide_cstr_ptr_opt(\{w})")
      } else {
        sig_params.push("\{arg} : String")
        pre.push("let \{w} = @Win32Runtime.to_wide_cstr(\{arg})")
        pre.push("defer @Win32Runtime.keep_alive(\{w})")
        call_args.push("@Win32Runtime.wide_cstr_ptr(\{w})")
      }
    } else if nt.kind == "i4" && nt.name == "BOOL" {
      sig_params.push("\{arg} : Bool")
      call_args.push("if \{arg} { 1 } else { 0 }")
    } else if nt.kind == "class" && iface_names.contains(nt.name) {
      sig_params.push("\{arg} : \{nt.name}")
      pre.push("defer @Win32Runtime.keep_alive_com(\{arg}.as_com_ptr())")
      call_args.push("\{arg}.raw_ptr()")
    } else if nt.kind == "ptr" &&
      (p.flags & PARAM_FLAG_OUT) == 0 &&
      nt.inner is Some(inner0) &&
      emitted_structs.contains(normalize_type(inner0).name) {
      let sn = normalize_type(inner0).name
      let b = "w_in_\{i}"
      if p.nullable() {
        sig_params.push("\{arg}? : \{sn}")
        pre.push("let \{b} = \{arg}.map(v => v.to_bytes())")
        pre.push("defer @Win32Runtime.keep_alive_opt(\{b})")
        call_args.push(
          "match \{b} { Some(x) => @Win32Runtime.bytes_ptr(x); None => 0UL }",
        )
      } else {
        sig_params.push("\{arg} : \{sn}")
        pre.push("let \{b} = \{arg}.to_bytes()")
        pre.push("defer @Win32Runtime.keep_alive(\{b})")
        call_args.push("@Win32Runtime.bytes_ptr(\{b})")
      }
    } else if p.nullable() &&
      (p.flags & PARAM_FLAG_OUT) != 0 &&
      nt.kind == "ptr" {
      sig_params.push("\{arg}? : UInt64 = 0UL")
      call_args.push(arg)
    } else {
      match com_map_param(p.ty) {
        Some((mbt_ty, _)) => {
          sig_params.push("\{arg} : \{mbt_ty}")
          call_args.push(arg)
        }
        None =>
          match generic_byval_struct(p.ty, sizes) {
            Some((sname, _)) =>
              if emitted_structs.contains(sname) {
                sig_params.push("\{arg} : \{sname}")
                call_args.push("\{arg}.to_bytes()")
              } else {
                sig_params.push("\{arg} : Bytes")
                call_args.push(arg)
              }
            None => return ""
          }
      }
    }
  }
  seen_names.set(checked_name, true)
  let pos_params = sig_params.filter(s => !s.contains("? :"))
  let opt_params = sig_params.filter(s => s.contains("? :"))
  let all_params = [..pos_params, ..opt_params]
  let sig_s = if all_params.is_empty() {
    "self : \{iface_name}"
  } else {
    "self : \{iface_name}, " + all_params.join(", ")
  }
  let ret_ty = match outs.length() {
    0 => "Unit"
    1 => outs[0].0
    _ => "(" + outs.map(o => o.0).join(", ") + ")"
  }
  let sb = StringBuilder()
  sb.write_string(
    "\n///|\n/// Checked `HRESULT` wrapper for `\{iface_name}::\{m.name}`.\n",
  )
  sb.write_string(
    "pub fn \{iface_name}::\{checked_name}(\{sig_s}) -> \{ret_ty} raise @Win32Runtime.Win32Failure {\n",
  )
  for l in pre {
    sb.write_string("  \{l}\n")
  }
  sb.write_string(
    "  @Win32Runtime.check_hresult(self.\{raw_fn_name}(\{call_args.join(", ")}))\n",
  )
  match outs.length() {
    0 => ()
    1 => sb.write_string("  \{outs[0].1}\n")
    _ => {
      let exprs = outs.map(o => o.1).join(", ")
      sb.write_string("  (\{exprs})\n")
    }
  }
  sb.write_string("}\n")
  sb.to_string()
}

///|
fn com_impl_param_spec(
  ty0 : TypeIr,
  idx : Int32,
  sizes : Map[String, Int32],
  emitted_structs : Map[String, Int32],
) -> (String, String, Bool)? {
  // Returns (mbt_param_ty, decode_from_args_expr, is_fp)
  let ty = normalize_type(ty0)
  match ty.kind {
    "r4" => Some(("Float", "@Win32Runtime.arg_f32(args, \{idx})", true))
    "r8" => Some(("Double", "@Win32Runtime.arg_f64(args, \{idx})", true))
    "i4" =>
      if ty.name == "BOOL" {
        Some(("Bool", "(args[\{idx}].to_uint() != 0U)", false))
      } else {
        Some(("Int32", "args[\{idx}].to_uint().reinterpret_as_int()", false))
      }
    "u4" => Some(("UInt32", "args[\{idx}].to_uint()", false))
    "i2" =>
      Some(("Int16", "Int16::from_int(args[\{idx}].to_uint().to_int())", false))
    "u2" => Some(("UInt16", "args[\{idx}].to_uint().to_uint16()", false))
    "u1" => Some(("Byte", "args[\{idx}].to_byte()", false))
    "i1" =>
      Some(("Int32", "args[\{idx}].to_uint().reinterpret_as_int()", false))
    "bool" => Some(("Bool", "((args[\{idx}] & 0xFFUL) != 0UL)", false))
    "i8" => Some(("Int64", "args[\{idx}].reinterpret_as_int64()", false))
    "u8" | "usize" | "ptr" | "class" | "fnptr" =>
      Some(("UInt64", "args[\{idx}]", false))
    "isize" =>
      if isize_moon_type(ty.name) == "Int64" {
        Some(("Int64", "args[\{idx}].reinterpret_as_int64()", false))
      } else {
        Some(("UInt64", "args[\{idx}]", false))
      }
    "valuetype" =>
      match sizes.get(ty.name) {
        Some(sz) if sz > 0 => {
          let bytes_expr = if sz <= 8 {
            "@Win32Runtime.struct_from_bits(args[\{idx}], \{sz})"
          } else {
            "@Win32Runtime.ptr_read_bytes(args[\{idx}], \{sz})"
          }
          if emitted_structs.contains(ty.name) {
            Some((ty.name, "\{ty.name}::from_buf(\{bytes_expr})", false))
          } else {
            Some(("Bytes", bytes_expr, false))
          }
        }
        _ => None
      }
    _ => None
  }
}

///|
fn collect_iface_chain_iids(
  iface : InterfaceIr,
  by_name : Map[String, InterfaceIr],
) -> Array[String] {
  let out : Array[String] = []
  let mut cur : InterfaceIr? = Some(iface)
  let seen : Map[String, Bool] = Map([])
  while cur is Some(it) {
    if seen.contains(it.name) {
      break
    }
    seen.set(it.name, true)
    if it.guid is Some(_) {
      out.push("iid_\{to_snake(it.name)}()")
    }
    if it.base.is_empty() || it.base == "IUnknown" || it.base == "IInspectable" {
      break
    }
    cur = by_name.get(it.base)
  }
  out
}

///|
fn emit_win32_com_implement(
  ir : UnitIr,
  implement : Array[String],
  emitted_structs : Map[String, Int32],
) -> String {
  if implement.is_empty() || ir.interfaces.is_empty() {
    return ""
  }
  let want : Map[String, Bool] = Map([])
  for n in implement {
    want.set(n, true)
  }
  let by_name : Map[String, InterfaceIr] = Map([])
  for iface in ir.interfaces {
    by_name.set(iface.name, iface)
  }
  let sb = StringBuilder()
  for iface in sorted_interfaces(ir.interfaces) {
    if !want.contains(iface.name) {
      continue
    }
    let impl_name = "\{iface.name}Impl"
    let slots : Array[(String, Array[String], Array[String], Int32)] = []
    let seen_mnames : Map[String, Bool] = Map([])
    // Collect vtable slots >= 3 in exact slot order.
    let methods_sorted = iface.methods.copy()
    methods_sorted.sort_by((a, b) => a.slot - b.slot)
    for m in methods_sorted {
      if m.slot < 3 {
        continue
      }
      let mut mname = to_snake(m.name)
      if mname.is_empty() {
        mname = "vtable_\{m.slot}"
      }
      if is_mbt_keyword(mname) {
        mname = mname + "_"
      }
      if seen_mnames.contains(mname) {
        mname = "\{mname}_v\{m.slot}"
      }
      seen_mnames.set(mname, true)
      if m.params.length() > 12 {
        slots.push((mname, [], [], 0))
        continue
      }
      let ptys : Array[String] = []
      let decs : Array[String] = []
      let mut fp_mask = 0
      let mut ok = true
      for i, p in m.params {
        match com_impl_param_spec(p.ty, i, ir.struct_sizes, emitted_structs) {
          Some((pty, dec, is_fp)) => {
            ptys.push(pty)
            decs.push(dec)
            if is_fp {
              fp_mask = fp_mask | (1 << i)
            }
          }
          None => {
            ok = false
            break
          }
        }
      }
      if ok {
        slots.push((mname, ptys, decs, fp_mask))
      } else {
        slots.push((mname, [], [], -1))
      }
    }
    if slots.is_empty() {
      continue
    }
    sb.write_string(
      "///|\n/// MoonBit implementation callbacks for Win32 COM interface `\{iface.name}`.\n",
    )
    sb.write_string("pub(all) struct \{impl_name} {\n")
    for entry in slots {
      let (mname, ptys, _, fp_mask) = entry
      if fp_mask >= 0 {
        sb.write_string(
          "  \{mname} : (\{ptys.join(", ")}) -> Unit raise @Win32Runtime.Win32Failure\n",
        )
      } else {
        sb.write_string(
          "  \{mname} : (FixedArray[UInt64]) -> Unit raise @Win32Runtime.Win32Failure\n",
        )
      }
    }
    sb.write_string("}\n\n")
    sb.write_string(
      "///|\n/// Default `\{impl_name}` whose methods all return `E_NOTIMPL`.\n",
    )
    sb.write_string("pub fn \{impl_name}::default() -> \{impl_name} {\n  {\n")
    for entry in slots {
      let (mname, ptys, _, fp_mask) = entry
      let wilds = if fp_mask >= 0 { ptys.map(_ => "_").join(", ") } else { "_" }
      if wilds.is_empty() {
        sb.write_string(
          "    \{mname}: () => @Win32Runtime.raise_hresult(@Win32Runtime.E_NOTIMPL),\n",
        )
      } else {
        sb.write_string(
          "    \{mname}: (\{wilds}) => @Win32Runtime.raise_hresult(@Win32Runtime.E_NOTIMPL),\n",
        )
      }
    }
    sb.write_string("  }\n}\n\n")
    let iids = collect_iface_chain_iids(iface, by_name)
    sb.write_string(
      "///|\n/// Build a `@Win32Runtime.ComInterfaceSpec` for `\{iface.name}` (composable with `ComObject::new_multi`).\n",
    )
    sb.write_string(
      "pub fn \{iface.name}::vtable_spec(impl_ : \{impl_name}) -> @Win32Runtime.ComInterfaceSpec {\n",
    )
    sb.write_string("  {\n")
    sb.write_string("    iids: [\{iids.join(", ")}],\n")
    sb.write_string("    methods: [\n")
    for entry in slots {
      let (mname, _, decs, fp_mask) = entry
      if fp_mask >= 0 {
        if decs.is_empty() {
          sb.write_string("      (_) => (impl_.\{mname})(),\n")
        } else {
          sb.write_string(
            "      (args) => (impl_.\{mname})(\{decs.join(", ")}),\n",
          )
        }
      } else {
        sb.write_string("      (args) => (impl_.\{mname})(args),\n")
      }
    }
    sb.write_string("    ],\n")
    let fpm_strs = slots.map(e => if e.3 >= 0 { e.3.to_string() } else { "0" })
    sb.write_string("    fp_masks: [\{fpm_strs.join(", ")}],\n")
    sb.write_string("    inspectable: false,\n")
    sb.write_string("  }\n}\n\n")
    sb.write_string(
      "///|\n/// Instantiate a free-threaded COM object implementing `\{iface.name}`.\n",
    )
    sb.write_string(
      "pub fn \{iface.name}::implement(impl_ : \{impl_name}) -> @Win32Runtime.ComObject raise @Win32Runtime.Win32Failure {\n",
    )
    sb.write_string(
      "  @Win32Runtime.ComObject::new_multi([\{iface.name}::vtable_spec(impl_)])\n}\n\n",
    )
  }
  sb.to_string()
}
