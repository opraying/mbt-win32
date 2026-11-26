///|
/// Typed helpers over Lmalert sys bindings.
/// NET_API_STATUS (`0` = success) → `Result[Unit, UInt32]`.
#cfg(platform="windows")
pub fn alert_raise(
  alert_type : UInt64,
  buffer : UInt64,
  buffer_size : UInt32,
) -> Result[Unit, UInt32] {
  let st = net_alert_raise(alert_type, buffer, buffer_size)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn alert_raise(
  alert_type : UInt64,
  buffer : UInt64,
  buffer_size : UInt32,
) -> Result[Unit, UInt32] {
  ignore(alert_type)
  ignore(buffer)
  ignore(buffer_size)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn alert_raise_ex(
  alert_type : UInt64,
  variable_info : UInt64,
  variable_info_size : UInt32,
  service_name : UInt64,
) -> Result[Unit, UInt32] {
  let st = net_alert_raise_ex(
    alert_type, variable_info, variable_info_size, service_name,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn alert_raise_ex(
  alert_type : UInt64,
  variable_info : UInt64,
  variable_info_size : UInt32,
  service_name : UInt64,
) -> Result[Unit, UInt32] {
  ignore(alert_type)
  ignore(variable_info)
  ignore(variable_info_size)
  ignore(service_name)
  Ok(())
}
