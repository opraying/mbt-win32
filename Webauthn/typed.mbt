///|
/// Typed helpers over Webauthn sys bindings.
/// HRESULT → `result_from_hresult`.
#cfg(platform="windows")
pub fn cancel_current_operation(
  p_cancellation_id : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    web_auth_n_cancel_current_operation(p_cancellation_id),
  )
}

///|
#cfg(not(platform="windows"))
pub fn cancel_current_operation(
  p_cancellation_id : Bytes,
) -> Result[Unit, Int32] {
  ignore(p_cancellation_id)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn delete_platform_credential(
  cb_credential_id : UInt32,
  pb_credential_id : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    web_auth_n_delete_platform_credential(cb_credential_id, pb_credential_id),
  )
}

///|
#cfg(not(platform="windows"))
pub fn delete_platform_credential(
  cb_credential_id : UInt32,
  pb_credential_id : UInt64,
) -> Result[Unit, Int32] {
  ignore(cb_credential_id)
  ignore(pb_credential_id)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_cancellation_id(p_cancellation_id : Bytes) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    web_auth_n_get_cancellation_id(p_cancellation_id),
  )
}

///|
#cfg(not(platform="windows"))
pub fn get_cancellation_id(p_cancellation_id : Bytes) -> Result[Unit, Int32] {
  ignore(p_cancellation_id)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_w3c_exception_dom_error(hr : Int32) -> Int32 {
  web_auth_n_get_w3c_exception_dom_error(hr)
}

///|
#cfg(not(platform="windows"))
pub fn get_w3c_exception_dom_error(hr : Int32) -> Int32 {
  ignore(hr)
  0
}

///|
#cfg(platform="windows")
pub fn is_user_verifying_platform_authenticator_available(
  pb_is_user_verifying_platform_authenticator_available : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    web_auth_n_is_user_verifying_platform_authenticator_available(
      pb_is_user_verifying_platform_authenticator_available,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn is_user_verifying_platform_authenticator_available(
  pb_is_user_verifying_platform_authenticator_available : Bytes,
) -> Result[Unit, Int32] {
  ignore(pb_is_user_verifying_platform_authenticator_available)
  Ok(())
}
