///|
/// Typed helpers over Aclapi sys bindings.
/// Win32 ERROR codes (`0` = success) → `Result[Unit, UInt32]`.
#cfg(platform="windows")
fn result_from_win32_error(st : UInt32) -> Result[Unit, UInt32] {
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(platform="windows")
#deprecated("use `get_named_security_info`")
pub fn try_get_named_security_info_w(
  object_name_w_z : Bytes,
  object_type : Int32,
  security_info : UInt32,
  ppsid_owner : UInt64,
  ppsid_group : UInt64,
  pp_dacl : UInt64,
  pp_sacl : UInt64,
  pp_security_descriptor : Bytes,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(object_name_w_z)
  result_from_win32_error(
    get_named_security_info_w(
      @Win32Runtime.wide_cstr_ptr(object_name_w_z),
      object_type,
      security_info,
      ppsid_owner,
      ppsid_group,
      pp_dacl,
      pp_sacl,
      pp_security_descriptor,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_named_security_info`")
pub fn try_get_named_security_info_w(
  object_name_w_z : Bytes,
  object_type : Int32,
  security_info : UInt32,
  ppsid_owner : UInt64,
  ppsid_group : UInt64,
  pp_dacl : UInt64,
  pp_sacl : UInt64,
  pp_security_descriptor : Bytes,
) -> Result[Unit, UInt32] {
  ignore(object_name_w_z)
  ignore(object_type)
  ignore(security_info)
  ignore(ppsid_owner)
  ignore(ppsid_group)
  ignore(pp_dacl)
  ignore(pp_sacl)
  ignore(pp_security_descriptor)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_named_security_info`")
pub fn try_get_named_security_info_a(
  object_name_z : Bytes,
  object_type : Int32,
  security_info : UInt32,
  ppsid_owner : UInt64,
  ppsid_group : UInt64,
  pp_dacl : UInt64,
  pp_sacl : UInt64,
  pp_security_descriptor : Bytes,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(object_name_z)
  result_from_win32_error(
    get_named_security_info_a(
      @Win32Runtime.cstr_ptr(object_name_z),
      object_type,
      security_info,
      ppsid_owner,
      ppsid_group,
      pp_dacl,
      pp_sacl,
      pp_security_descriptor,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_named_security_info`")
pub fn try_get_named_security_info_a(
  object_name_z : Bytes,
  object_type : Int32,
  security_info : UInt32,
  ppsid_owner : UInt64,
  ppsid_group : UInt64,
  pp_dacl : UInt64,
  pp_sacl : UInt64,
  pp_security_descriptor : Bytes,
) -> Result[Unit, UInt32] {
  ignore(object_name_z)
  ignore(object_type)
  ignore(security_info)
  ignore(ppsid_owner)
  ignore(ppsid_group)
  ignore(pp_dacl)
  ignore(pp_sacl)
  ignore(pp_security_descriptor)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `set_named_security_info`")
pub fn try_set_named_security_info_w(
  object_name_w_z : Bytes,
  object_type : Int32,
  security_info : UInt32,
  psid_owner : UInt64,
  psid_group : UInt64,
  p_dacl : UInt64,
  p_sacl : UInt64,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(object_name_w_z)
  result_from_win32_error(
    set_named_security_info_w(
      @Win32Runtime.wide_cstr_ptr(object_name_w_z),
      object_type,
      security_info,
      psid_owner,
      psid_group,
      p_dacl,
      p_sacl,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `set_named_security_info`")
pub fn try_set_named_security_info_w(
  object_name_w_z : Bytes,
  object_type : Int32,
  security_info : UInt32,
  psid_owner : UInt64,
  psid_group : UInt64,
  p_dacl : UInt64,
  p_sacl : UInt64,
) -> Result[Unit, UInt32] {
  ignore(object_name_w_z)
  ignore(object_type)
  ignore(security_info)
  ignore(psid_owner)
  ignore(psid_group)
  ignore(p_dacl)
  ignore(p_sacl)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `set_named_security_info`")
pub fn try_set_named_security_info_a(
  object_name_z : Bytes,
  object_type : Int32,
  security_info : UInt32,
  psid_owner : UInt64,
  psid_group : UInt64,
  p_dacl : UInt64,
  p_sacl : UInt64,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(object_name_z)
  result_from_win32_error(
    set_named_security_info_a(
      @Win32Runtime.cstr_ptr(object_name_z),
      object_type,
      security_info,
      psid_owner,
      psid_group,
      p_dacl,
      p_sacl,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `set_named_security_info`")
pub fn try_set_named_security_info_a(
  object_name_z : Bytes,
  object_type : Int32,
  security_info : UInt32,
  psid_owner : UInt64,
  psid_group : UInt64,
  p_dacl : UInt64,
  p_sacl : UInt64,
) -> Result[Unit, UInt32] {
  ignore(object_name_z)
  ignore(object_type)
  ignore(security_info)
  ignore(psid_owner)
  ignore(psid_group)
  ignore(p_dacl)
  ignore(p_sacl)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_security_info`")
pub fn try_get_security_info(
  handle : UInt64,
  object_type : Int32,
  security_info : UInt32,
  ppsid_owner : UInt64,
  ppsid_group : UInt64,
  pp_dacl : UInt64,
  pp_sacl : UInt64,
  pp_security_descriptor : UInt64,
) -> Result[Unit, UInt32] {
  result_from_win32_error(
    get_security_info_sys(
      handle, object_type, security_info, ppsid_owner, ppsid_group, pp_dacl, pp_sacl,
      pp_security_descriptor,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_security_info`")
pub fn try_get_security_info(
  handle : UInt64,
  object_type : Int32,
  security_info : UInt32,
  ppsid_owner : UInt64,
  ppsid_group : UInt64,
  pp_dacl : UInt64,
  pp_sacl : UInt64,
  pp_security_descriptor : UInt64,
) -> Result[Unit, UInt32] {
  ignore(handle)
  ignore(object_type)
  ignore(security_info)
  ignore(ppsid_owner)
  ignore(ppsid_group)
  ignore(pp_dacl)
  ignore(pp_sacl)
  ignore(pp_security_descriptor)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `set_security_info`")
pub fn try_set_security_info(
  handle : UInt64,
  object_type : Int32,
  security_info : UInt32,
  psid_owner : UInt64,
  psid_group : UInt64,
  p_dacl : UInt64,
  p_sacl : UInt64,
) -> Result[Unit, UInt32] {
  result_from_win32_error(
    set_security_info_sys(
      handle, object_type, security_info, psid_owner, psid_group, p_dacl, p_sacl,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `set_security_info`")
pub fn try_set_security_info(
  handle : UInt64,
  object_type : Int32,
  security_info : UInt32,
  psid_owner : UInt64,
  psid_group : UInt64,
  p_dacl : UInt64,
  p_sacl : UInt64,
) -> Result[Unit, UInt32] {
  ignore(handle)
  ignore(object_type)
  ignore(security_info)
  ignore(psid_owner)
  ignore(psid_group)
  ignore(p_dacl)
  ignore(p_sacl)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `set_entries_in_acl`")
pub fn try_set_entries_in_acl_w(
  c_count_of_explicit_entries : UInt32,
  p_list_of_explicit_entries : UInt64,
  old_acl : UInt64,
  new_acl : Bytes,
) -> Result[Unit, UInt32] {
  result_from_win32_error(
    set_entries_in_acl_w(
      c_count_of_explicit_entries, p_list_of_explicit_entries, old_acl, new_acl,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `set_entries_in_acl`")
pub fn try_set_entries_in_acl_w(
  c_count_of_explicit_entries : UInt32,
  p_list_of_explicit_entries : UInt64,
  old_acl : UInt64,
  new_acl : Bytes,
) -> Result[Unit, UInt32] {
  ignore(c_count_of_explicit_entries)
  ignore(p_list_of_explicit_entries)
  ignore(old_acl)
  ignore(new_acl)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_explicit_entries_from_acl`")
pub fn try_get_explicit_entries_from_acl_w(
  pacl : Bytes,
  pc_count_of_explicit_entries : Bytes,
  p_list_of_explicit_entries : Bytes,
) -> Result[Unit, UInt32] {
  result_from_win32_error(
    get_explicit_entries_from_acl_w(
      pacl, pc_count_of_explicit_entries, p_list_of_explicit_entries,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_explicit_entries_from_acl`")
pub fn try_get_explicit_entries_from_acl_w(
  pacl : Bytes,
  pc_count_of_explicit_entries : Bytes,
  p_list_of_explicit_entries : Bytes,
) -> Result[Unit, UInt32] {
  ignore(pacl)
  ignore(pc_count_of_explicit_entries)
  ignore(p_list_of_explicit_entries)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `free_inherited_from_array`")
pub fn try_free_inherited_from_array(
  p_inherit_array : Bytes,
  ace_cnt : UInt16,
  pfn_array : UInt64,
) -> Result[Unit, UInt32] {
  result_from_win32_error(
    free_inherited_from_array_sys(p_inherit_array, ace_cnt, pfn_array),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `free_inherited_from_array`")
pub fn try_free_inherited_from_array(
  p_inherit_array : Bytes,
  ace_cnt : UInt16,
  pfn_array : UInt64,
) -> Result[Unit, UInt32] {
  ignore(p_inherit_array)
  ignore(ace_cnt)
  ignore(pfn_array)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `build_trustee_with_name`")
pub fn build_trustee_name_w(p_trustee : Bytes, name_w_z : Bytes) -> Unit {
  defer @Win32Runtime.keep_alive(name_w_z)
  build_trustee_with_name_w(p_trustee, @Win32Runtime.wide_cstr_ptr(name_w_z))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `build_trustee_with_name`")
pub fn build_trustee_name_w(p_trustee : Bytes, name_w_z : Bytes) -> Unit {
  ignore(p_trustee)
  ignore(name_w_z)
}

///|
#cfg(platform="windows")
pub fn build_trustee_sid_w(p_trustee : Bytes, p_sid : UInt64) -> Unit {
  build_trustee_with_sid_w(p_trustee, p_sid)
}

///|
#cfg(not(platform="windows"))
pub fn build_trustee_sid_w(p_trustee : Bytes, p_sid : UInt64) -> Unit {
  ignore(p_trustee)
  ignore(p_sid)
}

///|
#cfg(platform="windows")
#deprecated("use `build_explicit_access_with_name`")
pub fn build_explicit_access_name_w(
  p_explicit_access : Bytes,
  trustee_name_w_z : Bytes,
  access_permissions : UInt32,
  access_mode : Int32,
  inheritance : UInt32,
) -> Unit {
  defer @Win32Runtime.keep_alive(trustee_name_w_z)
  build_explicit_access_with_name_w(
    p_explicit_access,
    @Win32Runtime.wide_cstr_ptr(trustee_name_w_z),
    access_permissions,
    access_mode,
    inheritance,
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `build_explicit_access_with_name`")
pub fn build_explicit_access_name_w(
  p_explicit_access : Bytes,
  trustee_name_w_z : Bytes,
  access_permissions : UInt32,
  access_mode : Int32,
  inheritance : UInt32,
) -> Unit {
  ignore(p_explicit_access)
  ignore(trustee_name_w_z)
  ignore(access_permissions)
  ignore(access_mode)
  ignore(inheritance)
}

///|
/// Deepen additions
#cfg(platform="windows")
pub fn try_build_trustee_with_name_a(
  p_trustee : Bytes,
  p_name : UInt64,
) -> Result[Unit, UInt32] {
  build_trustee_with_name_a(p_trustee, p_name)
  Ok(())
}

///|
#cfg(not(platform="windows"))
pub fn try_build_trustee_with_name_a(
  p_trustee : Bytes,
  p_name : UInt64,
) -> Result[Unit, UInt32] {
  ignore(p_trustee)
  ignore(p_name)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_build_trustee_with_sid_a(
  p_trustee : Bytes,
  p_sid : UInt64,
) -> Result[Unit, UInt32] {
  build_trustee_with_sid_a(p_trustee, p_sid)
  Ok(())
}

///|
#cfg(not(platform="windows"))
pub fn try_build_trustee_with_sid_a(
  p_trustee : Bytes,
  p_sid : UInt64,
) -> Result[Unit, UInt32] {
  ignore(p_trustee)
  ignore(p_sid)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_build_explicit_access_with_name_a(
  p_explicit_access : Bytes,
  p_trustee_name : UInt64,
  access_permissions : UInt32,
  access_mode : Int32,
  inheritance : UInt32,
) -> Result[Unit, UInt32] {
  build_explicit_access_with_name_a(
    p_explicit_access, p_trustee_name, access_permissions, access_mode, inheritance,
  )
  Ok(())
}

///|
#cfg(not(platform="windows"))
pub fn try_build_explicit_access_with_name_a(
  p_explicit_access : Bytes,
  p_trustee_name : UInt64,
  access_permissions : UInt32,
  access_mode : Int32,
  inheritance : UInt32,
) -> Result[Unit, UInt32] {
  ignore(p_explicit_access)
  ignore(p_trustee_name)
  ignore(access_permissions)
  ignore(access_mode)
  ignore(inheritance)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_explicit_entries_from_acl`")
pub fn try_get_explicit_entries_from_acl_a(
  pacl : Bytes,
  pc_count_of_explicit_entries : Bytes,
  p_list_of_explicit_entries : Bytes,
) -> Result[Unit, UInt32] {
  let st = get_explicit_entries_from_acl_a(
    pacl, pc_count_of_explicit_entries, p_list_of_explicit_entries,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_explicit_entries_from_acl`")
pub fn try_get_explicit_entries_from_acl_a(
  pacl : Bytes,
  pc_count_of_explicit_entries : Bytes,
  p_list_of_explicit_entries : Bytes,
) -> Result[Unit, UInt32] {
  ignore(pacl)
  ignore(pc_count_of_explicit_entries)
  ignore(p_list_of_explicit_entries)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `set_entries_in_acl`")
pub fn try_set_entries_in_acl_a(
  c_count_of_explicit_entries : UInt32,
  p_list_of_explicit_entries : UInt64,
  old_acl : UInt64,
  new_acl : Bytes,
) -> Result[Unit, UInt32] {
  let st = set_entries_in_acl_a(
    c_count_of_explicit_entries, p_list_of_explicit_entries, old_acl, new_acl,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `set_entries_in_acl`")
pub fn try_set_entries_in_acl_a(
  c_count_of_explicit_entries : UInt32,
  p_list_of_explicit_entries : UInt64,
  old_acl : UInt64,
  new_acl : Bytes,
) -> Result[Unit, UInt32] {
  ignore(c_count_of_explicit_entries)
  ignore(p_list_of_explicit_entries)
  ignore(old_acl)
  ignore(new_acl)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_effective_rights_from_acl`")
pub fn try_get_effective_rights_from_acl_w(
  pacl : Bytes,
  p_trustee : Bytes,
  p_access_rights : Bytes,
) -> Result[Unit, UInt32] {
  let st = get_effective_rights_from_acl_w(pacl, p_trustee, p_access_rights)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_effective_rights_from_acl`")
pub fn try_get_effective_rights_from_acl_w(
  pacl : Bytes,
  p_trustee : Bytes,
  p_access_rights : Bytes,
) -> Result[Unit, UInt32] {
  ignore(pacl)
  ignore(p_trustee)
  ignore(p_access_rights)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_audited_permissions_from_acl`")
pub fn try_get_audited_permissions_from_acl_w(
  pacl : Bytes,
  p_trustee : Bytes,
  p_successful_audited_rights : Bytes,
  p_failed_audit_rights : Bytes,
) -> Result[Unit, UInt32] {
  let st = get_audited_permissions_from_acl_w(
    pacl, p_trustee, p_successful_audited_rights, p_failed_audit_rights,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_audited_permissions_from_acl`")
pub fn try_get_audited_permissions_from_acl_w(
  pacl : Bytes,
  p_trustee : Bytes,
  p_successful_audited_rights : Bytes,
  p_failed_audit_rights : Bytes,
) -> Result[Unit, UInt32] {
  ignore(pacl)
  ignore(p_trustee)
  ignore(p_successful_audited_rights)
  ignore(p_failed_audit_rights)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_inheritance_source`")
pub fn try_get_inheritance_source_w(
  p_object_name : UInt64,
  object_type : Int32,
  security_info : UInt32,
  container : Int32,
  p_object_class_guids : UInt64,
  guid_count : UInt32,
  p_acl : Bytes,
  pfn_array : UInt64,
  p_generic_mapping : Bytes,
  p_inherit_array : Bytes,
) -> Result[Unit, UInt32] {
  let st = get_inheritance_source_w(
    p_object_name, object_type, security_info, container, p_object_class_guids, guid_count,
    p_acl, pfn_array, p_generic_mapping, p_inherit_array,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_inheritance_source`")
pub fn try_get_inheritance_source_w(
  p_object_name : UInt64,
  object_type : Int32,
  security_info : UInt32,
  container : Int32,
  p_object_class_guids : UInt64,
  guid_count : UInt32,
  p_acl : Bytes,
  pfn_array : UInt64,
  p_generic_mapping : Bytes,
  p_inherit_array : Bytes,
) -> Result[Unit, UInt32] {
  ignore(p_object_name)
  ignore(object_type)
  ignore(security_info)
  ignore(container)
  ignore(p_object_class_guids)
  ignore(guid_count)
  ignore(p_acl)
  ignore(pfn_array)
  ignore(p_generic_mapping)
  ignore(p_inherit_array)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `build_security_descriptor`")
pub fn try_build_security_descriptor_w(
  p_owner : UInt64,
  p_group : UInt64,
  c_count_of_access_entries : UInt32,
  p_list_of_access_entries : UInt64,
  c_count_of_audit_entries : UInt32,
  p_list_of_audit_entries : UInt64,
  p_old_sd : UInt64,
  p_size_new_sd : Bytes,
  p_new_sd : Bytes,
) -> Result[Unit, UInt32] {
  let st = build_security_descriptor_w(
    p_owner, p_group, c_count_of_access_entries, p_list_of_access_entries, c_count_of_audit_entries,
    p_list_of_audit_entries, p_old_sd, p_size_new_sd, p_new_sd,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `build_security_descriptor`")
pub fn try_build_security_descriptor_w(
  p_owner : UInt64,
  p_group : UInt64,
  c_count_of_access_entries : UInt32,
  p_list_of_access_entries : UInt64,
  c_count_of_audit_entries : UInt32,
  p_list_of_audit_entries : UInt64,
  p_old_sd : UInt64,
  p_size_new_sd : Bytes,
  p_new_sd : Bytes,
) -> Result[Unit, UInt32] {
  ignore(p_owner)
  ignore(p_group)
  ignore(c_count_of_access_entries)
  ignore(p_list_of_access_entries)
  ignore(c_count_of_audit_entries)
  ignore(p_list_of_audit_entries)
  ignore(p_old_sd)
  ignore(p_size_new_sd)
  ignore(p_new_sd)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `lookup_security_descriptor_parts`")
pub fn try_lookup_security_descriptor_parts_w(
  pp_owner : UInt64,
  pp_group : UInt64,
  pc_count_of_access_entries : UInt64,
  pp_list_of_access_entries : Bytes,
  pc_count_of_audit_entries : UInt64,
  pp_list_of_audit_entries : Bytes,
  p_sd : UInt64,
) -> Result[Unit, UInt32] {
  let st = lookup_security_descriptor_parts_w(
    pp_owner, pp_group, pc_count_of_access_entries, pp_list_of_access_entries, pc_count_of_audit_entries,
    pp_list_of_audit_entries, p_sd,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `lookup_security_descriptor_parts`")
pub fn try_lookup_security_descriptor_parts_w(
  pp_owner : UInt64,
  pp_group : UInt64,
  pc_count_of_access_entries : UInt64,
  pp_list_of_access_entries : Bytes,
  pc_count_of_audit_entries : UInt64,
  pp_list_of_audit_entries : Bytes,
  p_sd : UInt64,
) -> Result[Unit, UInt32] {
  ignore(pp_owner)
  ignore(pp_group)
  ignore(pc_count_of_access_entries)
  ignore(pp_list_of_access_entries)
  ignore(pc_count_of_audit_entries)
  ignore(pp_list_of_audit_entries)
  ignore(p_sd)
  Ok(())
}
