///|
/// Typed helpers over Sensapi sys bindings.
/// BOOL → `result_from_bool`; wide destination via `wide_cstr_ptr`.
#cfg(platform="windows")
#deprecated("use `is_destination_reachable`")
pub fn destination_reachable_w(
  destination_w_z : Bytes,
  lp_qoc_info : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(destination_w_z)
  @Win32Runtime.result_from_bool(
    is_destination_reachable_w(
      @Win32Runtime.wide_cstr_ptr(destination_w_z),
      lp_qoc_info,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `is_destination_reachable`")
pub fn destination_reachable_w(
  destination_w_z : Bytes,
  lp_qoc_info : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(destination_w_z)
  ignore(lp_qoc_info)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `is_network_alive`")
pub fn network_alive(
  lpdw_flags : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(is_network_alive_sys(lpdw_flags))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `is_network_alive`")
pub fn network_alive(
  lpdw_flags : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lpdw_flags)
  Ok(())
}
