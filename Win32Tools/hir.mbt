///|
/// Compact binary `UnitIr` cache (`.hir`). Hot path does not use JSON.
///
/// Layout (little-endian), magic `WIR5`:
///   u32 schema_len, schema utf8
///   u32 source_len, source utf8
///   u32 n_methods | methods…
///   u32 n_sizes | (name, u32 size)…
///   u32 n_constants | (name, ty, value)…
///   u32 n_offsets | (struct_name, field_name, u32 offset)…
///   u32 n_interfaces | interfaces…
/// TypeIr:
///   str kind, str name, u8 has_inner, [TypeIr]
/// MethodIr:
///   str name, str dll, TypeIr ret, u32 n_params, (str param_name, u32 flags, TypeIr)…
/// InterfaceIr:
///   str name, str ns, u8 has_guid, [u32 data1, u16 data2, u16 data3, u8[8] data4],
///   str base, u32 n_methods, (u32 slot, str name, TypeIr ret, u32 n_params, (str, u32 flags, TypeIr)…)…

#borrow(path)
extern "C" fn win32_read_bytes_file(path : String) -> Bytes = "win32_read_bytes_file"

#borrow(path, contents)
extern "C" fn win32_write_bytes_file(
  path : String,
  contents : Bytes,
) -> Int32 = "win32_write_bytes_file"

///|
pub fn read_bytes_file(path : String) -> Bytes? {
  if win32_file_exists(path) == 0 {
    return None
  }
  let b = win32_read_bytes_file(path)
  if b.length() == 0 {
    None
  } else {
    Some(b)
  }
}

///|
pub fn write_bytes_file(path : String, contents : Bytes) -> Result[Unit, String] {
  if win32_write_bytes_file(path, contents) != 0 {
    Err("write_bytes_file failed: \{path}")
  } else {
    Ok(())
  }
}

///|
struct HirBuf {
  bytes : Array[Byte]
}

///|
fn HirBuf::new() -> HirBuf {
  { bytes: [] }
}

///|
fn HirBuf::put_u8(self : HirBuf, v : Int) -> Unit {
  self.bytes.push((v & 0xff).to_byte())
}

///|
fn HirBuf::put_u16(self : HirBuf, v : Int) -> Unit {
  let x = v.reinterpret_as_uint()
  self.put_u8((x & 255U).reinterpret_as_int())
  self.put_u8(((x >> 8) & 255U).reinterpret_as_int())
}

///|
fn HirBuf::put_u32(self : HirBuf, v : Int) -> Unit {
  let x = v.reinterpret_as_uint()
  self.put_u8((x & 255U).reinterpret_as_int())
  self.put_u8(((x >> 8) & 255U).reinterpret_as_int())
  self.put_u8(((x >> 16) & 255U).reinterpret_as_int())
  self.put_u8(((x >> 24) & 255U).reinterpret_as_int())
}

///|
fn HirBuf::put_str(self : HirBuf, s : String) -> Unit {
  let b = @utf8.encode(s)
  self.put_u32(b.length())
  let mut i = 0
  while i < b.length() {
    self.put_u8(b[i].to_int())
    i = i + 1
  }
}

///|
fn HirBuf::put_type(self : HirBuf, ty : TypeIr) -> Unit {
  self.put_str(ty.kind)
  self.put_str(ty.name)
  match ty.inner {
    None => self.put_u8(0)
    Some(inner) => {
      self.put_u8(1)
      self.put_type(inner)
    }
  }
}

///|
fn HirBuf::put_method(self : HirBuf, m : MethodIr) -> Unit {
  self.put_str(m.name)
  self.put_str(m.dll)
  self.put_type(m.ret)
  self.put_u32(m.ret_flags)
  self.put_u32(m.params.length())
  for p in m.params {
    self.put_str(p.name)
    self.put_u32(p.flags)
    self.put_type(p.ty)
  }
}

