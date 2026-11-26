///|
/// Typed helpers over Tlhelp32 sys bindings.
/// Toolhelp snapshot: HANDLE → `result_from_handle`; walk APIs → BOOL.
#cfg(platform="windows")
#deprecated("use `create_toolhelp32_snapshot`")
pub fn create_snapshot(
  dw_flags : UInt32,
  th32process_id : UInt32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_handle(
    create_toolhelp32_snapshot_sys(dw_flags, th32process_id),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `create_toolhelp32_snapshot`")
pub fn create_snapshot(
  dw_flags : UInt32,
  th32process_id : UInt32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(dw_flags)
  ignore(th32process_id)
  Ok(0UL)
}

///|
#cfg(platform="windows")
#deprecated("use `module32_first`")
pub fn try_module32_first_w(
  h_snapshot : UInt64,
  lpme : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(module32_first_w_sys(h_snapshot, lpme))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `module32_first`")
pub fn try_module32_first_w(
  h_snapshot : UInt64,
  lpme : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_snapshot)
  ignore(lpme)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `module32_next`")
pub fn try_module32_next_w(
  h_snapshot : UInt64,
  lpme : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(module32_next_w_sys(h_snapshot, lpme))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `module32_next`")
pub fn try_module32_next_w(
  h_snapshot : UInt64,
  lpme : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_snapshot)
  ignore(lpme)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `process32_first`")
pub fn try_process32_first(
  h_snapshot : UInt64,
  lppe : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(process32_first_sys(h_snapshot, lppe))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `process32_first`")
pub fn try_process32_first(
  h_snapshot : UInt64,
  lppe : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_snapshot)
  ignore(lppe)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `process32_first`")
pub fn try_process32_first_w(
  h_snapshot : UInt64,
  lppe : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(process32_first_w_sys(h_snapshot, lppe))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `process32_first`")
pub fn try_process32_first_w(
  h_snapshot : UInt64,
  lppe : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_snapshot)
  ignore(lppe)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `process32_next`")
pub fn try_process32_next(
  h_snapshot : UInt64,
  lppe : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(process32_next_sys(h_snapshot, lppe))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `process32_next`")
pub fn try_process32_next(
  h_snapshot : UInt64,
  lppe : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_snapshot)
  ignore(lppe)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `process32_next`")
pub fn try_process32_next_w(
  h_snapshot : UInt64,
  lppe : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(process32_next_w_sys(h_snapshot, lppe))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `process32_next`")
pub fn try_process32_next_w(
  h_snapshot : UInt64,
  lppe : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_snapshot)
  ignore(lppe)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `thread32_first`")
pub fn try_thread32_first(
  h_snapshot : UInt64,
  lpte : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(thread32_first_sys(h_snapshot, lpte))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `thread32_first`")
pub fn try_thread32_first(
  h_snapshot : UInt64,
  lpte : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_snapshot)
  ignore(lpte)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `thread32_next`")
pub fn try_thread32_next(
  h_snapshot : UInt64,
  lpte : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(thread32_next_sys(h_snapshot, lpte))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `thread32_next`")
pub fn try_thread32_next(
  h_snapshot : UInt64,
  lpte : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_snapshot)
  ignore(lpte)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn read_process_memory(
  th32process_id : UInt32,
  lp_base_address : UInt64,
  lp_buffer : UInt64,
  cb_read : UInt64,
  lp_number_of_bytes_read : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    toolhelp32_read_process_memory(
      th32process_id, lp_base_address, lp_buffer, cb_read, lp_number_of_bytes_read,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn read_process_memory(
  th32process_id : UInt32,
  lp_base_address : UInt64,
  lp_buffer : UInt64,
  cb_read : UInt64,
  lp_number_of_bytes_read : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(th32process_id)
  ignore(lp_base_address)
  ignore(lp_buffer)
  ignore(cb_read)
  ignore(lp_number_of_bytes_read)
  Ok(())
}

///|
/// Deepen additions
#cfg(platform="windows")
#deprecated("use `heap32_first`")
pub fn try_heap32_first(
  lphe : Bytes,
  th32process_id : UInt32,
  th32heap_id : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    heap32_first_sys(lphe, th32process_id, th32heap_id),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `heap32_first`")
pub fn try_heap32_first(
  lphe : Bytes,
  th32process_id : UInt32,
  th32heap_id : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lphe)
  ignore(th32process_id)
  ignore(th32heap_id)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `heap32_next`")
pub fn try_heap32_next(lphe : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(heap32_next_sys(lphe))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `heap32_next`")
pub fn try_heap32_next(lphe : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lphe)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `heap32_list_first`")
pub fn try_heap32_list_first(
  h_snapshot : UInt64,
  lphl : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(heap32_list_first_sys(h_snapshot, lphl))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `heap32_list_first`")
pub fn try_heap32_list_first(
  h_snapshot : UInt64,
  lphl : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_snapshot)
  ignore(lphl)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `heap32_list_next`")
pub fn try_heap32_list_next(
  h_snapshot : UInt64,
  lphl : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(heap32_list_next_sys(h_snapshot, lphl))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `heap32_list_next`")
pub fn try_heap32_list_next(
  h_snapshot : UInt64,
  lphl : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_snapshot)
  ignore(lphl)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `module32_first`")
pub fn try_module32_first(
  h_snapshot : UInt64,
  lpme : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(module32_first_sys(h_snapshot, lpme))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `module32_first`")
pub fn try_module32_first(
  h_snapshot : UInt64,
  lpme : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_snapshot)
  ignore(lpme)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `module32_next`")
pub fn try_module32_next(
  h_snapshot : UInt64,
  lpme : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(module32_next_sys(h_snapshot, lpme))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `module32_next`")
pub fn try_module32_next(
  h_snapshot : UInt64,
  lpme : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_snapshot)
  ignore(lpme)
  Ok(())
}

///| Process / module enumeration (Win32Failure)

///|
/// One running process from a Toolhelp32 snapshot (`PROCESSENTRY32W`).
pub(all) struct ProcessInfo {
  pid : UInt32
  parent_pid : UInt32
  threads : UInt32
  exe_name : String
}

///|
/// One module loaded in a process (`MODULEENTRY32W`).
pub(all) struct ModuleInfo {
  name : String
  path : String
  base : UInt64
  size : UInt32
}

///|
#cfg(platform="windows")
const TH32CS_SNAPPROCESS_T : UInt32 = 0x00000002U

///|
#cfg(platform="windows")
const TH32CS_SNAPMODULE_T : UInt32 = 0x00000008U

///|
#cfg(platform="windows")
const TH32CS_SNAPMODULE32_T : UInt32 = 0x00000010U

///|
#cfg(platform="windows")
const ERROR_NO_MORE_FILES_T : UInt32 = 18U

///|
#cfg(platform="windows")
const ERROR_BAD_LENGTH_T : UInt32 = 24U

///|
/// Zeroed entry buffer with `dwSize` (offset 0) set.
#cfg(platform="windows")
fn sized_entry(size : Int32) -> Bytes {
  let raw = FixedArray::make(size, b'\x00')
  @Win32Runtime.write_u32_le(raw, 0, size.reinterpret_as_uint())
  Bytes::from_array(raw)
}

///|
/// Inline NUL-terminated `WCHAR[max_units]` field at `off` inside `buf`.
#cfg(platform="windows")
fn wide_field(buf : Bytes, off : Int32, max_units : Int32) -> String {
  let s = @Win32Runtime.ptr_read_wide_cstr(
    @Win32Runtime.bytes_ptr(buf) + off.to_uint64(),
    max_units~,
  )
  @Win32Runtime.keep_alive(buf)
  s
}

///|
/// The walk ended: `ERROR_NO_MORE_FILES` is the normal terminator, anything else raises.
#cfg(platform="windows")
fn check_walk_end() -> Unit raise @Win32Runtime.Win32Failure {
  let err = @Win32Runtime.get_last_error()
  if err != ERROR_NO_MORE_FILES_T {
    @Win32Runtime.raise_win32_error(err)
  }
}

///|
/// Snapshot every process (`CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS)` +
/// `Process32FirstW/NextW`). The snapshot handle is closed before returning.
#cfg(platform="windows")
pub fn list_processes() -> Array[ProcessInfo] raise @Win32Runtime.Win32Failure {
  let snap = @Win32Runtime.OwnedHandle::from_raw_checked(
    create_toolhelp32_snapshot_sys(TH32CS_SNAPPROCESS_T, 0U),
  )
  defer {
    let _ = snap.close()
  }
  let entry = sized_entry(SIZEOF_PROCESSENTRY32W)
  let out : Array[ProcessInfo] = []
  let mut ok = process32_first_w_sys(snap.raw(), entry)
  while ok != 0 {
    out.push({
      pid: @Win32Runtime.read_u32_le(entry, OFF_PROCESSENTRY32W_th32ProcessID),
      parent_pid: @Win32Runtime.read_u32_le(
        entry,
        OFF_PROCESSENTRY32W_th32ParentProcessID,
      ),
      threads: @Win32Runtime.read_u32_le(entry, OFF_PROCESSENTRY32W_cntThreads),
      exe_name: wide_field(entry, OFF_PROCESSENTRY32W_szExeFile, 260),
    })
    ok = process32_next_w_sys(snap.raw(), entry)
  }
  check_walk_end()
  out
}

///|
#cfg(not(platform="windows"))
pub fn list_processes() -> Array[ProcessInfo] raise @Win32Runtime.Win32Failure {
  let _ = SIZEOF_PROCESSENTRY32W
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}

///|
/// Modules loaded in process `pid` (`0` = current process), via
/// `TH32CS_SNAPMODULE | TH32CS_SNAPMODULE32` + `Module32FirstW/NextW`.
/// Retries the snapshot on `ERROR_BAD_LENGTH` (target still loading modules).
#cfg(platform="windows")
pub fn list_modules(
  pid : UInt32,
) -> Array[ModuleInfo] raise @Win32Runtime.Win32Failure {
  let flags = TH32CS_SNAPMODULE_T | TH32CS_SNAPMODULE32_T
  let mut raw = create_toolhelp32_snapshot_sys(flags, pid)
  let mut attempts = 0
  while raw == 0xFFFFFFFFFFFFFFFFUL &&
        @Win32Runtime.get_last_error() == ERROR_BAD_LENGTH_T &&
        attempts < 8 {
    attempts = attempts + 1
    raw = create_toolhelp32_snapshot_sys(flags, pid)
  }
  let snap = @Win32Runtime.OwnedHandle::from_raw_checked(raw)
  defer {
    let _ = snap.close()
  }
  let entry = sized_entry(SIZEOF_MODULEENTRY32W)
  let out : Array[ModuleInfo] = []
  let mut ok = module32_first_w_sys(snap.raw(), entry)
  while ok != 0 {
    out.push({
      name: wide_field(entry, OFF_MODULEENTRY32W_szModule, 256),
      path: wide_field(entry, OFF_MODULEENTRY32W_szExePath, 260),
      base: @Win32Runtime.read_u64_le(entry, OFF_MODULEENTRY32W_modBaseAddr),
      size: @Win32Runtime.read_u32_le(entry, OFF_MODULEENTRY32W_modBaseSize),
    })
    ok = module32_next_w_sys(snap.raw(), entry)
  }
  check_walk_end()
  out
}

///|
#cfg(not(platform="windows"))
pub fn list_modules(
  pid : UInt32,
) -> Array[ModuleInfo] raise @Win32Runtime.Win32Failure {
  ignore(pid)
  let _ = SIZEOF_MODULEENTRY32W
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}
