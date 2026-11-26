///|
/// Typed helpers over Clfsw32 sys bindings.
/// BOOL → `result_from_bool`; `CreateLogFile` → `result_from_handle`.
#cfg(platform="windows")
#deprecated("use `close_and_reset_log_file`")
pub fn close_and_reset(
  h_log : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(close_and_reset_log_file_sys(h_log))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `close_and_reset_log_file`")
pub fn close_and_reset(
  h_log : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_log)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `create_log_file`")
pub fn create(
  log_file_name_w_z : Bytes,
  f_desired_access : UInt32,
  dw_share_mode : UInt32,
  psa_log_file : UInt64,
  f_create_disposition : UInt32,
  f_flags_and_attributes : UInt32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(log_file_name_w_z)
  @Win32Runtime.result_from_handle(
    create_log_file_sys(
      @Win32Runtime.wide_cstr_ptr(log_file_name_w_z),
      f_desired_access,
      dw_share_mode,
      psa_log_file,
      f_create_disposition,
      f_flags_and_attributes,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `create_log_file`")
pub fn create(
  log_file_name_w_z : Bytes,
  f_desired_access : UInt32,
  dw_share_mode : UInt32,
  psa_log_file : UInt64,
  f_create_disposition : UInt32,
  f_flags_and_attributes : UInt32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(log_file_name_w_z)
  ignore(f_desired_access)
  ignore(dw_share_mode)
  ignore(psa_log_file)
  ignore(f_create_disposition)
  ignore(f_flags_and_attributes)
  Ok(0UL)
}

///|
#cfg(platform="windows")
#deprecated("use `delete_log_by_handle`")
pub fn delete_by_handle(
  h_log : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(delete_log_by_handle_sys(h_log))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `delete_log_by_handle`")
pub fn delete_by_handle(
  h_log : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_log)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `delete_log_file`")
pub fn delete_file(
  log_file_name_w_z : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(log_file_name_w_z)
  @Win32Runtime.result_from_bool(
    delete_log_file_sys(
      @Win32Runtime.wide_cstr_ptr(log_file_name_w_z),
      @Win32Runtime.null_ptr(),
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `delete_log_file`")
pub fn delete_file(
  log_file_name_w_z : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(log_file_name_w_z)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `delete_log_marshalling_area`")
pub fn delete_marshalling_area(
  pv_marshal : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(delete_log_marshalling_area_sys(pv_marshal))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `delete_log_marshalling_area`")
pub fn delete_marshalling_area(
  pv_marshal : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(pv_marshal)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `flush_log_buffers`")
pub fn flush_buffers(
  pv_marshal : UInt64,
  p_overlapped : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    flush_log_buffers_sys(pv_marshal, p_overlapped),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `flush_log_buffers`")
pub fn flush_buffers(
  pv_marshal : UInt64,
  p_overlapped : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(pv_marshal)
  ignore(p_overlapped)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `set_log_archive_mode`")
pub fn set_archive_mode(
  h_log : UInt64,
  e_mode : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(set_log_archive_mode_sys(h_log, e_mode))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `set_log_archive_mode`")
pub fn set_archive_mode(
  h_log : UInt64,
  e_mode : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_log)
  ignore(e_mode)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `terminate_log_archive`")
pub fn terminate_archive(
  pv_archive_context : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(terminate_log_archive_sys(pv_archive_context))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `terminate_log_archive`")
pub fn terminate_archive(
  pv_archive_context : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(pv_archive_context)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `terminate_read_log`")
pub fn terminate_read(
  pv_cursor_context : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(terminate_read_log_sys(pv_cursor_context))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `terminate_read_log`")
pub fn terminate_read(
  pv_cursor_context : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(pv_cursor_context)
  Ok(())
}
