///|
/// Minimum supported Windows (the ONE setting): `windows-target.toml` at the
/// repo root, `min_build = <N>`. It drives the C glue (`_WIN32_WINNT` /
/// `NTDDI_VERSION` / `WINVER` in `Win32Runtime/win32_target.generated.h`),
/// the availability docs and runtime guards Win32Tools emits, and
/// `scripts/check-min-os.sh`.
pub const DEFAULT_MIN_BUILD : Int32 = 17763

///|
pub const TARGET_CONFIG_PATH : String = "windows-target.toml"

///|
/// A non-negative decimal integer (no sign, no spaces).
fn parse_nat(s : String) -> Int32? {
  if s.is_empty() || s.length() > 9 {
    return None
  }
  let mut n = 0
  for ch in s {
    if ch < '0' || ch > '9' {
      return None
    }
    n = n * 10 + (ch.to_int() - '0'.to_int())
  }
  Some(n)
}

///|
/// `min_build` from `windows-target.toml` text (`DEFAULT_MIN_BUILD` when absent).
pub fn parse_min_build(text : String) -> Result[Int32, String] {
  for raw in text.split("\n") {
    let line = match raw.find("#") {
      Some(i) => raw.clamped_view(end=i).to_owned()
      None => raw.to_owned()
    }
    let parts = line.split("=").collect()
    if parts.length() != 2 {
      continue
    }
    if parts[0].trim(char_set=" \t").to_owned() != "min_build" {
      continue
    }
    let v = parts[1].trim(char_set=" \t\r").to_owned()
    return match parse_nat(v) {
      Some(n) if n >= 10240 => Ok(n)
      _ =>
        Err(
          "\{TARGET_CONFIG_PATH}: min_build must be a Windows 10+ build number (>= 10240), got '\{v}'",
        )
    }
  }
  Ok(DEFAULT_MIN_BUILD)
}

///|
/// The configured floor (`windows-target.toml`; default 17763).
pub fn load_min_build() -> Int32 {
  if win32_file_exists(TARGET_CONFIG_PATH) == 0 {
    return DEFAULT_MIN_BUILD
  }
  match read_utf8_file(TARGET_CONFIG_PATH) {
    Err(e) => die(e)
    Ok(t) =>
      match parse_min_build(t) {
        Ok(n) => n
        Err(e) => die(e)
      }
  }
}

///|
/// Build number of a `[SupportedOSPlatform]` string: `"windows10.0.17763"` →
/// 17763, `"windows10.0"` → 10240; anything before Windows 10
/// (`"windows5.1.2600"`, `"windows6.1"`, `"windows8.0"`) → 0 (always below
/// the floor). Unparsable → 0.
pub fn os_platform_build(platform : String) -> Int32 {
  guard platform.has_prefix("windows") else { return 0 }
  let ver = platform.clamped_view(start=7).to_owned()
  let parts = ver.split(".").collect()
  let major = match parse_nat(parts[0].to_owned()) {
    Some(n) => n
    None => return 0
  }
  if major < 10 {
    return 0
  }
  if parts.length() >= 3 {
    parse_nat(parts[2].to_owned()).unwrap_or(10240)
  } else {
    10240
  }
}

///|
/// Marketing name of a Windows 10/11 build (`17763` → `Windows 10 1809`).
pub fn windows_release_name(build : Int32) -> String {
  let table : Array[(Int32, String)] = [
    (26100, "Windows 11 24H2"),
    (22631, "Windows 11 23H2"),
    (22621, "Windows 11 22H2"),
    (22000, "Windows 11 21H2"),
    (20348, "Windows Server 2022"),
    (19045, "Windows 10 22H2"),
    (19044, "Windows 10 21H2"),
    (19043, "Windows 10 21H1"),
    (19042, "Windows 10 20H2"),
    (19041, "Windows 10 2004"),
    (18363, "Windows 10 1909"),
    (18362, "Windows 10 1903"),
    (17763, "Windows 10 1809"),
    (17134, "Windows 10 1803"),
    (16299, "Windows 10 1709"),
    (15063, "Windows 10 1703"),
    (14393, "Windows 10 1607"),
    (10586, "Windows 10 1511"),
    (10240, "Windows 10 1507"),
  ]
  for e in table {
    if build == e.0 {
      return e.1
    }
  }
  for e in table {
    if build > e.0 {
      return "\{e.1}+"
    }
  }
  "Windows 10"
}

