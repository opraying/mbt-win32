///|
/// Typed helpers over Sspi sys bindings.
/// SECURITY_STATUS → `result_from_hresult` (SUCCEEDED semantics).
#cfg(platform="windows")
pub fn try_accept_security_context(
  ph_credential : UInt64,
  ph_context : UInt64,
  p_input : UInt64,
  f_context_req : UInt32,
  target_data_rep : UInt32,
  ph_new_context : UInt64,
  p_output : UInt64,
  pf_context_attr : Bytes,
  pts_expiry : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    accept_security_context(
      ph_credential, ph_context, p_input, f_context_req, target_data_rep, ph_new_context,
      p_output, pf_context_attr, pts_expiry,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_accept_security_context(
  ph_credential : UInt64,
  ph_context : UInt64,
  p_input : UInt64,
  f_context_req : UInt32,
  target_data_rep : UInt32,
  ph_new_context : UInt64,
  p_output : UInt64,
  pf_context_attr : Bytes,
  pts_expiry : UInt64,
) -> Result[Unit, Int32] {
  ignore(ph_credential)
  ignore(ph_context)
  ignore(p_input)
  ignore(f_context_req)
  ignore(target_data_rep)
  ignore(ph_new_context)
  ignore(p_output)
  ignore(pf_context_attr)
  ignore(pts_expiry)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_acquire_credentials_handle_w(
  psz_principal : UInt64,
  psz_package : UInt64,
  f_credential_use : UInt32,
  pv_logon_id : UInt64,
  p_auth_data : UInt64,
  p_get_key_fn : UInt64,
  pv_get_key_argument : UInt64,
  ph_credential : Bytes,
  pts_expiry : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    acquire_credentials_handle_w(
      psz_principal, psz_package, f_credential_use, pv_logon_id, p_auth_data, p_get_key_fn,
      pv_get_key_argument, ph_credential, pts_expiry,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_acquire_credentials_handle_w(
  psz_principal : UInt64,
  psz_package : UInt64,
  f_credential_use : UInt32,
  pv_logon_id : UInt64,
  p_auth_data : UInt64,
  p_get_key_fn : UInt64,
  pv_get_key_argument : UInt64,
  ph_credential : Bytes,
  pts_expiry : UInt64,
) -> Result[Unit, Int32] {
  ignore(psz_principal)
  ignore(psz_package)
  ignore(f_credential_use)
  ignore(pv_logon_id)
  ignore(p_auth_data)
  ignore(p_get_key_fn)
  ignore(pv_get_key_argument)
  ignore(ph_credential)
  ignore(pts_expiry)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_complete_auth_token(
  ph_context : Bytes,
  p_token : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(complete_auth_token(ph_context, p_token))
}

///|
#cfg(not(platform="windows"))
pub fn try_complete_auth_token(
  ph_context : Bytes,
  p_token : Bytes,
) -> Result[Unit, Int32] {
  ignore(ph_context)
  ignore(p_token)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_decrypt_message(
  ph_context : Bytes,
  p_message : Bytes,
  message_seq_no : UInt32,
  pf_qop : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    decrypt_message(ph_context, p_message, message_seq_no, pf_qop),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_decrypt_message(
  ph_context : Bytes,
  p_message : Bytes,
  message_seq_no : UInt32,
  pf_qop : UInt64,
) -> Result[Unit, Int32] {
  ignore(ph_context)
  ignore(p_message)
  ignore(message_seq_no)
  ignore(pf_qop)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_delete_security_context(ph_context : Bytes) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(delete_security_context(ph_context))
}

///|
#cfg(not(platform="windows"))
pub fn try_delete_security_context(ph_context : Bytes) -> Result[Unit, Int32] {
  ignore(ph_context)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_encrypt_message(
  ph_context : Bytes,
  f_qop : UInt32,
  p_message : Bytes,
  message_seq_no : UInt32,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    encrypt_message(ph_context, f_qop, p_message, message_seq_no),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_encrypt_message(
  ph_context : Bytes,
  f_qop : UInt32,
  p_message : Bytes,
  message_seq_no : UInt32,
) -> Result[Unit, Int32] {
  ignore(ph_context)
  ignore(f_qop)
  ignore(p_message)
  ignore(message_seq_no)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_enumerate_security_packages_w(
  pc_packages : Bytes,
  pp_package_info : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    enumerate_security_packages_w(pc_packages, pp_package_info),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_enumerate_security_packages_w(
  pc_packages : Bytes,
  pp_package_info : Bytes,
) -> Result[Unit, Int32] {
  ignore(pc_packages)
  ignore(pp_package_info)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_free_context_buffer(
  pv_context_buffer : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(free_context_buffer(pv_context_buffer))
}

///|
#cfg(not(platform="windows"))
pub fn try_free_context_buffer(
  pv_context_buffer : UInt64,
) -> Result[Unit, Int32] {
  ignore(pv_context_buffer)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_free_credentials_handle(
  ph_credential : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(free_credentials_handle(ph_credential))
}

///|
#cfg(not(platform="windows"))
pub fn try_free_credentials_handle(
  ph_credential : Bytes,
) -> Result[Unit, Int32] {
  ignore(ph_credential)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_impersonate_security_context(
  ph_context : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(impersonate_security_context(ph_context))
}

///|
#cfg(not(platform="windows"))
pub fn try_impersonate_security_context(
  ph_context : Bytes,
) -> Result[Unit, Int32] {
  ignore(ph_context)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_initialize_security_context_w(
  ph_credential : UInt64,
  ph_context : UInt64,
  psz_target_name : UInt64,
  f_context_req : UInt32,
  reserved1 : UInt32,
  target_data_rep : UInt32,
  p_input : UInt64,
  reserved2 : UInt32,
  ph_new_context : UInt64,
  p_output : UInt64,
  pf_context_attr : Bytes,
  pts_expiry : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    initialize_security_context_w(
      ph_credential, ph_context, psz_target_name, f_context_req, reserved1, target_data_rep,
      p_input, reserved2, ph_new_context, p_output, pf_context_attr, pts_expiry,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_initialize_security_context_w(
  ph_credential : UInt64,
  ph_context : UInt64,
  psz_target_name : UInt64,
  f_context_req : UInt32,
  reserved1 : UInt32,
  target_data_rep : UInt32,
  p_input : UInt64,
  reserved2 : UInt32,
  ph_new_context : UInt64,
  p_output : UInt64,
  pf_context_attr : Bytes,
  pts_expiry : UInt64,
) -> Result[Unit, Int32] {
  ignore(ph_credential)
  ignore(ph_context)
  ignore(psz_target_name)
  ignore(f_context_req)
  ignore(reserved1)
  ignore(target_data_rep)
  ignore(p_input)
  ignore(reserved2)
  ignore(ph_new_context)
  ignore(p_output)
  ignore(pf_context_attr)
  ignore(pts_expiry)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_make_signature(
  ph_context : Bytes,
  f_qop : UInt32,
  p_message : Bytes,
  message_seq_no : UInt32,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    make_signature(ph_context, f_qop, p_message, message_seq_no),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_make_signature(
  ph_context : Bytes,
  f_qop : UInt32,
  p_message : Bytes,
  message_seq_no : UInt32,
) -> Result[Unit, Int32] {
  ignore(ph_context)
  ignore(f_qop)
  ignore(p_message)
  ignore(message_seq_no)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_query_context_attributes_w(
  ph_context : Bytes,
  ul_attribute : UInt32,
  p_buffer : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    query_context_attributes_w(ph_context, ul_attribute, p_buffer),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_query_context_attributes_w(
  ph_context : Bytes,
  ul_attribute : UInt32,
  p_buffer : UInt64,
) -> Result[Unit, Int32] {
  ignore(ph_context)
  ignore(ul_attribute)
  ignore(p_buffer)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_query_credentials_attributes_w(
  ph_credential : Bytes,
  ul_attribute : UInt32,
  p_buffer : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    query_credentials_attributes_w(ph_credential, ul_attribute, p_buffer),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_query_credentials_attributes_w(
  ph_credential : Bytes,
  ul_attribute : UInt32,
  p_buffer : UInt64,
) -> Result[Unit, Int32] {
  ignore(ph_credential)
  ignore(ul_attribute)
  ignore(p_buffer)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_query_security_package_info_w(
  psz_package_name : UInt64,
  pp_package_info : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    query_security_package_info_w(psz_package_name, pp_package_info),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_query_security_package_info_w(
  psz_package_name : UInt64,
  pp_package_info : Bytes,
) -> Result[Unit, Int32] {
  ignore(psz_package_name)
  ignore(pp_package_info)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_revert_security_context(ph_context : Bytes) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(revert_security_context(ph_context))
}

///|
#cfg(not(platform="windows"))
pub fn try_revert_security_context(ph_context : Bytes) -> Result[Unit, Int32] {
  ignore(ph_context)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_verify_signature(
  ph_context : Bytes,
  p_message : Bytes,
  message_seq_no : UInt32,
  pf_qop : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    verify_signature(ph_context, p_message, message_seq_no, pf_qop),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_verify_signature(
  ph_context : Bytes,
  p_message : Bytes,
  message_seq_no : UInt32,
  pf_qop : Bytes,
) -> Result[Unit, Int32] {
  ignore(ph_context)
  ignore(p_message)
  ignore(message_seq_no)
  ignore(pf_qop)
  Ok(())
}
