///|
#borrow(path)
extern "C" fn win32_read_utf8_file(path : String) -> String = "win32_read_utf8_file"

///|
#borrow(path, contents)
extern "C" fn win32_write_utf8_file(path : String, contents : String) -> Int32 = "win32_write_utf8_file"

///|
#borrow(path)
extern "C" fn win32_mkdir_p(path : String) -> Int32 = "win32_mkdir_p"

///|
#borrow(link_path, target_rel)
extern "C" fn win32_symlink_or_copy(
  link_path : String,
  target_rel : String,
) -> Int32 = "win32_symlink_or_copy"

///|
#borrow(path)
extern "C" fn win32_file_exists(path : String) -> Int32 = "win32_file_exists"

///|
#borrow(path)
extern "C" fn win32_file_fingerprint(path : String) -> String = "win32_file_fingerprint"

///|
#borrow(path, filter_csv, const_csv, enum_csv, iface_csv, layout_csv, guid_csv, pkey_csv)
extern "C" fn win32_winmd_ir_json(
  path : String,
  filter_csv : String,
  const_csv : String,
  enum_csv : String,
  iface_csv : String,
  layout_csv : String,
  closure_depth : Int32,
  guid_csv : String,
  pkey_csv : String,
  arch_mask : Int32,
) -> String = "win32_winmd_ir_json"

///|
/// Cold-path WIR bytes from winmd (no JSON). Empty Bytes = failure.
#borrow(path, filter_csv, const_csv, enum_csv, iface_csv, layout_csv, guid_csv, pkey_csv)
extern "C" fn win32_winmd_ir_wir(
  path : String,
  filter_csv : String,
  const_csv : String,
  enum_csv : String,
  iface_csv : String,
  layout_csv : String,
  closure_depth : Int32,
  guid_csv : String,
  pkey_csv : String,
  arch_mask : Int32,
) -> Bytes = "win32_winmd_ir_wir"

///|
/// `Name\tDLL\tplatform` lines for every winmd P/Invoke with
/// `[SupportedOSPlatform]` (`--os-table` / `scripts/check-min-os.sh`).
#borrow(path)
extern "C" fn win32_winmd_os_table(path : String) -> String = "win32_winmd_os_table"

///|
/// Rest of the `key` line of a sorted docs TSV (`""` when absent); the
/// table is loaded once per process (`scripts/fetch-api-docs.sh`).
#borrow(path, key)
extern "C" fn win32_docs_lookup(path : String, key : String) -> String = "win32_docs_lookup"

///|
/// Monotonic µs clock (`timing.c`). Used by `WIN32_GEN_TIMING=1`.
extern "C" fn win32_now_us() -> Int64 = "win32_now_us"

///|
pub fn now_us() -> Int64 {
  win32_now_us()
}

///|
pub fn gen_timing_enabled() -> Bool {
  match @env.get_env_var("WIN32_GEN_TIMING") {
    None => false
    Some(v) => v == "1" || v.to_lower() == "true"
  }
}

///|
/// Elapsed microseconds since `t0` (clamped to non-negative Int).
pub fn elapsed_us(t0 : Int64) -> Int32 {
  let d = win32_now_us() - t0
  if d < 0L {
    0
  } else if d > 2147483647L {
    2147483647
  } else {
    d.to_int()
  }
}

///|
/// Format microseconds as milliseconds with one decimal (`4.2`).
pub fn fmt_ms(us : Int32) -> String {
  let whole = us / 1000
  let frac = us % 1000 / 100
  "\{whole}.\{frac}"
}

///|
extern "C" fn win32_list_translation_configs() -> String = "win32_list_translation_configs"

///|
pub fn list_translation_configs() -> Array[String] {
  let text = win32_list_translation_configs()
  let out : Array[String] = []
  if text.is_empty() {
    return out
  }
  for line in text.split("\n") {
    let s = line.trim().to_owned()
    if !s.is_empty() {
      out.push(s)
    }
  }
  out
}

///|
fn allow_csv(allow : Array[String]) -> String {
  let mut csv = ""
  let mut i = 0
  for a in allow {
    if i > 0 {
      csv = csv + ","
    }
    csv = csv + a
    i = i + 1
  }
  csv
}

///|
pub fn winmd_ir_json(
  path : String,
  allow : Array[String],
  consts~ : Array[String] = [],
  enums~ : Array[String] = [],
  ifaces~ : Array[String] = [],
  layouts~ : Array[String] = [],
  closure_depth~ : Int32 = 0,
  guids~ : Array[String] = [],
  pkeys~ : Array[String] = [],
  arch~ : Int32 = ARCH_DEFAULT,
) -> String {
  win32_winmd_ir_json(
    path,
    allow_csv(allow),
    allow_csv(consts),
    allow_csv(enums),
    allow_csv(ifaces),
    allow_csv(layouts),
    closure_depth,
    allow_csv(guids),
    allow_csv(pkeys),
    arch,
  )
}

///|
pub fn winmd_ir_wir(
  path : String,
  allow : Array[String],
  consts~ : Array[String] = [],
  enums~ : Array[String] = [],
  ifaces~ : Array[String] = [],
  layouts~ : Array[String] = [],
  closure_depth~ : Int32 = 0,
  guids~ : Array[String] = [],
  pkeys~ : Array[String] = [],
  arch~ : Int32 = ARCH_DEFAULT,
) -> Bytes {
  win32_winmd_ir_wir(
    path,
    allow_csv(allow),
    allow_csv(consts),
    allow_csv(enums),
    allow_csv(ifaces),
    allow_csv(layouts),
    closure_depth,
    allow_csv(guids),
    allow_csv(pkeys),
    arch,
  )
}

///|
pub fn read_utf8_file(path : String) -> Result[String, String] {
  let s = win32_read_utf8_file(path)
  if s.is_empty() && win32_file_exists(path) == 0 {
    Err("read failed: \{path}")
  } else {
    Ok(s)
  }
}

///|
pub fn write_utf8_file(
  path : String,
  contents : String,
) -> Result[Unit, String] {
  let rc = win32_write_utf8_file(path, contents)
  if rc == 0 {
    Ok(())
  } else {
    Err("write failed: \{path} rc=\{rc}")
  }
}

///|
pub fn mkdir_p(path : String) -> Unit {
  ignore(win32_mkdir_p(path))
}

///|
pub fn symlink_or_copy(
  link_path : String,
  target_rel : String,
) -> Result[Unit, String] {
  let rc = win32_symlink_or_copy(link_path, target_rel)
  if rc == 0 {
    Ok(())
  } else {
    Err("symlink/copy failed: \{link_path} -> \{target_rel} rc=\{rc}")
  }
}
