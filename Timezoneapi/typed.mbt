///|
/// Typed helpers over Timezoneapi sys bindings.

///|
/// `TIME_ZONE_ID_INVALID` (`0xFFFFFFFF`) is treated as failure.
#cfg(platform="windows")
pub fn time_zone_information() -> Result[Bytes, @Win32Runtime.Win32Error] {
  let buf = Bytes::make(SIZEOF_TIME_ZONE_INFORMATION, 0)
  let id = get_time_zone_information(buf)
  if id == 0xFFFFFFFFU {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(buf)
  }
}

///|
#cfg(not(platform="windows"))
pub fn time_zone_information() -> Result[Bytes, @Win32Runtime.Win32Error] {
  Ok(Bytes::make(SIZEOF_TIME_ZONE_INFORMATION, 0))
}

///|
/// `TIME_ZONE_ID_INVALID` (`0xFFFFFFFF`) is treated as failure.
#cfg(platform="windows")
pub fn dynamic_time_zone_information() -> Result[
  Bytes,
  @Win32Runtime.Win32Error,
] {
  let buf = Bytes::make(SIZEOF_DYNAMIC_TIME_ZONE_INFORMATION, 0)
  let id = get_dynamic_time_zone_information(buf)
  if id == 0xFFFFFFFFU {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(buf)
  }
}

///|
#cfg(not(platform="windows"))
pub fn dynamic_time_zone_information() -> Result[
  Bytes,
  @Win32Runtime.Win32Error,
] {
  Ok(Bytes::make(SIZEOF_DYNAMIC_TIME_ZONE_INFORMATION, 0))
}

///|
#cfg(platform="windows")
#deprecated("use `file_time_to_system_time`")
pub fn to_system_time(
  lp_file_time : Bytes,
  lp_system_time : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    file_time_to_system_time_sys(lp_file_time, lp_system_time),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `file_time_to_system_time`")
pub fn to_system_time(
  lp_file_time : Bytes,
  lp_system_time : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lp_file_time)
  ignore(lp_system_time)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `system_time_to_file_time`")
pub fn to_file_time(
  lp_system_time : Bytes,
  lp_file_time : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    system_time_to_file_time_sys(lp_system_time, lp_file_time),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `system_time_to_file_time`")
pub fn to_file_time(
  lp_system_time : Bytes,
  lp_file_time : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lp_system_time)
  ignore(lp_file_time)
  Ok(())
}
