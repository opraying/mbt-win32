///|
/// Typed helpers over Sysinfoapi sys bindings.
#cfg(platform="windows")
pub fn tick_ms() -> UInt32 {
  get_tick_count()
}

///|
#cfg(not(platform="windows"))
pub fn tick_ms() -> UInt32 {
  0U
}

///|
#cfg(platform="windows")
pub fn tick_ms64() -> UInt64 {
  get_tick_count64()
}

///|
#cfg(not(platform="windows"))
pub fn tick_ms64() -> UInt64 {
  0UL
}

///|
#cfg(platform="windows")
pub fn system_info_bytes() -> Bytes {
  let buf = Bytes::make(SIZEOF_SYSTEM_INFO, 0)
  get_system_info(buf)
  buf
}

///|
#cfg(not(platform="windows"))
pub fn system_info_bytes() -> Bytes {
  Bytes::make(SIZEOF_SYSTEM_INFO, 0)
}

///|
#cfg(platform="windows")
pub fn number_of_processors() -> UInt32 {
  let buf = system_info_bytes()
  @Win32Runtime.read_u32_le(buf, 32)
}

///|
#cfg(not(platform="windows"))
pub fn number_of_processors() -> UInt32 {
  0U
}

///|
#cfg(platform="windows")
pub fn system_time_bytes() -> Bytes {
  let buf = Bytes::make(SIZEOF_SYSTEMTIME, 0)
  get_system_time(buf)
  buf
}

///|
#cfg(not(platform="windows"))
pub fn system_time_bytes() -> Bytes {
  Bytes::make(SIZEOF_SYSTEMTIME, 0)
}

///|
#cfg(platform="windows")
pub fn system_time_as_file_time_bytes() -> Bytes {
  let buf = Bytes::make(SIZEOF_FILETIME, 0)
  get_system_time_as_file_time(buf)
  buf
}

///|
#cfg(not(platform="windows"))
pub fn system_time_as_file_time_bytes() -> Bytes {
  Bytes::make(SIZEOF_FILETIME, 0)
}