///|
/// Pre-Windows-10 platform strings (`windows6.0.6000` → `Windows Vista`).
fn legacy_windows_name(platform : String) -> String {
  let ver = platform.clamped_view(start=7).to_owned()
  if ver.has_prefix("5.0") {
    "Windows 2000"
  } else if ver.has_prefix("5.1") {
    "Windows XP"
  } else if ver.has_prefix("5.2") {
    "Windows Server 2003"
  } else if ver.has_prefix("6.0") {
    "Windows Vista"
  } else if ver.has_prefix("6.1") {
    "Windows 7"
  } else if ver.has_prefix("6.2") || ver.has_prefix("8.0") {
    "Windows 8"
  } else if ver.has_prefix("6.3") || ver.has_prefix("8.1") {
    "Windows 8.1"
  } else {
    "Windows \{ver}"
  }
}

///|
/// `Windows 10 1809 (build 17763)` / `Windows Vista` for a platform string.
pub fn os_platform_label(platform : String) -> String {
  let b = os_platform_build(platform)
  if b == 0 {
    legacy_windows_name(platform)
  } else {
    "\{windows_release_name(b)} (build \{b})"
  }
}

///|
/// `NTDDI_VERSION` for a floor build (the newest `NTDDI_WIN10_*` at or below it).
pub fn ntddi_for_build(build : Int32) -> (UInt32, String) {
  let table : Array[(Int32, UInt32, String)] = [
    (26100, 0x0A000010U, "NTDDI_WIN11_GE"),
    (22621, 0x0A00000CU, "NTDDI_WIN10_NI"),
    (22000, 0x0A00000BU, "NTDDI_WIN10_CO"),
    (20348, 0x0A00000AU, "NTDDI_WIN10_FE"),
    (19041, 0x0A000008U, "NTDDI_WIN10_VB"),
    (18362, 0x0A000007U, "NTDDI_WIN10_19H1"),
    (17763, 0x0A000006U, "NTDDI_WIN10_RS5"),
    (17134, 0x0A000005U, "NTDDI_WIN10_RS4"),
    (16299, 0x0A000004U, "NTDDI_WIN10_RS3"),
    (15063, 0x0A000003U, "NTDDI_WIN10_RS2"),
    (14393, 0x0A000002U, "NTDDI_WIN10_RS1"),
    (10586, 0x0A000001U, "NTDDI_WIN10_TH2"),
  ]
  for e in table {
    if build >= e.0 {
      return (e.1, e.2)
    }
  }
  (0x0A000000U, "NTDDI_WIN10")
}

///|
/// `generated/Win32Runtime/win32_target.generated.h`: the floor as SDK macros.
/// Every C glue file includes it before `<windows.h>` (through
/// `Win32Runtime/runtime.h` or directly), so declarations newer than the
/// floor are hidden from the glue at compile time.
pub fn emit_target_header(min_build : Int32) -> String {
  let (ntddi, ntddi_name) = ntddi_for_build(min_build)
  let hex = "0x" + ntddi.to_string(radix=16).to_upper().pad_start(8, '0')
  let buf = StringBuilder()
  buf.write_string(
    "// Generated by Win32Tools from windows-target.toml. Do not edit.\n",
  )
  buf.write_string(
    "// Minimum supported Windows: \{windows_release_name(min_build)} (build \{min_build}).\n",
  )
  buf.write_string(
    "#ifndef WIN32_TARGET_GENERATED_H\n#define WIN32_TARGET_GENERATED_H\n\n",
  )
  buf.write_string("#define WIN32_MIN_OS_BUILD \{min_build}\n")
  buf.write_string("#ifdef _WIN32\n")
  buf.write_string(
    "#ifndef _WIN32_WINNT\n#define _WIN32_WINNT 0x0A00 /* _WIN32_WINNT_WIN10 */\n#endif\n",
  )
  buf.write_string("#ifndef WINVER\n#define WINVER 0x0A00\n#endif\n")
  buf.write_string(
    "#ifndef NTDDI_VERSION\n#define NTDDI_VERSION \{hex} /* \{ntddi_name} */\n#endif\n",
  )
  buf.write_string("#endif\n\n#endif\n")
  buf.to_string()
}

