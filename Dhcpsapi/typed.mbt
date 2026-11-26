///|
/// Typed helpers over Dhcpsapi sys bindings.
/// DHCP server APIs: DWORD status (`0` = success).
#cfg(platform="windows")
pub fn add_server(
  flags : UInt32,
  id_info : UInt64,
  new_server : Bytes,
  callback_fn : UInt64,
  callback_data : UInt64,
) -> Result[Unit, UInt32] {
  let st = dhcp_add_server(
    flags, id_info, new_server, callback_fn, callback_data,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn add_server(
  flags : UInt32,
  id_info : UInt64,
  new_server : Bytes,
  callback_fn : UInt64,
  callback_data : UInt64,
) -> Result[Unit, UInt32] {
  ignore(flags)
  ignore(id_info)
  ignore(new_server)
  ignore(callback_fn)
  ignore(callback_data)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn create_subnet(
  server_ip_address : UInt64,
  subnet_address : UInt32,
  subnet_info : Bytes,
) -> Result[Unit, UInt32] {
  let st = dhcp_create_subnet(server_ip_address, subnet_address, subnet_info)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn create_subnet(
  server_ip_address : UInt64,
  subnet_address : UInt32,
  subnet_info : Bytes,
) -> Result[Unit, UInt32] {
  ignore(server_ip_address)
  ignore(subnet_address)
  ignore(subnet_info)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn delete_server(
  flags : UInt32,
  id_info : UInt64,
  new_server : Bytes,
  callback_fn : UInt64,
  callback_data : UInt64,
) -> Result[Unit, UInt32] {
  let st = dhcp_delete_server(
    flags, id_info, new_server, callback_fn, callback_data,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn delete_server(
  flags : UInt32,
  id_info : UInt64,
  new_server : Bytes,
  callback_fn : UInt64,
  callback_data : UInt64,
) -> Result[Unit, UInt32] {
  ignore(flags)
  ignore(id_info)
  ignore(new_server)
  ignore(callback_fn)
  ignore(callback_data)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn delete_subnet(
  server_ip_address : UInt64,
  subnet_address : UInt32,
  force_flag : Int32,
) -> Result[Unit, UInt32] {
  let st = dhcp_delete_subnet(server_ip_address, subnet_address, force_flag)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn delete_subnet(
  server_ip_address : UInt64,
  subnet_address : UInt32,
  force_flag : Int32,
) -> Result[Unit, UInt32] {
  ignore(server_ip_address)
  ignore(subnet_address)
  ignore(force_flag)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn enum_servers(
  flags : UInt32,
  id_info : UInt64,
  servers : Bytes,
  callback_fn : UInt64,
  callback_data : UInt64,
) -> Result[Unit, UInt32] {
  let st = dhcp_enum_servers(
    flags, id_info, servers, callback_fn, callback_data,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn enum_servers(
  flags : UInt32,
  id_info : UInt64,
  servers : Bytes,
  callback_fn : UInt64,
  callback_data : UInt64,
) -> Result[Unit, UInt32] {
  ignore(flags)
  ignore(id_info)
  ignore(servers)
  ignore(callback_fn)
  ignore(callback_data)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn enum_subnets(
  server_ip_address : UInt64,
  resume_handle : Bytes,
  preferred_maximum : UInt32,
  enum_info : Bytes,
  elements_read : Bytes,
  elements_total : Bytes,
) -> Result[Unit, UInt32] {
  let st = dhcp_enum_subnets(
    server_ip_address, resume_handle, preferred_maximum, enum_info, elements_read,
    elements_total,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn enum_subnets(
  server_ip_address : UInt64,
  resume_handle : Bytes,
  preferred_maximum : UInt32,
  enum_info : Bytes,
  elements_read : Bytes,
  elements_total : Bytes,
) -> Result[Unit, UInt32] {
  ignore(server_ip_address)
  ignore(resume_handle)
  ignore(preferred_maximum)
  ignore(enum_info)
  ignore(elements_read)
  ignore(elements_total)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_server_specific_strings(
  server_ip_address : UInt64,
  server_specific_strings : Bytes,
) -> Result[Unit, UInt32] {
  let st = dhcp_get_server_specific_strings(
    server_ip_address, server_specific_strings,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn get_server_specific_strings(
  server_ip_address : UInt64,
  server_specific_strings : Bytes,
) -> Result[Unit, UInt32] {
  ignore(server_ip_address)
  ignore(server_specific_strings)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_subnet_info(
  server_ip_address : UInt64,
  subnet_address : UInt32,
  subnet_info : Bytes,
) -> Result[Unit, UInt32] {
  let st = dhcp_get_subnet_info(server_ip_address, subnet_address, subnet_info)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn get_subnet_info(
  server_ip_address : UInt64,
  subnet_address : UInt32,
  subnet_info : Bytes,
) -> Result[Unit, UInt32] {
  ignore(server_ip_address)
  ignore(subnet_address)
  ignore(subnet_info)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_version(
  server_ip_address : UInt64,
  major_version : Bytes,
  minor_version : Bytes,
) -> Result[Unit, UInt32] {
  let st = dhcp_get_version(server_ip_address, major_version, minor_version)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn get_version(
  server_ip_address : UInt64,
  major_version : Bytes,
  minor_version : Bytes,
) -> Result[Unit, UInt32] {
  ignore(server_ip_address)
  ignore(major_version)
  ignore(minor_version)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn rpc_free_memory(buffer_pointer : UInt64) -> Unit {
  dhcp_rpc_free_memory(buffer_pointer)
}

///|
#cfg(not(platform="windows"))
pub fn rpc_free_memory(buffer_pointer : UInt64) -> Unit {
  ignore(buffer_pointer)
}

///|
#cfg(platform="windows")
pub fn server_redo_authorization(
  server_ip_addr : UInt64,
  dw_reserved : UInt32,
) -> Result[Unit, UInt32] {
  let st = dhcp_server_redo_authorization(server_ip_addr, dw_reserved)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn server_redo_authorization(
  server_ip_addr : UInt64,
  dw_reserved : UInt32,
) -> Result[Unit, UInt32] {
  ignore(server_ip_addr)
  ignore(dw_reserved)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn set_subnet_info(
  server_ip_address : UInt64,
  subnet_address : UInt32,
  subnet_info : Bytes,
) -> Result[Unit, UInt32] {
  let st = dhcp_set_subnet_info(server_ip_address, subnet_address, subnet_info)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn set_subnet_info(
  server_ip_address : UInt64,
  subnet_address : UInt32,
  subnet_info : Bytes,
) -> Result[Unit, UInt32] {
  ignore(server_ip_address)
  ignore(subnet_address)
  ignore(subnet_info)
  Ok(())
}

///|
/// Deepen additions
#cfg(platform="windows")
pub fn ds_init() -> Result[Unit, UInt32] {
  let st = dhcp_ds_init()
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn ds_init() -> Result[Unit, UInt32] {
  Ok(())
}

///|
#cfg(platform="windows")
pub fn ds_cleanup() -> Result[Unit, UInt32] {
  dhcp_ds_cleanup()
  Ok(())
}

///|
#cfg(not(platform="windows"))
pub fn ds_cleanup() -> Result[Unit, UInt32] {
  Ok(())
}

///|
#cfg(platform="windows")
pub fn enum_subnet_clients(
  server_ip_address : UInt64,
  subnet_address : UInt32,
  resume_handle : Bytes,
  preferred_maximum : UInt32,
  client_info : Bytes,
  clients_read : Bytes,
  clients_total : Bytes,
) -> Result[Unit, UInt32] {
  let st = dhcp_enum_subnet_clients(
    server_ip_address, subnet_address, resume_handle, preferred_maximum, client_info,
    clients_read, clients_total,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn enum_subnet_clients(
  server_ip_address : UInt64,
  subnet_address : UInt32,
  resume_handle : Bytes,
  preferred_maximum : UInt32,
  client_info : Bytes,
  clients_read : Bytes,
  clients_total : Bytes,
) -> Result[Unit, UInt32] {
  ignore(server_ip_address)
  ignore(subnet_address)
  ignore(resume_handle)
  ignore(preferred_maximum)
  ignore(client_info)
  ignore(clients_read)
  ignore(clients_total)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_client_info(
  server_ip_address : UInt64,
  search_info : Bytes,
  client_info : Bytes,
) -> Result[Unit, UInt32] {
  let st = dhcp_get_client_info(server_ip_address, search_info, client_info)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn get_client_info(
  server_ip_address : UInt64,
  search_info : Bytes,
  client_info : Bytes,
) -> Result[Unit, UInt32] {
  ignore(server_ip_address)
  ignore(search_info)
  ignore(client_info)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn delete_client_info(
  server_ip_address : UInt64,
  client_info : Bytes,
) -> Result[Unit, UInt32] {
  let st = dhcp_delete_client_info(server_ip_address, client_info)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn delete_client_info(
  server_ip_address : UInt64,
  client_info : Bytes,
) -> Result[Unit, UInt32] {
  ignore(server_ip_address)
  ignore(client_info)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn create_client_info(
  server_ip_address : UInt64,
  client_info : Bytes,
) -> Result[Unit, UInt32] {
  let st = dhcp_create_client_info(server_ip_address, client_info)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn create_client_info(
  server_ip_address : UInt64,
  client_info : Bytes,
) -> Result[Unit, UInt32] {
  ignore(server_ip_address)
  ignore(client_info)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn create_subnet_v6(
  server_ip_address : UInt64,
  subnet_address : Bytes,
  subnet_info : Bytes,
) -> Result[Unit, UInt32] {
  let st = dhcp_create_subnet_v6(server_ip_address, subnet_address, subnet_info)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn create_subnet_v6(
  server_ip_address : UInt64,
  subnet_address : Bytes,
  subnet_info : Bytes,
) -> Result[Unit, UInt32] {
  ignore(server_ip_address)
  ignore(subnet_address)
  ignore(subnet_info)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn delete_subnet_v6(
  server_ip_address : UInt64,
  subnet_address : Bytes,
  force_flag : Int32,
) -> Result[Unit, UInt32] {
  let st = dhcp_delete_subnet_v6(server_ip_address, subnet_address, force_flag)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn delete_subnet_v6(
  server_ip_address : UInt64,
  subnet_address : Bytes,
  force_flag : Int32,
) -> Result[Unit, UInt32] {
  ignore(server_ip_address)
  ignore(subnet_address)
  ignore(force_flag)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_option_value(
  server_ip_address : UInt64,
  option_id : UInt32,
  scope_info : Bytes,
  option_value : Bytes,
) -> Result[Unit, UInt32] {
  let st = dhcp_get_option_value(
    server_ip_address, option_id, scope_info, option_value,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn get_option_value(
  server_ip_address : UInt64,
  option_id : UInt32,
  scope_info : Bytes,
  option_value : Bytes,
) -> Result[Unit, UInt32] {
  ignore(server_ip_address)
  ignore(option_id)
  ignore(scope_info)
  ignore(option_value)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn set_option_value(
  server_ip_address : UInt64,
  option_id : UInt32,
  scope_info : Bytes,
  option_value : Bytes,
) -> Result[Unit, UInt32] {
  let st = dhcp_set_option_value(
    server_ip_address, option_id, scope_info, option_value,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn set_option_value(
  server_ip_address : UInt64,
  option_id : UInt32,
  scope_info : Bytes,
  option_value : Bytes,
) -> Result[Unit, UInt32] {
  ignore(server_ip_address)
  ignore(option_id)
  ignore(scope_info)
  ignore(option_value)
  Ok(())
}
