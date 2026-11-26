///|
/// Typed helpers over Lmremutl sys bindings.
/// NET_API_STATUS (`0` = success) → `Result[Unit, UInt32]`.
#cfg(platform="windows")
pub fn remote_computer_supports(
  unc_server_name : UInt64,
  options_wanted : UInt32,
  options_supported : Bytes,
) -> Result[Unit, UInt32] {
  let st = net_remote_computer_supports(
    unc_server_name, options_wanted, options_supported,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn remote_computer_supports(
  unc_server_name : UInt64,
  options_wanted : UInt32,
  options_supported : Bytes,
) -> Result[Unit, UInt32] {
  ignore(unc_server_name)
  ignore(options_wanted)
  ignore(options_supported)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn remote_tod(
  unc_server_name : UInt64,
  buffer_ptr : Bytes,
) -> Result[Unit, UInt32] {
  let st = net_remote_tod(unc_server_name, buffer_ptr)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn remote_tod(
  unc_server_name : UInt64,
  buffer_ptr : Bytes,
) -> Result[Unit, UInt32] {
  ignore(unc_server_name)
  ignore(buffer_ptr)
  Ok(())
}
