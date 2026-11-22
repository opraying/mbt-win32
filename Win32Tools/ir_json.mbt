///|
/// Parse `mbtwin-ir2` JSON produced by `win32_winmd_ir_json` (objc2 HeaderIr::from_json_text style).

///|
fn json_object(json : Json) -> Result[Map[String, Json], String] {
  match json {
    Object(m) => Ok(m)
    _ => Err("expected object")
  }
}

///|
fn json_array(json : Json) -> Result[Array[Json], String] {
  match json {
    Array(a) => Ok(a)
    _ => Err("expected array")
  }
}

///|
fn req(obj : Map[String, Json], key : String) -> Result[Json, String] {
  match obj.get(key) {
    Some(v) => Ok(v)
    None => Err("missing \{key}")
  }
}

///|
fn req_string(obj : Map[String, Json], key : String) -> Result[String, String] {
  match req(obj, key) {
    Err(e) => Err(e)
    Ok(String(s)) => Ok(s)
    Ok(_) => Err("\{key} is not a string")
  }
}

///|
fn type_from_json(json : Json) -> Result[TypeIr, String] {
  match json_object(json) {
    Err(e) => Err(e)
    Ok(obj) => {
      let kind = match req_string(obj, "kind") {
        Err(e) => return Err(e)
        Ok(s) => s
      }
      // Resolved typedef / enum names ride along on any kind (WIR5 / JSON).
      let name = match req_string(obj, "name") {
        Err(_) => ""
        Ok(s) => s
      }
      if kind == "ptr" {
        match req(obj, "to") {
          Err(e) => Err(e)
          Ok(inner) =>
            match type_from_json(inner) {
              Err(e) => Err(e)
              Ok(t) => Ok({ kind: "ptr", name, inner: Some(t) })
            }
        }
      } else {
        Ok({ kind, name, inner: None })
      }
    }
  }
}

///|
fn param_from_json(json : Json) -> Result[ParamIr, String] {
  match json_object(json) {
    Err(_) =>
      // Legacy bare TypeIr object (no name) — treat as unnamed.
      match type_from_json(json) {
        Err(e) => Err(e)
        Ok(t) => Ok(make_param("", t))
      }
    Ok(obj) => {
      // Named param: {"name":"lpBuffer","ty":{...}}
      match obj.get("ty") {
        Some(tyj) => {
          let pname = match req_string(obj, "name") {
            Err(_) => ""
            Ok(s) => s
          }
          let flags = match obj.get("flags") {
            Some(Number(n, ..)) => n.to_int()
            _ => 0
          }
          match type_from_json(tyj) {
            Err(e) => Err(e)
            Ok(t) => Ok(make_param(pname, t, flags~))
          }
        }
        None =>
          // Bare type object with "kind" (no wrapping ty).
          match type_from_json(json) {
            Err(e) => Err(e)
            Ok(t) => Ok(make_param("", t))
          }
      }
    }
  }
}

///|
fn method_from_json(json : Json) -> Result[MethodIr, String] {
  match json_object(json) {
    Err(e) => Err(e)
    Ok(obj) => {
      let name = match req_string(obj, "name") {
        Err(e) => return Err(e)
        Ok(s) => s
      }
      let dll = match req_string(obj, "dll") {
        Err(_) => ""
        Ok(s) => s
      }
      let sig = match req(obj, "sig") {
        Err(e) => return Err(e)
        Ok(j) =>
          match json_object(j) {
            Err(e) => return Err(e)
            Ok(sobj) => sobj
          }
      }
      let ret = match req(sig, "ret") {
        Err(e) => return Err(e)
        Ok(j) =>
          match type_from_json(j) {
            Err(e) => return Err(e)
            Ok(t) => t
          }
      }
      let ret_flags = match sig.get("ret_flags") {
        Some(Number(n, ..)) => n.to_int()
        _ => 0
      }
      let params : Array[ParamIr] = []
      match req(sig, "params") {
        Err(_) => ()
        Ok(j) =>
          match json_array(j) {
            Err(e) => return Err(e)
            Ok(arr) =>
              for a in arr {
                match param_from_json(a) {
                  Err(e) => return Err(e)
                  Ok(p) => params.push(p)
                }
              }
          }
      }
      Ok({ name: name, dll: dll, ret: ret, ret_flags: ret_flags, params: params })
    }
  }
}

