///|
/// Typed helpers over Dsgetdc sys bindings.
/// WIN32_ERROR (`0` = success); wide names via `wide_cstr_ptr`.
#cfg(platform="windows")
#deprecated("use `ds_deregister_dns_host_records`")
pub fn deregister_dns_host_records_w(
  server_name_w_z : Bytes,
  dns_domain_name_w_z : Bytes,
  domain_guid : UInt64,
  dsa_guid : UInt64,
  dns_host_name_w_z : Bytes,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(server_name_w_z)
  defer @Win32Runtime.keep_alive(dns_domain_name_w_z)
  defer @Win32Runtime.keep_alive(dns_host_name_w_z)
  let st = ds_deregister_dns_host_records_w(
    @Win32Runtime.wide_cstr_ptr(server_name_w_z),
    @Win32Runtime.wide_cstr_ptr(dns_domain_name_w_z),
    domain_guid,
    dsa_guid,
    @Win32Runtime.wide_cstr_ptr(dns_host_name_w_z),
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `ds_deregister_dns_host_records`")
pub fn deregister_dns_host_records_w(
  server_name_w_z : Bytes,
  dns_domain_name_w_z : Bytes,
  domain_guid : UInt64,
  dsa_guid : UInt64,
  dns_host_name_w_z : Bytes,
) -> Result[Unit, UInt32] {
  ignore(server_name_w_z)
  ignore(dns_domain_name_w_z)
  ignore(domain_guid)
  ignore(dsa_guid)
  ignore(dns_host_name_w_z)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `ds_enumerate_domain_trusts`")
pub fn enumerate_domain_trusts_w(
  server_name_w_z : Bytes,
  flags : UInt32,
  domains : Bytes,
  domain_count : Bytes,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(server_name_w_z)
  let st = ds_enumerate_domain_trusts_w(
    @Win32Runtime.wide_cstr_ptr(server_name_w_z),
    flags,
    domains,
    domain_count,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `ds_enumerate_domain_trusts`")
pub fn enumerate_domain_trusts_w(
  server_name_w_z : Bytes,
  flags : UInt32,
  domains : Bytes,
  domain_count : Bytes,
) -> Result[Unit, UInt32] {
  ignore(server_name_w_z)
  ignore(flags)
  ignore(domains)
  ignore(domain_count)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_dc_close_w(get_dc_context_handle : UInt64) -> Unit {
  ds_get_dc_close_w(get_dc_context_handle)
}

///|
#cfg(not(platform="windows"))
pub fn get_dc_close_w(get_dc_context_handle : UInt64) -> Unit {
  ignore(get_dc_context_handle)
}

///|
#cfg(platform="windows")
#deprecated("use `ds_get_dc_name`")
pub fn get_dc_name_w(
  computer_name_w_z : Bytes,
  domain_name_w_z : Bytes,
  domain_guid : UInt64,
  site_name_w_z : Bytes,
  flags : UInt32,
  domain_controller_info : Bytes,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(computer_name_w_z)
  defer @Win32Runtime.keep_alive(domain_name_w_z)
  defer @Win32Runtime.keep_alive(site_name_w_z)
  let st = ds_get_dc_name_w(
    @Win32Runtime.wide_cstr_ptr(computer_name_w_z),
    @Win32Runtime.wide_cstr_ptr(domain_name_w_z),
    domain_guid,
    @Win32Runtime.wide_cstr_ptr(site_name_w_z),
    flags,
    domain_controller_info,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `ds_get_dc_name`")
pub fn get_dc_name_w(
  computer_name_w_z : Bytes,
  domain_name_w_z : Bytes,
  domain_guid : UInt64,
  site_name_w_z : Bytes,
  flags : UInt32,
  domain_controller_info : Bytes,
) -> Result[Unit, UInt32] {
  ignore(computer_name_w_z)
  ignore(domain_name_w_z)
  ignore(domain_guid)
  ignore(site_name_w_z)
  ignore(flags)
  ignore(domain_controller_info)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_dc_next_w(
  get_dc_context_handle : UInt64,
  sock_address_count : UInt64,
  sock_addresses : UInt64,
  dns_host_name : UInt64,
) -> Result[Unit, UInt32] {
  let st = ds_get_dc_next_w(
    get_dc_context_handle, sock_address_count, sock_addresses, dns_host_name,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn get_dc_next_w(
  get_dc_context_handle : UInt64,
  sock_address_count : UInt64,
  sock_addresses : UInt64,
  dns_host_name : UInt64,
) -> Result[Unit, UInt32] {
  ignore(get_dc_context_handle)
  ignore(sock_address_count)
  ignore(sock_addresses)
  ignore(dns_host_name)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `ds_get_dc_open`")
pub fn get_dc_open_w(
  dns_name_w_z : Bytes,
  option_flags : UInt32,
  site_name_w_z : Bytes,
  domain_guid : UInt64,
  dns_forest_name_w_z : Bytes,
  dc_flags : UInt32,
  ret_get_dc_context : Bytes,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(dns_name_w_z)
  defer @Win32Runtime.keep_alive(site_name_w_z)
  defer @Win32Runtime.keep_alive(dns_forest_name_w_z)
  let st = ds_get_dc_open_w(
    @Win32Runtime.wide_cstr_ptr(dns_name_w_z),
    option_flags,
    @Win32Runtime.wide_cstr_ptr(site_name_w_z),
    domain_guid,
    @Win32Runtime.wide_cstr_ptr(dns_forest_name_w_z),
    dc_flags,
    ret_get_dc_context,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `ds_get_dc_open`")
pub fn get_dc_open_w(
  dns_name_w_z : Bytes,
  option_flags : UInt32,
  site_name_w_z : Bytes,
  domain_guid : UInt64,
  dns_forest_name_w_z : Bytes,
  dc_flags : UInt32,
  ret_get_dc_context : Bytes,
) -> Result[Unit, UInt32] {
  ignore(dns_name_w_z)
  ignore(option_flags)
  ignore(site_name_w_z)
  ignore(domain_guid)
  ignore(dns_forest_name_w_z)
  ignore(dc_flags)
  ignore(ret_get_dc_context)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `ds_get_dc_site_coverage`")
pub fn get_dc_site_coverage_w(
  server_name_w_z : Bytes,
  entry_count : Bytes,
  site_names : Bytes,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(server_name_w_z)
  let st = ds_get_dc_site_coverage_w(
    @Win32Runtime.wide_cstr_ptr(server_name_w_z),
    entry_count,
    site_names,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `ds_get_dc_site_coverage`")
pub fn get_dc_site_coverage_w(
  server_name_w_z : Bytes,
  entry_count : Bytes,
  site_names : Bytes,
) -> Result[Unit, UInt32] {
  ignore(server_name_w_z)
  ignore(entry_count)
  ignore(site_names)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `ds_get_site_name`")
pub fn get_site_name_w(
  computer_name_w_z : Bytes,
  site_name : Bytes,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(computer_name_w_z)
  let st = ds_get_site_name_w(
    @Win32Runtime.wide_cstr_ptr(computer_name_w_z),
    site_name,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `ds_get_site_name`")
pub fn get_site_name_w(
  computer_name_w_z : Bytes,
  site_name : Bytes,
) -> Result[Unit, UInt32] {
  ignore(computer_name_w_z)
  ignore(site_name)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `ds_validate_subnet_name`")
pub fn validate_subnet_name_w(subnet_name_w_z : Bytes) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(subnet_name_w_z)
  let st = ds_validate_subnet_name_w(
    @Win32Runtime.wide_cstr_ptr(subnet_name_w_z),
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `ds_validate_subnet_name`")
pub fn validate_subnet_name_w(subnet_name_w_z : Bytes) -> Result[Unit, UInt32] {
  ignore(subnet_name_w_z)
  Ok(())
}
