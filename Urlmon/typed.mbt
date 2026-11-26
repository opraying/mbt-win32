///|
/// Typed helpers over Urlmon sys bindings.
/// HRESULT → `result_from_hresult`.
#cfg(platform="windows")
#deprecated("use `co_internet_compare_url`")
pub fn try_co_internet_compare_url(
  pwz_url1 : Bytes,
  pwz_url2 : Bytes,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(pwz_url1)
  defer @Win32Runtime.keep_alive(pwz_url2)
  @Win32Runtime.result_from_hresult(
    co_internet_compare_url_sys(
      @Win32Runtime.wide_cstr_ptr(pwz_url1),
      @Win32Runtime.wide_cstr_ptr(pwz_url2),
      dw_flags,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `co_internet_compare_url`")
pub fn try_co_internet_compare_url(
  pwz_url1 : Bytes,
  pwz_url2 : Bytes,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  ignore(pwz_url1)
  ignore(pwz_url2)
  ignore(dw_flags)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `co_internet_get_protocol_flags`")
pub fn try_co_internet_get_protocol_flags(
  pwz_url : Bytes,
  pdw_flags : Bytes,
  dw_reserved : UInt32,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(pwz_url)
  @Win32Runtime.result_from_hresult(
    co_internet_get_protocol_flags_sys(
      @Win32Runtime.wide_cstr_ptr(pwz_url),
      pdw_flags,
      dw_reserved,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `co_internet_get_protocol_flags`")
pub fn try_co_internet_get_protocol_flags(
  pwz_url : Bytes,
  pdw_flags : Bytes,
  dw_reserved : UInt32,
) -> Result[Unit, Int32] {
  ignore(pwz_url)
  ignore(pdw_flags)
  ignore(dw_reserved)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `co_internet_is_feature_enabled`")
pub fn try_co_internet_is_feature_enabled(
  feature_entry : Int32,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    co_internet_is_feature_enabled_sys(feature_entry, dw_flags),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `co_internet_is_feature_enabled`")
pub fn try_co_internet_is_feature_enabled(
  feature_entry : Int32,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  ignore(feature_entry)
  ignore(dw_flags)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `co_internet_set_feature_enabled`")
pub fn try_co_internet_set_feature_enabled(
  feature_entry : Int32,
  dw_flags : UInt32,
  f_enable : Int32,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    co_internet_set_feature_enabled_sys(feature_entry, dw_flags, f_enable),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `co_internet_set_feature_enabled`")
pub fn try_co_internet_set_feature_enabled(
  feature_entry : Int32,
  dw_flags : UInt32,
  f_enable : Int32,
) -> Result[Unit, Int32] {
  ignore(feature_entry)
  ignore(dw_flags)
  ignore(f_enable)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `is_valid_url`")
pub fn try_is_valid_url(
  p_bc : UInt64,
  sz_url : Bytes,
  dw_reserved : UInt32,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(sz_url)
  @Win32Runtime.result_from_hresult(
    is_valid_url_sys(p_bc, @Win32Runtime.wide_cstr_ptr(sz_url), dw_reserved),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `is_valid_url`")
pub fn try_is_valid_url(
  p_bc : UInt64,
  sz_url : Bytes,
  dw_reserved : UInt32,
) -> Result[Unit, Int32] {
  ignore(p_bc)
  ignore(sz_url)
  ignore(dw_reserved)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `url_download_to_file`")
pub fn try_url_download_to_file_w(
  caller : UInt64,
  url_w_z : Bytes,
  file_w_z : Bytes,
  reserved : UInt32,
  callback : UInt64,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(url_w_z)
  defer @Win32Runtime.keep_alive(file_w_z)
  @Win32Runtime.result_from_hresult(
    url_download_to_file_w(
      caller,
      @Win32Runtime.wide_cstr_ptr(url_w_z),
      @Win32Runtime.wide_cstr_ptr(file_w_z),
      reserved,
      callback,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `url_download_to_file`")
pub fn try_url_download_to_file_w(
  caller : UInt64,
  url_w_z : Bytes,
  file_w_z : Bytes,
  reserved : UInt32,
  callback : UInt64,
) -> Result[Unit, Int32] {
  ignore(caller)
  ignore(url_w_z)
  ignore(file_w_z)
  ignore(reserved)
  ignore(callback)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `obtain_user_agent_string`")
pub fn try_obtain_user_agent_string(
  dw_option : UInt32,
  psz_ua_out : Bytes,
  cb_size : Bytes,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(psz_ua_out)
  @Win32Runtime.result_from_hresult(
    obtain_user_agent_string_sys(
      dw_option,
      @Win32Runtime.bytes_ptr(psz_ua_out),
      cb_size,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `obtain_user_agent_string`")
pub fn try_obtain_user_agent_string(
  dw_option : UInt32,
  psz_ua_out : Bytes,
  cb_size : Bytes,
) -> Result[Unit, Int32] {
  ignore(dw_option)
  ignore(psz_ua_out)
  ignore(cb_size)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `co_internet_combine_url`")
pub fn try_co_internet_combine_url(
  base_w_z : Bytes,
  relative_w_z : Bytes,
  dw_combine_flags : UInt32,
  psz_result : Bytes,
  cch_result : UInt32,
  pcch_result : UInt64,
  dw_reserved : UInt32,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(psz_result)
  defer @Win32Runtime.keep_alive(base_w_z)
  defer @Win32Runtime.keep_alive(relative_w_z)
  @Win32Runtime.result_from_hresult(
    co_internet_combine_url_sys(
      @Win32Runtime.wide_cstr_ptr(base_w_z),
      @Win32Runtime.wide_cstr_ptr(relative_w_z),
      dw_combine_flags,
      @Win32Runtime.bytes_ptr(psz_result),
      cch_result,
      pcch_result,
      dw_reserved,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `co_internet_combine_url`")
pub fn try_co_internet_combine_url(
  base_w_z : Bytes,
  relative_w_z : Bytes,
  dw_combine_flags : UInt32,
  psz_result : Bytes,
  cch_result : UInt32,
  pcch_result : UInt64,
  dw_reserved : UInt32,
) -> Result[Unit, Int32] {
  ignore(base_w_z)
  ignore(relative_w_z)
  ignore(dw_combine_flags)
  ignore(psz_result)
  ignore(cch_result)
  ignore(pcch_result)
  ignore(dw_reserved)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `is_logging_enabled`")
pub fn logging_enabled_w(url_w_z : Bytes) -> Bool {
  defer @Win32Runtime.keep_alive(url_w_z)
  is_logging_enabled_w(@Win32Runtime.wide_cstr_ptr(url_w_z)) != 0
}

///|
#cfg(not(platform="windows"))
#deprecated("use `is_logging_enabled`")
pub fn logging_enabled_w(url_w_z : Bytes) -> Bool {
  ignore(url_w_z)
  false
}
