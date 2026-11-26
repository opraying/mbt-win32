///|
/// Typed helpers over Wscapi sys bindings.
/// HRESULT → `result_from_hresult`.
#cfg(platform="windows")
pub fn get_anti_malware_uri(ppsz_uri : Bytes) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(wsc_get_anti_malware_uri(ppsz_uri))
}

///|
#cfg(not(platform="windows"))
pub fn get_anti_malware_uri(ppsz_uri : Bytes) -> Result[Unit, Int32] {
  ignore(ppsz_uri)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_security_provider_health(
  providers : UInt32,
  p_health : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    wsc_get_security_provider_health(providers, p_health),
  )
}

///|
#cfg(not(platform="windows"))
pub fn get_security_provider_health(
  providers : UInt32,
  p_health : Bytes,
) -> Result[Unit, Int32] {
  ignore(providers)
  ignore(p_health)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn query_anti_malware_uri() -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(wsc_query_anti_malware_uri())
}

///|
#cfg(not(platform="windows"))
pub fn query_anti_malware_uri() -> Result[Unit, Int32] {
  Ok(())
}

///|
#cfg(platform="windows")
pub fn register_for_user_notifications() -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(wsc_register_for_user_notifications())
}

///|
#cfg(not(platform="windows"))
pub fn register_for_user_notifications() -> Result[Unit, Int32] {
  Ok(())
}

///|
#cfg(platform="windows")
pub fn un_register_changes(
  h_registration_handle : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    wsc_un_register_changes(h_registration_handle),
  )
}

///|
#cfg(not(platform="windows"))
pub fn un_register_changes(
  h_registration_handle : UInt64,
) -> Result[Unit, Int32] {
  ignore(h_registration_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn register_for_changes(
  reserved : UInt64,
  ph_callback_registration : Bytes,
  lp_callback_address : UInt64,
  p_context : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    wsc_register_for_changes(
      reserved, ph_callback_registration, lp_callback_address, p_context,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn register_for_changes(
  reserved : UInt64,
  ph_callback_registration : Bytes,
  lp_callback_address : UInt64,
  p_context : UInt64,
) -> Result[Unit, Int32] {
  ignore(reserved)
  ignore(ph_callback_registration)
  ignore(lp_callback_address)
  ignore(p_context)
  Ok(())
}
