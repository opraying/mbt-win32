///|
/// Typed helpers over Mprapi sys bindings.
/// DWORD/ULONG status (`0` = success) → `Result[Unit, UInt32]`.
#cfg(platform="windows")
pub fn buffer_free(p_buffer : UInt64) -> Result[Unit, UInt32] {
  let st = mpr_admin_buffer_free(p_buffer)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn buffer_free(p_buffer : UInt64) -> Result[Unit, UInt32] {
  ignore(p_buffer)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_error_string(
  dw_error : UInt32,
  lplpws_error_string : Bytes,
) -> Result[Unit, UInt32] {
  let st = mpr_admin_get_error_string(dw_error, lplpws_error_string)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn get_error_string(
  dw_error : UInt32,
  lplpws_error_string : Bytes,
) -> Result[Unit, UInt32] {
  ignore(dw_error)
  ignore(lplpws_error_string)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn is_service_initialized(
  lpws_server_name : UInt64,
  f_is_service_initialized : Bytes,
) -> Result[Unit, UInt32] {
  let st = mpr_admin_is_service_initialized(
    lpws_server_name, f_is_service_initialized,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn is_service_initialized(
  lpws_server_name : UInt64,
  f_is_service_initialized : Bytes,
) -> Result[Unit, UInt32] {
  ignore(lpws_server_name)
  ignore(f_is_service_initialized)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn is_service_running(lpws_server_name : UInt64) -> Bool {
  @Win32Runtime.bool_from_win32(mpr_admin_is_service_running(lpws_server_name))
}

///|
#cfg(not(platform="windows"))
pub fn is_service_running(lpws_server_name : UInt64) -> Bool {
  ignore(lpws_server_name)
  false
}

///|
#cfg(platform="windows")
pub fn try_buffer_free(p_buffer : UInt64) -> Result[Unit, UInt32] {
  let st = mpr_config_buffer_free(p_buffer)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_buffer_free(p_buffer : UInt64) -> Result[Unit, UInt32] {
  ignore(p_buffer)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn block_query_size(lp_header : UInt64) -> UInt32 {
  mpr_info_block_query_size(lp_header)
}

///|
#cfg(not(platform="windows"))
pub fn block_query_size(lp_header : UInt64) -> UInt32 {
  ignore(lp_header)
  0U
}

///|
#cfg(platform="windows")
pub fn create(
  dw_version : UInt32,
  lplp_new_header : Bytes,
) -> Result[Unit, UInt32] {
  let st = mpr_info_create(dw_version, lplp_new_header)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn create(
  dw_version : UInt32,
  lplp_new_header : Bytes,
) -> Result[Unit, UInt32] {
  ignore(dw_version)
  ignore(lplp_new_header)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn delete(lp_header : UInt64) -> Result[Unit, UInt32] {
  let st = mpr_info_delete(lp_header)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn delete(lp_header : UInt64) -> Result[Unit, UInt32] {
  ignore(lp_header)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn duplicate(
  lp_header : UInt64,
  lplp_new_header : Bytes,
) -> Result[Unit, UInt32] {
  let st = mpr_info_duplicate(lp_header, lplp_new_header)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn duplicate(
  lp_header : UInt64,
  lplp_new_header : Bytes,
) -> Result[Unit, UInt32] {
  ignore(lp_header)
  ignore(lplp_new_header)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn remove_all(
  lp_header : UInt64,
  lplp_new_header : Bytes,
) -> Result[Unit, UInt32] {
  let st = mpr_info_remove_all(lp_header, lplp_new_header)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn remove_all(
  lp_header : UInt64,
  lplp_new_header : Bytes,
) -> Result[Unit, UInt32] {
  ignore(lp_header)
  ignore(lplp_new_header)
  Ok(())
}
