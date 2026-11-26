///|
/// Typed helpers over Cryptxml sys bindings.
/// HRESULT → `result_from_hresult`.
#cfg(platform="windows")
#deprecated("use `crypt_xml_close`")
pub fn close(h_crypt_xml : UInt64) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(crypt_xml_close_sys(h_crypt_xml))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `crypt_xml_close`")
pub fn close(h_crypt_xml : UInt64) -> Result[Unit, Int32] {
  ignore(h_crypt_xml)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `crypt_xml_open_to_decode`")
pub fn try_open_to_decode(
  p_config : UInt64,
  dw_flags : UInt32,
  rg_property : UInt64,
  c_property : UInt32,
  p_encoded : Bytes,
  ph_crypt_xml : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    crypt_xml_open_to_decode_sys(
      p_config, dw_flags, rg_property, c_property, p_encoded, ph_crypt_xml,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `crypt_xml_open_to_decode`")
pub fn try_open_to_decode(
  p_config : UInt64,
  dw_flags : UInt32,
  rg_property : UInt64,
  c_property : UInt32,
  p_encoded : Bytes,
  ph_crypt_xml : Bytes,
) -> Result[Unit, Int32] {
  ignore(p_config)
  ignore(dw_flags)
  ignore(rg_property)
  ignore(c_property)
  ignore(p_encoded)
  ignore(ph_crypt_xml)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `crypt_xml_open_to_encode`")
pub fn try_open_to_encode(
  p_config : UInt64,
  dw_flags : UInt32,
  id_w_z : Bytes,
  rg_property : UInt64,
  c_property : UInt32,
  p_encoded : UInt64,
  ph_signature : Bytes,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(id_w_z)
  @Win32Runtime.result_from_hresult(
    crypt_xml_open_to_encode_sys(
      p_config,
      dw_flags,
      @Win32Runtime.wide_cstr_ptr(id_w_z),
      rg_property,
      c_property,
      p_encoded,
      ph_signature,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `crypt_xml_open_to_encode`")
pub fn try_open_to_encode(
  p_config : UInt64,
  dw_flags : UInt32,
  id_w_z : Bytes,
  rg_property : UInt64,
  c_property : UInt32,
  p_encoded : UInt64,
  ph_signature : Bytes,
) -> Result[Unit, Int32] {
  ignore(p_config)
  ignore(dw_flags)
  ignore(id_w_z)
  ignore(rg_property)
  ignore(c_property)
  ignore(p_encoded)
  ignore(ph_signature)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `crypt_xml_create_reference`")
pub fn try_create_reference(
  h_crypt_xml : UInt64,
  dw_flags : UInt32,
  id_w_z : Bytes,
  uri_w_z : Bytes,
  type_w_z : Bytes,
  p_digest_method : Bytes,
  c_transform : UInt32,
  rg_transform : UInt64,
  ph_reference : Bytes,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(id_w_z)
  defer @Win32Runtime.keep_alive(uri_w_z)
  defer @Win32Runtime.keep_alive(type_w_z)
  @Win32Runtime.result_from_hresult(
    crypt_xml_create_reference_sys(
      h_crypt_xml,
      dw_flags,
      @Win32Runtime.wide_cstr_ptr(id_w_z),
      @Win32Runtime.wide_cstr_ptr(uri_w_z),
      @Win32Runtime.wide_cstr_ptr(type_w_z),
      p_digest_method,
      c_transform,
      rg_transform,
      ph_reference,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `crypt_xml_create_reference`")
pub fn try_create_reference(
  h_crypt_xml : UInt64,
  dw_flags : UInt32,
  id_w_z : Bytes,
  uri_w_z : Bytes,
  type_w_z : Bytes,
  p_digest_method : Bytes,
  c_transform : UInt32,
  rg_transform : UInt64,
  ph_reference : Bytes,
) -> Result[Unit, Int32] {
  ignore(h_crypt_xml)
  ignore(dw_flags)
  ignore(id_w_z)
  ignore(uri_w_z)
  ignore(type_w_z)
  ignore(p_digest_method)
  ignore(c_transform)
  ignore(rg_transform)
  ignore(ph_reference)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `crypt_xml_add_object`")
pub fn try_add_object(
  h_signature_or_object : UInt64,
  dw_flags : UInt32,
  rg_property : UInt64,
  c_property : UInt32,
  p_encoded : Bytes,
  pp_object : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    crypt_xml_add_object_sys(
      h_signature_or_object, dw_flags, rg_property, c_property, p_encoded, pp_object,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `crypt_xml_add_object`")
pub fn try_add_object(
  h_signature_or_object : UInt64,
  dw_flags : UInt32,
  rg_property : UInt64,
  c_property : UInt32,
  p_encoded : Bytes,
  pp_object : Bytes,
) -> Result[Unit, Int32] {
  ignore(h_signature_or_object)
  ignore(dw_flags)
  ignore(rg_property)
  ignore(c_property)
  ignore(p_encoded)
  ignore(pp_object)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `crypt_xml_sign`")
pub fn try_sign(
  h_signature : UInt64,
  h_key : UInt64,
  dw_key_spec : UInt32,
  dw_flags : UInt32,
  dw_key_info_spec : Int32,
  pv_key_info_spec : UInt64,
  p_signature_method : Bytes,
  p_canonicalization : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    crypt_xml_sign_sys(
      h_signature, h_key, dw_key_spec, dw_flags, dw_key_info_spec, pv_key_info_spec,
      p_signature_method, p_canonicalization,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `crypt_xml_sign`")
pub fn try_sign(
  h_signature : UInt64,
  h_key : UInt64,
  dw_key_spec : UInt32,
  dw_flags : UInt32,
  dw_key_info_spec : Int32,
  pv_key_info_spec : UInt64,
  p_signature_method : Bytes,
  p_canonicalization : Bytes,
) -> Result[Unit, Int32] {
  ignore(h_signature)
  ignore(h_key)
  ignore(dw_key_spec)
  ignore(dw_flags)
  ignore(dw_key_info_spec)
  ignore(pv_key_info_spec)
  ignore(p_signature_method)
  ignore(p_canonicalization)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `crypt_xml_verify_signature`")
pub fn try_verify_signature(
  h_signature : UInt64,
  h_key : UInt64,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    crypt_xml_verify_signature_sys(h_signature, h_key, dw_flags),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `crypt_xml_verify_signature`")
pub fn try_verify_signature(
  h_signature : UInt64,
  h_key : UInt64,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  ignore(h_signature)
  ignore(h_key)
  ignore(dw_flags)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `crypt_xml_encode`")
pub fn try_encode(
  h_crypt_xml : UInt64,
  dw_charset : Int32,
  rg_property : UInt64,
  c_property : UInt32,
  pv_callback_state : UInt64,
  pfn_write : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    crypt_xml_encode_sys(
      h_crypt_xml, dw_charset, rg_property, c_property, pv_callback_state, pfn_write,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `crypt_xml_encode`")
pub fn try_encode(
  h_crypt_xml : UInt64,
  dw_charset : Int32,
  rg_property : UInt64,
  c_property : UInt32,
  pv_callback_state : UInt64,
  pfn_write : UInt64,
) -> Result[Unit, Int32] {
  ignore(h_crypt_xml)
  ignore(dw_charset)
  ignore(rg_property)
  ignore(c_property)
  ignore(pv_callback_state)
  ignore(pfn_write)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `crypt_xml_digest_reference`")
pub fn try_digest_reference(
  h_reference : UInt64,
  dw_flags : UInt32,
  p_data_provider_in : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    crypt_xml_digest_reference_sys(h_reference, dw_flags, p_data_provider_in),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `crypt_xml_digest_reference`")
pub fn try_digest_reference(
  h_reference : UInt64,
  dw_flags : UInt32,
  p_data_provider_in : Bytes,
) -> Result[Unit, Int32] {
  ignore(h_reference)
  ignore(dw_flags)
  ignore(p_data_provider_in)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `crypt_xml_get_status`")
pub fn try_get_status(
  h_crypt_xml : UInt64,
  p_status : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    crypt_xml_get_status_sys(h_crypt_xml, p_status),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `crypt_xml_get_status`")
pub fn try_get_status(
  h_crypt_xml : UInt64,
  p_status : Bytes,
) -> Result[Unit, Int32] {
  ignore(h_crypt_xml)
  ignore(p_status)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `crypt_xml_get_signature`")
pub fn try_get_signature(
  h_crypt_xml : UInt64,
  pp_struct : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    crypt_xml_get_signature_sys(h_crypt_xml, pp_struct),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `crypt_xml_get_signature`")
pub fn try_get_signature(
  h_crypt_xml : UInt64,
  pp_struct : Bytes,
) -> Result[Unit, Int32] {
  ignore(h_crypt_xml)
  ignore(pp_struct)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `crypt_xml_get_doc_context`")
pub fn try_get_doc_context(
  h_crypt_xml : UInt64,
  pp_struct : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    crypt_xml_get_doc_context_sys(h_crypt_xml, pp_struct),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `crypt_xml_get_doc_context`")
pub fn try_get_doc_context(
  h_crypt_xml : UInt64,
  pp_struct : Bytes,
) -> Result[Unit, Int32] {
  ignore(h_crypt_xml)
  ignore(pp_struct)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `crypt_xml_set_hmac_secret`")
pub fn try_set_hmac_secret(
  h_signature : UInt64,
  pb_secret : UInt64,
  cb_secret : UInt32,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    crypt_xml_set_hmac_secret_sys(h_signature, pb_secret, cb_secret),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `crypt_xml_set_hmac_secret`")
pub fn try_set_hmac_secret(
  h_signature : UInt64,
  pb_secret : UInt64,
  cb_secret : UInt32,
) -> Result[Unit, Int32] {
  ignore(h_signature)
  ignore(pb_secret)
  ignore(cb_secret)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `crypt_xml_import_public_key`")
pub fn try_import_public_key(
  dw_flags : UInt32,
  p_key_value : Bytes,
  ph_key : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    crypt_xml_import_public_key_sys(dw_flags, p_key_value, ph_key),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `crypt_xml_import_public_key`")
pub fn try_import_public_key(
  dw_flags : UInt32,
  p_key_value : Bytes,
  ph_key : Bytes,
) -> Result[Unit, Int32] {
  ignore(dw_flags)
  ignore(p_key_value)
  ignore(ph_key)
  Ok(())
}