///|
fn HirBuf::put_interface(self : HirBuf, iface : InterfaceIr) -> Unit {
  self.put_str(iface.name)
  self.put_str(iface.ns)
  match iface.guid {
    None => self.put_u8(0)
    Some(g) => {
      self.put_u8(1)
      self.put_u32(g.data1.reinterpret_as_int())
      self.put_u16(g.data2.to_int())
      self.put_u16(g.data3.to_int())
      let mut i = 0
      while i < 8 {
        let b = if i < g.data4.length() { g.data4[i].to_int() } else { 0 }
        self.put_u8(b)
        i = i + 1
      }
    }
  }
  self.put_str(iface.base)
  self.put_u32(iface.methods.length())
  for m in iface.methods {
    self.put_u32(m.slot)
    self.put_str(m.name)
    self.put_type(m.ret)
    self.put_u32(m.params.length())
    for p in m.params {
      self.put_str(p.name)
      self.put_u32(p.flags)
      self.put_type(p.ty)
    }
  }
}

///|
pub fn UnitIr::to_hir_bytes(self : UnitIr) -> Bytes {
  let w = HirBuf::new()
  w.put_u8('W'.to_int())
  w.put_u8('I'.to_int())
  w.put_u8('R'.to_int())
  w.put_u8('5'.to_int())
  w.put_str(self.schema)
  w.put_str(self.source)
  w.put_u32(self.methods.length())
  for m in self.methods {
    w.put_method(m)
  }
  let mut n_sizes = 0
  for _, _ in self.struct_sizes {
    n_sizes = n_sizes + 1
  }
  w.put_u32(n_sizes)
  for k, sz in self.struct_sizes {
    w.put_str(k)
    w.put_u32(sz)
  }
  w.put_u32(self.constants.length())
  for c in self.constants {
    w.put_str(c.name)
    w.put_str(c.ty)
    w.put_str(c.value)
  }
  w.put_u32(self.struct_offsets.length())
  for off in self.struct_offsets {
    w.put_str(off.struct_name)
    w.put_str(off.field_name)
    w.put_u32(off.offset)
  }
  w.put_u32(self.interfaces.length())
  for iface in self.interfaces {
    w.put_interface(iface)
  }
  let mut n_docs = 0
  for _, _ in self.doc_urls {
    n_docs = n_docs + 1
  }
  w.put_u32(n_docs)
  for k, url in self.doc_urls {
    w.put_str(k)
    w.put_str(url)
  }
  let sle = sort_strings(self.last_error.keys().collect())
  w.put_u32(sle.length())
  for k in sle {
    w.put_str(k)
  }
  let os_keys = sort_strings(self.min_os.keys().collect())
  w.put_u32(os_keys.length())
  for k in os_keys {
    w.put_str(k)
    w.put_str(self.min_os.get(k).unwrap_or(""))
  }
  w.put_u32(self.guids.length())
  for g in self.guids {
    w.put_str(g.name)
    w.put_u32(g.guid.data1.reinterpret_as_int())
    w.put_u16(g.guid.data2.to_int())
    w.put_u16(g.guid.data3.to_int())
    for k in 0..<8 {
      let b = if k < g.guid.data4.length() { g.guid.data4[k].to_int() } else { 0 }
      w.put_u8(b)
    }
  }
  w.put_u32(self.property_keys.length())
  for pk in self.property_keys {
    w.put_str(pk.name)
    w.put_u32(pk.guid.data1.reinterpret_as_int())
    w.put_u16(pk.guid.data2.to_int())
    w.put_u16(pk.guid.data3.to_int())
    for k in 0..<8 {
      let b = if k < pk.guid.data4.length() { pk.guid.data4[k].to_int() } else { 0 }
      w.put_u8(b)
    }
    w.put_u32(pk.pid.reinterpret_as_int())
  }
  w.put_u32(self.struct_fields.length())
  for sf in self.struct_fields {
    w.put_str(sf.struct_name)
    w.put_str(sf.field_name)
    w.put_u32(sf.offset)
    w.put_u32(sf.size)
    w.put_type(sf.ty)
    w.put_u32(sf.array_len)
    w.put_u32(sf.elem_size)
  }
  w.put_u32(self.bitfields.length())
  for bf in self.bitfields {
    w.put_str(bf.struct_name)
    w.put_str(bf.field_name)
    w.put_u32(bf.byte_offset)
    w.put_u32(bf.bit_offset)
    w.put_u32(bf.bit_length)
  }
  Bytes::from_array(w.bytes[:])
}

