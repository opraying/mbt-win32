///|
/// Typed helpers over Winver sys bindings.
/// BOOL → `result_from_bool`.
#cfg(platform="windows")
#deprecated("use `get_file_version_info`")
pub fn try_get_file_version_info_a(
  lptstr_filename : UInt64,
  dw_handle : UInt32,
  dw_len : UInt32,
  lp_data : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    get_file_version_info_a(lptstr_filename, dw_handle, dw_len, lp_data),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_file_version_info`")
pub fn try_get_file_version_info_a(
  lptstr_filename : UInt64,
  dw_handle : UInt32,
  dw_len : UInt32,
  lp_data : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lptstr_filename)
  ignore(dw_handle)
  ignore(dw_len)
  ignore(lp_data)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_file_version_info_ex`")
pub fn try_get_file_version_info_ex_w(
  dw_flags : UInt32,
  lpwstr_filename : UInt64,
  dw_handle : UInt32,
  dw_len : UInt32,
  lp_data : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    get_file_version_info_ex_w(
      dw_flags, lpwstr_filename, dw_handle, dw_len, lp_data,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_file_version_info_ex`")
pub fn try_get_file_version_info_ex_w(
  dw_flags : UInt32,
  lpwstr_filename : UInt64,
  dw_handle : UInt32,
  dw_len : UInt32,
  lp_data : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(dw_flags)
  ignore(lpwstr_filename)
  ignore(dw_handle)
  ignore(dw_len)
  ignore(lp_data)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_get_file_version_info_size_a(
  lptstr_filename : UInt64,
  lpdw_handle : UInt64,
) -> Result[UInt32, @Win32Runtime.Win32Error] {
  let n = get_file_version_info_size_a(lptstr_filename, lpdw_handle)
  if n == 0U {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_get_file_version_info_size_a(
  lptstr_filename : UInt64,
  lpdw_handle : UInt64,
) -> Result[UInt32, @Win32Runtime.Win32Error] {
  ignore(lptstr_filename)
  ignore(lpdw_handle)
  Ok(0U)
}

///|
#cfg(platform="windows")
pub fn try_get_file_version_info_size_ex_w(
  dw_flags : UInt32,
  lpwstr_filename : UInt64,
  lpdw_handle : Bytes,
) -> Result[UInt32, @Win32Runtime.Win32Error] {
  let n = get_file_version_info_size_ex_w(
    dw_flags, lpwstr_filename, lpdw_handle,
  )
  if n == 0U {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_get_file_version_info_size_ex_w(
  dw_flags : UInt32,
  lpwstr_filename : UInt64,
  lpdw_handle : Bytes,
) -> Result[UInt32, @Win32Runtime.Win32Error] {
  ignore(dw_flags)
  ignore(lpwstr_filename)
  ignore(lpdw_handle)
  Ok(0U)
}

///|
#cfg(platform="windows")
pub fn try_get_file_version_info_size_w(
  lptstr_filename : UInt64,
  lpdw_handle : UInt64,
) -> Result[UInt32, @Win32Runtime.Win32Error] {
  let n = get_file_version_info_size_w(lptstr_filename, lpdw_handle)
  if n == 0U {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_get_file_version_info_size_w(
  lptstr_filename : UInt64,
  lpdw_handle : UInt64,
) -> Result[UInt32, @Win32Runtime.Win32Error] {
  ignore(lptstr_filename)
  ignore(lpdw_handle)
  Ok(0U)
}

///|
#cfg(platform="windows")
#deprecated("use `get_file_version_info`")
pub fn try_get_file_version_info_w(
  lptstr_filename : UInt64,
  dw_handle : UInt32,
  dw_len : UInt32,
  lp_data : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    get_file_version_info_w(lptstr_filename, dw_handle, dw_len, lp_data),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_file_version_info`")
pub fn try_get_file_version_info_w(
  lptstr_filename : UInt64,
  dw_handle : UInt32,
  dw_len : UInt32,
  lp_data : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lptstr_filename)
  ignore(dw_handle)
  ignore(dw_len)
  ignore(lp_data)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_ver_language_name_a(
  w_lang : UInt32,
  sz_lang : UInt64,
  cch_lang : UInt32,
) -> Result[UInt32, @Win32Runtime.Win32Error] {
  let n = ver_language_name_a(w_lang, sz_lang, cch_lang)
  if n == 0U {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_ver_language_name_a(
  w_lang : UInt32,
  sz_lang : UInt64,
  cch_lang : UInt32,
) -> Result[UInt32, @Win32Runtime.Win32Error] {
  ignore(w_lang)
  ignore(sz_lang)
  ignore(cch_lang)
  Ok(0U)
}

///|
#cfg(platform="windows")
pub fn try_ver_language_name_w(
  w_lang : UInt32,
  sz_lang : UInt64,
  cch_lang : UInt32,
) -> Result[UInt32, @Win32Runtime.Win32Error] {
  let n = ver_language_name_w(w_lang, sz_lang, cch_lang)
  if n == 0U {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_ver_language_name_w(
  w_lang : UInt32,
  sz_lang : UInt64,
  cch_lang : UInt32,
) -> Result[UInt32, @Win32Runtime.Win32Error] {
  ignore(w_lang)
  ignore(sz_lang)
  ignore(cch_lang)
  Ok(0U)
}

///|
#cfg(platform="windows")
#deprecated("use `ver_query_value`")
pub fn try_ver_query_value_a(
  p_block : UInt64,
  lp_sub_block : UInt64,
  lplp_buffer : Bytes,
  pu_len : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    ver_query_value_a(p_block, lp_sub_block, lplp_buffer, pu_len),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `ver_query_value`")
pub fn try_ver_query_value_a(
  p_block : UInt64,
  lp_sub_block : UInt64,
  lplp_buffer : Bytes,
  pu_len : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(p_block)
  ignore(lp_sub_block)
  ignore(lplp_buffer)
  ignore(pu_len)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `ver_query_value`")
pub fn try_ver_query_value_w(
  p_block : UInt64,
  lp_sub_block : UInt64,
  lplp_buffer : Bytes,
  pu_len : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    ver_query_value_w(p_block, lp_sub_block, lplp_buffer, pu_len),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `ver_query_value`")
pub fn try_ver_query_value_w(
  p_block : UInt64,
  lp_sub_block : UInt64,
  lplp_buffer : Bytes,
  pu_len : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(p_block)
  ignore(lp_sub_block)
  ignore(lplp_buffer)
  ignore(pu_len)
  Ok(())
}

///|
/// Deepen additions
#cfg(platform="windows")
#deprecated("use `get_file_version_info_ex`")
pub fn try_get_file_version_info_ex_a(
  dw_flags : UInt32,
  lpwstr_filename : UInt64,
  dw_handle : UInt32,
  dw_len : UInt32,
  lp_data : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    get_file_version_info_ex_a(
      dw_flags, lpwstr_filename, dw_handle, dw_len, lp_data,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_file_version_info_ex`")
pub fn try_get_file_version_info_ex_a(
  dw_flags : UInt32,
  lpwstr_filename : UInt64,
  dw_handle : UInt32,
  dw_len : UInt32,
  lp_data : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(dw_flags)
  ignore(lpwstr_filename)
  ignore(dw_handle)
  ignore(dw_len)
  ignore(lp_data)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_get_file_version_info_size_ex_a(
  dw_flags : UInt32,
  lpwstr_filename : UInt64,
  lpdw_handle : Bytes,
) -> Result[UInt32, @Win32Runtime.Win32Error] {
  let n = get_file_version_info_size_ex_a(
    dw_flags, lpwstr_filename, lpdw_handle,
  )
  if n == 0U {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_get_file_version_info_size_ex_a(
  dw_flags : UInt32,
  lpwstr_filename : UInt64,
  lpdw_handle : Bytes,
) -> Result[UInt32, @Win32Runtime.Win32Error] {
  ignore(dw_flags)
  ignore(lpwstr_filename)
  ignore(lpdw_handle)
  Ok(0U)
}

///|
#cfg(platform="windows")
pub fn try_ver_find_file_a(
  u_flags : UInt32,
  sz_file_name : UInt64,
  sz_win_dir : UInt64,
  sz_app_dir : UInt64,
  sz_cur_dir : UInt64,
  pu_cur_dir_len : Bytes,
  sz_dest_dir : UInt64,
  pu_dest_dir_len : Bytes,
) -> UInt32 {
  ver_find_file_a(
    u_flags, sz_file_name, sz_win_dir, sz_app_dir, sz_cur_dir, pu_cur_dir_len, sz_dest_dir,
    pu_dest_dir_len,
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_ver_find_file_a(
  u_flags : UInt32,
  sz_file_name : UInt64,
  sz_win_dir : UInt64,
  sz_app_dir : UInt64,
  sz_cur_dir : UInt64,
  pu_cur_dir_len : Bytes,
  sz_dest_dir : UInt64,
  pu_dest_dir_len : Bytes,
) -> UInt32 {
  ignore(u_flags)
  ignore(sz_file_name)
  ignore(sz_win_dir)
  ignore(sz_app_dir)
  ignore(sz_cur_dir)
  ignore(pu_cur_dir_len)
  ignore(sz_dest_dir)
  ignore(pu_dest_dir_len)
  0
}

///|
#cfg(platform="windows")
pub fn try_ver_install_file_a(
  u_flags : UInt32,
  sz_src_file_name : UInt64,
  sz_dest_file_name : UInt64,
  sz_src_dir : UInt64,
  sz_dest_dir : UInt64,
  sz_cur_dir : UInt64,
  sz_tmp_file : UInt64,
  pu_tmp_file_len : Bytes,
) -> UInt32 {
  ver_install_file_a(
    u_flags, sz_src_file_name, sz_dest_file_name, sz_src_dir, sz_dest_dir, sz_cur_dir,
    sz_tmp_file, pu_tmp_file_len,
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_ver_install_file_a(
  u_flags : UInt32,
  sz_src_file_name : UInt64,
  sz_dest_file_name : UInt64,
  sz_src_dir : UInt64,
  sz_dest_dir : UInt64,
  sz_cur_dir : UInt64,
  sz_tmp_file : UInt64,
  pu_tmp_file_len : Bytes,
) -> UInt32 {
  ignore(u_flags)
  ignore(sz_src_file_name)
  ignore(sz_dest_file_name)
  ignore(sz_src_dir)
  ignore(sz_dest_dir)
  ignore(sz_cur_dir)
  ignore(sz_tmp_file)
  ignore(pu_tmp_file_len)
  0
}

///|
#cfg(platform="windows")
pub fn try_ver_find_file_w(
  u_flags : UInt32,
  sz_file_name : UInt64,
  sz_win_dir : UInt64,
  sz_app_dir : UInt64,
  sz_cur_dir : UInt64,
  pu_cur_dir_len : Bytes,
  sz_dest_dir : UInt64,
  pu_dest_dir_len : Bytes,
) -> UInt32 {
  ver_find_file_w(
    u_flags, sz_file_name, sz_win_dir, sz_app_dir, sz_cur_dir, pu_cur_dir_len, sz_dest_dir,
    pu_dest_dir_len,
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_ver_find_file_w(
  u_flags : UInt32,
  sz_file_name : UInt64,
  sz_win_dir : UInt64,
  sz_app_dir : UInt64,
  sz_cur_dir : UInt64,
  pu_cur_dir_len : Bytes,
  sz_dest_dir : UInt64,
  pu_dest_dir_len : Bytes,
) -> UInt32 {
  ignore(u_flags)
  ignore(sz_file_name)
  ignore(sz_win_dir)
  ignore(sz_app_dir)
  ignore(sz_cur_dir)
  ignore(pu_cur_dir_len)
  ignore(sz_dest_dir)
  ignore(pu_dest_dir_len)
  0
}

///|
#cfg(platform="windows")
pub fn try_ver_install_file_w(
  u_flags : UInt32,
  sz_src_file_name : UInt64,
  sz_dest_file_name : UInt64,
  sz_src_dir : UInt64,
  sz_dest_dir : UInt64,
  sz_cur_dir : UInt64,
  sz_tmp_file : UInt64,
  pu_tmp_file_len : Bytes,
) -> UInt32 {
  ver_install_file_w(
    u_flags, sz_src_file_name, sz_dest_file_name, sz_src_dir, sz_dest_dir, sz_cur_dir,
    sz_tmp_file, pu_tmp_file_len,
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_ver_install_file_w(
  u_flags : UInt32,
  sz_src_file_name : UInt64,
  sz_dest_file_name : UInt64,
  sz_src_dir : UInt64,
  sz_dest_dir : UInt64,
  sz_cur_dir : UInt64,
  sz_tmp_file : UInt64,
  pu_tmp_file_len : Bytes,
) -> UInt32 {
  ignore(u_flags)
  ignore(sz_src_file_name)
  ignore(sz_dest_file_name)
  ignore(sz_src_dir)
  ignore(sz_dest_dir)
  ignore(sz_cur_dir)
  ignore(sz_tmp_file)
  ignore(pu_tmp_file_len)
  0
}
