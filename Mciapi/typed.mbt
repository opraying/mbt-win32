///|
/// Typed helpers over Mciapi sys bindings.
/// MCIERROR / MMRESULT (`0` = success); error-string helpers are BOOL.
#cfg(platform="windows")
pub fn get_creator_task(mci_id : UInt32) -> UInt64 {
  mci_get_creator_task(mci_id)
}

///|
#cfg(not(platform="windows"))
pub fn get_creator_task(mci_id : UInt32) -> UInt64 {
  ignore(mci_id)
  0
}

///|
#cfg(platform="windows")
pub fn get_device_id_a(device_z : Bytes) -> UInt32 {
  defer @Win32Runtime.keep_alive(device_z)
  mci_get_device_ida(@Win32Runtime.cstr_ptr(device_z))
}

///|
#cfg(not(platform="windows"))
pub fn get_device_id_a(device_z : Bytes) -> UInt32 {
  ignore(device_z)
  0U
}

///|
#cfg(platform="windows")
#deprecated("use `mci_get_device_idw`")
pub fn get_device_id_w(device_w_z : Bytes) -> UInt32 {
  defer @Win32Runtime.keep_alive(device_w_z)
  mci_get_device_idw_sys(@Win32Runtime.wide_cstr_ptr(device_w_z))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `mci_get_device_idw`")
pub fn get_device_id_w(device_w_z : Bytes) -> UInt32 {
  ignore(device_w_z)
  0U
}

///|
#cfg(platform="windows")
#deprecated("use `mci_get_error_string`")
pub fn get_error_string_a(
  mcierr : UInt32,
  psz_text : UInt64,
  cch_text : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    mci_get_error_string_a(mcierr, psz_text, cch_text),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `mci_get_error_string`")
pub fn get_error_string_a(
  mcierr : UInt32,
  psz_text : UInt64,
  cch_text : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(mcierr)
  ignore(psz_text)
  ignore(cch_text)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `mci_get_error_string`")
pub fn get_error_string_w(
  mcierr : UInt32,
  psz_text : UInt64,
  cch_text : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    mci_get_error_string_w(mcierr, psz_text, cch_text),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `mci_get_error_string`")
pub fn get_error_string_w(
  mcierr : UInt32,
  psz_text : UInt64,
  cch_text : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(mcierr)
  ignore(psz_text)
  ignore(cch_text)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn send_command_a(
  mci_id : UInt32,
  u_msg : UInt32,
  dw_param1 : UInt64,
  dw_param2 : UInt64,
) -> Result[Unit, UInt32] {
  let st = mci_send_command_a(mci_id, u_msg, dw_param1, dw_param2)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn send_command_a(
  mci_id : UInt32,
  u_msg : UInt32,
  dw_param1 : UInt64,
  dw_param2 : UInt64,
) -> Result[Unit, UInt32] {
  ignore(mci_id)
  ignore(u_msg)
  ignore(dw_param1)
  ignore(dw_param2)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn send_command_w(
  mci_id : UInt32,
  u_msg : UInt32,
  dw_param1 : UInt64,
  dw_param2 : UInt64,
) -> Result[Unit, UInt32] {
  let st = mci_send_command_w(mci_id, u_msg, dw_param1, dw_param2)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn send_command_w(
  mci_id : UInt32,
  u_msg : UInt32,
  dw_param1 : UInt64,
  dw_param2 : UInt64,
) -> Result[Unit, UInt32] {
  ignore(mci_id)
  ignore(u_msg)
  ignore(dw_param1)
  ignore(dw_param2)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `mci_send_string`")
pub fn send_string_a(
  command_z : Bytes,
  lpstr_return_string : UInt64,
  u_return_length : UInt32,
  hwnd_callback : UInt64,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(command_z)
  let st = mci_send_string_a(
    @Win32Runtime.cstr_ptr(command_z),
    lpstr_return_string,
    u_return_length,
    hwnd_callback,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `mci_send_string`")
pub fn send_string_a(
  command_z : Bytes,
  lpstr_return_string : UInt64,
  u_return_length : UInt32,
  hwnd_callback : UInt64,
) -> Result[Unit, UInt32] {
  ignore(command_z)
  ignore(lpstr_return_string)
  ignore(u_return_length)
  ignore(hwnd_callback)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `mci_send_string`")
pub fn send_string_w(
  command_w_z : Bytes,
  lpstr_return_string : UInt64,
  u_return_length : UInt32,
  hwnd_callback : UInt64,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(command_w_z)
  let st = mci_send_string_w(
    @Win32Runtime.wide_cstr_ptr(command_w_z),
    lpstr_return_string,
    u_return_length,
    hwnd_callback,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `mci_send_string`")
pub fn send_string_w(
  command_w_z : Bytes,
  lpstr_return_string : UInt64,
  u_return_length : UInt32,
  hwnd_callback : UInt64,
) -> Result[Unit, UInt32] {
  ignore(command_w_z)
  ignore(lpstr_return_string)
  ignore(u_return_length)
  ignore(hwnd_callback)
  Ok(())
}
