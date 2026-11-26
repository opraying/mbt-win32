///|
/// Typed helpers over Gpedit sys bindings.
/// HRESULT → `result_from_hresult`; GPO list NET/DWORD status → `Result`.
#cfg(platform="windows")
#deprecated("use `create_gpo_link`")
pub fn try_create_gpo_link(
  lp_gpo : Bytes,
  lp_container : Bytes,
  f_high_priority : Int32,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(lp_gpo)
  defer @Win32Runtime.keep_alive(lp_container)
  @Win32Runtime.result_from_hresult(
    create_gpo_link_sys(
      @Win32Runtime.wide_cstr_ptr(lp_gpo),
      @Win32Runtime.wide_cstr_ptr(lp_container),
      f_high_priority,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `create_gpo_link`")
pub fn try_create_gpo_link(
  lp_gpo : Bytes,
  lp_container : Bytes,
  f_high_priority : Int32,
) -> Result[Unit, Int32] {
  ignore(lp_gpo)
  ignore(lp_container)
  ignore(f_high_priority)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `delete_gpo_link`")
pub fn try_delete_gpo_link(
  lp_gpo : Bytes,
  lp_container : Bytes,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(lp_gpo)
  defer @Win32Runtime.keep_alive(lp_container)
  @Win32Runtime.result_from_hresult(
    delete_gpo_link_sys(
      @Win32Runtime.wide_cstr_ptr(lp_gpo),
      @Win32Runtime.wide_cstr_ptr(lp_container),
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `delete_gpo_link`")
pub fn try_delete_gpo_link(
  lp_gpo : Bytes,
  lp_container : Bytes,
) -> Result[Unit, Int32] {
  ignore(lp_gpo)
  ignore(lp_container)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `delete_all_gpo_links`")
pub fn try_delete_all_gpo_links(lp_container : Bytes) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(lp_container)
  @Win32Runtime.result_from_hresult(
    delete_all_gpo_links_sys(@Win32Runtime.wide_cstr_ptr(lp_container)),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `delete_all_gpo_links`")
pub fn try_delete_all_gpo_links(lp_container : Bytes) -> Result[Unit, Int32] {
  ignore(lp_container)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `export_r_so_p_data`")
pub fn export_rsop_data(
  lp_name_space : Bytes,
  lp_file_name : Bytes,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(lp_name_space)
  defer @Win32Runtime.keep_alive(lp_file_name)
  @Win32Runtime.result_from_hresult(
    export_r_so_p_data_sys(
      @Win32Runtime.wide_cstr_ptr(lp_name_space),
      @Win32Runtime.wide_cstr_ptr(lp_file_name),
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `export_r_so_p_data`")
pub fn export_rsop_data(
  lp_name_space : Bytes,
  lp_file_name : Bytes,
) -> Result[Unit, Int32] {
  ignore(lp_name_space)
  ignore(lp_file_name)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `import_r_so_p_data`")
pub fn import_rsop_data(
  lp_name_space : Bytes,
  lp_file_name : Bytes,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(lp_name_space)
  defer @Win32Runtime.keep_alive(lp_file_name)
  @Win32Runtime.result_from_hresult(
    import_r_so_p_data_sys(
      @Win32Runtime.wide_cstr_ptr(lp_name_space),
      @Win32Runtime.wide_cstr_ptr(lp_file_name),
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `import_r_so_p_data`")
pub fn import_rsop_data(
  lp_name_space : Bytes,
  lp_file_name : Bytes,
) -> Result[Unit, Int32] {
  ignore(lp_name_space)
  ignore(lp_file_name)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `free_gpo_list`")
pub fn try_free_gpo_list_w(
  p_gpo_list : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(free_gpo_list_w(p_gpo_list))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `free_gpo_list`")
pub fn try_free_gpo_list_w(
  p_gpo_list : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(p_gpo_list)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_gpo_list`")
pub fn try_get_gpo_list_w(
  h_token : UInt64,
  lp_name : UInt64,
  lp_host_name : UInt64,
  lp_computer_name : UInt64,
  dw_flags : UInt32,
  p_gpo_list : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  let st = get_gpo_list_w(
    h_token, lp_name, lp_host_name, lp_computer_name, dw_flags, p_gpo_list,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(@Win32Runtime.get_last_error())
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_gpo_list`")
pub fn try_get_gpo_list_w(
  h_token : UInt64,
  lp_name : UInt64,
  lp_host_name : UInt64,
  lp_computer_name : UInt64,
  dw_flags : UInt32,
  p_gpo_list : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_token)
  ignore(lp_name)
  ignore(lp_host_name)
  ignore(lp_computer_name)
  ignore(dw_flags)
  ignore(p_gpo_list)
  Ok(())
}

///|
/// Deepen additions
#cfg(platform="windows")
#deprecated("use `rsop_access_check_by_type`")
pub fn try_rsop_access_check_by_type(
  p_security_descriptor : UInt64,
  p_principal_self_sid : UInt64,
  p_rsop_token : UInt64,
  dw_desired_access_mask : UInt32,
  p_object_type_list : UInt64,
  object_type_list_length : UInt32,
  p_generic_mapping : Bytes,
  p_privilege_set : UInt64,
  pdw_privilege_set_length : UInt64,
  pdw_granted_access_mask : Bytes,
  pb_access_status : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    rsop_access_check_by_type_sys(
      p_security_descriptor, p_principal_self_sid, p_rsop_token, dw_desired_access_mask,
      p_object_type_list, object_type_list_length, p_generic_mapping, p_privilege_set,
      pdw_privilege_set_length, pdw_granted_access_mask, pb_access_status,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `rsop_access_check_by_type`")
pub fn try_rsop_access_check_by_type(
  p_security_descriptor : UInt64,
  p_principal_self_sid : UInt64,
  p_rsop_token : UInt64,
  dw_desired_access_mask : UInt32,
  p_object_type_list : UInt64,
  object_type_list_length : UInt32,
  p_generic_mapping : Bytes,
  p_privilege_set : UInt64,
  pdw_privilege_set_length : UInt64,
  pdw_granted_access_mask : Bytes,
  pb_access_status : Bytes,
) -> Result[Unit, Int32] {
  ignore(p_security_descriptor)
  ignore(p_principal_self_sid)
  ignore(p_rsop_token)
  ignore(dw_desired_access_mask)
  ignore(p_object_type_list)
  ignore(object_type_list_length)
  ignore(p_generic_mapping)
  ignore(p_privilege_set)
  ignore(pdw_privilege_set_length)
  ignore(pdw_granted_access_mask)
  ignore(pb_access_status)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `rsop_file_access_check`")
pub fn try_rsop_file_access_check(
  psz_file_name : UInt64,
  p_rsop_token : UInt64,
  dw_desired_access_mask : UInt32,
  pdw_granted_access_mask : Bytes,
  pb_access_status : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    rsop_file_access_check_sys(
      psz_file_name, p_rsop_token, dw_desired_access_mask, pdw_granted_access_mask,
      pb_access_status,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `rsop_file_access_check`")
pub fn try_rsop_file_access_check(
  psz_file_name : UInt64,
  p_rsop_token : UInt64,
  dw_desired_access_mask : UInt32,
  pdw_granted_access_mask : Bytes,
  pb_access_status : Bytes,
) -> Result[Unit, Int32] {
  ignore(psz_file_name)
  ignore(p_rsop_token)
  ignore(dw_desired_access_mask)
  ignore(pdw_granted_access_mask)
  ignore(pb_access_status)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `rsop_reset_policy_setting_status`")
pub fn try_rsop_reset_policy_setting_status(
  dw_flags : UInt32,
  p_services : UInt64,
  p_setting_instance : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    rsop_reset_policy_setting_status_sys(
      dw_flags, p_services, p_setting_instance,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `rsop_reset_policy_setting_status`")
pub fn try_rsop_reset_policy_setting_status(
  dw_flags : UInt32,
  p_services : UInt64,
  p_setting_instance : UInt64,
) -> Result[Unit, Int32] {
  ignore(dw_flags)
  ignore(p_services)
  ignore(p_setting_instance)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `rsop_set_policy_setting_status`")
pub fn try_rsop_set_policy_setting_status(
  dw_flags : UInt32,
  p_services : UInt64,
  p_setting_instance : UInt64,
  n_info : UInt32,
  p_status : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    rsop_set_policy_setting_status_sys(
      dw_flags, p_services, p_setting_instance, n_info, p_status,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `rsop_set_policy_setting_status`")
pub fn try_rsop_set_policy_setting_status(
  dw_flags : UInt32,
  p_services : UInt64,
  p_setting_instance : UInt64,
  n_info : UInt32,
  p_status : Bytes,
) -> Result[Unit, Int32] {
  ignore(dw_flags)
  ignore(p_services)
  ignore(p_setting_instance)
  ignore(n_info)
  ignore(p_status)
  Ok(())
}
