///|
/// Typed helpers over Lmjoin sys bindings.
/// NET_API_STATUS: 0 = NERR_Success.
#cfg(platform="windows")
fn status_ok(st : UInt32) -> Result[Unit, UInt32] {
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(platform="windows")
#deprecated("use `net_get_join_information`")
pub fn try_get_join_information(
  server_w_z : Bytes,
  name_buffer : Bytes,
  buffer_type : Bytes,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(server_w_z)
  status_ok(
    net_get_join_information_sys(
      @Win32Runtime.wide_cstr_ptr(server_w_z),
      name_buffer,
      buffer_type,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `net_get_join_information`")
pub fn try_get_join_information(
  server_w_z : Bytes,
  name_buffer : Bytes,
  buffer_type : Bytes,
) -> Result[Unit, UInt32] {
  ignore(server_w_z)
  ignore(name_buffer)
  ignore(buffer_type)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `net_unjoin_domain`")
pub fn try_unjoin_domain(
  server_w_z : Bytes,
  account_w_z : Bytes,
  password_w_z : Bytes,
  options : UInt32,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(server_w_z)
  defer @Win32Runtime.keep_alive(account_w_z)
  defer @Win32Runtime.keep_alive(password_w_z)
  status_ok(
    net_unjoin_domain_sys(
      @Win32Runtime.wide_cstr_ptr(server_w_z),
      @Win32Runtime.wide_cstr_ptr(account_w_z),
      @Win32Runtime.wide_cstr_ptr(password_w_z),
      options,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `net_unjoin_domain`")
pub fn try_unjoin_domain(
  server_w_z : Bytes,
  account_w_z : Bytes,
  password_w_z : Bytes,
  options : UInt32,
) -> Result[Unit, UInt32] {
  ignore(server_w_z)
  ignore(account_w_z)
  ignore(password_w_z)
  ignore(options)
  Ok(())
}
