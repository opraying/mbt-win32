///|
/// Typed helpers over Netfw NetworkIsolation* sys bindings.
/// WIN32_ERROR / HRESULT (`0` = success).
#cfg(platform="windows")
pub fn try_network_isolation_enumerate_app_container_rules(
  new_enum : Bytes,
) -> Result[Unit, Int32] {
  let hr = network_isolation_enumerate_app_container_rules(new_enum)
  if hr == 0 {
    Ok(())
  } else {
    Err(hr)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_network_isolation_enumerate_app_container_rules(
  new_enum : Bytes,
) -> Result[Unit, Int32] {
  ignore(new_enum)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_network_isolation_get_enterprise_id_async(
  wsz_server_name : UInt64,
  dw_flags : UInt32,
  context : UInt64,
  callback : UInt64,
  h_operation : Bytes,
) -> Result[Unit, UInt32] {
  let st = network_isolation_get_enterprise_id_async(
    wsz_server_name, dw_flags, context, callback, h_operation,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_network_isolation_get_enterprise_id_async(
  wsz_server_name : UInt64,
  dw_flags : UInt32,
  context : UInt64,
  callback : UInt64,
  h_operation : Bytes,
) -> Result[Unit, UInt32] {
  ignore(wsz_server_name)
  ignore(dw_flags)
  ignore(context)
  ignore(callback)
  ignore(h_operation)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_network_isolation_get_enterprise_id_close(
  h_operation : UInt64,
  b_wait_for_operation : Int32,
) -> Result[Unit, UInt32] {
  let st = network_isolation_get_enterprise_id_close(
    h_operation, b_wait_for_operation,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_network_isolation_get_enterprise_id_close(
  h_operation : UInt64,
  b_wait_for_operation : Int32,
) -> Result[Unit, UInt32] {
  ignore(h_operation)
  ignore(b_wait_for_operation)
  Ok(())
}
