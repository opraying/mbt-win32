///|
/// Typed helpers over Dsparse sys bindings.
/// Typed `Result` wrappers over sys bindings.
#cfg(platform="windows")
pub fn try_ds_crack_spn2w(
  psz_spn : Bytes,
  c_spn : UInt32,
  pc_service_class : UInt64,
  service_class : Bytes,
  pc_service_name : UInt64,
  service_name : Bytes,
  pc_instance_name : UInt64,
  instance_name : Bytes,
  p_instance_port : UInt64,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(psz_spn)
  defer @Win32Runtime.keep_alive(service_class)
  defer @Win32Runtime.keep_alive(service_name)
  defer @Win32Runtime.keep_alive(instance_name)
  let st = ds_crack_spn2w(
    @Win32Runtime.wide_cstr_ptr(psz_spn),
    c_spn,
    pc_service_class,
    @Win32Runtime.wide_cstr_ptr(service_class),
    pc_service_name,
    @Win32Runtime.wide_cstr_ptr(service_name),
    pc_instance_name,
    @Win32Runtime.wide_cstr_ptr(instance_name),
    p_instance_port,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_ds_crack_spn2w(
  psz_spn : Bytes,
  c_spn : UInt32,
  pc_service_class : UInt64,
  service_class : Bytes,
  pc_service_name : UInt64,
  service_name : Bytes,
  pc_instance_name : UInt64,
  instance_name : Bytes,
  p_instance_port : UInt64,
) -> Result[Unit, UInt32] {
  ignore(psz_spn)
  ignore(c_spn)
  ignore(pc_service_class)
  ignore(service_class)
  ignore(pc_service_name)
  ignore(service_name)
  ignore(pc_instance_name)
  ignore(instance_name)
  ignore(p_instance_port)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_ds_crack_spn3w(
  psz_spn : Bytes,
  c_spn : UInt32,
  pc_host_name : Bytes,
  host_name : Bytes,
  pc_instance_name : Bytes,
  instance_name : Bytes,
  p_port_number : UInt64,
  pc_domain_name : Bytes,
  domain_name : Bytes,
  pc_realm_name : Bytes,
  realm_name : Bytes,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(psz_spn)
  defer @Win32Runtime.keep_alive(host_name)
  defer @Win32Runtime.keep_alive(instance_name)
  defer @Win32Runtime.keep_alive(domain_name)
  defer @Win32Runtime.keep_alive(realm_name)
  let st = ds_crack_spn3w(
    @Win32Runtime.wide_cstr_ptr(psz_spn),
    c_spn,
    pc_host_name,
    @Win32Runtime.wide_cstr_ptr(host_name),
    pc_instance_name,
    @Win32Runtime.wide_cstr_ptr(instance_name),
    p_port_number,
    pc_domain_name,
    @Win32Runtime.wide_cstr_ptr(domain_name),
    pc_realm_name,
    @Win32Runtime.wide_cstr_ptr(realm_name),
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_ds_crack_spn3w(
  psz_spn : Bytes,
  c_spn : UInt32,
  pc_host_name : Bytes,
  host_name : Bytes,
  pc_instance_name : Bytes,
  instance_name : Bytes,
  p_port_number : UInt64,
  pc_domain_name : Bytes,
  domain_name : Bytes,
  pc_realm_name : Bytes,
  realm_name : Bytes,
) -> Result[Unit, UInt32] {
  ignore(psz_spn)
  ignore(c_spn)
  ignore(pc_host_name)
  ignore(host_name)
  ignore(pc_instance_name)
  ignore(instance_name)
  ignore(p_port_number)
  ignore(pc_domain_name)
  ignore(domain_name)
  ignore(pc_realm_name)
  ignore(realm_name)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_ds_crack_spn4w(
  psz_spn : Bytes,
  c_spn : UInt32,
  pc_host_name : Bytes,
  host_name : Bytes,
  pc_instance_name : Bytes,
  instance_name : Bytes,
  pc_port_name : Bytes,
  port_name : Bytes,
  pc_domain_name : Bytes,
  domain_name : Bytes,
  pc_realm_name : Bytes,
  realm_name : Bytes,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(psz_spn)
  defer @Win32Runtime.keep_alive(host_name)
  defer @Win32Runtime.keep_alive(instance_name)
  defer @Win32Runtime.keep_alive(port_name)
  defer @Win32Runtime.keep_alive(domain_name)
  defer @Win32Runtime.keep_alive(realm_name)
  let st = ds_crack_spn4w(
    @Win32Runtime.wide_cstr_ptr(psz_spn),
    c_spn,
    pc_host_name,
    @Win32Runtime.wide_cstr_ptr(host_name),
    pc_instance_name,
    @Win32Runtime.wide_cstr_ptr(instance_name),
    pc_port_name,
    @Win32Runtime.wide_cstr_ptr(port_name),
    pc_domain_name,
    @Win32Runtime.wide_cstr_ptr(domain_name),
    pc_realm_name,
    @Win32Runtime.wide_cstr_ptr(realm_name),
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_ds_crack_spn4w(
  psz_spn : Bytes,
  c_spn : UInt32,
  pc_host_name : Bytes,
  host_name : Bytes,
  pc_instance_name : Bytes,
  instance_name : Bytes,
  pc_port_name : Bytes,
  port_name : Bytes,
  pc_domain_name : Bytes,
  domain_name : Bytes,
  pc_realm_name : Bytes,
  realm_name : Bytes,
) -> Result[Unit, UInt32] {
  ignore(psz_spn)
  ignore(c_spn)
  ignore(pc_host_name)
  ignore(host_name)
  ignore(pc_instance_name)
  ignore(instance_name)
  ignore(pc_port_name)
  ignore(port_name)
  ignore(pc_domain_name)
  ignore(domain_name)
  ignore(pc_realm_name)
  ignore(realm_name)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_ds_crack_spn_w(
  psz_spn : Bytes,
  pc_service_class : UInt64,
  service_class : Bytes,
  pc_service_name : UInt64,
  service_name : Bytes,
  pc_instance_name : UInt64,
  instance_name : Bytes,
  p_instance_port : UInt64,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(psz_spn)
  defer @Win32Runtime.keep_alive(service_class)
  defer @Win32Runtime.keep_alive(service_name)
  defer @Win32Runtime.keep_alive(instance_name)
  let st = ds_crack_spn_w(
    @Win32Runtime.wide_cstr_ptr(psz_spn),
    pc_service_class,
    @Win32Runtime.wide_cstr_ptr(service_class),
    pc_service_name,
    @Win32Runtime.wide_cstr_ptr(service_name),
    pc_instance_name,
    @Win32Runtime.wide_cstr_ptr(instance_name),
    p_instance_port,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_ds_crack_spn_w(
  psz_spn : Bytes,
  pc_service_class : UInt64,
  service_class : Bytes,
  pc_service_name : UInt64,
  service_name : Bytes,
  pc_instance_name : UInt64,
  instance_name : Bytes,
  p_instance_port : UInt64,
) -> Result[Unit, UInt32] {
  ignore(psz_spn)
  ignore(pc_service_class)
  ignore(service_class)
  ignore(pc_service_name)
  ignore(service_name)
  ignore(pc_instance_name)
  ignore(instance_name)
  ignore(p_instance_port)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `ds_crack_unquoted_mangled_rdn`")
pub fn try_ds_crack_unquoted_mangled_rdn_w(
  psz_rdn : Bytes,
  cch_rdn : UInt32,
  p_guid : UInt64,
  pe_ds_mangle_for : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(psz_rdn)
  @Win32Runtime.result_from_bool(
    ds_crack_unquoted_mangled_rdn_w(
      @Win32Runtime.wide_cstr_ptr(psz_rdn),
      cch_rdn,
      p_guid,
      pe_ds_mangle_for,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `ds_crack_unquoted_mangled_rdn`")
pub fn try_ds_crack_unquoted_mangled_rdn_w(
  psz_rdn : Bytes,
  cch_rdn : UInt32,
  p_guid : UInt64,
  pe_ds_mangle_for : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(psz_rdn)
  ignore(cch_rdn)
  ignore(p_guid)
  ignore(pe_ds_mangle_for)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_ds_get_rdn_w(
  pp_dn : Bytes,
  pc_dn : Bytes,
  pp_key : Bytes,
  pc_key : Bytes,
  pp_val : Bytes,
  pc_val : Bytes,
) -> Result[Unit, UInt32] {
  let st = ds_get_rdn_w(pp_dn, pc_dn, pp_key, pc_key, pp_val, pc_val)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_ds_get_rdn_w(
  pp_dn : Bytes,
  pc_dn : Bytes,
  pp_key : Bytes,
  pc_key : Bytes,
  pp_val : Bytes,
  pc_val : Bytes,
) -> Result[Unit, UInt32] {
  ignore(pp_dn)
  ignore(pc_dn)
  ignore(pp_key)
  ignore(pc_key)
  ignore(pp_val)
  ignore(pc_val)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_ds_is_mangled_dn_w(psz_dn : Bytes, e_ds_mangle_for : Int32) -> Bool {
  defer @Win32Runtime.keep_alive(psz_dn)
  @Win32Runtime.bool_from_win32(
    ds_is_mangled_dn_w(@Win32Runtime.wide_cstr_ptr(psz_dn), e_ds_mangle_for),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_ds_is_mangled_dn_w(psz_dn : Bytes, e_ds_mangle_for : Int32) -> Bool {
  ignore(psz_dn)
  ignore(e_ds_mangle_for)
  false
}

///|
#cfg(platform="windows")
pub fn try_ds_is_mangled_rdn_value_w(
  psz_rdn : Bytes,
  c_rdn : UInt32,
  e_ds_mangle_for_desired : Int32,
) -> Bool {
  defer @Win32Runtime.keep_alive(psz_rdn)
  @Win32Runtime.bool_from_win32(
    ds_is_mangled_rdn_value_w(
      @Win32Runtime.wide_cstr_ptr(psz_rdn),
      c_rdn,
      e_ds_mangle_for_desired,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_ds_is_mangled_rdn_value_w(
  psz_rdn : Bytes,
  c_rdn : UInt32,
  e_ds_mangle_for_desired : Int32,
) -> Bool {
  ignore(psz_rdn)
  ignore(c_rdn)
  ignore(e_ds_mangle_for_desired)
  false
}

///|
#cfg(platform="windows")
pub fn try_ds_make_spn_w(
  service_class : Bytes,
  service_name : Bytes,
  instance_name : Bytes,
  instance_port : UInt16,
  referrer : Bytes,
  pc_spn_length : Bytes,
  psz_spn : Bytes,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(service_class)
  defer @Win32Runtime.keep_alive(service_name)
  defer @Win32Runtime.keep_alive(instance_name)
  defer @Win32Runtime.keep_alive(referrer)
  defer @Win32Runtime.keep_alive(psz_spn)
  let st = ds_make_spn_w(
    @Win32Runtime.wide_cstr_ptr(service_class),
    @Win32Runtime.wide_cstr_ptr(service_name),
    @Win32Runtime.wide_cstr_ptr(instance_name),
    instance_port,
    @Win32Runtime.wide_cstr_ptr(referrer),
    pc_spn_length,
    @Win32Runtime.wide_cstr_ptr(psz_spn),
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_ds_make_spn_w(
  service_class : Bytes,
  service_name : Bytes,
  instance_name : Bytes,
  instance_port : UInt16,
  referrer : Bytes,
  pc_spn_length : Bytes,
  psz_spn : Bytes,
) -> Result[Unit, UInt32] {
  ignore(service_class)
  ignore(service_name)
  ignore(instance_name)
  ignore(instance_port)
  ignore(referrer)
  ignore(pc_spn_length)
  ignore(psz_spn)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_ds_quote_rdn_value_w(
  c_unquoted_rdn_value_length : UInt32,
  ps_unquoted_rdn_value : Bytes,
  pc_quoted_rdn_value_length : Bytes,
  ps_quoted_rdn_value : Bytes,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(ps_unquoted_rdn_value)
  defer @Win32Runtime.keep_alive(ps_quoted_rdn_value)
  let st = ds_quote_rdn_value_w(
    c_unquoted_rdn_value_length,
    @Win32Runtime.wide_cstr_ptr(ps_unquoted_rdn_value),
    pc_quoted_rdn_value_length,
    @Win32Runtime.wide_cstr_ptr(ps_quoted_rdn_value),
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_ds_quote_rdn_value_w(
  c_unquoted_rdn_value_length : UInt32,
  ps_unquoted_rdn_value : Bytes,
  pc_quoted_rdn_value_length : Bytes,
  ps_quoted_rdn_value : Bytes,
) -> Result[Unit, UInt32] {
  ignore(c_unquoted_rdn_value_length)
  ignore(ps_unquoted_rdn_value)
  ignore(pc_quoted_rdn_value_length)
  ignore(ps_quoted_rdn_value)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_ds_unquote_rdn_value_w(
  c_quoted_rdn_value_length : UInt32,
  ps_quoted_rdn_value : Bytes,
  pc_unquoted_rdn_value_length : Bytes,
  ps_unquoted_rdn_value : Bytes,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(ps_quoted_rdn_value)
  defer @Win32Runtime.keep_alive(ps_unquoted_rdn_value)
  let st = ds_unquote_rdn_value_w(
    c_quoted_rdn_value_length,
    @Win32Runtime.wide_cstr_ptr(ps_quoted_rdn_value),
    pc_unquoted_rdn_value_length,
    @Win32Runtime.wide_cstr_ptr(ps_unquoted_rdn_value),
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_ds_unquote_rdn_value_w(
  c_quoted_rdn_value_length : UInt32,
  ps_quoted_rdn_value : Bytes,
  pc_unquoted_rdn_value_length : Bytes,
  ps_unquoted_rdn_value : Bytes,
) -> Result[Unit, UInt32] {
  ignore(c_quoted_rdn_value_length)
  ignore(ps_quoted_rdn_value)
  ignore(pc_unquoted_rdn_value_length)
  ignore(ps_unquoted_rdn_value)
  Ok(())
}
