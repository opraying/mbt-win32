///|
/// Typed helpers over Traffic sys bindings.
/// DWORD status (`0` = success) → `Result[Unit, UInt32]`.
#cfg(platform="windows")
pub fn add_filter(
  flow_handle : UInt64,
  p_generic_filter : Bytes,
  p_filter_handle : Bytes,
) -> Result[Unit, UInt32] {
  let st = tc_add_filter(flow_handle, p_generic_filter, p_filter_handle)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn add_filter(
  flow_handle : UInt64,
  p_generic_filter : Bytes,
  p_filter_handle : Bytes,
) -> Result[Unit, UInt32] {
  ignore(flow_handle)
  ignore(p_generic_filter)
  ignore(p_filter_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn add_flow(
  ifc_handle : UInt64,
  cl_flow_ctx : UInt64,
  flags : UInt32,
  p_generic_flow : Bytes,
  p_flow_handle : Bytes,
) -> Result[Unit, UInt32] {
  let st = tc_add_flow(
    ifc_handle, cl_flow_ctx, flags, p_generic_flow, p_flow_handle,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn add_flow(
  ifc_handle : UInt64,
  cl_flow_ctx : UInt64,
  flags : UInt32,
  p_generic_flow : Bytes,
  p_flow_handle : Bytes,
) -> Result[Unit, UInt32] {
  ignore(ifc_handle)
  ignore(cl_flow_ctx)
  ignore(flags)
  ignore(p_generic_flow)
  ignore(p_flow_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn close_interface(ifc_handle : UInt64) -> Result[Unit, UInt32] {
  let st = tc_close_interface(ifc_handle)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn close_interface(ifc_handle : UInt64) -> Result[Unit, UInt32] {
  ignore(ifc_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn delete_filter(filter_handle : UInt64) -> Result[Unit, UInt32] {
  let st = tc_delete_filter(filter_handle)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn delete_filter(filter_handle : UInt64) -> Result[Unit, UInt32] {
  ignore(filter_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn delete_flow(flow_handle : UInt64) -> Result[Unit, UInt32] {
  let st = tc_delete_flow(flow_handle)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn delete_flow(flow_handle : UInt64) -> Result[Unit, UInt32] {
  ignore(flow_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn deregister_client(client_handle : UInt64) -> Result[Unit, UInt32] {
  let st = tc_deregister_client(client_handle)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn deregister_client(client_handle : UInt64) -> Result[Unit, UInt32] {
  ignore(client_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn enumerate_flows(
  ifc_handle : UInt64,
  p_enum_handle : Bytes,
  p_flow_count : Bytes,
  p_buf_size : Bytes,
  buffer : Bytes,
) -> Result[Unit, UInt32] {
  let st = tc_enumerate_flows(
    ifc_handle, p_enum_handle, p_flow_count, p_buf_size, buffer,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn enumerate_flows(
  ifc_handle : UInt64,
  p_enum_handle : Bytes,
  p_flow_count : Bytes,
  p_buf_size : Bytes,
  buffer : Bytes,
) -> Result[Unit, UInt32] {
  ignore(ifc_handle)
  ignore(p_enum_handle)
  ignore(p_flow_count)
  ignore(p_buf_size)
  ignore(buffer)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn enumerate_interfaces(
  client_handle : UInt64,
  p_buffer_size : Bytes,
  interface_buffer : Bytes,
) -> Result[Unit, UInt32] {
  let st = tc_enumerate_interfaces(
    client_handle, p_buffer_size, interface_buffer,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn enumerate_interfaces(
  client_handle : UInt64,
  p_buffer_size : Bytes,
  interface_buffer : Bytes,
) -> Result[Unit, UInt32] {
  ignore(client_handle)
  ignore(p_buffer_size)
  ignore(interface_buffer)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_flow_name_w(
  flow_handle : UInt64,
  str_size : UInt32,
  p_flow_name : UInt64,
) -> Result[Unit, UInt32] {
  let st = tc_get_flow_name_w(flow_handle, str_size, p_flow_name)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn get_flow_name_w(
  flow_handle : UInt64,
  str_size : UInt32,
  p_flow_name : UInt64,
) -> Result[Unit, UInt32] {
  ignore(flow_handle)
  ignore(str_size)
  ignore(p_flow_name)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn modify_flow(
  flow_handle : UInt64,
  p_generic_flow : Bytes,
) -> Result[Unit, UInt32] {
  let st = tc_modify_flow(flow_handle, p_generic_flow)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn modify_flow(
  flow_handle : UInt64,
  p_generic_flow : Bytes,
) -> Result[Unit, UInt32] {
  ignore(flow_handle)
  ignore(p_generic_flow)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn open_interface_w(
  p_interface_name : UInt64,
  client_handle : UInt64,
  cl_ifc_ctx : UInt64,
  p_ifc_handle : Bytes,
) -> Result[Unit, UInt32] {
  let st = tc_open_interface_w(
    p_interface_name, client_handle, cl_ifc_ctx, p_ifc_handle,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn open_interface_w(
  p_interface_name : UInt64,
  client_handle : UInt64,
  cl_ifc_ctx : UInt64,
  p_ifc_handle : Bytes,
) -> Result[Unit, UInt32] {
  ignore(p_interface_name)
  ignore(client_handle)
  ignore(cl_ifc_ctx)
  ignore(p_ifc_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn register_client(
  tci_version : UInt32,
  cl_reg_ctx : UInt64,
  client_handler_list : Bytes,
  p_client_handle : Bytes,
) -> Result[Unit, UInt32] {
  let st = tc_register_client(
    tci_version, cl_reg_ctx, client_handler_list, p_client_handle,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn register_client(
  tci_version : UInt32,
  cl_reg_ctx : UInt64,
  client_handler_list : Bytes,
  p_client_handle : Bytes,
) -> Result[Unit, UInt32] {
  ignore(tci_version)
  ignore(cl_reg_ctx)
  ignore(client_handler_list)
  ignore(p_client_handle)
  Ok(())
}
