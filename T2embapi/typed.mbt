///|
/// Typed helpers over T2embapi sys bindings.
/// Status (`0` = success) → `Result[Unit, Int32]`.
#cfg(platform="windows")
pub fn try_tt_char_to_unicode(
  h_dc : UInt64,
  puc_char_codes : UInt64,
  ul_char_code_size : UInt32,
  pus_short_codes : UInt64,
  ul_short_code_size : UInt32,
  ul_flags : UInt32,
) -> Result[Unit, Int32] {
  let st = tt_char_to_unicode(
    h_dc, puc_char_codes, ul_char_code_size, pus_short_codes, ul_short_code_size,
    ul_flags,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_tt_char_to_unicode(
  h_dc : UInt64,
  puc_char_codes : UInt64,
  ul_char_code_size : UInt32,
  pus_short_codes : UInt64,
  ul_short_code_size : UInt32,
  ul_flags : UInt32,
) -> Result[Unit, Int32] {
  ignore(h_dc)
  ignore(puc_char_codes)
  ignore(ul_char_code_size)
  ignore(pus_short_codes)
  ignore(ul_short_code_size)
  ignore(ul_flags)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_tt_delete_embedded_font(
  h_font_reference : UInt64,
  ul_flags : UInt32,
  pul_status : Bytes,
) -> Result[Unit, Int32] {
  let st = tt_delete_embedded_font(h_font_reference, ul_flags, pul_status)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_tt_delete_embedded_font(
  h_font_reference : UInt64,
  ul_flags : UInt32,
  pul_status : Bytes,
) -> Result[Unit, Int32] {
  ignore(h_font_reference)
  ignore(ul_flags)
  ignore(pul_status)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_tt_enable_embedding_for_facename(
  lpsz_facename : Bytes,
  b_enable : Int32,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(lpsz_facename)
  let st = tt_enable_embedding_for_facename(
    @Win32Runtime.wide_cstr_ptr(lpsz_facename),
    b_enable,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_tt_enable_embedding_for_facename(
  lpsz_facename : Bytes,
  b_enable : Int32,
) -> Result[Unit, Int32] {
  ignore(lpsz_facename)
  ignore(b_enable)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_tt_get_embedding_type(
  h_dc : UInt64,
  pul_embed_type : Bytes,
) -> Result[Unit, Int32] {
  let st = tt_get_embedding_type(h_dc, pul_embed_type)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_tt_get_embedding_type(
  h_dc : UInt64,
  pul_embed_type : Bytes,
) -> Result[Unit, Int32] {
  ignore(h_dc)
  ignore(pul_embed_type)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_tt_get_new_font_name(
  ph_font_reference : Bytes,
  wz_win_family_name : Bytes,
  cch_max_win_name : Int32,
  sz_mac_family_name : Bytes,
  cch_max_mac_name : Int32,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(wz_win_family_name)
  defer @Win32Runtime.keep_alive(sz_mac_family_name)
  let st = tt_get_new_font_name(
    ph_font_reference,
    @Win32Runtime.wide_cstr_ptr(wz_win_family_name),
    cch_max_win_name,
    @Win32Runtime.wide_cstr_ptr(sz_mac_family_name),
    cch_max_mac_name,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_tt_get_new_font_name(
  ph_font_reference : Bytes,
  wz_win_family_name : Bytes,
  cch_max_win_name : Int32,
  sz_mac_family_name : Bytes,
  cch_max_mac_name : Int32,
) -> Result[Unit, Int32] {
  ignore(ph_font_reference)
  ignore(wz_win_family_name)
  ignore(cch_max_win_name)
  ignore(sz_mac_family_name)
  ignore(cch_max_mac_name)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_tt_is_embedding_enabled(
  h_dc : UInt64,
  pb_enabled : Bytes,
) -> Result[Unit, Int32] {
  let st = tt_is_embedding_enabled(h_dc, pb_enabled)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_tt_is_embedding_enabled(
  h_dc : UInt64,
  pb_enabled : Bytes,
) -> Result[Unit, Int32] {
  ignore(h_dc)
  ignore(pb_enabled)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_tt_is_embedding_enabled_for_facename(
  lpsz_facename : Bytes,
  pb_enabled : Bytes,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(lpsz_facename)
  let st = tt_is_embedding_enabled_for_facename(
    @Win32Runtime.wide_cstr_ptr(lpsz_facename),
    pb_enabled,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_tt_is_embedding_enabled_for_facename(
  lpsz_facename : Bytes,
  pb_enabled : Bytes,
) -> Result[Unit, Int32] {
  ignore(lpsz_facename)
  ignore(pb_enabled)
  Ok(())
}
