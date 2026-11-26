///|
/// Typed helpers over Winsafer sys bindings.
/// Typed `Result` wrappers over sys bindings.
#cfg(platform="windows")
#deprecated("use `safer_close_level`")
pub fn try_safer_close_level(
  h_level_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(safer_close_level_sys(h_level_handle))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `safer_close_level`")
pub fn try_safer_close_level(
  h_level_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_level_handle)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `safer_compute_token_from_level`")
pub fn try_safer_compute_token_from_level(
  level_handle : UInt64,
  in_access_token : UInt64,
  out_access_token : Bytes,
  dw_flags : UInt32,
  lp_reserved : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    safer_compute_token_from_level_sys(
      level_handle, in_access_token, out_access_token, dw_flags, lp_reserved,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `safer_compute_token_from_level`")
pub fn try_safer_compute_token_from_level(
  level_handle : UInt64,
  in_access_token : UInt64,
  out_access_token : Bytes,
  dw_flags : UInt32,
  lp_reserved : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(level_handle)
  ignore(in_access_token)
  ignore(out_access_token)
  ignore(dw_flags)
  ignore(lp_reserved)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `safer_create_level`")
pub fn try_safer_create_level(
  dw_scope_id : UInt32,
  dw_level_id : UInt32,
  open_flags : UInt32,
  p_level_handle : Bytes,
  lp_reserved : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    safer_create_level_sys(
      dw_scope_id, dw_level_id, open_flags, p_level_handle, lp_reserved,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `safer_create_level`")
pub fn try_safer_create_level(
  dw_scope_id : UInt32,
  dw_level_id : UInt32,
  open_flags : UInt32,
  p_level_handle : Bytes,
  lp_reserved : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(dw_scope_id)
  ignore(dw_level_id)
  ignore(open_flags)
  ignore(p_level_handle)
  ignore(lp_reserved)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `safer_identify_level`")
pub fn try_safer_identify_level(
  dw_num_properties : UInt32,
  p_code_properties : UInt64,
  p_level_handle : Bytes,
  lp_reserved : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    safer_identify_level_sys(
      dw_num_properties, p_code_properties, p_level_handle, lp_reserved,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `safer_identify_level`")
pub fn try_safer_identify_level(
  dw_num_properties : UInt32,
  p_code_properties : UInt64,
  p_level_handle : Bytes,
  lp_reserved : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(dw_num_properties)
  ignore(p_code_properties)
  ignore(p_level_handle)
  ignore(lp_reserved)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `safer_record_event_log_entry`")
pub fn try_safer_record_event_log_entry(
  h_level : UInt64,
  sz_target_path : Bytes,
  lp_reserved : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(sz_target_path)
  @Win32Runtime.result_from_bool(
    safer_record_event_log_entry_sys(
      h_level,
      @Win32Runtime.wide_cstr_ptr(sz_target_path),
      lp_reserved,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `safer_record_event_log_entry`")
pub fn try_safer_record_event_log_entry(
  h_level : UInt64,
  sz_target_path : Bytes,
  lp_reserved : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_level)
  ignore(sz_target_path)
  ignore(lp_reserved)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_saferi_is_executable_file_type(
  sz_full_pathname : Bytes,
  b_from_shell_execute : Byte,
) -> Bool {
  defer @Win32Runtime.keep_alive(sz_full_pathname)
  @Win32Runtime.bool_from_win32(
    saferi_is_executable_file_type(
      @Win32Runtime.wide_cstr_ptr(sz_full_pathname),
      b_from_shell_execute,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_saferi_is_executable_file_type(
  sz_full_pathname : Bytes,
  b_from_shell_execute : Byte,
) -> Bool {
  ignore(sz_full_pathname)
  ignore(b_from_shell_execute)
  false
}
