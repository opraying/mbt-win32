///|
/// Infer `[required-crates]` from generated `*FOO` param notes + type owners.
/// Owners: seed table for common cross-pkg structs, else first `[struct_sizes]` claimant.
/// Never rewrites user toml — prints suggestions and writes `_cache/deps/<Pkg>.required.txt`.

///|
/// Canonical owners for structs that appear across many packages.
fn known_type_owners() -> Map[String, String] {
  Map([
    ("SECURITY_ATTRIBUTES", "Synchapi"),
    ("MEMORY_BASIC_INFORMATION", "Memoryapi"),
    ("SYSTEM_INFO", "Sysinfoapi"),
    ("SYSTEMTIME", "Sysinfoapi"),
    ("FILETIME", "Sysinfoapi"),
    ("OVERLAPPED", "Ioapiset"),
    ("GROUP_AFFINITY", "Processtopologyapi"),
    ("LARGE_INTEGER", "Profileapi"),
    ("TIME_ZONE_INFORMATION", "Timezoneapi"),
    ("DYNAMIC_TIME_ZONE_INFORMATION", "Timezoneapi"),
  ])
}

///|
/// Seed owners, then claim unset types from each package's `[struct_sizes]`
/// (packages visited in sorted order so the map is stable).
pub fn build_type_owners(
  configs : Map[String, TranslationConfig],
) -> Map[String, String] {
  let owners = known_type_owners()
  let pkgs : Array[String] = []
  for p, _ in configs {
    pkgs.push(p)
  }
  for p in sorted_strings(pkgs) {
    match configs.get(p) {
      None => ()
      Some(cfg) =>
        for ty, _ in cfg.struct_sizes {
          if !owners.contains(ty) {
            owners.set(ty, p)
          }
        }
    }
  }
  owners
}

///|
/// Extract valuetype names from `*FOO` notes in generated `.mbt` (param comments).
/// Ignores `SIZEOF_*` const lines — those are duplicated into every package today.
pub fn scan_ptr_type_refs(mbt : String) -> Array[String] {
  let seen : Map[String, Bool] = Map([])
  let out : Array[String] = []
  let chars = mbt.to_array()
  let n = chars.length()
  let mut i = 0
  while i < n {
    if chars[i] == '*' && i + 1 < n {
      let c1 = chars[i + 1]
      if c1 >= 'A' && c1 <= 'Z' {
        let mut j = i + 1
        while j < n {
          let c = chars[j]
          if (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') || c == '_' {
            j = j + 1
          } else {
            break
          }
        }
        let name = String::from_array(chars[i + 1:j])
        if !name.is_empty() && !seen.contains(name) {
          seen.set(name, true)
          out.push(name)
        }
        i = j
        continue
      }
    }
    i = i + 1
  }
  out
}

///|
fn stub_name(cfg : TranslationConfig) -> String {
  if !cfg.stub.is_empty() {
    cfg.stub
  } else if !cfg.framework.is_empty() {
    "\{cfg.framework.to_lower()}.generated"
  } else {
    ""
  }
}

///|
pub fn generated_mbt_path(pkg : String, cfg : TranslationConfig) -> String {
  let stub = stub_name(cfg)
  if stub.is_empty() {
    ""
  } else {
    "generated/\{pkg}/\{stub}.mbt"
  }
}

///|
pub fn read_generated_mbt(pkg : String, cfg : TranslationConfig) -> String {
  let path = generated_mbt_path(pkg, cfg)
  if path.is_empty() {
    return ""
  }
  match read_utf8_file(path) {
    Err(_) => ""
    Ok(t) => t
  }
}

///|
/// Packages that own types referenced by `*FOO` notes in `mbt`, excluding `pkg` itself.
pub fn infer_required_crates(
  pkg : String,
  configs : Map[String, TranslationConfig],
  mbt : String,
) -> Array[String] {
  if mbt.is_empty() {
    return []
  }
  let owners = build_type_owners(configs)
  let types = scan_ptr_type_refs(mbt)
  let seen : Map[String, Bool] = Map([])
  let out : Array[String] = []
  for ty in types {
    match owners.get(ty) {
      None => ()
      Some(owner) =>
        if owner != pkg && configs.contains(owner) && !seen.contains(owner) {
          seen.set(owner, true)
          out.push(owner)
        }
    }
  }
  sorted_strings(out)
}

///|
pub fn infer_required_crates_for_pkg(
  pkg : String,
  configs : Map[String, TranslationConfig],
) -> Array[String] {
  match configs.get(pkg) {
    None => []
    Some(cfg) =>
      infer_required_crates(pkg, configs, read_generated_mbt(pkg, cfg))
  }
}

///|
pub fn write_deps_sidecar(pkg : String, deps : Array[String]) -> Unit {
  mkdir_p("_cache/deps")
  let mut body = ""
  for d in deps {
    body = body + d + "\n"
  }
  let path = "_cache/deps/\{pkg}.required.txt"
  match write_utf8_file(path, body) {
    Err(e) => println("note: deps sidecar failed \{path}: \{e}")
    Ok(_) => println("wrote \{path}")
  }
}

///|
fn csv_or_none(xs : Array[String]) -> String {
  if xs.length() == 0 {
    "-"
  } else {
    join_csv(xs)
  }
}

///|
pub fn print_deps_line(
  pkg : String,
  declared : Array[String],
  inferred : Array[String],
) -> Unit {
  println(
    "\{pkg}: declared=\{csv_or_none(declared)} inferred=\{csv_or_none(inferred)}",
  )
}

///|
/// After generate (or stamp-skip): suggest inferred deps + write sidecar.
pub fn report_pkg_deps(
  pkg : String,
  configs : Map[String, TranslationConfig],
) -> Unit {
  match configs.get(pkg) {
    None => ()
    Some(cfg) => {
      let inferred = infer_required_crates(
        pkg,
        configs,
        read_generated_mbt(pkg, cfg),
      )
      print_deps_line(pkg, cfg.required_crates, inferred)
      write_deps_sidecar(pkg, inferred)
    }
  }
}
