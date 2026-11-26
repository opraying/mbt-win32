///|
/// Typed helpers over Cfapi sys bindings.
/// HRESULT → `result_from_hresult`.
#cfg(platform="windows")
pub fn close(file_handle : UInt64) -> Unit {
  cf_close_handle(file_handle)
}

///|
#cfg(not(platform="windows"))
pub fn close(file_handle : UInt64) -> Unit {
  ignore(file_handle)
}

///|
#cfg(platform="windows")
pub fn release_protected(protected_handle : UInt64) -> Unit {
  cf_release_protected_handle(protected_handle)
}

///|
#cfg(not(platform="windows"))
pub fn release_protected(protected_handle : UInt64) -> Unit {
  ignore(protected_handle)
}

///|
#cfg(platform="windows")
pub fn win32_handle_from_protected(protected_handle : UInt64) -> UInt64 {
  cf_get_win32_handle_from_protected_handle(protected_handle)
}

///|
#cfg(not(platform="windows"))
pub fn win32_handle_from_protected(protected_handle : UInt64) -> UInt64 {
  ignore(protected_handle)
  0UL
}

///|
#cfg(platform="windows")
#deprecated("use `cf_register_sync_root`")
pub fn try_register_sync_root(
  sync_root_path_w_z : Bytes,
  registration : Bytes,
  policies : Bytes,
  register_flags : Int32,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(sync_root_path_w_z)
  @Win32Runtime.result_from_hresult(
    cf_register_sync_root_sys(
      @Win32Runtime.wide_cstr_ptr(sync_root_path_w_z),
      registration,
      policies,
      register_flags,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cf_register_sync_root`")
pub fn try_register_sync_root(
  sync_root_path_w_z : Bytes,
  registration : Bytes,
  policies : Bytes,
  register_flags : Int32,
) -> Result[Unit, Int32] {
  ignore(sync_root_path_w_z)
  ignore(registration)
  ignore(policies)
  ignore(register_flags)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cf_unregister_sync_root`")
pub fn try_unregister_sync_root(
  sync_root_path_w_z : Bytes,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(sync_root_path_w_z)
  @Win32Runtime.result_from_hresult(
    cf_unregister_sync_root_sys(@Win32Runtime.wide_cstr_ptr(sync_root_path_w_z)),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cf_unregister_sync_root`")
pub fn try_unregister_sync_root(
  sync_root_path_w_z : Bytes,
) -> Result[Unit, Int32] {
  ignore(sync_root_path_w_z)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cf_connect_sync_root`")
pub fn try_connect_sync_root(
  sync_root_path_w_z : Bytes,
  callback_table : Bytes,
  callback_context : UInt64,
  connect_flags : Int32,
  connection_key : Bytes,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(sync_root_path_w_z)
  @Win32Runtime.result_from_hresult(
    cf_connect_sync_root_sys(
      @Win32Runtime.wide_cstr_ptr(sync_root_path_w_z),
      callback_table,
      callback_context,
      connect_flags,
      connection_key,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cf_connect_sync_root`")
pub fn try_connect_sync_root(
  sync_root_path_w_z : Bytes,
  callback_table : Bytes,
  callback_context : UInt64,
  connect_flags : Int32,
  connection_key : Bytes,
) -> Result[Unit, Int32] {
  ignore(sync_root_path_w_z)
  ignore(callback_table)
  ignore(callback_context)
  ignore(connect_flags)
  ignore(connection_key)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cf_disconnect_sync_root`")
pub fn try_disconnect_sync_root(connection_key : Int64) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(cf_disconnect_sync_root_sys(connection_key))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cf_disconnect_sync_root`")
pub fn try_disconnect_sync_root(connection_key : Int64) -> Result[Unit, Int32] {
  ignore(connection_key)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cf_open_file_with_oplock`")
pub fn try_open_file_with_oplock(
  file_path_w_z : Bytes,
  flags : Int32,
  protected_handle : Bytes,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(file_path_w_z)
  @Win32Runtime.result_from_hresult(
    cf_open_file_with_oplock_sys(
      @Win32Runtime.wide_cstr_ptr(file_path_w_z),
      flags,
      protected_handle,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cf_open_file_with_oplock`")
pub fn try_open_file_with_oplock(
  file_path_w_z : Bytes,
  flags : Int32,
  protected_handle : Bytes,
) -> Result[Unit, Int32] {
  ignore(file_path_w_z)
  ignore(flags)
  ignore(protected_handle)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cf_get_platform_info`")
pub fn try_get_platform_info(platform_version : Bytes) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(cf_get_platform_info_sys(platform_version))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cf_get_platform_info`")
pub fn try_get_platform_info(platform_version : Bytes) -> Result[Unit, Int32] {
  ignore(platform_version)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cf_hydrate_placeholder`")
pub fn try_hydrate_placeholder(
  file_handle : UInt64,
  starting_offset : Int64,
  length : Int64,
  hydrate_flags : Int32,
  overlapped : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    cf_hydrate_placeholder_sys(
      file_handle, starting_offset, length, hydrate_flags, overlapped,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cf_hydrate_placeholder`")
pub fn try_hydrate_placeholder(
  file_handle : UInt64,
  starting_offset : Int64,
  length : Int64,
  hydrate_flags : Int32,
  overlapped : UInt64,
) -> Result[Unit, Int32] {
  ignore(file_handle)
  ignore(starting_offset)
  ignore(length)
  ignore(hydrate_flags)
  ignore(overlapped)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cf_dehydrate_placeholder`")
pub fn try_dehydrate_placeholder(
  file_handle : UInt64,
  starting_offset : Int64,
  length : Int64,
  dehydrate_flags : Int32,
  overlapped : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    cf_dehydrate_placeholder_sys(
      file_handle, starting_offset, length, dehydrate_flags, overlapped,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cf_dehydrate_placeholder`")
pub fn try_dehydrate_placeholder(
  file_handle : UInt64,
  starting_offset : Int64,
  length : Int64,
  dehydrate_flags : Int32,
  overlapped : UInt64,
) -> Result[Unit, Int32] {
  ignore(file_handle)
  ignore(starting_offset)
  ignore(length)
  ignore(dehydrate_flags)
  ignore(overlapped)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cf_convert_to_placeholder`")
pub fn try_convert_to_placeholder(
  file_handle : UInt64,
  file_identity : UInt64,
  file_identity_length : UInt32,
  convert_flags : Int32,
  convert_usn : UInt64,
  overlapped : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    cf_convert_to_placeholder_sys(
      file_handle, file_identity, file_identity_length, convert_flags, convert_usn,
      overlapped,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cf_convert_to_placeholder`")
pub fn try_convert_to_placeholder(
  file_handle : UInt64,
  file_identity : UInt64,
  file_identity_length : UInt32,
  convert_flags : Int32,
  convert_usn : UInt64,
  overlapped : UInt64,
) -> Result[Unit, Int32] {
  ignore(file_handle)
  ignore(file_identity)
  ignore(file_identity_length)
  ignore(convert_flags)
  ignore(convert_usn)
  ignore(overlapped)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cf_revert_placeholder`")
pub fn try_revert_placeholder(
  file_handle : UInt64,
  revert_flags : Int32,
  overlapped : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    cf_revert_placeholder_sys(file_handle, revert_flags, overlapped),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cf_revert_placeholder`")
pub fn try_revert_placeholder(
  file_handle : UInt64,
  revert_flags : Int32,
  overlapped : UInt64,
) -> Result[Unit, Int32] {
  ignore(file_handle)
  ignore(revert_flags)
  ignore(overlapped)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cf_set_pin_state`")
pub fn try_set_pin_state(
  file_handle : UInt64,
  pin_state : Int32,
  pin_flags : Int32,
  overlapped : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    cf_set_pin_state_sys(file_handle, pin_state, pin_flags, overlapped),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cf_set_pin_state`")
pub fn try_set_pin_state(
  file_handle : UInt64,
  pin_state : Int32,
  pin_flags : Int32,
  overlapped : UInt64,
) -> Result[Unit, Int32] {
  ignore(file_handle)
  ignore(pin_state)
  ignore(pin_flags)
  ignore(overlapped)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cf_get_placeholder_info`")
pub fn try_get_placeholder_info(
  file_handle : UInt64,
  info_class : Int32,
  info_buffer : UInt64,
  info_buffer_length : UInt32,
  returned_length : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    cf_get_placeholder_info_sys(
      file_handle, info_class, info_buffer, info_buffer_length, returned_length,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cf_get_placeholder_info`")
pub fn try_get_placeholder_info(
  file_handle : UInt64,
  info_class : Int32,
  info_buffer : UInt64,
  info_buffer_length : UInt32,
  returned_length : UInt64,
) -> Result[Unit, Int32] {
  ignore(file_handle)
  ignore(info_class)
  ignore(info_buffer)
  ignore(info_buffer_length)
  ignore(returned_length)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_reference_protected_handle(
  protected_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    cf_reference_protected_handle(protected_handle).to_int(),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_reference_protected_handle(
  protected_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(protected_handle)
  Ok(())
}