///|
fn hex_nibble(c : Char) -> Int? {
  if c >= '0' && c <= '9' {
    Some(c.to_int() - '0'.to_int())
  } else if c >= 'a' && c <= 'f' {
    Some(10 + (c.to_int() - 'a'.to_int()))
  } else if c >= 'A' && c <= 'F' {
    Some(10 + (c.to_int() - 'A'.to_int()))
  } else {
    None
  }
}

///|
fn parse_hex_u32(chars : Array[Char], start : Int, len : Int) -> UInt32? {
  if start + len > chars.length() {
    return None
  }
  let mut acc : UInt32 = 0U
  let mut i = 0
  while i < len {
    match hex_nibble(chars[start + i]) {
      None => return None
      Some(v) => acc = (acc << 4) | v.reinterpret_as_uint()
    }
    i = i + 1
  }
  Some(acc)
}

///|
fn parse_guid_str(s : String) -> GuidIr? {
  let chars = s.trim().to_array()
  // xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx (36 chars)
  if chars.length() != 36 ||
      chars[8] != '-' ||
      chars[13] != '-' ||
      chars[18] != '-' ||
      chars[23] != '-' {
    return None
  }
  let d1 = match parse_hex_u32(chars, 0, 8) {
    None => return None
    Some(v) => v
  }
  let d2 = match parse_hex_u32(chars, 9, 4) {
    None => return None
    Some(v) => v.reinterpret_as_int().to_uint16()
  }
  let d3 = match parse_hex_u32(chars, 14, 4) {
    None => return None
    Some(v) => v.reinterpret_as_int().to_uint16()
  }
  let d4 : Array[Byte] = []
  let offsets = [19, 21, 24, 26, 28, 30, 32, 34]
  for off in offsets {
    match parse_hex_u32(chars, off, 2) {
      None => return None
      Some(v) => d4.push(v.reinterpret_as_int().to_byte())
    }
  }
  Some({ data1: d1, data2: d2, data3: d3, data4: d4 })
}

///|
fn com_method_from_json(json : Json) -> Result[ComMethodIr, String] {
  match json_object(json) {
    Err(e) => Err(e)
    Ok(obj) => {
      let slot = match obj.get("slot") {
        Some(Number(n, ..)) => n.to_int()
        _ => return Err("missing slot")
      }
      let name = match req_string(obj, "name") {
        Err(e) => return Err(e)
        Ok(s) => s
      }
      let sig = match req(obj, "sig") {
        Err(e) => return Err(e)
        Ok(j) =>
          match json_object(j) {
            Err(e) => return Err(e)
            Ok(sobj) => sobj
          }
      }
      let ret = match req(sig, "ret") {
        Err(e) => return Err(e)
        Ok(j) =>
          match type_from_json(j) {
            Err(e) => return Err(e)
            Ok(t) => t
          }
      }
      let params : Array[ParamIr] = []
      match req(sig, "params") {
        Err(_) => ()
        Ok(j) =>
          match json_array(j) {
            Err(e) => return Err(e)
            Ok(arr) =>
              for a in arr {
                match param_from_json(a) {
                  Err(e) => return Err(e)
                  Ok(p) => params.push(p)
                }
              }
          }
      }
      Ok({ slot: slot, name: name, ret: ret, params: params })
    }
  }
}

///|
fn interface_from_json(json : Json) -> Result[InterfaceIr, String] {
  match json_object(json) {
    Err(e) => Err(e)
    Ok(obj) => {
      let name = match req_string(obj, "name") {
        Err(e) => return Err(e)
        Ok(s) => s
      }
      let ns = match req_string(obj, "ns") {
        Err(_) => ""
        Ok(s) => s
      }
      let base = match req_string(obj, "base") {
        Err(_) => ""
        Ok(s) => s
      }
      let guid = match obj.get("guid") {
        Some(String(gs)) => parse_guid_str(gs)
        _ => None
      }
      let methods : Array[ComMethodIr] = []
      match obj.get("methods") {
        Some(Array(arr)) =>
          for m in arr {
            match com_method_from_json(m) {
              Err(e) => return Err(e)
              Ok(cm) => methods.push(cm)
            }
          }
        _ => ()
      }
      Ok({ name: name, ns: ns, guid: guid, base: base, methods: methods })
    }
  }
}

