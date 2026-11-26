///|
/// Typed helpers over Ntdsapi sys bindings.
/// WIN32_ERROR (`0` = success) → `Result[Unit, UInt32]`.
#cfg(platform="windows")
pub fn bind_w(
  domain_controller_name : UInt64,
  dns_domain_name : UInt64,
  ph_ds : Bytes,
) -> Result[Unit, UInt32] {
  let st = ds_bind_w(domain_controller_name, dns_domain_name, ph_ds)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn bind_w(
  domain_controller_name : UInt64,
  dns_domain_name : UInt64,
  ph_ds : Bytes,
) -> Result[Unit, UInt32] {
  ignore(domain_controller_name)
  ignore(dns_domain_name)
  ignore(ph_ds)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn bind_with_spn_ex_w(
  domain_controller_name : UInt64,
  dns_domain_name : UInt64,
  auth_identity : UInt64,
  service_principal_name : UInt64,
  bind_flags : UInt32,
  ph_ds : Bytes,
) -> Result[Unit, UInt32] {
  let st = ds_bind_with_spn_ex_w(
    domain_controller_name, dns_domain_name, auth_identity, service_principal_name,
    bind_flags, ph_ds,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn bind_with_spn_ex_w(
  domain_controller_name : UInt64,
  dns_domain_name : UInt64,
  auth_identity : UInt64,
  service_principal_name : UInt64,
  bind_flags : UInt32,
  ph_ds : Bytes,
) -> Result[Unit, UInt32] {
  ignore(domain_controller_name)
  ignore(dns_domain_name)
  ignore(auth_identity)
  ignore(service_principal_name)
  ignore(bind_flags)
  ignore(ph_ds)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn bind_with_spn_w(
  domain_controller_name : UInt64,
  dns_domain_name : UInt64,
  auth_identity : UInt64,
  service_principal_name : UInt64,
  ph_ds : Bytes,
) -> Result[Unit, UInt32] {
  let st = ds_bind_with_spn_w(
    domain_controller_name, dns_domain_name, auth_identity, service_principal_name,
    ph_ds,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn bind_with_spn_w(
  domain_controller_name : UInt64,
  dns_domain_name : UInt64,
  auth_identity : UInt64,
  service_principal_name : UInt64,
  ph_ds : Bytes,
) -> Result[Unit, UInt32] {
  ignore(domain_controller_name)
  ignore(dns_domain_name)
  ignore(auth_identity)
  ignore(service_principal_name)
  ignore(ph_ds)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn binding_set_timeout(
  h_ds : UInt64,
  c_timeout_secs : UInt32,
) -> Result[Unit, UInt32] {
  let st = ds_binding_set_timeout(h_ds, c_timeout_secs)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn binding_set_timeout(
  h_ds : UInt64,
  c_timeout_secs : UInt32,
) -> Result[Unit, UInt32] {
  ignore(h_ds)
  ignore(c_timeout_secs)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn crack_names_w(
  h_ds : UInt64,
  flags : Int32,
  format_offered : Int32,
  format_desired : Int32,
  c_names : UInt32,
  rp_names : Bytes,
  pp_result : Bytes,
) -> Result[Unit, UInt32] {
  let st = ds_crack_names_w(
    h_ds, flags, format_offered, format_desired, c_names, rp_names, pp_result,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn crack_names_w(
  h_ds : UInt64,
  flags : Int32,
  format_offered : Int32,
  format_desired : Int32,
  c_names : UInt32,
  rp_names : Bytes,
  pp_result : Bytes,
) -> Result[Unit, UInt32] {
  ignore(h_ds)
  ignore(flags)
  ignore(format_offered)
  ignore(format_desired)
  ignore(c_names)
  ignore(rp_names)
  ignore(pp_result)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn free_domain_controller_info_w(
  info_level : UInt32,
  c_info : UInt32,
  p_info : UInt64,
) -> Unit {
  ds_free_domain_controller_info_w(info_level, c_info, p_info)
}

///|
#cfg(not(platform="windows"))
pub fn free_domain_controller_info_w(
  info_level : UInt32,
  c_info : UInt32,
  p_info : UInt64,
) -> Unit {
  ignore(info_level)
  ignore(c_info)
  ignore(p_info)
  ()
}

///|
#cfg(platform="windows")
pub fn free_name_result_w(p_result : Bytes) -> Unit {
  ds_free_name_result_w(p_result)
}

///|
#cfg(not(platform="windows"))
pub fn free_name_result_w(p_result : Bytes) -> Unit {
  ignore(p_result)
  ()
}

///|
#cfg(platform="windows")
pub fn free_schema_guid_map_w(p_guid_map : Bytes) -> Unit {
  ds_free_schema_guid_map_w(p_guid_map)
}

///|
#cfg(not(platform="windows"))
pub fn free_schema_guid_map_w(p_guid_map : Bytes) -> Unit {
  ignore(p_guid_map)
  ()
}

///|
#cfg(platform="windows")
pub fn get_domain_controller_info_w(
  h_ds : UInt64,
  domain_name : UInt64,
  info_level : UInt32,
  pc_out : Bytes,
  pp_info : Bytes,
) -> Result[Unit, UInt32] {
  let st = ds_get_domain_controller_info_w(
    h_ds, domain_name, info_level, pc_out, pp_info,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn get_domain_controller_info_w(
  h_ds : UInt64,
  domain_name : UInt64,
  info_level : UInt32,
  pc_out : Bytes,
  pp_info : Bytes,
) -> Result[Unit, UInt32] {
  ignore(h_ds)
  ignore(domain_name)
  ignore(info_level)
  ignore(pc_out)
  ignore(pp_info)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn list_domains_in_site_w(
  h_ds : UInt64,
  site : UInt64,
  pp_domains : Bytes,
) -> Result[Unit, UInt32] {
  let st = ds_list_domains_in_site_w(h_ds, site, pp_domains)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn list_domains_in_site_w(
  h_ds : UInt64,
  site : UInt64,
  pp_domains : Bytes,
) -> Result[Unit, UInt32] {
  ignore(h_ds)
  ignore(site)
  ignore(pp_domains)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn list_servers_in_site_w(
  h_ds : UInt64,
  site : UInt64,
  pp_servers : Bytes,
) -> Result[Unit, UInt32] {
  let st = ds_list_servers_in_site_w(h_ds, site, pp_servers)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn list_servers_in_site_w(
  h_ds : UInt64,
  site : UInt64,
  pp_servers : Bytes,
) -> Result[Unit, UInt32] {
  ignore(h_ds)
  ignore(site)
  ignore(pp_servers)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn list_sites_w(h_ds : UInt64, pp_sites : Bytes) -> Result[Unit, UInt32] {
  let st = ds_list_sites_w(h_ds, pp_sites)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn list_sites_w(h_ds : UInt64, pp_sites : Bytes) -> Result[Unit, UInt32] {
  ignore(h_ds)
  ignore(pp_sites)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn map_schema_guids_w(
  h_ds : UInt64,
  c_guids : UInt32,
  r_guids : Bytes,
  pp_guid_map : Bytes,
) -> Result[Unit, UInt32] {
  let st = ds_map_schema_guids_w(h_ds, c_guids, r_guids, pp_guid_map)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn map_schema_guids_w(
  h_ds : UInt64,
  c_guids : UInt32,
  r_guids : Bytes,
  pp_guid_map : Bytes,
) -> Result[Unit, UInt32] {
  ignore(h_ds)
  ignore(c_guids)
  ignore(r_guids)
  ignore(pp_guid_map)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn un_bind_w(ph_ds : Bytes) -> Result[Unit, UInt32] {
  let st = ds_un_bind_w(ph_ds)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn un_bind_w(ph_ds : Bytes) -> Result[Unit, UInt32] {
  ignore(ph_ds)
  Ok(())
}
