///|
/// Typed helpers over Wintrust sys bindings.
/// BOOL dialogs → `result_from_bool`; trust verify returns LONG/`HRESULT`.
#cfg(platform="windows")
pub fn open_personal_trust_db(
  hwnd_parent : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(open_personal_trust_db_dialog(hwnd_parent))
}

///|
#cfg(not(platform="windows"))
pub fn open_personal_trust_db(
  hwnd_parent : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hwnd_parent)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn open_personal_trust_db_ex(
  hwnd_parent : UInt64,
  dw_flags : UInt32,
  pv_reserved : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    open_personal_trust_db_dialog_ex(hwnd_parent, dw_flags, pv_reserved),
  )
}

///|
#cfg(not(platform="windows"))
pub fn open_personal_trust_db_ex(
  hwnd_parent : UInt64,
  dw_flags : UInt32,
  pv_reserved : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hwnd_parent)
  ignore(dw_flags)
  ignore(pv_reserved)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn helper_prov_data_from_state_data(h_state_data : UInt64) -> UInt64 {
  wt_helper_prov_data_from_state_data(h_state_data)
}

///|
#cfg(not(platform="windows"))
pub fn helper_prov_data_from_state_data(h_state_data : UInt64) -> UInt64 {
  ignore(h_state_data)
  0UL
}

///|
#cfg(platform="windows")
pub fn verify_trust(
  hwnd : UInt64,
  pg_action_id : Bytes,
  p_wvt_data : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    win_verify_trust(hwnd, pg_action_id, p_wvt_data),
  )
}

///|
#cfg(not(platform="windows"))
pub fn verify_trust(
  hwnd : UInt64,
  pg_action_id : Bytes,
  p_wvt_data : UInt64,
) -> Result[Unit, Int32] {
  ignore(hwnd)
  ignore(pg_action_id)
  ignore(p_wvt_data)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn verify_trust_ex(
  hwnd : UInt64,
  pg_action_id : Bytes,
  p_win_trust_data : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    win_verify_trust_ex(hwnd, pg_action_id, p_win_trust_data),
  )
}

///|
#cfg(not(platform="windows"))
pub fn verify_trust_ex(
  hwnd : UInt64,
  pg_action_id : Bytes,
  p_win_trust_data : Bytes,
) -> Result[Unit, Int32] {
  ignore(hwnd)
  ignore(pg_action_id)
  ignore(p_win_trust_data)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `wintrust_add_action_id`")
pub fn add_action_id(
  pg_action_id : Bytes,
  fdw_flags : UInt32,
  ps_prov_info : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    wintrust_add_action_id_sys(pg_action_id, fdw_flags, ps_prov_info),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `wintrust_add_action_id`")
pub fn add_action_id(
  pg_action_id : Bytes,
  fdw_flags : UInt32,
  ps_prov_info : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(pg_action_id)
  ignore(fdw_flags)
  ignore(ps_prov_info)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_reg_policy_flags(pdw_policy_flags : Bytes) -> Unit {
  wintrust_get_reg_policy_flags(pdw_policy_flags)
}

///|
#cfg(not(platform="windows"))
pub fn get_reg_policy_flags(pdw_policy_flags : Bytes) -> Unit {
  ignore(pdw_policy_flags)
}

///|
#cfg(platform="windows")
pub fn set_reg_policy_flags(
  dw_policy_flags : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(wintrust_set_reg_policy_flags(dw_policy_flags))
}

///|
#cfg(not(platform="windows"))
pub fn set_reg_policy_flags(
  dw_policy_flags : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(dw_policy_flags)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `wt_helper_cert_check_valid_signature`")
pub fn try_helper_cert_check_valid_signature(
  p_prov_data : Bytes,
) -> Result[Unit, Int32] {
  let hr = wt_helper_cert_check_valid_signature_sys(p_prov_data)
  if hr == 0 {
    Ok(())
  } else {
    Err(hr)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `wt_helper_cert_check_valid_signature`")
pub fn try_helper_cert_check_valid_signature(
  p_prov_data : Bytes,
) -> Result[Unit, Int32] {
  ignore(p_prov_data)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn helper_cert_is_self_signed(dw_encoding : UInt32, p_cert : Bytes) -> Bool {
  wt_helper_cert_is_self_signed(dw_encoding, p_cert) != 0
}

///|
#cfg(not(platform="windows"))
pub fn helper_cert_is_self_signed(dw_encoding : UInt32, p_cert : Bytes) -> Bool {
  ignore(dw_encoding)
  ignore(p_cert)
  false
}

///|
#cfg(platform="windows")
pub fn try_remove_action_id(pg_action_id : Bytes) -> Result[Unit, Int32] {
  let hr = wintrust_remove_action_id(pg_action_id)
  if hr == 0 {
    Ok(())
  } else {
    Err(hr)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_remove_action_id(pg_action_id : Bytes) -> Result[Unit, Int32] {
  ignore(pg_action_id)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn set_default_include_pe_page_hashes(
  f_include_pe_page_hashes : Int32,
) -> Unit {
  wintrust_set_default_include_pe_page_hashes(f_include_pe_page_hashes)
}

///|
#cfg(not(platform="windows"))
pub fn set_default_include_pe_page_hashes(
  f_include_pe_page_hashes : Int32,
) -> Unit {
  ignore(f_include_pe_page_hashes)
}
