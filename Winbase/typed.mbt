///|
/// Typed helpers over Winbase sys bindings.
/// BOOL → `result_from_bool`.
#cfg(platform="windows")
#deprecated("use `convert_fiber_to_thread`")
pub fn try_convert_fiber_to_thread() -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(convert_fiber_to_thread_sys())
}

///|
#cfg(not(platform="windows"))
#deprecated("use `convert_fiber_to_thread`")
pub fn try_convert_fiber_to_thread() -> Result[Unit, @Win32Runtime.Win32Error] {
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_is_system_resume_automatic() -> Bool {
  @Win32Runtime.bool_from_win32(is_system_resume_automatic())
}

///|
#cfg(not(platform="windows"))
pub fn try_is_system_resume_automatic() -> Bool {
  false
}

///|
#cfg(platform="windows")
#deprecated("use `pulse_event`")
pub fn try_pulse_event(
  h_event : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(pulse_event_sys(h_event))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `pulse_event`")
pub fn try_pulse_event(
  h_event : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_event)
  Ok(())
}

///|
/// Deepen additions
#cfg(platform="windows")
pub fn delete_atom_value(n_atom : UInt16) -> UInt16 {
  delete_atom(n_atom)
}

///|
#cfg(not(platform="windows"))
pub fn delete_atom_value(n_atom : UInt16) -> UInt16 {
  ignore(n_atom)
  (0 : UInt16)
}

///|
#cfg(platform="windows")
pub fn atom_name_w(
  n_atom : UInt16,
  lp_buffer : UInt64,
  n_size : Int32,
) -> UInt32 {
  get_atom_name_w(n_atom, lp_buffer, n_size)
}

///|
#cfg(not(platform="windows"))
pub fn atom_name_w(
  n_atom : UInt16,
  lp_buffer : UInt64,
  n_size : Int32,
) -> UInt32 {
  ignore(n_atom)
  ignore(lp_buffer)
  ignore(n_size)
  0U
}

///|
#cfg(platform="windows")
pub fn global_delete_atom_value(n_atom : UInt16) -> UInt16 {
  global_delete_atom(n_atom)
}

///|
#cfg(not(platform="windows"))
pub fn global_delete_atom_value(n_atom : UInt16) -> UInt16 {
  ignore(n_atom)
  (0 : UInt16)
}

///|
#cfg(platform="windows")
pub fn try_init_atom_table(
  n_size : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(init_atom_table(n_size))
}

///|
#cfg(not(platform="windows"))
pub fn try_init_atom_table(
  n_size : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(n_size)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn handle_count(u_number : UInt32) -> UInt32 {
  set_handle_count(u_number)
}

///|
#cfg(not(platform="windows"))
pub fn handle_count(u_number : UInt32) -> UInt32 {
  ignore(u_number)
  0U
}

///|
#cfg(platform="windows")
pub fn thread_execution_state(es_flags : UInt32) -> UInt32 {
  set_thread_execution_state(es_flags)
}

///|
#cfg(not(platform="windows"))
pub fn thread_execution_state(es_flags : UInt32) -> UInt32 {
  ignore(es_flags)
  0
}

///| User name (Win32Failure)

///|
/// 4-byte little-endian `DWORD` in/out buffer.
#cfg(platform="windows")
fn u32_buf_wb(v : UInt32) -> Bytes {
  let a = FixedArray::make(4, b'\x00')
  @Win32Runtime.write_u32_le(a, 0, v)
  Bytes::from_array(a)
}

///|
/// `GetUserNameW`: the user name of the calling thread (advapi32).
#cfg(platform="windows")
pub fn user_name() -> String raise @Win32Runtime.Win32Failure {
  let mut cap = 64U
  for _attempt in 0..<4 {
    let size = u32_buf_wb(cap)
    let buf = Bytes::make(cap.reinterpret_as_int() * 2, 0)
    let ok = get_user_name_w(@Win32Runtime.bytes_ptr(buf), size)
    @Win32Runtime.keep_alive(buf)
    if ok != 0 {
      // On success the count includes the terminating NUL.
      return @Win32Runtime.from_wide_cstr(buf)
    }
    let err = @Win32Runtime.get_last_error()
    if err != 122U { // ERROR_INSUFFICIENT_BUFFER
      @Win32Runtime.raise_win32_error(err)
    }
    let need = @Win32Runtime.read_u32_le(size, 0)
    cap = if need > cap { need } else { cap * 2U }
  }
  @Win32Runtime.raise_win32_error(122U)
}

///|
#cfg(not(platform="windows"))
pub fn user_name() -> String raise @Win32Runtime.Win32Failure {
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}

///|
/// `LocalFree` for buffers the system allocated (e.g. `ConvertSidToStringSidW`,
/// `CommandLineToArgvW`). Raises if `LocalFree` reports failure.
#cfg(platform="windows")
pub fn local_free_checked(
  mem : UInt64,
) -> Unit raise @Win32Runtime.Win32Failure {
  if mem == 0UL {
    return
  }
  if local_free(mem) != 0UL {
    @Win32Runtime.raise_win32_error(@Win32Runtime.get_last_error())
  }
}

///|
#cfg(not(platform="windows"))
pub fn local_free_checked(
  mem : UInt64,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(mem)
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}

///|
/// Replace existing destination file if present (`MOVEFILE_REPLACE_EXISTING`).
pub const MOVEFILE_REPLACE_EXISTING : UInt32 = 0x00000001U

///|
/// Allow move across volumes via copy+delete (`MOVEFILE_COPY_ALLOWED`).
pub const MOVEFILE_COPY_ALLOWED : UInt32 = 0x00000002U

///|
/// Schedule move on next reboot (`MOVEFILE_DELAY_UNTIL_REBOOT`).
pub const MOVEFILE_DELAY_UNTIL_REBOOT : UInt32 = 0x00000004U

///|
/// Flush move to disk before returning (`MOVEFILE_WRITE_THROUGH`).
pub const MOVEFILE_WRITE_THROUGH : UInt32 = 0x00000008U

///|
/// Rename or move an existing file or directory (`MoveFileExW`).
#cfg(platform="windows")
pub fn move_file_ex(
  existing : String,
  new_path : String,
  flags~ : UInt32 = MOVEFILE_REPLACE_EXISTING,
) -> Unit raise @Win32Runtime.Win32Failure {
  let ok = @Win32Runtime.with_wide_cstr(existing, fn(src) {
    @Win32Runtime.with_wide_cstr(new_path, fn(dst) {
      move_file_ex_w(src, dst, flags)
    })
  })
  @Win32Runtime.check_win32_bool(ok)
}

///|
#cfg(not(platform="windows"))
pub fn move_file_ex(
  existing : String,
  new_path : String,
  flags~ : UInt32 = MOVEFILE_REPLACE_EXISTING,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(existing)
  ignore(new_path)
  ignore(flags)
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}