///|
pub fn UnitIr::from_json_text(text : String, sizes : Map[String, Int]) -> Result[UnitIr, String] {
  let json = @json.parse(text) catch {
    err => return Err(err.to_string())
  }
  match json_object(json) {
    Err(e) => Err(e)
    Ok(obj) => {
      match obj.get("error") {
        Some(String(msg)) => return Err(msg)
        Some(_) => return Err("error field is not a string")
        None => ()
      }
      let source = match req_string(obj, "source") {
        Err(_) => ""
        Ok(s) => s
      }
      let methods : Array[MethodIr] = []
      match req(obj, "methods") {
        Err(e) => return Err(e)
        Ok(j) =>
          match json_array(j) {
            Err(e) => return Err(e)
            Ok(arr) =>
              for m in arr {
                match method_from_json(m) {
                  Err(e) => return Err(e)
                  Ok(meth) => methods.push(meth)
                }
              }
          }
      }
      // ClassLayout sizes from winmd JSON as defaults; config `sizes` overrides.
      // Copy: `sizes` is the caller's `[struct_sizes]` config map (also used as
      // `explicit_sizes` by emit). Mutating it leaked every winmd ClassLayout
      // size into the explicit set on the cold path only (cache bug, wave 8).
      let merged = copy_struct_sizes(sizes)
      match obj.get("struct_sizes") {
        Some(Object(m)) =>
          for k, v in m {
            if !merged.contains(k) {
              match v {
                Number(n, ..) => {
                  let iv = n.to_int()
                  if iv > 0 {
                    merged.set(k, iv)
                  }
                }
                String(s) =>
                  match parse_int(s) {
                    Some(iv) => if iv > 0 { merged.set(k, iv) }
                    None => ()
                  }
                _ => ()
              }
            }
          }
        _ => ()
      }
      let constants : Array[ConstIr] = []
      match obj.get("constants") {
        Some(Array(arr)) =>
          for cj in arr {
            match json_object(cj) {
              Ok(cobj) => {
                let cname = match req_string(cobj, "name") {
                  Ok(s) => s
                  Err(_) => ""
                }
                let cty = match req_string(cobj, "ty") {
                  Ok(s) => s
                  Err(_) => ""
                }
                let cval = match cobj.get("value") {
                  Some(String(s)) => s
                  Some(Number(n, ..)) => n.to_int().to_string()
                  _ => ""
                }
                if !cname.is_empty() && !cty.is_empty() && !cval.is_empty() {
                  constants.push({ name: cname, ty: cty, value: cval })
                }
              }
              Err(_) => ()
            }
          }
        _ => ()
      }
      let struct_offsets : Array[FieldOffsetIr] = []
      match obj.get("struct_offsets") {
        Some(Array(arr)) =>
          for oj in arr {
            match json_object(oj) {
              Ok(oobj) => {
                let sname = match req_string(oobj, "struct") {
                  Ok(s) => s
                  Err(_) => ""
                }
                let fname = match req_string(oobj, "field") {
                  Ok(s) => s
                  Err(_) => ""
                }
                let off_opt : Int? = match oobj.get("offset") {
                  Some(Number(n, ..)) => Some(n.to_int())
                  Some(String(s)) => parse_int(s)
                  _ => None
                }
                match off_opt {
                  Some(off) =>
                    if !sname.is_empty() && !fname.is_empty() && off >= 0 {
                      struct_offsets.push(
                        { struct_name: sname, field_name: fname, offset: off },
                      )
                    }
                  None => ()
                }
              }
              Err(_) => ()
            }
          }
        _ => ()
      }
      let interfaces : Array[InterfaceIr] = []
      match obj.get("interfaces") {
        Some(Array(arr)) =>
          for ij in arr {
            match interface_from_json(ij) {
              Ok(iface) => interfaces.push(iface)
              Err(_) => ()
            }
          }
        _ => ()
      }
      let doc_urls : Map[String, String] = Map([])
      match obj.get("doc_urls") {
        Some(Object(m)) =>
          for k, v in m {
            match v {
              String(url) => if !url.is_empty() { doc_urls.set(k, url) }
              _ => ()
            }
          }
        _ => ()
      }
      let last_error : Map[String, Bool] = Map([])
      match obj.get("last_error") {
        Some(Array(arr)) =>
          for v in arr {
            if v is String(name) {
              last_error.set(name, true)
            }
          }
        _ => ()
      }
      let min_os : Map[String, String] = Map([])
      match obj.get("min_os") {
        Some(Object(m)) =>
          for k, v in m {
            if v is String(pl) && !pl.is_empty() {
              min_os.set(k, pl)
            }
          }
        _ => ()
      }
      let struct_fields : Array[StructFieldIr] = []
      match obj.get("struct_fields") {
        Some(Array(arr)) =>
          for sfj in arr {
            match json_object(sfj) {
              Ok(sobj) => {
                let sname = match req_string(sobj, "struct") {
                  Ok(s) => s
                  Err(_) => ""
                }
                let fname = match req_string(sobj, "field") {
                  Ok(s) => s
                  Err(_) => ""
                }
                let off = match sobj.get("offset") {
                  Some(Number(n, ..)) => n.to_int()
                  _ => 0
                }
                let size = match sobj.get("size") {
                  Some(Number(n, ..)) => n.to_int()
                  _ => 0
                }
                let array_len = match sobj.get("array_len") {
                  Some(Number(n, ..)) => n.to_int()
                  _ => 0
                }
                let elem_size = match sobj.get("elem_size") {
                  Some(Number(n, ..)) => n.to_int()
                  _ => 0
                }
                let fty = match sobj.get("ty") {
                  Some(tj) =>
                    match type_from_json(tj) {
                      Ok(t) => t
                      Err(_) => { kind: "unk", name: "", inner: None }
                    }
                  None => { kind: "unk", name: "", inner: None }
                }
                if !sname.is_empty() && !fname.is_empty() {
                  struct_fields.push({
                    struct_name: sname,
                    field_name: fname,
                    offset: off,
                    size,
                    ty: fty,
                    array_len,
                    elem_size,
                  })
                }
              }
              Err(_) => ()
            }
          }
        _ => ()
      }
      let bitfields : Array[BitfieldIr] = []
      match obj.get("bitfields") {
        Some(Array(arr)) =>
          for bfj in arr {
            match json_object(bfj) {
              Ok(bobj) => {
                let sname = match req_string(bobj, "struct") {
                  Ok(s) => s
                  Err(_) => ""
                }
                let fname = match req_string(bobj, "field") {
                  Ok(s) => s
                  Err(_) => ""
                }
                let byte_offset = match bobj.get("byte_offset") {
                  Some(Number(n, ..)) => n.to_int()
                  _ => 0
                }
                let bit_offset = match bobj.get("bit_offset") {
                  Some(Number(n, ..)) => n.to_int()
                  _ => 0
                }
                let bit_length = match bobj.get("bit_length") {
                  Some(Number(n, ..)) => n.to_int()
                  _ => 0
                }
                if !sname.is_empty() && !fname.is_empty() {
                  bitfields.push({
                    struct_name: sname,
                    field_name: fname,
                    byte_offset,
                    bit_offset,
                    bit_length,
                  })
                }
              }
              Err(_) => ()
            }
          }
        _ => ()
      }
      Ok(
        {
          schema: "mbtwin-ir5",
          source: source,
          methods: methods,
          struct_sizes: merged,
          constants: constants,
          struct_offsets: struct_offsets,
          interfaces: interfaces,
          doc_urls: doc_urls,
          last_error: last_error,
          min_os: min_os,
          guids: [],
          property_keys: [],
          struct_fields: struct_fields,
          bitfields: bitfields,
        },
      )
    }
  }
}

///|
/// Cold-path entry for winmd JSON → `UnitIr`.
/// Still uses `@json.parse` today; hot path must go through WIR2
/// (`UnitIr::from_hir_bytes`) and never call this after an IR-cache hit.
/// Seam for a future hand-rolled / C→WIR2 path that drops JSON entirely.
pub fn UnitIr::from_winmd_json_fast(
  text : String,
  sizes : Map[String, Int],
) -> Result[UnitIr, String] {
  UnitIr::from_json_text(text, sizes)
}