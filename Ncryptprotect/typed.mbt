///|
/// Typed helpers over Ncryptprotect sys bindings.
/// Status (`0` = success) → `Result[Unit, Int32]`.
#cfg(platform="windows")
pub fn try_n_crypt_close_protection_descriptor(
  h_descriptor : UInt64,
) -> Result[Unit, Int32] {
  let st = n_crypt_close_protection_descriptor(h_descriptor)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_n_crypt_close_protection_descriptor(
  h_descriptor : UInt64,
) -> Result[Unit, Int32] {
  ignore(h_descriptor)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_n_crypt_create_protection_descriptor(
  pwsz_descriptor_string : Bytes,
  dw_flags : UInt32,
  ph_descriptor : Bytes,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(pwsz_descriptor_string)
  let st = n_crypt_create_protection_descriptor(
    @Win32Runtime.wide_cstr_ptr(pwsz_descriptor_string),
    dw_flags,
    ph_descriptor,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_n_crypt_create_protection_descriptor(
  pwsz_descriptor_string : Bytes,
  dw_flags : UInt32,
  ph_descriptor : Bytes,
) -> Result[Unit, Int32] {
  ignore(pwsz_descriptor_string)
  ignore(dw_flags)
  ignore(ph_descriptor)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_n_crypt_get_protection_descriptor_info(
  h_descriptor : UInt64,
  p_mem_para : UInt64,
  dw_info_type : UInt32,
  ppv_info : Bytes,
) -> Result[Unit, Int32] {
  let st = n_crypt_get_protection_descriptor_info(
    h_descriptor, p_mem_para, dw_info_type, ppv_info,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_n_crypt_get_protection_descriptor_info(
  h_descriptor : UInt64,
  p_mem_para : UInt64,
  dw_info_type : UInt32,
  ppv_info : Bytes,
) -> Result[Unit, Int32] {
  ignore(h_descriptor)
  ignore(p_mem_para)
  ignore(dw_info_type)
  ignore(ppv_info)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_n_crypt_protect_secret(
  h_descriptor : UInt64,
  dw_flags : UInt32,
  pb_data : UInt64,
  cb_data : UInt32,
  p_mem_para : UInt64,
  h_wnd : UInt64,
  ppb_protected_blob : Bytes,
  pcb_protected_blob : Bytes,
) -> Result[Unit, Int32] {
  let st = n_crypt_protect_secret(
    h_descriptor, dw_flags, pb_data, cb_data, p_mem_para, h_wnd, ppb_protected_blob,
    pcb_protected_blob,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_n_crypt_protect_secret(
  h_descriptor : UInt64,
  dw_flags : UInt32,
  pb_data : UInt64,
  cb_data : UInt32,
  p_mem_para : UInt64,
  h_wnd : UInt64,
  ppb_protected_blob : Bytes,
  pcb_protected_blob : Bytes,
) -> Result[Unit, Int32] {
  ignore(h_descriptor)
  ignore(dw_flags)
  ignore(pb_data)
  ignore(cb_data)
  ignore(p_mem_para)
  ignore(h_wnd)
  ignore(ppb_protected_blob)
  ignore(pcb_protected_blob)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_n_crypt_query_protection_descriptor_name(
  pwsz_name : Bytes,
  pwsz_descriptor_string : Bytes,
  pc_descriptor_string : Bytes,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(pwsz_descriptor_string)
  defer @Win32Runtime.keep_alive(pwsz_name)
  let st = n_crypt_query_protection_descriptor_name(
    @Win32Runtime.wide_cstr_ptr(pwsz_name),
    @Win32Runtime.bytes_ptr(pwsz_descriptor_string),
    pc_descriptor_string,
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
pub fn try_n_crypt_query_protection_descriptor_name(
  pwsz_name : Bytes,
  pwsz_descriptor_string : Bytes,
  pc_descriptor_string : Bytes,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  ignore(pwsz_name)
  ignore(pwsz_descriptor_string)
  ignore(pc_descriptor_string)
  ignore(dw_flags)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_n_crypt_register_protection_descriptor_name(
  pwsz_name : Bytes,
  pwsz_descriptor_string : Bytes,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(pwsz_name)
  defer @Win32Runtime.keep_alive(pwsz_descriptor_string)
  let st = n_crypt_register_protection_descriptor_name(
    @Win32Runtime.wide_cstr_ptr(pwsz_name),
    @Win32Runtime.wide_cstr_ptr(pwsz_descriptor_string),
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
pub fn try_n_crypt_register_protection_descriptor_name(
  pwsz_name : Bytes,
  pwsz_descriptor_string : Bytes,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  ignore(pwsz_name)
  ignore(pwsz_descriptor_string)
  ignore(dw_flags)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_n_crypt_stream_close(h_stream : UInt64) -> Result[Unit, Int32] {
  let st = n_crypt_stream_close(h_stream)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_n_crypt_stream_close(h_stream : UInt64) -> Result[Unit, Int32] {
  ignore(h_stream)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_n_crypt_unprotect_secret(
  ph_descriptor : UInt64,
  dw_flags : UInt32,
  pb_protected_blob : UInt64,
  cb_protected_blob : UInt32,
  p_mem_para : UInt64,
  h_wnd : UInt64,
  ppb_data : Bytes,
  pcb_data : Bytes,
) -> Result[Unit, Int32] {
  let st = n_crypt_unprotect_secret(
    ph_descriptor, dw_flags, pb_protected_blob, cb_protected_blob, p_mem_para, h_wnd,
    ppb_data, pcb_data,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_n_crypt_unprotect_secret(
  ph_descriptor : UInt64,
  dw_flags : UInt32,
  pb_protected_blob : UInt64,
  cb_protected_blob : UInt32,
  p_mem_para : UInt64,
  h_wnd : UInt64,
  ppb_data : Bytes,
  pcb_data : Bytes,
) -> Result[Unit, Int32] {
  ignore(ph_descriptor)
  ignore(dw_flags)
  ignore(pb_protected_blob)
  ignore(cb_protected_blob)
  ignore(p_mem_para)
  ignore(h_wnd)
  ignore(ppb_data)
  ignore(pcb_data)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_n_crypt_stream_open_to_protect(
  h_descriptor : UInt64,
  dw_flags : UInt32,
  h_wnd : UInt64,
  p_stream_info : Bytes,
  ph_stream : Bytes,
) -> Result[Unit, Int32] {
  let st = n_crypt_stream_open_to_protect(
    h_descriptor, dw_flags, h_wnd, p_stream_info, ph_stream,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_n_crypt_stream_open_to_protect(
  h_descriptor : UInt64,
  dw_flags : UInt32,
  h_wnd : UInt64,
  p_stream_info : Bytes,
  ph_stream : Bytes,
) -> Result[Unit, Int32] {
  ignore(h_descriptor)
  ignore(dw_flags)
  ignore(h_wnd)
  ignore(p_stream_info)
  ignore(ph_stream)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_n_crypt_stream_open_to_unprotect(
  p_stream_info : Bytes,
  dw_flags : UInt32,
  h_wnd : UInt64,
  ph_stream : Bytes,
) -> Result[Unit, Int32] {
  let st = n_crypt_stream_open_to_unprotect(
    p_stream_info, dw_flags, h_wnd, ph_stream,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_n_crypt_stream_open_to_unprotect(
  p_stream_info : Bytes,
  dw_flags : UInt32,
  h_wnd : UInt64,
  ph_stream : Bytes,
) -> Result[Unit, Int32] {
  ignore(p_stream_info)
  ignore(dw_flags)
  ignore(h_wnd)
  ignore(ph_stream)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_n_crypt_stream_open_to_unprotect_ex(
  p_stream_info : Bytes,
  dw_flags : UInt32,
  h_wnd : UInt64,
  ph_stream : Bytes,
) -> Result[Unit, Int32] {
  let st = n_crypt_stream_open_to_unprotect_ex(
    p_stream_info, dw_flags, h_wnd, ph_stream,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_n_crypt_stream_open_to_unprotect_ex(
  p_stream_info : Bytes,
  dw_flags : UInt32,
  h_wnd : UInt64,
  ph_stream : Bytes,
) -> Result[Unit, Int32] {
  ignore(p_stream_info)
  ignore(dw_flags)
  ignore(h_wnd)
  ignore(ph_stream)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_n_crypt_stream_update(
  h_stream : UInt64,
  pb_data : UInt64,
  cb_data : UInt64,
  f_final : Int32,
) -> Result[Unit, Int32] {
  let st = n_crypt_stream_update(h_stream, pb_data, cb_data, f_final)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_n_crypt_stream_update(
  h_stream : UInt64,
  pb_data : UInt64,
  cb_data : UInt64,
  f_final : Int32,
) -> Result[Unit, Int32] {
  ignore(h_stream)
  ignore(pb_data)
  ignore(cb_data)
  ignore(f_final)
  Ok(())
}
