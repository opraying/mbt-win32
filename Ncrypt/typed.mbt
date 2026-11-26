///|
/// Typed helpers over Ncrypt sys bindings.
/// Status (`0` = success) → `Result[Unit, Int32]`.
#cfg(platform="windows")
pub fn try_n_crypt_enum_algorithms(
  h_provider : UInt64,
  dw_alg_operations : UInt32,
  pdw_alg_count : Bytes,
  pp_alg_list : Bytes,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  let st = n_crypt_enum_algorithms(
    h_provider, dw_alg_operations, pdw_alg_count, pp_alg_list, dw_flags,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_n_crypt_enum_algorithms(
  h_provider : UInt64,
  dw_alg_operations : UInt32,
  pdw_alg_count : Bytes,
  pp_alg_list : Bytes,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  ignore(h_provider)
  ignore(dw_alg_operations)
  ignore(pdw_alg_count)
  ignore(pp_alg_list)
  ignore(dw_flags)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_n_crypt_free_buffer(pv_input : UInt64) -> Result[Unit, Int32] {
  let st = n_crypt_free_buffer(pv_input)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_n_crypt_free_buffer(pv_input : UInt64) -> Result[Unit, Int32] {
  ignore(pv_input)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_n_crypt_free_object(h_object : UInt64) -> Result[Unit, Int32] {
  let st = n_crypt_free_object(h_object)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_n_crypt_free_object(h_object : UInt64) -> Result[Unit, Int32] {
  ignore(h_object)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_n_crypt_get_property(
  h_object : UInt64,
  psz_property : Bytes,
  pb_output : UInt64,
  cb_output : UInt32,
  pcb_result : Bytes,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(psz_property)
  let st = n_crypt_get_property(
    h_object,
    @Win32Runtime.wide_cstr_ptr(psz_property),
    pb_output,
    cb_output,
    pcb_result,
    dw_flags,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_n_crypt_get_property(
  h_object : UInt64,
  psz_property : Bytes,
  pb_output : UInt64,
  cb_output : UInt32,
  pcb_result : Bytes,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  ignore(h_object)
  ignore(psz_property)
  ignore(pb_output)
  ignore(cb_output)
  ignore(pcb_result)
  ignore(dw_flags)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn is_alg_supported(
  h_provider : UInt64,
  psz_alg_id : Bytes,
  dw_flags : UInt32,
) -> Bool {
  defer @Win32Runtime.keep_alive(psz_alg_id)
  n_crypt_is_alg_supported(
    h_provider,
    @Win32Runtime.wide_cstr_ptr(psz_alg_id),
    dw_flags,
  ) ==
  0
}

///|
#cfg(not(platform="windows"))
pub fn is_alg_supported(
  h_provider : UInt64,
  psz_alg_id : Bytes,
  dw_flags : UInt32,
) -> Bool {
  ignore(h_provider)
  ignore(psz_alg_id)
  ignore(dw_flags)
  false
}

///|
#cfg(platform="windows")
pub fn is_key_handle(h_key : UInt64) -> Bool {
  @Win32Runtime.bool_from_win32(n_crypt_is_key_handle(h_key))
}

///|
#cfg(not(platform="windows"))
pub fn is_key_handle(h_key : UInt64) -> Bool {
  ignore(h_key)
  false
}

///|
#cfg(platform="windows")
pub fn try_n_crypt_open_storage_provider(
  ph_provider : Bytes,
  psz_provider_name : Bytes,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(psz_provider_name)
  let st = n_crypt_open_storage_provider(
    ph_provider,
    @Win32Runtime.wide_cstr_ptr(psz_provider_name),
    dw_flags,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_n_crypt_open_storage_provider(
  ph_provider : Bytes,
  psz_provider_name : Bytes,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  ignore(ph_provider)
  ignore(psz_provider_name)
  ignore(dw_flags)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_n_crypt_set_property(
  h_object : UInt64,
  psz_property : Bytes,
  pb_input : UInt64,
  cb_input : UInt32,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(psz_property)
  let st = n_crypt_set_property(
    h_object,
    @Win32Runtime.wide_cstr_ptr(psz_property),
    pb_input,
    cb_input,
    dw_flags,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_n_crypt_set_property(
  h_object : UInt64,
  psz_property : Bytes,
  pb_input : UInt64,
  cb_input : UInt32,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  ignore(h_object)
  ignore(psz_property)
  ignore(pb_input)
  ignore(cb_input)
  ignore(dw_flags)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_n_crypt_open_key(
  h_provider : UInt64,
  ph_key : Bytes,
  psz_key_name : UInt64,
  dw_legacy_key_spec : UInt32,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  let st = n_crypt_open_key(
    h_provider, ph_key, psz_key_name, dw_legacy_key_spec, dw_flags,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_n_crypt_open_key(
  h_provider : UInt64,
  ph_key : Bytes,
  psz_key_name : UInt64,
  dw_legacy_key_spec : UInt32,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  ignore(h_provider)
  ignore(ph_key)
  ignore(psz_key_name)
  ignore(dw_legacy_key_spec)
  ignore(dw_flags)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_n_crypt_create_persisted_key(
  h_provider : UInt64,
  ph_key : Bytes,
  psz_alg_id : UInt64,
  psz_key_name : UInt64,
  dw_legacy_key_spec : UInt32,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  let st = n_crypt_create_persisted_key(
    h_provider, ph_key, psz_alg_id, psz_key_name, dw_legacy_key_spec, dw_flags,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_n_crypt_create_persisted_key(
  h_provider : UInt64,
  ph_key : Bytes,
  psz_alg_id : UInt64,
  psz_key_name : UInt64,
  dw_legacy_key_spec : UInt32,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  ignore(h_provider)
  ignore(ph_key)
  ignore(psz_alg_id)
  ignore(psz_key_name)
  ignore(dw_legacy_key_spec)
  ignore(dw_flags)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_n_crypt_finalize_key(
  h_key : UInt64,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  let st = n_crypt_finalize_key(h_key, dw_flags)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_n_crypt_finalize_key(
  h_key : UInt64,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  ignore(h_key)
  ignore(dw_flags)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_n_crypt_delete_key(
  h_key : UInt64,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  let st = n_crypt_delete_key(h_key, dw_flags)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_n_crypt_delete_key(
  h_key : UInt64,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  ignore(h_key)
  ignore(dw_flags)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_n_crypt_encrypt(
  h_key : UInt64,
  pb_input : UInt64,
  cb_input : UInt32,
  p_padding_info : UInt64,
  pb_output : UInt64,
  cb_output : UInt32,
  pcb_result : Bytes,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  let st = n_crypt_encrypt(
    h_key, pb_input, cb_input, p_padding_info, pb_output, cb_output, pcb_result,
    dw_flags,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_n_crypt_encrypt(
  h_key : UInt64,
  pb_input : UInt64,
  cb_input : UInt32,
  p_padding_info : UInt64,
  pb_output : UInt64,
  cb_output : UInt32,
  pcb_result : Bytes,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  ignore(h_key)
  ignore(pb_input)
  ignore(cb_input)
  ignore(p_padding_info)
  ignore(pb_output)
  ignore(cb_output)
  ignore(pcb_result)
  ignore(dw_flags)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_n_crypt_decrypt(
  h_key : UInt64,
  pb_input : UInt64,
  cb_input : UInt32,
  p_padding_info : UInt64,
  pb_output : UInt64,
  cb_output : UInt32,
  pcb_result : Bytes,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  let st = n_crypt_decrypt(
    h_key, pb_input, cb_input, p_padding_info, pb_output, cb_output, pcb_result,
    dw_flags,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_n_crypt_decrypt(
  h_key : UInt64,
  pb_input : UInt64,
  cb_input : UInt32,
  p_padding_info : UInt64,
  pb_output : UInt64,
  cb_output : UInt32,
  pcb_result : Bytes,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  ignore(h_key)
  ignore(pb_input)
  ignore(cb_input)
  ignore(p_padding_info)
  ignore(pb_output)
  ignore(cb_output)
  ignore(pcb_result)
  ignore(dw_flags)
  Ok(())
}