///|
#cfg(platform="windows")
#deprecated("use `set_system_time`")
pub fn try_set_system_time(
  lp_system_time : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(set_system_time_sys(lp_system_time))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `set_system_time`")
pub fn try_set_system_time(
  lp_system_time : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lp_system_time)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `set_local_time`")
pub fn try_set_local_time(
  lp_system_time : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(set_local_time_sys(lp_system_time))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `set_local_time`")
pub fn try_set_local_time(
  lp_system_time : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lp_system_time)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn memory_status_ex_bytes() -> Bytes {
  let raw = FixedArray::make(SIZEOF_MEMORYSTATUSEX, b'\x00')
  // dwLength at offset 0 = 64
  @Win32Runtime.write_u32_le(
    raw,
    0,
    SIZEOF_MEMORYSTATUSEX.reinterpret_as_uint(),
  )
  let buf = Bytes::from_array(raw)
  ignore(global_memory_status_ex(buf))
  buf
}

///|
#cfg(not(platform="windows"))
pub fn memory_status_ex_bytes() -> Bytes {
  Bytes::make(SIZEOF_MEMORYSTATUSEX, 0)
}

///|
#cfg(platform="windows")
pub fn windows_directory_w(lp_buffer : Bytes, u_size : UInt32) -> UInt32 {
  defer @Win32Runtime.keep_alive(lp_buffer)
  get_windows_directory_w(@Win32Runtime.bytes_ptr(lp_buffer), u_size)
}

///|
#cfg(not(platform="windows"))
pub fn windows_directory_w(lp_buffer : Bytes, u_size : UInt32) -> UInt32 {
  ignore(lp_buffer)
  ignore(u_size)
  0U
}

///|
#cfg(platform="windows")
pub fn system_directory_w(lp_buffer : Bytes, u_size : UInt32) -> UInt32 {
  defer @Win32Runtime.keep_alive(lp_buffer)
  get_system_directory_w(@Win32Runtime.bytes_ptr(lp_buffer), u_size)
}

///|
#cfg(not(platform="windows"))
pub fn system_directory_w(lp_buffer : Bytes, u_size : UInt32) -> UInt32 {
  ignore(lp_buffer)
  ignore(u_size)
  0U
}

///| Memory / OS version / host name (Win32Failure)

///|
/// `MEMORYSTATUSEX` (bytes; `load_percent` 0..100).
pub(all) struct MemoryStatus {
  load_percent : UInt32
  total_phys : UInt64
  avail_phys : UInt64
  total_page_file : UInt64
  avail_page_file : UInt64
  total_virtual : UInt64
  avail_virtual : UInt64
}

///|
/// Real OS version (not the manifest-shimmed `GetVersionExW` value).
pub(all) struct OsVersion {
  major : UInt32
  minor : UInt32
  build : UInt32
  ubr : UInt32 // update build revision; 0 when the registry has none
  product_name : String
}

///|
#cfg(platform="windows")
pub fn memory_status() -> MemoryStatus raise @Win32Runtime.Win32Failure {
  let raw = FixedArray::make(SIZEOF_MEMORYSTATUSEX, b'\x00')
  @Win32Runtime.write_u32_le(
    raw,
    OFF_MEMORYSTATUSEX_dwLength,
    SIZEOF_MEMORYSTATUSEX.reinterpret_as_uint(),
  )
  let buf = Bytes::from_array(raw)
  @Win32Runtime.check_win32_bool(global_memory_status_ex(buf))
  {
    load_percent: @Win32Runtime.read_u32_le(
      buf,
      OFF_MEMORYSTATUSEX_dwMemoryLoad,
    ),
    total_phys: @Win32Runtime.read_u64_le(buf, OFF_MEMORYSTATUSEX_ullTotalPhys),
    avail_phys: @Win32Runtime.read_u64_le(buf, OFF_MEMORYSTATUSEX_ullAvailPhys),
    total_page_file: @Win32Runtime.read_u64_le(
      buf,
      OFF_MEMORYSTATUSEX_ullTotalPageFile,
    ),
    avail_page_file: @Win32Runtime.read_u64_le(
      buf,
      OFF_MEMORYSTATUSEX_ullAvailPageFile,
    ),
    total_virtual: @Win32Runtime.read_u64_le(
      buf,
      OFF_MEMORYSTATUSEX_ullTotalVirtual,
    ),
    avail_virtual: @Win32Runtime.read_u64_le(
      buf,
      OFF_MEMORYSTATUSEX_ullAvailVirtual,
    ),
  }
}

///|
#cfg(not(platform="windows"))
pub fn memory_status() -> MemoryStatus raise @Win32Runtime.Win32Failure {
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}

///|
/// `HKEY_LOCAL_MACHINE` (`(HKEY)(LONG)0x80000002`, sign-extended on x64).
#cfg(platform="windows")
const HKEY_LOCAL_MACHINE_SI : UInt64 = 0xFFFFFFFF80000002UL

///|
#cfg(platform="windows")
fn parse_u32_si(s : String) -> UInt32 raise @Win32Runtime.Win32Failure {
  let mut v = 0U
  if s.length() == 0 {
    @Win32Runtime.raise_win32_error(13U) // ERROR_INVALID_DATA
  }
  for ch in s {
    let d = ch.to_int() - '0'.to_int()
    if d < 0 || d > 9 {
      @Win32Runtime.raise_win32_error(13U)
    }
    v = v * 10U + d.reinterpret_as_uint()
  }
  v
}

///|
/// OS version from `HKLM\\SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion`
/// (`CurrentMajorVersionNumber`, `CurrentMinorVersionNumber`, `CurrentBuildNumber`,
/// `UBR`, `ProductName`). `RtlGetVersion` is not in the Win32 winmd and
/// `GetVersionExW` is shimmed to 6.2 for unmanifested executables.
#cfg(platform="windows")
pub fn os_version() -> OsVersion raise @Win32Runtime.Win32Failure {
  let key = @Winreg.reg_open_key(
    HKEY_LOCAL_MACHINE_SI,
    "SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion",
  )
  defer (key.close() catch { _ => () })
  let major = @Winreg.reg_get_dword(key, "CurrentMajorVersionNumber")
  let minor = @Winreg.reg_get_dword(key, "CurrentMinorVersionNumber")
  let build = parse_u32_si(@Winreg.reg_get_string(key, "CurrentBuildNumber"))
  let ubr = if @Winreg.reg_value_exists(key, "UBR") {
    @Winreg.reg_get_dword(key, "UBR")
  } else {
    0U
  }
  let product_name = @Winreg.reg_get_string(key, "ProductName")
  { major, minor, build, ubr, product_name, }
}

///|
#cfg(not(platform="windows"))
pub fn os_version() -> OsVersion raise @Win32Runtime.Win32Failure {
  let _ = @Winreg.WIN32_PACKAGE
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}

///|
/// 4-byte little-endian `DWORD` in/out buffer.
#cfg(platform="windows")
fn u32_buf_si(v : UInt32) -> Bytes {
  let a = FixedArray::make(4, b'\x00')
  @Win32Runtime.write_u32_le(a, 0, v)
  Bytes::from_array(a)
}

///|
/// NetBIOS computer name (`GetComputerNameExW(ComputerNameNetBIOS)`).
#cfg(platform="windows")
pub fn computer_name() -> String raise @Win32Runtime.Win32Failure {
  let size = u32_buf_si(0U)
  if get_computer_name_ex_w(0, @Win32Runtime.null_ptr(), size) != 0 {
    return ""
  }
  let err = @Win32Runtime.get_last_error()
  if err != 234U { // ERROR_MORE_DATA
    @Win32Runtime.raise_win32_error(err)
  }
  let cap = @Win32Runtime.read_u32_le(size, 0)
  let size2 = u32_buf_si(cap)
  let buf = Bytes::make(cap.reinterpret_as_int() * 2, 0)
  let ok = get_computer_name_ex_w(0, @Win32Runtime.bytes_ptr(buf), size2)
  @Win32Runtime.keep_alive(buf)
  @Win32Runtime.check_win32_bool(ok)
  @Win32Runtime.from_wide_slice(
    buf,
    @Win32Runtime.read_u32_le(size2, 0).reinterpret_as_int(),
  )
}

///|
#cfg(not(platform="windows"))
pub fn computer_name() -> String raise @Win32Runtime.Win32Failure {
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}

///|
/// Milliseconds since boot (`GetTickCount64`).
#cfg(platform="windows")
pub fn uptime_ms() -> UInt64 {
  get_tick_count64()
}

///|
#cfg(not(platform="windows"))
pub fn uptime_ms() -> UInt64 {
  0UL
}

///|
fn processor_architecture_name_from_id(arch : UInt16) -> String {
  match arch.to_int() {
    12 => "arm64"
    9 => "x64"
    0 => "x86"
    _ => "unknown"
  }
}

///|
/// Human-readable Windows processor architecture from `GetSystemInfo`
/// (`SYSTEM_INFO.wProcessorArchitecture`): `"arm64"` (`12`), `"x64"` (`9`),
/// `"x86"` (`0`), or `"unknown"`.
#cfg(platform="windows")
pub fn processor_architecture_name() -> String {
  let buf = system_info_bytes()
  processor_architecture_name_from_id(
    @Win32Runtime.read_u16_le(buf, OFF_SYSTEM_INFO_wProcessorArchitecture),
  )
}

///|
#cfg(not(platform="windows"))
pub fn processor_architecture_name() -> String {
  let _ = processor_architecture_name_from_id
  "unknown"
}
