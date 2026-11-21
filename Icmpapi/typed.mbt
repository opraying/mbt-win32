///|
/// Typed helpers over Icmpapi sys bindings.
/// ICMP handles: `result_from_handle` / BOOL close.

#cfg(platform="windows")
pub fn try_icmp6_create_file() -> Result[UInt64, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_handle(icmp6_create_file())
}

#cfg(not(platform="windows"))
pub fn try_icmp6_create_file() -> Result[UInt64, @Win32Runtime.Win32Error] {
  Ok(0UL)
}

#cfg(platform="windows")
pub fn icmp_close(icmp_handle : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(icmp_close_handle(icmp_handle))
}

#cfg(not(platform="windows"))
pub fn icmp_close(icmp_handle : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(icmp_handle)
  Ok(())
}

#cfg(platform="windows")
pub fn try_icmp_create_file() -> Result[UInt64, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_handle(icmp_create_file())
}

#cfg(not(platform="windows"))
pub fn try_icmp_create_file() -> Result[UInt64, @Win32Runtime.Win32Error] {
  Ok(0UL)
}