///|
struct HirReader {
  data : Bytes
  mut i : Int
}

///|
fn HirReader::u8(self : HirReader) -> Result[Int, String] {
  if self.i + 1 > self.data.length() {
    return Err("wir truncated at \{self.i}")
  }
  let b = self.data[self.i].to_int()
  self.i = self.i + 1
  Ok(b)
}

///|
fn HirReader::u16(self : HirReader) -> Result[Int, String] {
  if self.i + 2 > self.data.length() {
    return Err("wir truncated at \{self.i}")
  }
  let b0 = self.data[self.i].to_int()
  let b1 = self.data[self.i + 1].to_int()
  self.i = self.i + 2
  Ok(b0 | (b1 << 8))
}

///|
fn HirReader::u32(self : HirReader) -> Result[Int, String] {
  if self.i + 4 > self.data.length() {
    return Err("wir truncated at \{self.i}")
  }
  let b0 = self.data[self.i].to_int()
  let b1 = self.data[self.i + 1].to_int()
  let b2 = self.data[self.i + 2].to_int()
  let b3 = self.data[self.i + 3].to_int()
  self.i = self.i + 4
  Ok(b0 | (b1 << 8) | (b2 << 16) | (b3 << 24))
}

///|
fn HirReader::str(self : HirReader) -> Result[String, String] {
  match self.u32() {
    Err(e) => Err(e)
    Ok(n) => {
      if n < 0 || n > 50_000_000 {
        return Err("wir string length \{n}")
      }
      if self.i + n > self.data.length() {
        return Err("wir string truncated at \{self.i}")
      }
      let view = self.data[self.i:self.i + n]
      self.i = self.i + n
      Ok(@utf8.decode_lossy(view))
    }
  }
}

///|
fn HirReader::ty(self : HirReader) -> Result[TypeIr, String] {
  match self.str() {
    Err(e) => Err(e)
    Ok(kind) =>
      match self.str() {
        Err(e) => Err(e)
        Ok(name) =>
          match self.u8() {
            Err(e) => Err(e)
            Ok(flag) => {
              if flag == 0 {
                Ok({ kind: kind, name: name, inner: None })
              } else {
                match self.ty() {
                  Err(e) => Err(e)
                  Ok(inner) => Ok({ kind: kind, name: name, inner: Some(inner) })
                }
              }
            }
          }
      }
  }
}

///|
fn HirReader::read_method(self : HirReader) -> Result[MethodIr, String] {
  match self.str() {
    Err(e) => Err(e)
    Ok(name) =>
      match self.str() {
        Err(e) => Err(e)
        Ok(dll) =>
          match self.ty() {
            Err(e) => Err(e)
            Ok(ret) =>
              match self.u32() {
                Err(e) => Err(e)
                Ok(ret_flags) =>
                  match self.u32() {
                    Err(e) => Err(e)
                    Ok(np) => {
                      let params : Array[ParamIr] = []
                      let mut i = 0
                      while i < np {
                        let pname = match self.str() {
                          Err(e) => return Err(e)
                          Ok(s) => s
                        }
                        let flags = match self.u32() {
                          Err(e) => return Err(e)
                          Ok(f) => f
                        }
                        match self.ty() {
                          Err(e) => return Err(e)
                          Ok(t) => params.push({ name: pname, ty: t, flags })
                        }
                        i = i + 1
                      }
                      Ok({
                        name: name,
                        dll: dll,
                        ret: ret,
                        ret_flags: ret_flags,
                        params: params,
                      })
                    }
                  }
              }
          }
      }
  }
}

