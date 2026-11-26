///|
/// Typed helpers over Cryptuiapi sys bindings.
/// BOOL → `result_from_bool`; select-from-store returns cert context pointer.
#cfg(platform="windows")
#deprecated("use `cert_selection_get_serialized_blob`")
pub fn selection_get_serialized_blob(
  pcsi : Bytes,
  pp_out_buffer : Bytes,
  pul_out_buffer_size : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    cert_selection_get_serialized_blob_sys(
      pcsi, pp_out_buffer, pul_out_buffer_size,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cert_selection_get_serialized_blob`")
pub fn selection_get_serialized_blob(
  pcsi : Bytes,
  pp_out_buffer : Bytes,
  pul_out_buffer_size : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(pcsi)
  ignore(pp_out_buffer)
  ignore(pul_out_buffer_size)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn dlg_cert_mgr(
  p_crypt_ui_cert_mgr : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(crypt_ui_dlg_cert_mgr(p_crypt_ui_cert_mgr))
}

///|
#cfg(not(platform="windows"))
pub fn dlg_cert_mgr(
  p_crypt_ui_cert_mgr : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(p_crypt_ui_cert_mgr)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `crypt_ui_dlg_select_certificate_from_store`")
pub fn dlg_select_certificate_from_store(
  h_cert_store : UInt64,
  hwnd : UInt64,
  title_w_z : Bytes,
  display_string_w_z : Bytes,
  dw_dont_use_column : UInt32,
  dw_flags : UInt32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(title_w_z)
  defer @Win32Runtime.keep_alive(display_string_w_z)
  let p = crypt_ui_dlg_select_certificate_from_store_sys(
    h_cert_store,
    hwnd,
    @Win32Runtime.wide_cstr_ptr(title_w_z),
    @Win32Runtime.wide_cstr_ptr(display_string_w_z),
    dw_dont_use_column,
    dw_flags,
    @Win32Runtime.null_ptr(),
  )
  if p == 0UL {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(p)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `crypt_ui_dlg_select_certificate_from_store`")
pub fn dlg_select_certificate_from_store(
  h_cert_store : UInt64,
  hwnd : UInt64,
  title_w_z : Bytes,
  display_string_w_z : Bytes,
  dw_dont_use_column : UInt32,
  dw_flags : UInt32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(h_cert_store)
  ignore(hwnd)
  ignore(title_w_z)
  ignore(display_string_w_z)
  ignore(dw_dont_use_column)
  ignore(dw_flags)
  Ok(0UL)
}

///|
#cfg(platform="windows")
#deprecated("use `crypt_ui_dlg_view_certificate`")
pub fn dlg_view_certificate_w(
  p_cert_view_info : Bytes,
  pf_properties_changed : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    crypt_ui_dlg_view_certificate_w(p_cert_view_info, pf_properties_changed),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `crypt_ui_dlg_view_certificate`")
pub fn dlg_view_certificate_w(
  p_cert_view_info : Bytes,
  pf_properties_changed : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(p_cert_view_info)
  ignore(pf_properties_changed)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `crypt_ui_dlg_view_context`")
pub fn dlg_view_context(
  dw_context_type : UInt32,
  pv_context : UInt64,
  hwnd : UInt64,
  title_w_z : Bytes,
  dw_flags : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(title_w_z)
  @Win32Runtime.result_from_bool(
    crypt_ui_dlg_view_context_sys(
      dw_context_type,
      pv_context,
      hwnd,
      @Win32Runtime.wide_cstr_ptr(title_w_z),
      dw_flags,
      @Win32Runtime.null_ptr(),
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `crypt_ui_dlg_view_context`")
pub fn dlg_view_context(
  dw_context_type : UInt32,
  pv_context : UInt64,
  hwnd : UInt64,
  title_w_z : Bytes,
  dw_flags : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(dw_context_type)
  ignore(pv_context)
  ignore(hwnd)
  ignore(title_w_z)
  ignore(dw_flags)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `crypt_ui_wiz_digital_sign`")
pub fn wiz_digital_sign(
  dw_flags : UInt32,
  hwnd_parent : UInt64,
  wizard_title_w_z : Bytes,
  p_digital_sign_info : Bytes,
  pp_sign_context : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(wizard_title_w_z)
  @Win32Runtime.result_from_bool(
    crypt_ui_wiz_digital_sign_sys(
      dw_flags,
      hwnd_parent,
      @Win32Runtime.wide_cstr_ptr(wizard_title_w_z),
      p_digital_sign_info,
      pp_sign_context,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `crypt_ui_wiz_digital_sign`")
pub fn wiz_digital_sign(
  dw_flags : UInt32,
  hwnd_parent : UInt64,
  wizard_title_w_z : Bytes,
  p_digital_sign_info : Bytes,
  pp_sign_context : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(dw_flags)
  ignore(hwnd_parent)
  ignore(wizard_title_w_z)
  ignore(p_digital_sign_info)
  ignore(pp_sign_context)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `crypt_ui_wiz_export`")
pub fn wiz_export(
  dw_flags : UInt32,
  hwnd_parent : UInt64,
  wizard_title_w_z : Bytes,
  p_export_info : Bytes,
  pvoid : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(wizard_title_w_z)
  @Win32Runtime.result_from_bool(
    crypt_ui_wiz_export_sys(
      dw_flags,
      hwnd_parent,
      @Win32Runtime.wide_cstr_ptr(wizard_title_w_z),
      p_export_info,
      pvoid,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `crypt_ui_wiz_export`")
pub fn wiz_export(
  dw_flags : UInt32,
  hwnd_parent : UInt64,
  wizard_title_w_z : Bytes,
  p_export_info : Bytes,
  pvoid : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(dw_flags)
  ignore(hwnd_parent)
  ignore(wizard_title_w_z)
  ignore(p_export_info)
  ignore(pvoid)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn wiz_free_digital_sign_context(
  p_sign_context : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    crypt_ui_wiz_free_digital_sign_context(p_sign_context),
  )
}

///|
#cfg(not(platform="windows"))
pub fn wiz_free_digital_sign_context(
  p_sign_context : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(p_sign_context)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `crypt_ui_wiz_import`")
pub fn wiz_import(
  dw_flags : UInt32,
  hwnd_parent : UInt64,
  wizard_title_w_z : Bytes,
  p_import_src : UInt64,
  h_dest_cert_store : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(wizard_title_w_z)
  @Win32Runtime.result_from_bool(
    crypt_ui_wiz_import_sys(
      dw_flags,
      hwnd_parent,
      @Win32Runtime.wide_cstr_ptr(wizard_title_w_z),
      p_import_src,
      h_dest_cert_store,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `crypt_ui_wiz_import`")
pub fn wiz_import(
  dw_flags : UInt32,
  hwnd_parent : UInt64,
  wizard_title_w_z : Bytes,
  p_import_src : UInt64,
  h_dest_cert_store : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(dw_flags)
  ignore(hwnd_parent)
  ignore(wizard_title_w_z)
  ignore(p_import_src)
  ignore(h_dest_cert_store)
  Ok(())
}
