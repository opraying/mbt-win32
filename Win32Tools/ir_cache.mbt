///|
/// Disk cache for winmd/RDL IR as compact `.hir` (see `hir.mbt`).
/// Schema bump when UnitIr / WIR2 layout changes.
///
/// Load path is Bytes → `UnitIr::from_hir_bytes` only — **no** `@json.parse`.
/// Disable: `WIN32_IR_CACHE=0`.

///|
pub const IR_CACHE_SCHEMA : String = "wir12"

///|
/// `SupportedArchitectureAttribute` bitmask constants (`Windows.Win32.Foundation.Metadata.Architecture`).
pub const ARCH_X86 : Int32 = 1

///|
pub const ARCH_X64 : Int32 = 2

///|
pub const ARCH_ARM64 : Int32 = 4

///|
pub const ARCH_DEFAULT : Int32 = 2

///|
/// Parse an architecture spec (`"x64"`, `"arm64"`, `"aarch64"`, `"x86"`,
/// `"x64|arm64"`, `"2"`, `"4"`, `"6"`, ...) into a bitmask (`0` if empty/unknown).
pub fn parse_arch_mask(spec : String) -> Int32 {
  let s = spec.trim().to_lower()
  if s.is_empty() {
    return 0
  }
  let mut mask = 0
  let normalized = s.replace_all(old=",", new="|").replace_all(old="+", new="|")
  for part in normalized.split("|") {
    let tok = part.trim().to_owned()
    if tok.is_empty() {
      continue
    }
    if tok == "x86" || tok == "i386" || tok == "1" {
      mask = mask | ARCH_X86
    } else if tok == "x64" || tok == "x86_64" || tok == "amd64" || tok == "2" {
      mask = mask | ARCH_X64
    } else if tok == "arm64" || tok == "aarch64" || tok == "4" {
      mask = mask | ARCH_ARM64
    } else if tok == "6" {
      mask = mask | ARCH_X64 | ARCH_ARM64
    } else if tok == "all" || tok == "7" {
      mask = mask | ARCH_X86 | ARCH_X64 | ARCH_ARM64
    } else {
      match parse_int(tok) {
        Some(n) => if n > 0 && n <= 7 { mask = mask | n }
        None => ()
      }
    }
  }
  mask
}

///|
let ir_cache_hits : Array[Int32] = [0]

///|
let ir_cache_misses : Array[Int32] = [0]

///|
pub fn ir_cache_stats() -> (Int32, Int32) {
  (ir_cache_hits[0], ir_cache_misses[0])
}

///|
pub fn ir_cache_reset_stats() -> Unit {
  ir_cache_hits[0] = 0
  ir_cache_misses[0] = 0
}

///|
fn fnv1a_hex(s : String) -> String {
  // 32-bit FNV-1a over UTF-16 code units (stable enough for allowlist keys)
  let mut h : UInt32 = 2166136261U
  for c in s.to_array() {
    h = h ^ c.to_int().reinterpret_as_uint()
    h = h * 16777619U
  }
  let hex = "0123456789abcdef"
  let mut out = ""
  let mut i = 0
  while i < 8 {
    let shift = (7 - i) * 4
    let nibble = ((h >> shift) & 15U).reinterpret_as_int()
    out = out + String::from_array([hex.to_array()[nibble]])
    i = i + 1
  }
  out
}

///|
fn allowlist_key(allow : Array[String]) -> String {
  // sort-ish: join as given (configs are stable); hash
  let mut s = ""
  let mut i = 0
  for a in allow {
    if i > 0 {
      s = s + ","
    }
    s = s + a
    i = i + 1
  }
  fnv1a_hex(s)
}

///|
/// Cache key = source fingerprint + allowlist/constants/enums/interfaces hash + package name.
/// Package is required: empty allowlists sharing one winmd (Wincon vs
/// Wincontypes) would otherwise collide on the same `.hir` path.
pub fn ir_cache_path(
  source : String,
  allow : Array[String],
  pkg : String,
  consts~ : Array[String] = [],
  enums~ : Array[String] = [],
  ifaces~ : Array[String] = [],
  layouts~ : Array[String] = [],
  closure_depth~ : Int32 = 0,
  guids~ : Array[String] = [],
  pkeys~ : Array[String] = [],
  arch~ : Int32 = 2,
) -> String {
  let fp = win32_file_fingerprint(source)
  let src_key = fnv1a_hex(source + "|" + fp)
  let al_key = if consts.length() == 0 &&
    enums.length() == 0 &&
    ifaces.length() == 0 {
    allowlist_key(allow)
  } else {
    fnv1a_hex(
      allowlist_key(allow) +
      "|" +
      allowlist_key(consts) +
      "|" +
      allowlist_key(enums) +
      "|" +
      allowlist_key(ifaces),
    )
  }
  let al_key = if guids.length() == 0 && pkeys.length() == 0 {
    al_key
  } else {
    fnv1a_hex(al_key + "|" + allowlist_key(guids) + "|" + allowlist_key(pkeys))
  }
  // [struct_layouts] / [struct_closure] widen struct_sizes/offsets; only
  // packages that set them get a different key (others keep theirs).
  let al_key = if layouts.length() == 0 && closure_depth == 0 {
    al_key
  } else {
    fnv1a_hex(al_key + "|" + allowlist_key(layouts) + "|d\{closure_depth}")
  }
  let effective_arch = if arch <= 0 { ARCH_DEFAULT } else { arch }
  let al_key = if effective_arch == ARCH_DEFAULT {
    al_key
  } else {
    fnv1a_hex(al_key + "|arch\{effective_arch}")
  }
  let pkg_key = fnv1a_hex(pkg)
  "_cache/win32-ir/v\{IR_CACHE_SCHEMA}/\{src_key}_\{al_key}_\{pkg_key}.hir"
}

///|
pub fn ir_cache_try_load(path : String) -> UnitIr? {
  match read_bytes_file(path) {
    None => {
      ir_cache_misses[0] = ir_cache_misses[0] + 1
      None
    }
    Some(bytes) =>
      match UnitIr::from_hir_bytes(bytes) {
        Err(_) => {
          ir_cache_misses[0] = ir_cache_misses[0] + 1
          None
        }
        Ok(ir) => {
          ir_cache_hits[0] = ir_cache_hits[0] + 1
          Some(ir)
        }
      }
  }
}

///|
pub fn ir_cache_store(path : String, ir : UnitIr) -> Unit {
  // parent dir
  match path.split_once("/") {
    None => ()
    Some((a, rest)) => {
      // _cache/win32-ir/vwir2/file.hir → mkdir parents
      ignore(a)
      ignore(rest)
    }
  }
  mkdir_p("_cache/win32-ir/v\{IR_CACHE_SCHEMA}")
  let bytes = ir.to_hir_bytes()
  match write_bytes_file(path, bytes) {
    Err(e) => println("note: ir cache write failed: \{e}")
    Ok(_) => ()
  }
}

///|
pub fn ir_cache_enabled() -> Bool {
  // env optional; default on
  match @env.get_env_var("WIN32_IR_CACHE") {
    None => true
    Some(v) => v != "0" && v.to_lower() != "false"
  }
}
