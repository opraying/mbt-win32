///|
/// Typed helpers over Userenv sys bindings.
#cfg(platform="windows")
#deprecated("use `create_environment_block`")
pub fn try_create_environment_block(
  lp_environment : Bytes,
  h_token : UInt64,
  b_inherit : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    create_environment_block_sys(lp_environment, h_token, b_inherit),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `create_environment_block`")
pub fn try_create_environment_block(
  lp_environment : Bytes,
  h_token : UInt64,
  b_inherit : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lp_environment)
  ignore(h_token)
  ignore(b_inherit)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `delete_profile`")
pub fn try_delete_profile_w(
  lp_sid_string : Bytes,
  lp_profile_path : Bytes,
  lp_computer_name : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lp_sid_string)
  defer @Win32Runtime.keep_alive(lp_profile_path)
  defer @Win32Runtime.keep_alive(lp_computer_name)
  @Win32Runtime.result_from_bool(
    delete_profile_w(
      @Win32Runtime.wide_cstr_ptr(lp_sid_string),
      @Win32Runtime.wide_cstr_ptr(lp_profile_path),
      @Win32Runtime.wide_cstr_ptr(lp_computer_name),
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `delete_profile`")
pub fn try_delete_profile_w(
  lp_sid_string : Bytes,
  lp_profile_path : Bytes,
  lp_computer_name : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lp_sid_string)
  ignore(lp_profile_path)
  ignore(lp_computer_name)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `destroy_environment_block`")
pub fn try_destroy_environment_block(
  lp_environment : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(destroy_environment_block_sys(lp_environment))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `destroy_environment_block`")
pub fn try_destroy_environment_block(
  lp_environment : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lp_environment)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `enter_critical_policy_section`")
pub fn try_enter_critical_policy_section(
  b_machine : Int32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_handle(enter_critical_policy_section_sys(b_machine))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `enter_critical_policy_section`")
pub fn try_enter_critical_policy_section(
  b_machine : Int32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(b_machine)
  Ok(0UL)
}

///|
#cfg(platform="windows")
pub fn try_generate_gp_notification(
  b_machine : Int32,
  lpwsz_mgmt_product : Bytes,
  dw_mgmt_product_options : UInt32,
) -> UInt32 {
  defer @Win32Runtime.keep_alive(lpwsz_mgmt_product)
  generate_gp_notification(
    b_machine,
    @Win32Runtime.wide_cstr_ptr(lpwsz_mgmt_product),
    dw_mgmt_product_options,
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_generate_gp_notification(
  b_machine : Int32,
  lpwsz_mgmt_product : Bytes,
  dw_mgmt_product_options : UInt32,
) -> UInt32 {
  ignore(b_machine)
  ignore(lpwsz_mgmt_product)
  ignore(dw_mgmt_product_options)
  0U
}

///|
#cfg(platform="windows")
#deprecated("use `get_profile_type`")
pub fn try_get_profile_type(
  dw_flags : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(get_profile_type_sys(dw_flags))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_profile_type`")
pub fn try_get_profile_type(
  dw_flags : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(dw_flags)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `leave_critical_policy_section`")
pub fn try_leave_critical_policy_section(
  h_section : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(leave_critical_policy_section_sys(h_section))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `leave_critical_policy_section`")
pub fn try_leave_critical_policy_section(
  h_section : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_section)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `refresh_policy`")
pub fn try_refresh_policy(
  b_machine : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(refresh_policy_sys(b_machine))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `refresh_policy`")
pub fn try_refresh_policy(
  b_machine : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(b_machine)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `refresh_policy_ex`")
pub fn try_refresh_policy_ex(
  b_machine : Int32,
  dw_options : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(refresh_policy_ex_sys(b_machine, dw_options))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `refresh_policy_ex`")
pub fn try_refresh_policy_ex(
  b_machine : Int32,
  dw_options : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(b_machine)
  ignore(dw_options)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `register_gp_notification`")
pub fn try_register_gp_notification(
  h_event : UInt64,
  b_machine : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    register_gp_notification_sys(h_event, b_machine),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `register_gp_notification`")
pub fn try_register_gp_notification(
  h_event : UInt64,
  b_machine : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_event)
  ignore(b_machine)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `unload_user_profile`")
pub fn try_unload_user_profile(
  h_token : UInt64,
  h_profile : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(unload_user_profile_sys(h_token, h_profile))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `unload_user_profile`")
pub fn try_unload_user_profile(
  h_token : UInt64,
  h_profile : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_token)
  ignore(h_profile)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `unregister_gp_notification`")
pub fn try_unregister_gp_notification(
  h_event : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(unregister_gp_notification_sys(h_event))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `unregister_gp_notification`")
pub fn try_unregister_gp_notification(
  h_event : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_event)
  Ok(())
}
