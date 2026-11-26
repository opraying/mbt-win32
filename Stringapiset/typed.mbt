///|
/// Typed helpers over Stringapiset sys bindings.
/// Typed `Result` wrappers over sys bindings.
#cfg(platform="windows")
pub fn try_compare_string_ordinal(
  lp_string1 : Bytes,
  cch_count1 : Int32,
  lp_string2 : Bytes,
  cch_count2 : Int32,
  b_ignore_case : Int32,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lp_string1)
  defer @Win32Runtime.keep_alive(lp_string2)
  let n = compare_string_ordinal_sys(
    @Win32Runtime.wide_cstr_ptr(lp_string1),
    cch_count1,
    @Win32Runtime.wide_cstr_ptr(lp_string2),
    cch_count2,
    b_ignore_case,
  )
  if n == 0 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_compare_string_ordinal(
  lp_string1 : Bytes,
  cch_count1 : Int32,
  lp_string2 : Bytes,
  cch_count2 : Int32,
  b_ignore_case : Int32,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  ignore(lp_string1)
  ignore(cch_count1)
  ignore(lp_string2)
  ignore(cch_count2)
  ignore(b_ignore_case)
  Ok(0)
}

///|
#cfg(platform="windows")
pub fn try_compare_string_w(
  locale : UInt32,
  dw_cmp_flags : UInt32,
  lp_string1 : Bytes,
  cch_count1 : Int32,
  lp_string2 : Bytes,
  cch_count2 : Int32,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lp_string1)
  defer @Win32Runtime.keep_alive(lp_string2)
  let n = compare_string_w(
    locale,
    dw_cmp_flags,
    @Win32Runtime.wide_cstr_ptr(lp_string1),
    cch_count1,
    @Win32Runtime.wide_cstr_ptr(lp_string2),
    cch_count2,
  )
  if n == 0 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_compare_string_w(
  locale : UInt32,
  dw_cmp_flags : UInt32,
  lp_string1 : Bytes,
  cch_count1 : Int32,
  lp_string2 : Bytes,
  cch_count2 : Int32,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  ignore(locale)
  ignore(dw_cmp_flags)
  ignore(lp_string1)
  ignore(cch_count1)
  ignore(lp_string2)
  ignore(cch_count2)
  Ok(0)
}

///|
#cfg(platform="windows")
pub fn try_fold_string_w(
  dw_map_flags : UInt32,
  lp_src_str : Bytes,
  cch_src : Int32,
  lp_dest_str : Bytes,
  cch_dest : Int32,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lp_dest_str)
  defer @Win32Runtime.keep_alive(lp_src_str)
  let n = fold_string_w(
    dw_map_flags,
    @Win32Runtime.wide_cstr_ptr(lp_src_str),
    cch_src,
    @Win32Runtime.bytes_ptr(lp_dest_str),
    cch_dest,
  )
  if n == 0 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_fold_string_w(
  dw_map_flags : UInt32,
  lp_src_str : Bytes,
  cch_src : Int32,
  lp_dest_str : Bytes,
  cch_dest : Int32,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  ignore(dw_map_flags)
  ignore(lp_src_str)
  ignore(cch_src)
  ignore(lp_dest_str)
  ignore(cch_dest)
  Ok(0)
}

///|
#cfg(platform="windows")
#deprecated("use `get_string_type_ex`")
pub fn try_get_string_type_ex_w(
  locale : UInt32,
  dw_info_type : UInt32,
  lp_src_str : Bytes,
  cch_src : Int32,
  lp_char_type : UInt64,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lp_src_str)
  let n = get_string_type_ex_w(
    locale,
    dw_info_type,
    @Win32Runtime.wide_cstr_ptr(lp_src_str),
    cch_src,
    lp_char_type,
  )
  if n == 0 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_string_type_ex`")
pub fn try_get_string_type_ex_w(
  locale : UInt32,
  dw_info_type : UInt32,
  lp_src_str : Bytes,
  cch_src : Int32,
  lp_char_type : UInt64,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  ignore(locale)
  ignore(dw_info_type)
  ignore(lp_src_str)
  ignore(cch_src)
  ignore(lp_char_type)
  Ok(0)
}

///|
#cfg(platform="windows")
#deprecated("use `get_string_type`")
pub fn try_get_string_type_w(
  dw_info_type : UInt32,
  lp_src_str : Bytes,
  cch_src : Int32,
  lp_char_type : UInt64,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lp_src_str)
  let n = get_string_type_w(
    dw_info_type,
    @Win32Runtime.wide_cstr_ptr(lp_src_str),
    cch_src,
    lp_char_type,
  )
  if n == 0 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_string_type`")