///|
fn HirReader::read_interface(self : HirReader) -> Result[InterfaceIr, String] {
  let name = match self.str() {
    Err(e) => return Err(e)
    Ok(s) => s
  }
  let ns = match self.str() {
    Err(e) => return Err(e)
    Ok(s) => s
  }
  let has_guid = match self.u8() {
    Err(e) => return Err(e)
    Ok(v) => v
  }
  let guid : GuidIr? = if has_guid == 0 {
    None
  } else {
    let d1 = match self.u32() {
      Err(e) => return Err(e)
      Ok(v) => v.reinterpret_as_uint()
    }
    let d2 = match self.u16() {
      Err(e) => return Err(e)
      Ok(v) => v.to_uint16()
    }
    let d3 = match self.u16() {
      Err(e) => return Err(e)
      Ok(v) => v.to_uint16()
    }
    let d4 : Array[Byte] = []
    let mut k = 0
    while k < 8 {
      match self.u8() {
        Err(e) => return Err(e)
        Ok(b) => d4.push(b.to_byte())
      }
      k = k + 1
    }
    Some({ data1: d1, data2: d2, data3: d3, data4: d4 })
  }
  let base = match self.str() {
    Err(e) => return Err(e)
    Ok(s) => s
  }
  let nm = match self.u32() {
    Err(e) => return Err(e)
    Ok(n) => n
  }
  let methods : Array[ComMethodIr] = []
  let mut i = 0
  while i < nm {
    let slot = match self.u32() {
      Err(e) => return Err(e)
      Ok(v) => v
    }
    let mname = match self.str() {
      Err(e) => return Err(e)
      Ok(s) => s
    }
    let ret = match self.ty() {
      Err(e) => return Err(e)
      Ok(t) => t
    }
    let np = match self.u32() {
      Err(e) => return Err(e)
      Ok(n) => n
    }
    let params : Array[ParamIr] = []
    let mut j = 0
    while j < np {
      let pname = match self.str() {
        Err(e) => return Err(e)
        Ok(s) => s
      }
      let flags = match self.u32() {
        Err(e) => return Err(e)
        Ok(f) => f
      }
      let pty = match self.ty() {
        Err(e) => return Err(e)
        Ok(t) => t
      }
      params.push({ name: pname, ty: pty, flags })
      j = j + 1
    }
    methods.push({ slot: slot, name: mname, ret: ret, params: params })
    i = i + 1
  }
  Ok({ name: name, ns: ns, guid: guid, base: base, methods: methods })
}