///|
/// Write `generated/Win32Runtime/win32_target.generated.h` (+ the
/// `Win32Runtime/` symlink) when its content changed.
pub fn ensure_target_header(min_build : Int32) -> Unit {
  let gen = "generated/Win32Runtime/win32_target.generated.h"
  let link = "Win32Runtime/win32_target.generated.h"
  let want = emit_target_header(min_build)
  // Idempotent: parallel generate batches all call this.
  let current = fn(p : String) -> Bool {
    match read_utf8_file(p) {
      Ok(s) => s == want
      Err(_) => false
    }
  }
  if current(gen) && current(link) {
    return
  }
  mkdir_p("generated/Win32Runtime")
  if !current(gen) {
    write_out(gen, want)
  }
  match
    symlink_or_copy(link, "../generated/Win32Runtime/win32_target.generated.h") {
    Err(e) => if !current(link) { die(e) }
    Ok(_) => ()
  }
}

///|
/// `--os-table`: `Name\tDLL\tplatform\tbuild` for every winmd P/Invoke newer
/// than `min_build` (all of them when `min_build` is 0).
pub fn os_table_above(winmd : String, min_build : Int32) -> Array[String] {
  let out : Array[String] = []
  for line in win32_winmd_os_table(winmd).split("\n") {
    let cols = line.split("\t").collect()
    if cols.length() != 3 {
      continue
    }
    let b = os_platform_build(cols[2].to_owned())
    if b > min_build {
      out.push("\{line}\t\{b}")
    }
  }
  out
}

///|
/// First Windows build that ships `contract` v`major` (WinRT
/// `[ContractVersion]`), when known. `UniversalApiContract` follows the
/// "introduced in" table on learn.microsoft.com; versions in gaps map to the
/// next known build (conservative).
pub fn contract_build(contract : String, major : Int32) -> Int32? {
  if contract == "Windows.Foundation.UniversalApiContract" {
    let table : Array[(Int32, Int32)] = [
      (1, 10240),
      (2, 10586),
      (3, 14393),
      (4, 15063),
      (5, 16299),
      (6, 17134),
      (7, 17763),
      (8, 18362),
      (10, 19041),
      (12, 20348),
      (14, 22000),
      (15, 22621),
      (19, 26100),
    ]
    for e in table {
      if major <= e.0 {
        return Some(e.1)
      }
    }
    None
  } else if contract == "Windows.Foundation.FoundationContract" {
    let table : Array[(Int32, Int32)] = [
      (1, 10240),
      (2, 14393),
      (3, 17134),
      (4, 19041),
    ]
    for e in table {
      if major <= e.0 {
        return Some(e.1)
      }
    }
    None
  } else {
    None
  }
}

///|
/// `Windows.Foundation.UniversalApiContract v10 (Windows 10 2004, build 19041)`.
pub fn contract_label(contract : String, major : Int32) -> String {
  match contract_build(contract, major) {
    Some(b) =>
      "`\{contract}` v\{major} (\{windows_release_name(b)}, build \{b})"
    None => "`\{contract}` v\{major}"
  }
}

///|
/// Whether a WinRT type in `contract` v`major` needs a runtime guard on
/// `min_build`: its first build is above the floor; unknown contracts are
/// guarded from v2 on (`ApiInformation` answers precisely at runtime).
pub fn contract_above_floor(
  contract : String,
  major : Int32,
  min_build : Int32,
) -> Bool {
  if contract.is_empty() || min_build <= 0 {
    return false
  }
  match contract_build(contract, major) {
    Some(b) => b > min_build
    None => major > 1
  }
}