pub fn try_get_string_type_w(
  dw_info_type : UInt32,
  lp_src_str : Bytes,
  cch_src : Int32,
  lp_char_type : UInt64,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  ignore(dw_info_type)
  ignore(lp_src_str)
  ignore(cch_src)
  ignore(lp_char_type)
  Ok(0)
}

///|
#cfg(platform="windows")
pub fn try_multi_byte_to_wide_char(
  code_page : UInt32,
  dw_flags : UInt32,
  lp_multi_byte_str : Bytes,
  cb_multi_byte : Int32,
  lp_wide_char_str : Bytes,
  cch_wide_char : Int32,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lp_wide_char_str)
  defer @Win32Runtime.keep_alive(lp_multi_byte_str)
  let n = multi_byte_to_wide_char(
    code_page,
    dw_flags,
    @Win32Runtime.cstr_ptr(lp_multi_byte_str),
    cb_multi_byte,
    @Win32Runtime.bytes_ptr(lp_wide_char_str),
    cch_wide_char,
  )
  if n == 0 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_multi_byte_to_wide_char(
  code_page : UInt32,
  dw_flags : UInt32,
  lp_multi_byte_str : Bytes,
  cb_multi_byte : Int32,
  lp_wide_char_str : Bytes,
  cch_wide_char : Int32,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  ignore(code_page)
  ignore(dw_flags)
  ignore(lp_multi_byte_str)
  ignore(cb_multi_byte)
  ignore(lp_wide_char_str)
  ignore(cch_wide_char)
  Ok(0)
}

///|
#cfg(platform="windows")
pub fn try_wide_char_to_multi_byte(
  code_page : UInt32,
  dw_flags : UInt32,
  lp_wide_char_str : Bytes,
  cch_wide_char : Int32,
  lp_multi_byte_str : Bytes,
  cb_multi_byte : Int32,
  lp_default_char : UInt64,
  lp_used_default_char : UInt64,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lp_multi_byte_str)
  defer @Win32Runtime.keep_alive(lp_wide_char_str)
  let n = wide_char_to_multi_byte(
    code_page,
    dw_flags,
    @Win32Runtime.wide_cstr_ptr(lp_wide_char_str),
    cch_wide_char,
    @Win32Runtime.bytes_ptr(lp_multi_byte_str),
    cb_multi_byte,
    lp_default_char,
    lp_used_default_char,
  )
  if n == 0 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_wide_char_to_multi_byte(
  code_page : UInt32,
  dw_flags : UInt32,
  lp_wide_char_str : Bytes,
  cch_wide_char : Int32,
  lp_multi_byte_str : Bytes,
  cb_multi_byte : Int32,
  lp_default_char : UInt64,
  lp_used_default_char : UInt64,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  ignore(code_page)
  ignore(dw_flags)
  ignore(lp_wide_char_str)
  ignore(cch_wide_char)
  ignore(lp_multi_byte_str)
  ignore(cb_multi_byte)
  ignore(lp_default_char)
  ignore(lp_used_default_char)
  Ok(0)
}

///|
#cfg(platform="windows")
pub fn try_lc_map_string_w(
  locale : UInt32,
  dw_map_flags : UInt32,
  lp_src_str : Bytes,
  cch_src : Int32,
  lp_dest_str : Bytes,
  cch_dest : Int32,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lp_dest_str)
  defer @Win32Runtime.keep_alive(lp_src_str)
  let n = lc_map_string_w(
    locale,
    dw_map_flags,
    @Win32Runtime.wide_cstr_ptr(lp_src_str),
    cch_src,
    @Win32Runtime.bytes_ptr(lp_dest_str),
    cch_dest,
  )
  if n == 0 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_lc_map_string_w(
  locale : UInt32,
  dw_map_flags : UInt32,
  lp_src_str : Bytes,
  cch_src : Int32,
  lp_dest_str : Bytes,
  cch_dest : Int32,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  ignore(locale)
  ignore(dw_map_flags)
  ignore(lp_src_str)
  ignore(cch_src)
  ignore(lp_dest_str)
  ignore(cch_dest)
  Ok(0)
}
