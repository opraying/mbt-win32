///|
/// Typed helpers over Authz sys bindings.
/// BOOL → `result_from_bool`.
#cfg(platform="windows")
#deprecated("use `authz_free_context`")
pub fn free_context(
  h_authz_client_context : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(authz_free_context_sys(h_authz_client_context))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `authz_free_context`")
pub fn free_context(
  h_authz_client_context : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_authz_client_context)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `authz_free_handle`")
pub fn free_handle(
  h_access_check_results : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(authz_free_handle_sys(h_access_check_results))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `authz_free_handle`")
pub fn free_handle(
  h_access_check_results : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_access_check_results)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `authz_free_resource_manager`")
pub fn free_resource_manager(
  h_authz_resource_manager : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    authz_free_resource_manager_sys(h_authz_resource_manager),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `authz_free_resource_manager`")
pub fn free_resource_manager(
  h_authz_resource_manager : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_authz_resource_manager)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `authz_free_audit_event`")
pub fn free_audit_event(
  h_audit_event : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(authz_free_audit_event_sys(h_audit_event))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `authz_free_audit_event`")
pub fn free_audit_event(
  h_audit_event : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_audit_event)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `authz_free_central_access_policy_cache`")
pub fn free_central_access_policy_cache() -> Result[
  Unit,
  @Win32Runtime.Win32Error,
] {
  @Win32Runtime.result_from_bool(authz_free_central_access_policy_cache_sys())
}

///|
#cfg(not(platform="windows"))
#deprecated("use `authz_free_central_access_policy_cache`")
pub fn free_central_access_policy_cache() -> Result[
  Unit,
  @Win32Runtime.Win32Error,
] {
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `authz_unregister_cap_change_notification`")
pub fn unregister_cap_change_notification(
  h_cap_change_subscription : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    authz_unregister_cap_change_notification_sys(h_cap_change_subscription),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `authz_unregister_cap_change_notification`")
pub fn unregister_cap_change_notification(
  h_cap_change_subscription : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_cap_change_subscription)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `authz_initialize_resource_manager`")
pub fn try_initialize_resource_manager(
  flags : UInt32,
  pfn_dynamic_access_check : UInt64,
  pfn_compute_dynamic_groups : UInt64,
  pfn_free_dynamic_groups : UInt64,
  resource_manager_name_w_z : Bytes,
  ph_authz_resource_manager : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(resource_manager_name_w_z)
  @Win32Runtime.result_from_bool(
    authz_initialize_resource_manager_sys(
      flags,
      pfn_dynamic_access_check,
      pfn_compute_dynamic_groups,
      pfn_free_dynamic_groups,
      @Win32Runtime.wide_cstr_ptr(resource_manager_name_w_z),
      ph_authz_resource_manager,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `authz_initialize_resource_manager`")
pub fn try_initialize_resource_manager(
  flags : UInt32,
  pfn_dynamic_access_check : UInt64,
  pfn_compute_dynamic_groups : UInt64,
  pfn_free_dynamic_groups : UInt64,
  resource_manager_name_w_z : Bytes,
  ph_authz_resource_manager : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(flags)
  ignore(pfn_dynamic_access_check)
  ignore(pfn_compute_dynamic_groups)
  ignore(pfn_free_dynamic_groups)
  ignore(resource_manager_name_w_z)
  ignore(ph_authz_resource_manager)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `authz_initialize_compound_context`")
pub fn try_initialize_compound_context(
  user_context : UInt64,
  device_context : UInt64,
  ph_compound_context : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    authz_initialize_compound_context_sys(
      user_context, device_context, ph_compound_context,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `authz_initialize_compound_context`")
pub fn try_initialize_compound_context(
  user_context : UInt64,
  device_context : UInt64,
  ph_compound_context : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(user_context)
  ignore(device_context)
  ignore(ph_compound_context)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `authz_uninstall_security_event_source`")
pub fn try_uninstall_security_event_source(
  dw_flags : UInt32,
  event_source_name_w_z : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(event_source_name_w_z)
  @Win32Runtime.result_from_bool(
    authz_uninstall_security_event_source_sys(
      dw_flags,
      @Win32Runtime.wide_cstr_ptr(event_source_name_w_z),
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `authz_uninstall_security_event_source`")
pub fn try_uninstall_security_event_source(
  dw_flags : UInt32,
  event_source_name_w_z : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(dw_flags)
  ignore(event_source_name_w_z)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `authz_unregister_security_event_source`")
pub fn try_unregister_security_event_source(
  dw_flags : UInt32,
  ph_event_provider : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    authz_unregister_security_event_source_sys(dw_flags, ph_event_provider),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `authz_unregister_security_event_source`")
pub fn try_unregister_security_event_source(
  dw_flags : UInt32,
  ph_event_provider : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(dw_flags)
  ignore(ph_event_provider)
  Ok(())
}

///|
/// Deepen additions
#cfg(platform="windows")
#deprecated("use `authz_initialize_resource_manager_ex`")
pub fn try_initialize_resource_manager_ex(
  flags : UInt32,
  p_authz_init_info : UInt64,
  ph_authz_resource_manager : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    authz_initialize_resource_manager_ex_sys(
      flags, p_authz_init_info, ph_authz_resource_manager,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `authz_initialize_resource_manager_ex`")
pub fn try_initialize_resource_manager_ex(
  flags : UInt32,
  p_authz_init_info : UInt64,
  ph_authz_resource_manager : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(flags)
  ignore(p_authz_init_info)
  ignore(ph_authz_resource_manager)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `authz_initialize_remote_resource_manager`")
pub fn try_initialize_remote_resource_manager(
  p_rpc_init_info : Bytes,
  ph_authz_resource_manager : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    authz_initialize_remote_resource_manager_sys(
      p_rpc_init_info, ph_authz_resource_manager,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `authz_initialize_remote_resource_manager`")
pub fn try_initialize_remote_resource_manager(
  p_rpc_init_info : Bytes,
  ph_authz_resource_manager : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(p_rpc_init_info)
  ignore(ph_authz_resource_manager)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `authz_install_security_event_source`")
pub fn try_install_security_event_source(
  dw_flags : UInt32,
  p_registration : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    authz_install_security_event_source_sys(dw_flags, p_registration),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `authz_install_security_event_source`")
pub fn try_install_security_event_source(
  dw_flags : UInt32,
  p_registration : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(dw_flags)
  ignore(p_registration)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `authz_register_security_event_source`")
pub fn try_register_security_event_source(
  dw_flags : UInt32,
  sz_event_source_name : UInt64,
  ph_event_provider : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    authz_register_security_event_source_sys(
      dw_flags, sz_event_source_name, ph_event_provider,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `authz_register_security_event_source`")
pub fn try_register_security_event_source(
  dw_flags : UInt32,
  sz_event_source_name : UInt64,
  ph_event_provider : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(dw_flags)
  ignore(sz_event_source_name)
  ignore(ph_event_provider)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `authz_initialize_context_from_sid`")
pub fn try_initialize_context_from_sid(
  flags : UInt32,
  user_sid : UInt64,
  h_authz_resource_manager : UInt64,
  p_expiration_time : UInt64,
  identifier : UInt64,
  dynamic_group_args : UInt64,
  ph_authz_client_context : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    authz_initialize_context_from_sid_sys(
      flags, user_sid, h_authz_resource_manager, p_expiration_time, identifier, dynamic_group_args,
      ph_authz_client_context,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `authz_initialize_context_from_sid`")
pub fn try_initialize_context_from_sid(
  flags : UInt32,
  user_sid : UInt64,
  h_authz_resource_manager : UInt64,
  p_expiration_time : UInt64,
  identifier : UInt64,
  dynamic_group_args : UInt64,
  ph_authz_client_context : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(flags)
  ignore(user_sid)
  ignore(h_authz_resource_manager)
  ignore(p_expiration_time)
  ignore(identifier)
  ignore(dynamic_group_args)
  ignore(ph_authz_client_context)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `authz_initialize_context_from_token`")
pub fn try_initialize_context_from_token(
  flags : UInt32,
  token_handle : UInt64,
  h_authz_resource_manager : UInt64,
  p_expiration_time : UInt64,
  identifier : UInt64,
  dynamic_group_args : UInt64,
  ph_authz_client_context : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    authz_initialize_context_from_token_sys(
      flags, token_handle, h_authz_resource_manager, p_expiration_time, identifier,
      dynamic_group_args, ph_authz_client_context,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `authz_initialize_context_from_token`")
pub fn try_initialize_context_from_token(
  flags : UInt32,
  token_handle : UInt64,
  h_authz_resource_manager : UInt64,
  p_expiration_time : UInt64,
  identifier : UInt64,
  dynamic_group_args : UInt64,
  ph_authz_client_context : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(flags)
  ignore(token_handle)
  ignore(h_authz_resource_manager)
  ignore(p_expiration_time)
  ignore(identifier)
  ignore(dynamic_group_args)
  ignore(ph_authz_client_context)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `authz_initialize_context_from_authz_context`")
pub fn try_initialize_context_from_authz_context(
  flags : UInt32,
  h_authz_client_context : UInt64,
  p_expiration_time : UInt64,
  identifier : UInt64,
  dynamic_group_args : UInt64,
  ph_new_authz_client_context : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    authz_initialize_context_from_authz_context_sys(
      flags, h_authz_client_context, p_expiration_time, identifier, dynamic_group_args,
      ph_new_authz_client_context,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `authz_initialize_context_from_authz_context`")
pub fn try_initialize_context_from_authz_context(
  flags : UInt32,
  h_authz_client_context : UInt64,
  p_expiration_time : UInt64,
  identifier : UInt64,
  dynamic_group_args : UInt64,
  ph_new_authz_client_context : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(flags)
  ignore(h_authz_client_context)
  ignore(p_expiration_time)
  ignore(identifier)
  ignore(dynamic_group_args)
  ignore(ph_new_authz_client_context)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `authz_get_information_from_context`")
pub fn try_get_information_from_context(
  h_authz_client_context : UInt64,
  info_class : Int32,
  buffer_size : UInt32,
  p_size_required : Bytes,
  buffer : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    authz_get_information_from_context_sys(
      h_authz_client_context, info_class, buffer_size, p_size_required, buffer,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `authz_get_information_from_context`")
pub fn try_get_information_from_context(
  h_authz_client_context : UInt64,
  info_class : Int32,
  buffer_size : UInt32,
  p_size_required : Bytes,
  buffer : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_authz_client_context)
  ignore(info_class)
  ignore(buffer_size)
  ignore(p_size_required)
  ignore(buffer)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `authz_add_sids_to_context`")
pub fn try_add_sids_to_context(
  h_authz_client_context : UInt64,
  sids : UInt64,
  sid_count : UInt32,
  restricted_sids : UInt64,
  restricted_sid_count : UInt32,
  ph_new_authz_client_context : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    authz_add_sids_to_context_sys(
      h_authz_client_context, sids, sid_count, restricted_sids, restricted_sid_count,
      ph_new_authz_client_context,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `authz_add_sids_to_context`")
pub fn try_add_sids_to_context(
  h_authz_client_context : UInt64,
  sids : UInt64,
  sid_count : UInt32,
  restricted_sids : UInt64,
  restricted_sid_count : UInt32,
  ph_new_authz_client_context : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_authz_client_context)
  ignore(sids)
  ignore(sid_count)
  ignore(restricted_sids)
  ignore(restricted_sid_count)
  ignore(ph_new_authz_client_context)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `authz_set_app_container_information`")
pub fn try_set_app_container_information(
  h_authz_client_context : UInt64,
  p_app_container_sid : UInt64,
  capability_count : UInt32,
  p_capability_sids : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    authz_set_app_container_information_sys(
      h_authz_client_context, p_app_container_sid, capability_count, p_capability_sids,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `authz_set_app_container_information`")
pub fn try_set_app_container_information(
  h_authz_client_context : UInt64,
  p_app_container_sid : UInt64,
  capability_count : UInt32,
  p_capability_sids : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_authz_client_context)
  ignore(p_app_container_sid)
  ignore(capability_count)
  ignore(p_capability_sids)
  Ok(())
}
