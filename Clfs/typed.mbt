///|
/// Typed helpers over Clfs sys bindings.
/// LSN predicates (BOOL) → `Bool` via `bool_from_win32`.
#cfg(platform="windows")
pub fn equal(plsn1 : Bytes, plsn2 : Bytes) -> Bool {
  @Win32Runtime.bool_from_win32(lsn_equal(plsn1, plsn2).to_int())
}

///|
#cfg(not(platform="windows"))
pub fn equal(plsn1 : Bytes, plsn2 : Bytes) -> Bool {
  ignore(plsn1)
  ignore(plsn2)
  false
}

///|
#cfg(platform="windows")
pub fn greater(plsn1 : Bytes, plsn2 : Bytes) -> Bool {
  @Win32Runtime.bool_from_win32(lsn_greater(plsn1, plsn2).to_int())
}

///|
#cfg(not(platform="windows"))
pub fn greater(plsn1 : Bytes, plsn2 : Bytes) -> Bool {
  ignore(plsn1)
  ignore(plsn2)
  false
}

///|
#cfg(platform="windows")
pub fn invalid(plsn : Bytes) -> Bool {
  @Win32Runtime.bool_from_win32(lsn_invalid(plsn).to_int())
}

///|
#cfg(not(platform="windows"))
pub fn invalid(plsn : Bytes) -> Bool {
  ignore(plsn)
  true
}

///|
#cfg(platform="windows")
pub fn less(plsn1 : Bytes, plsn2 : Bytes) -> Bool {
  @Win32Runtime.bool_from_win32(lsn_less(plsn1, plsn2).to_int())
}

///|
#cfg(not(platform="windows"))
pub fn less(plsn1 : Bytes, plsn2 : Bytes) -> Bool {
  ignore(plsn1)
  ignore(plsn2)
  false
}

///|
#cfg(platform="windows")
pub fn is_null(plsn : Bytes) -> Bool {
  @Win32Runtime.bool_from_win32(lsn_null(plsn).to_int())
}

///|
#cfg(not(platform="windows"))
pub fn is_null(plsn : Bytes) -> Bool {
  ignore(plsn)
  true
}

///|
/// Deepen additions
#cfg(platform="windows")
#deprecated("use `create_log_file`")
pub fn create_log(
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
pub fn create_log(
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
#deprecated("use `flush_log_buffers`")
pub fn try_flush_log_buffers(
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
pub fn try_flush_log_buffers(
  pv_marshal : UInt64,
  p_overlapped : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(pv_marshal)
  ignore(p_overlapped)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `close_and_reset_log_file`")
pub fn try_close_and_reset_log_file(
  h_log : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(close_and_reset_log_file_sys(h_log))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `close_and_reset_log_file`")
pub fn try_close_and_reset_log_file(
  h_log : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_log)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `delete_log_by_handle`")
pub fn try_delete_log_by_handle(
  h_log : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(delete_log_by_handle_sys(h_log))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `delete_log_by_handle`")
pub fn try_delete_log_by_handle(
  h_log : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_log)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `delete_log_file`")
pub fn try_delete_log_file(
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
pub fn try_delete_log_file(
  log_file_name_w_z : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(log_file_name_w_z)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `set_log_archive_mode`")
pub fn try_set_log_archive_mode(
  h_log : UInt64,
  e_mode : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(set_log_archive_mode_sys(h_log, e_mode))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `set_log_archive_mode`")
pub fn try_set_log_archive_mode(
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
pub fn try_terminate_log_archive(
  pv_archive_context : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(terminate_log_archive_sys(pv_archive_context))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `terminate_log_archive`")
pub fn try_terminate_log_archive(
  pv_archive_context : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(pv_archive_context)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `terminate_read_log`")
pub fn try_terminate_read_log(
  pv_cursor_context : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(terminate_read_log_sys(pv_cursor_context))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `terminate_read_log`")
pub fn try_terminate_read_log(
  pv_cursor_context : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(pv_cursor_context)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_log_file_information`")
pub fn try_get_log_file_information(
  h_log : UInt64,
  pinfo_buffer : Bytes,
  cb_buffer : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    get_log_file_information_sys(h_log, pinfo_buffer, cb_buffer),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_log_file_information`")
pub fn try_get_log_file_information(
  h_log : UInt64,
  pinfo_buffer : Bytes,
  cb_buffer : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_log)
  ignore(pinfo_buffer)
  ignore(cb_buffer)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `validate_log`")
pub fn try_validate_log(
  log_file_name_w_z : Bytes,
  psa_log_file : UInt64,
  pinfo_buffer : Bytes,
  pcb_buffer : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(log_file_name_w_z)
  @Win32Runtime.result_from_bool(
    validate_log_sys(
      @Win32Runtime.wide_cstr_ptr(log_file_name_w_z),
      psa_log_file,
      pinfo_buffer,
      pcb_buffer,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `validate_log`")
pub fn try_validate_log(
  log_file_name_w_z : Bytes,
  psa_log_file : UInt64,
  pinfo_buffer : Bytes,
  pcb_buffer : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(log_file_name_w_z)
  ignore(psa_log_file)
  ignore(pinfo_buffer)
  ignore(pcb_buffer)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn block_offset(plsn : Bytes) -> UInt32 {
  lsn_block_offset(plsn)
}

///|
#cfg(not(platform="windows"))
pub fn block_offset(plsn : Bytes) -> UInt32 {
  ignore(plsn)
  0U
}

///|
#cfg(platform="windows")
pub fn container(plsn : Bytes) -> UInt32 {
  lsn_container(plsn)
}

///|
#cfg(not(platform="windows"))
pub fn container(plsn : Bytes) -> UInt32 {
  ignore(plsn)
  0U
}

///|
#cfg(platform="windows")
pub fn create_lsn(
  cid_container : UInt32,
  off_block : UInt32,
  c_record : UInt32,
) -> UInt64 {
  lsn_create(cid_container, off_block, c_record)
}

///|
#cfg(not(platform="windows"))
pub fn create_lsn(
  cid_container : UInt32,
  off_block : UInt32,
  c_record : UInt32,
) -> UInt64 {
  ignore(cid_container)
  ignore(off_block)
  ignore(c_record)
  0UL
}

///|
#cfg(platform="windows")
pub fn record_sequence(plsn : Bytes) -> UInt32 {
  lsn_record_sequence(plsn)
}

///|
#cfg(not(platform="windows"))
pub fn record_sequence(plsn : Bytes) -> UInt32 {
  ignore(plsn)
  0U
}

///|
#cfg(platform="windows")
pub fn increment(plsn : Bytes) -> UInt64 {
  lsn_increment(plsn)
}

///|
#cfg(not(platform="windows"))
pub fn increment(plsn : Bytes) -> UInt64 {
  ignore(plsn)
  0UL
}