///|
pub fn UnitIr::from_hir_bytes(data : Bytes) -> Result[UnitIr, String] {
  if data.length() < 4 {
    return Err("wir too short")
  }
  if data[0].to_int() != 'W'.to_int() ||
      data[1].to_int() != 'I'.to_int() ||
      data[2].to_int() != 'R'.to_int() ||
      data[3].to_int() != '5'.to_int() {
    return Err("bad wir magic")
  }
  let r : HirReader = { data: data, i: 4 }
  let schema = match r.str() {
    Err(e) => return Err(e)
    Ok(s) => s
  }
  let source = match r.str() {
    Err(e) => return Err(e)
    Ok(s) => s
  }
  let nm = match r.u32() {
    Err(e) => return Err(e)
    Ok(n) => n
  }
  let methods : Array[MethodIr] = []
  let mut i = 0
  while i < nm {
    match r.read_method() {
      Err(e) => return Err(e)
      Ok(m) => methods.push(m)
    }
    i = i + 1
  }
  let ns = match r.u32() {
    Err(e) => return Err(e)
    Ok(n) => n
  }
  let sizes : Map[String, Int] = Map([])
  i = 0
  while i < ns {
    let k = match r.str() {
      Err(e) => return Err(e)
      Ok(s) => s
    }
    let sz = match r.u32() {
      Err(e) => return Err(e)
      Ok(n) => n
    }
    sizes.set(k, sz)
    i = i + 1
  }
  let nc = match r.u32() {
    Err(e) => return Err(e)
    Ok(n) => n
  }
  let constants : Array[ConstIr] = []
  i = 0
  while i < nc {
    let cname = match r.str() {
      Err(e) => return Err(e)
      Ok(s) => s
    }
    let cty = match r.str() {
      Err(e) => return Err(e)
      Ok(s) => s
    }
    let cval = match r.str() {
      Err(e) => return Err(e)
      Ok(s) => s
    }
    constants.push({ name: cname, ty: cty, value: cval })
    i = i + 1
  }
  let no = match r.u32() {
    Err(e) => return Err(e)
    Ok(n) => n
  }
  let offsets : Array[FieldOffsetIr] = []
  i = 0
  while i < no {
    let sname = match r.str() {
      Err(e) => return Err(e)
      Ok(s) => s
    }
    let fname = match r.str() {
      Err(e) => return Err(e)
      Ok(s) => s
    }
    let off = match r.u32() {
      Err(e) => return Err(e)
      Ok(n) => n
    }
    offsets.push({ struct_name: sname, field_name: fname, offset: off })
    i = i + 1
  }
  let ni = match r.u32() {
    Err(e) => return Err(e)
    Ok(n) => n
  }
  let interfaces : Array[InterfaceIr] = []
  i = 0
  while i < ni {
    match r.read_interface() {
      Err(e) => return Err(e)
      Ok(iface) => interfaces.push(iface)
    }
    i = i + 1
  }
  let doc_urls : Map[String, String] = Map([])
  if r.i < data.length() {
    let nd = match r.u32() {
      Err(e) => return Err(e)
      Ok(n) => n
    }
    i = 0
    while i < nd {
      let k = match r.str() {
        Err(e) => return Err(e)
        Ok(s) => s
      }
      let url = match r.str() {
        Err(e) => return Err(e)
        Ok(s) => s
      }
      doc_urls.set(k, url)
      i = i + 1
    }
  }
  let last_error : Map[String, Bool] = Map([])
  if r.i < data.length() {
    let ns = match r.u32() {
      Err(e) => return Err(e)
      Ok(n) => n
    }
    i = 0
    while i < ns {
      match r.str() {
        Err(e) => return Err(e)
        Ok(s) => last_error.set(s, true)
      }
      i = i + 1
    }
  }
  let min_os : Map[String, String] = Map([])
  if r.i < data.length() {
    let n_os = match r.u32() {
      Err(e) => return Err(e)
      Ok(n) => n
    }
    i = 0
    while i < n_os {
      let k = match r.str() {
        Err(e) => return Err(e)
        Ok(s) => s
      }
      let pl = match r.str() {
        Err(e) => return Err(e)
        Ok(s) => s
      }
      min_os.set(k, pl)
      i = i + 1
    }
  }
  let guids : Array[GuidConstIr] = []
  if r.i < data.length() {
    let ng = match r.u32() {
      Err(e) => return Err(e)
      Ok(n) => n
    }
    i = 0
    while i < ng {
      let gname = match r.str() {
        Err(e) => return Err(e)
        Ok(s) => s
      }
      let d1 = match r.u32() {
        Err(e) => return Err(e)
        Ok(v) => v.reinterpret_as_uint()
      }
      let d2 = match r.u16() {
        Err(e) => return Err(e)
        Ok(v) => v.to_uint16()
      }
      let d3 = match r.u16() {
        Err(e) => return Err(e)
        Ok(v) => v.to_uint16()
      }
      let d4 : Array[Byte] = []
      for _ in 0..<8 {
        match r.u8() {
          Err(e) => return Err(e)
          Ok(b) => d4.push(b.to_byte())
        }
      }
      guids.push({ name: gname, guid: { data1: d1, data2: d2, data3: d3, data4: d4 } })
      i = i + 1
    }
  }
  let property_keys : Array[PropertyKeyIr] = []
  if r.i < data.length() {
    let npk = match r.u32() {
      Err(e) => return Err(e)
      Ok(n) => n
    }
    i = 0
    while i < npk {
      let pname = match r.str() {
        Err(e) => return Err(e)
        Ok(s) => s
      }
      let d1 = match r.u32() {
        Err(e) => return Err(e)
        Ok(v) => v.reinterpret_as_uint()
      }
      let d2 = match r.u16() {
        Err(e) => return Err(e)
        Ok(v) => v.to_uint16()
      }
      let d3 = match r.u16() {
        Err(e) => return Err(e)
        Ok(v) => v.to_uint16()
      }
      let d4 : Array[Byte] = []
      for _ in 0..<8 {
        match r.u8() {
          Err(e) => return Err(e)
          Ok(b) => d4.push(b.to_byte())
        }
      }
      let pid = match r.u32() {
        Err(e) => return Err(e)
        Ok(v) => v.reinterpret_as_uint()
      }
      property_keys.push({
        name: pname,
        guid: { data1: d1, data2: d2, data3: d3, data4: d4 },
        pid,
      })
      i = i + 1
    }
  }
  let struct_fields : Array[StructFieldIr] = []
  if r.i < data.length() {
    let nsf = match r.u32() {
      Err(e) => return Err(e)
      Ok(n) => n
    }
    i = 0
    while i < nsf {
      let sname = match r.str() {
        Err(e) => return Err(e)
        Ok(s) => s
      }
      let fname = match r.str() {
        Err(e) => return Err(e)
        Ok(s) => s
      }
      let off = match r.u32() {
        Err(e) => return Err(e)
        Ok(n) => n
      }
      let fsz = match r.u32() {
        Err(e) => return Err(e)
        Ok(n) => n
      }
      let fty = match r.ty() {
        Err(e) => return Err(e)
        Ok(t) => t
      }
      let alen = match r.u32() {
        Err(e) => return Err(e)
        Ok(n) => n
      }
      let esz = match r.u32() {
        Err(e) => return Err(e)
        Ok(n) => n
      }
      struct_fields.push({
        struct_name: sname,
        field_name: fname,
        offset: off,
        size: fsz,
        ty: fty,
        array_len: alen,
        elem_size: esz,
      })
      i = i + 1
    }
  }
  let bitfields : Array[BitfieldIr] = []
  if r.i < data.length() {
    let nbf = match r.u32() {
      Err(e) => return Err(e)
      Ok(n) => n
    }
    i = 0
    while i < nbf {
      let sname = match r.str() {
        Err(e) => return Err(e)
        Ok(s) => s
      }
      let fname = match r.str() {
        Err(e) => return Err(e)
        Ok(s) => s
      }
      let boff = match r.u32() {
        Err(e) => return Err(e)
        Ok(n) => n
      }
      let bitoff = match r.u32() {
        Err(e) => return Err(e)
        Ok(n) => n
      }
      let bitlen = match r.u32() {
        Err(e) => return Err(e)
        Ok(n) => n
      }
      bitfields.push({
        struct_name: sname,
        field_name: fname,
        byte_offset: boff,
        bit_offset: bitoff,
        bit_length: bitlen,
      })
      i = i + 1
    }
  }
  Ok(
    {
      schema: schema,
      source: source,
      methods: methods,
      struct_sizes: sizes,
      constants: constants,
      struct_offsets: offsets,
      interfaces: interfaces,
      doc_urls: doc_urls,
      last_error: last_error,
      min_os: min_os,
      guids: guids,
      property_keys: property_keys,
      struct_fields: struct_fields,
      bitfields: bitfields,
    },
  )
}