///|
/// Typed helpers over Adshlp sys bindings.
/// Typed `Result` wrappers over sys bindings.
#cfg(platform="windows")
#deprecated("use `a_ds_get_last_error`")
pub fn try_a_ds_get_last_error(
  lp_error : Bytes,
  lp_error_buf : Bytes,
  dw_error_buf_len : UInt32,
  lp_name_buf : Bytes,
  dw_name_buf_len : UInt32,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(lp_error_buf)
  defer @Win32Runtime.keep_alive(lp_name_buf)
  @Win32Runtime.result_from_hresult(
    a_ds_get_last_error_sys(
      lp_error,
      @Win32Runtime.bytes_ptr(lp_error_buf),
      dw_error_buf_len,
      @Win32Runtime.bytes_ptr(lp_name_buf),
      dw_name_buf_len,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `a_ds_get_last_error`")
pub fn try_a_ds_get_last_error(
  lp_error : Bytes,
  lp_error_buf : Bytes,
  dw_error_buf_len : UInt32,
  lp_name_buf : Bytes,
  dw_name_buf_len : UInt32,
) -> Result[Unit, Int32] {
  ignore(lp_error)
  ignore(lp_error_buf)
  ignore(dw_error_buf_len)
  ignore(lp_name_buf)
  ignore(dw_name_buf_len)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_a_ds_set_last_error(
  dw_err : UInt32,
  psz_error : Bytes,
  psz_provider : Bytes,
) -> Unit {
  defer @Win32Runtime.keep_alive(psz_error)
  defer @Win32Runtime.keep_alive(psz_provider)
  a_ds_set_last_error(
    dw_err,
    @Win32Runtime.wide_cstr_ptr(psz_error),
    @Win32Runtime.wide_cstr_ptr(psz_provider),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_a_ds_set_last_error(
  dw_err : UInt32,
  psz_error : Bytes,
  psz_provider : Bytes,
) -> Unit {
  ignore(dw_err)
  ignore(psz_error)
  ignore(psz_provider)
}

///|
#cfg(platform="windows")
pub fn try_alloc_a_ds_mem(
  cb : UInt32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_handle(alloc_a_ds_mem(cb))
}

///|
#cfg(not(platform="windows"))
pub fn try_alloc_a_ds_mem(
  cb : UInt32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(cb)
  Ok(0UL)
}

///|
#cfg(platform="windows")
#deprecated("use `alloc_a_ds_str`")
pub fn try_alloc_a_ds_str(
  p_str_w_z : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(p_str_w_z)
  @Win32Runtime.result_from_handle(
    alloc_a_ds_str_sys(@Win32Runtime.wide_cstr_ptr(p_str_w_z)),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `alloc_a_ds_str`")
pub fn try_alloc_a_ds_str(
  p_str_w_z : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(p_str_w_z)
  Ok(0UL)
}

///|
#cfg(platform="windows")
pub fn try_free_a_ds_mem(
  p_mem : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(free_a_ds_mem(p_mem))
}

///|
#cfg(not(platform="windows"))
pub fn try_free_a_ds_mem(
  p_mem : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(p_mem)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_free_a_ds_str(
  p_str : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(free_a_ds_str_sys(p_str))
}

///|
#cfg(not(platform="windows"))
pub fn try_free_a_ds_str(
  p_str : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(p_str)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_realloc_a_ds_mem(
  p_old_mem : UInt64,
  cb_old : UInt32,
  cb_new : UInt32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_handle(realloc_a_ds_mem(p_old_mem, cb_old, cb_new))
}

///|
#cfg(not(platform="windows"))
pub fn try_realloc_a_ds_mem(
  p_old_mem : UInt64,
  cb_old : UInt32,
  cb_new : UInt32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(p_old_mem)
  ignore(cb_old)
  ignore(cb_new)
  Ok(0UL)
}

///|
#cfg(platform="windows")
pub fn try_realloc_a_ds_str(
  pp_str : Bytes,
  p_str : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(realloc_a_ds_str_sys(pp_str, p_str))
}

///|
#cfg(not(platform="windows"))
pub fn try_realloc_a_ds_str(
  pp_str : Bytes,
  p_str : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(pp_str)
  ignore(p_str)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `a_ds_encode_binary_data`")
pub fn try_a_ds_encode_binary_data(
  pb_src_data : UInt64,
  dw_src_len : UInt32,
  ppsz_dest_data : Bytes,
) -> Result[Unit, Int32] {
  let hr = a_ds_encode_binary_data_sys(pb_src_data, dw_src_len, ppsz_dest_data)
  if hr == 0 {
    Ok(())
  } else {
    Err(hr)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `a_ds_encode_binary_data`")
pub fn try_a_ds_encode_binary_data(
  pb_src_data : UInt64,
  dw_src_len : UInt32,
  ppsz_dest_data : Bytes,
) -> Result[Unit, Int32] {
  ignore(pb_src_data)
  ignore(dw_src_len)
  ignore(ppsz_dest_data)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `a_ds_decode_binary_data`")
pub fn try_a_ds_decode_binary_data(
  sz_src_data : UInt64,
  ppb_dest_data : Bytes,
  pdw_dest_len : Bytes,
) -> Result[Unit, Int32] {
  let hr = a_ds_decode_binary_data_sys(sz_src_data, ppb_dest_data, pdw_dest_len)
  if hr == 0 {
    Ok(())
  } else {
    Err(hr)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `a_ds_decode_binary_data`")
pub fn try_a_ds_decode_binary_data(
  sz_src_data : UInt64,
  ppb_dest_data : Bytes,
  pdw_dest_len : Bytes,
) -> Result[Unit, Int32] {
  ignore(sz_src_data)
  ignore(ppb_dest_data)
  ignore(pdw_dest_len)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn free_ads_values(p_ads_values : Bytes, dw_num_values : UInt32) -> Unit {
  ads_free_ads_values(p_ads_values, dw_num_values)
}

///|
#cfg(not(platform="windows"))
pub fn free_ads_values(p_ads_values : Bytes, dw_num_values : UInt32) -> Unit {
  ignore(p_ads_values)
  ignore(dw_num_values)
}
