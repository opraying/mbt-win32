///|
/// Typed helpers over Wlanapi sys bindings.
#cfg(platform="windows")
pub fn cancel_open_session(h_session_handle : UInt64) -> Result[Unit, UInt32] {
  let st = wfd_cancel_open_session(h_session_handle)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn cancel_open_session(h_session_handle : UInt64) -> Result[Unit, UInt32] {
  ignore(h_session_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn close_handle(h_client_handle : UInt64) -> Result[Unit, UInt32] {
  let st = wfd_close_handle(h_client_handle)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn close_handle(h_client_handle : UInt64) -> Result[Unit, UInt32] {
  ignore(h_client_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn close_session(h_session_handle : UInt64) -> Result[Unit, UInt32] {
  let st = wfd_close_session(h_session_handle)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn close_session(h_session_handle : UInt64) -> Result[Unit, UInt32] {
  ignore(h_session_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn open_handle(
  dw_client_version : UInt32,
  pdw_negotiated_version : Bytes,
  ph_client_handle : Bytes,
) -> Result[Unit, UInt32] {
  let st = wfd_open_handle(
    dw_client_version, pdw_negotiated_version, ph_client_handle,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn open_handle(
  dw_client_version : UInt32,
  pdw_negotiated_version : Bytes,
  ph_client_handle : Bytes,
) -> Result[Unit, UInt32] {
  ignore(dw_client_version)
  ignore(pdw_negotiated_version)
  ignore(ph_client_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn allocate_memory(dw_memory_size : UInt32) -> UInt64 {
  wlan_allocate_memory(dw_memory_size)
}

///|
#cfg(not(platform="windows"))
pub fn allocate_memory(dw_memory_size : UInt32) -> UInt64 {
  ignore(dw_memory_size)
  0UL
}

///|
#cfg(platform="windows")
pub fn try_wlan_close_handle(
  h_client_handle : UInt64,
  p_reserved : UInt64,
) -> Result[Unit, UInt32] {
  let st = wlan_close_handle(h_client_handle, p_reserved)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_wlan_close_handle(
  h_client_handle : UInt64,
  p_reserved : UInt64,
) -> Result[Unit, UInt32] {
  ignore(h_client_handle)
  ignore(p_reserved)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn delete_profile(
  h_client_handle : UInt64,
  p_interface_guid : Bytes,
  str_profile_name : UInt64,
  p_reserved : UInt64,
) -> Result[Unit, UInt32] {
  let st = wlan_delete_profile(
    h_client_handle, p_interface_guid, str_profile_name, p_reserved,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn delete_profile(
  h_client_handle : UInt64,
  p_interface_guid : Bytes,
  str_profile_name : UInt64,
  p_reserved : UInt64,
) -> Result[Unit, UInt32] {
  ignore(h_client_handle)
  ignore(p_interface_guid)
  ignore(str_profile_name)
  ignore(p_reserved)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn disconnect(
  h_client_handle : UInt64,
  p_interface_guid : Bytes,
  p_reserved : UInt64,
) -> Result[Unit, UInt32] {
  let st = wlan_disconnect(h_client_handle, p_interface_guid, p_reserved)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn disconnect(
  h_client_handle : UInt64,
  p_interface_guid : Bytes,
  p_reserved : UInt64,
) -> Result[Unit, UInt32] {
  ignore(h_client_handle)
  ignore(p_interface_guid)
  ignore(p_reserved)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn free_memory(p_memory : UInt64) -> Unit {
  wlan_free_memory(p_memory)
}

///|
#cfg(not(platform="windows"))
pub fn free_memory(p_memory : UInt64) -> Unit {
  ignore(p_memory)
  ()
}

///|
#cfg(platform="windows")
pub fn hosted_network_force_stop(
  h_client_handle : UInt64,
  p_fail_reason : UInt64,
  pv_reserved : UInt64,
) -> Result[Unit, UInt32] {
  let st = wlan_hosted_network_force_stop(
    h_client_handle, p_fail_reason, pv_reserved,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn hosted_network_force_stop(
  h_client_handle : UInt64,
  p_fail_reason : UInt64,
  pv_reserved : UInt64,
) -> Result[Unit, UInt32] {
  ignore(h_client_handle)
  ignore(p_fail_reason)
  ignore(pv_reserved)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_wlan_open_handle(
  dw_client_version : UInt32,
  p_reserved : UInt64,
  pdw_negotiated_version : Bytes,
  ph_client_handle : Bytes,
) -> Result[Unit, UInt32] {
  let st = wlan_open_handle(
    dw_client_version, p_reserved, pdw_negotiated_version, ph_client_handle,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_wlan_open_handle(
  dw_client_version : UInt32,
  p_reserved : UInt64,
  pdw_negotiated_version : Bytes,
  ph_client_handle : Bytes,
) -> Result[Unit, UInt32] {
  ignore(dw_client_version)
  ignore(p_reserved)
  ignore(pdw_negotiated_version)
  ignore(ph_client_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn reason_code_to_string(
  dw_reason_code : UInt32,
  dw_buffer_size : UInt32,
  p_string_buffer : UInt64,
  p_reserved : UInt64,
) -> Result[Unit, UInt32] {
  let st = wlan_reason_code_to_string(
    dw_reason_code, dw_buffer_size, p_string_buffer, p_reserved,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn reason_code_to_string(
  dw_reason_code : UInt32,
  dw_buffer_size : UInt32,
  p_string_buffer : UInt64,
  p_reserved : UInt64,
) -> Result[Unit, UInt32] {
  ignore(dw_reason_code)
  ignore(dw_buffer_size)
  ignore(p_string_buffer)
  ignore(p_reserved)
  Ok(())
}
