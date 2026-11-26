///|
/// Minimal bottom-up type closure (windows-rs type_closure analogue).
/// From selected methods' signatures, collect valuetype/class names that
/// appear under pointers (need SIZEOF) or as handle typedefs (documentation).

///|
pub fn collect_ptr_struct_names(ir : UnitIr) -> Array[String] {
  let seen : Map[String, Bool] = Map([])
  let out : Array[String] = []
  fn visit(ty0 : TypeIr) -> Unit {
    let ty = normalize_type(ty0)
    match ty.kind {
      "ptr" =>
        match ty.inner {
          None => ()
          Some(inner) => {
            let inn = normalize_type(inner)
            if inn.kind == "valuetype" && !inn.name.is_empty() {
              if !seen.contains(inn.name) {
                seen.set(inn.name, true)
                out.push(inn.name)
              }
            }
            visit(inner)
          }
        }
      "valuetype" | "class" => ()
      _ => ()
    }
  }
  for m in ir.methods {
    visit(m.ret)
    for p in m.params {
      visit(p.ty)
    }
  }
  out
}

///|
/// Collect all valuetype/class struct names referenced in `ir.methods` and
/// COM interface methods (either under pointers or by-value), used to scope
/// `SIZEOF_*` / `OFF_*` emission.
pub fn collect_referenced_struct_names(ir : UnitIr) -> Map[String, Bool] {
  let seen : Map[String, Bool] = Map([])
  fn visit(ty0 : TypeIr) -> Unit {
    let ty = normalize_type(ty0)
    match ty.kind {
      "ptr" =>
        match ty.inner {
          None => ()
          Some(inner) => {
            let inn = normalize_type(inner)
            if inn.kind == "valuetype" && !inn.name.is_empty() {
              seen.set(inn.name, true)
            }
            visit(inner)
          }
        }
      "valuetype" | "class" =>
        if !ty.name.is_empty() && ty.name != "BOOL" {
          seen.set(ty.name, true)
        }
      _ => ()
    }
  }
  for m in ir.methods {
    visit(m.ret)
    for p in m.params {
      visit(p.ty)
    }
  }
  // COM vtable signatures (by-value struct params/returns and struct
  // pointers) also scope SIZEOF_* / OFF_*.
  for iface in ir.interfaces {
    for m in iface.methods {
      visit(m.ret)
      for p in m.params {
        visit(p.ty)
      }
    }
  }
  seen
}

///|
/// Fresh copy of a struct-size map. IR builders must never alias the
/// translation-config `[struct_sizes]` map: emit uses it as `explicit_sizes`
/// (always-emit set), so any merged winmd/default size would leak into every
/// package's `SIZEOF_*`/`OFF_*` scope, and only on an IR-cache miss.
pub fn copy_struct_sizes(m : Map[String, Int32]) -> Map[String, Int32] {
  let out : Map[String, Int32] = Map([])
  for k, v in m {
    out.set(k, v)
  }
  out
}

///|
/// Ensure struct_sizes has an entry for every pointer-to-struct in the closure.
/// Unknown sizes get 0 (emit still prints SIZEOF_*; author fills translation-config).
pub fn ensure_struct_sizes(ir : UnitIr) -> UnitIr {
  for name in collect_ptr_struct_names(ir) {
    if !ir.struct_sizes.contains(name) {
      // common defaults
      let sz = if name == "SECURITY_ATTRIBUTES" {
        24
      } else if name == "SYSTEM_INFO" {
        48
      } else if name == "SYSTEMTIME" {
        16
      } else if name == "FILETIME" {
        8
      } else if name == "OVERLAPPED" {
        32
      } else if name == "COORD" {
        4
      } else if name == "SMALL_RECT" {
        8
      } else if name == "POINT" {
        8
      } else {
        0
      }
      if sz != 0 {
        ir.struct_sizes.set(name, sz)
      }
    }
  }
  ir
}
