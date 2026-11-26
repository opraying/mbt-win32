///|
/// Typed helpers over Powerbase sys bindings.

///|
/// Original Sys surface
#cfg(platform="windows")
pub fn try_call_nt_power_information(
  information_level : Int32,
  input_buffer : UInt64,
  input_buffer_length : UInt32,
  output_buffer : UInt64,
  output_buffer_length : UInt32,
) -> Result[Unit, UInt32] {
  let st = call_nt_power_information(
    information_level, input_buffer, input_buffer_length, output_buffer, output_buffer_length,
  )
  let st = st.reinterpret_as_uint()
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_call_nt_power_information(
  information_level : Int32,
  input_buffer : UInt64,
  input_buffer_length : UInt32,
  output_buffer : UInt64,
  output_buffer_length : UInt32,
) -> Result[Unit, UInt32] {
  ignore(information_level)
  ignore(input_buffer)
  ignore(input_buffer_length)
  ignore(output_buffer)
  ignore(output_buffer_length)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_get_pwr_capabilities(lpspc : Bytes) -> Bool {
  @Win32Runtime.bool_from_win32(get_pwr_capabilities(lpspc).to_int())
}

///|
#cfg(not(platform="windows"))
pub fn try_get_pwr_capabilities(lpspc : Bytes) -> Bool {
  ignore(lpspc)
  false
}

///|
#cfg(platform="windows")
pub fn determine_platform_role_ex(version : UInt32) -> Int32 {
  power_determine_platform_role_ex(version)
}

///|
#cfg(not(platform="windows"))
pub fn determine_platform_role_ex(version : UInt32) -> Int32 {
  ignore(version)
  0
}

///|
#cfg(platform="windows")
pub fn determine_platform_role() -> Int32 {
  power_determine_platform_role()
}

///|
#cfg(not(platform="windows"))
pub fn determine_platform_role() -> Int32 {
  0
}

///|
#cfg(platform="windows")
pub fn register_suspend_resume_notification(
  flags : UInt32,
  recipient : UInt64,
  registration_handle : Bytes,
) -> Result[Unit, UInt32] {
  let st = power_register_suspend_resume_notification(
    flags, recipient, registration_handle,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn register_suspend_resume_notification(
  flags : UInt32,
  recipient : UInt64,
  registration_handle : Bytes,
) -> Result[Unit, UInt32] {
  ignore(flags)
  ignore(recipient)
  ignore(registration_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn unregister_suspend_resume_notification(
  registration_handle : UInt64,
) -> Result[Unit, UInt32] {
  let st = power_unregister_suspend_resume_notification(registration_handle)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn unregister_suspend_resume_notification(
  registration_handle : UInt64,
) -> Result[Unit, UInt32] {
  ignore(registration_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn register_for_effective_power_mode_notifications(
  version : UInt32,
  callback : UInt64,
  context : UInt64,
  registration_handle : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    power_register_for_effective_power_mode_notifications(
      version, callback, context, registration_handle,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn register_for_effective_power_mode_notifications(
  version : UInt32,
  callback : UInt64,
  context : UInt64,
  registration_handle : Bytes,
) -> Result[Unit, Int32] {
  ignore(version)
  ignore(callback)
  ignore(context)
  ignore(registration_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn unregister_from_effective_power_mode_notifications(
  registration_handle : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    power_unregister_from_effective_power_mode_notifications(
      registration_handle,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn unregister_from_effective_power_mode_notifications(
  registration_handle : UInt64,
) -> Result[Unit, Int32] {
  ignore(registration_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn enumerate(
  root_power_key : UInt64,
  scheme_guid : UInt64,
  sub_group_of_power_settings_guid : UInt64,
  access_flags : Int32,
  index : UInt32,
  buffer : UInt64,
  buffer_size : Bytes,
) -> Result[Unit, UInt32] {
  let st = power_enumerate(
    root_power_key, scheme_guid, sub_group_of_power_settings_guid, access_flags,
    index, buffer, buffer_size,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn enumerate(
  root_power_key : UInt64,
  scheme_guid : UInt64,
  sub_group_of_power_settings_guid : UInt64,
  access_flags : Int32,
  index : UInt32,
  buffer : UInt64,
  buffer_size : Bytes,
) -> Result[Unit, UInt32] {
  ignore(root_power_key)
  ignore(scheme_guid)
  ignore(sub_group_of_power_settings_guid)
  ignore(access_flags)
  ignore(index)
  ignore(buffer)
  ignore(buffer_size)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn report_thermal_event(event : Bytes) -> Result[Unit, UInt32] {
  let st = power_report_thermal_event(event)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn report_thermal_event(event : Bytes) -> Result[Unit, UInt32] {
  ignore(event)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_user_configured_ac_power_mode(
  power_mode_guid : Bytes,
) -> Result[Unit, UInt32] {
  let st = power_get_user_configured_ac_power_mode(power_mode_guid)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn get_user_configured_ac_power_mode(
  power_mode_guid : Bytes,
) -> Result[Unit, UInt32] {
  ignore(power_mode_guid)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_user_configured_dc_power_mode(
  power_mode_guid : Bytes,
) -> Result[Unit, UInt32] {
  let st = power_get_user_configured_dc_power_mode(power_mode_guid)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn get_user_configured_dc_power_mode(
  power_mode_guid : Bytes,
) -> Result[Unit, UInt32] {
  ignore(power_mode_guid)
  Ok(())
}

///|
/// Deepen additions
#cfg(platform="windows")
pub fn set_user_configured_ac_power_mode(
  power_mode_guid : Bytes,
) -> Result[Unit, UInt32] {
  let st = power_set_user_configured_ac_power_mode(power_mode_guid)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn set_user_configured_ac_power_mode(
  power_mode_guid : Bytes,
) -> Result[Unit, UInt32] {
  ignore(power_mode_guid)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn set_user_configured_dc_power_mode(
  power_mode_guid : Bytes,
) -> Result[Unit, UInt32] {
  let st = power_set_user_configured_dc_power_mode(power_mode_guid)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn set_user_configured_dc_power_mode(
  power_mode_guid : Bytes,
) -> Result[Unit, UInt32] {
  ignore(power_mode_guid)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn setting_register_notification(
  setting_guid : Bytes,
  flags : UInt32,
  recipient : UInt64,
  registration_handle : Bytes,
) -> Result[Unit, UInt32] {
  let st = power_setting_register_notification(
    setting_guid, flags, recipient, registration_handle,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn setting_register_notification(
  setting_guid : Bytes,
  flags : UInt32,
  recipient : UInt64,
  registration_handle : Bytes,
) -> Result[Unit, UInt32] {
  ignore(setting_guid)
  ignore(flags)
  ignore(recipient)
  ignore(registration_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn setting_unregister_notification(
  registration_handle : UInt64,
) -> Result[Unit, UInt32] {
  let st = power_setting_unregister_notification(registration_handle)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn setting_unregister_notification(
  registration_handle : UInt64,
) -> Result[Unit, UInt32] {
  ignore(registration_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_enum_pwr_schemes(lpfn : UInt64, l_param : Int64) -> Bool {
  @Win32Runtime.bool_from_win32(enum_pwr_schemes(lpfn, l_param).to_int())
}

///|
#cfg(not(platform="windows"))
pub fn try_enum_pwr_schemes(lpfn : UInt64, l_param : Int64) -> Bool {
  ignore(lpfn)
  ignore(l_param)
  false
}

///|
#cfg(platform="windows")
pub fn try_get_current_power_policies(
  p_global_power_policy : Bytes,
  p_power_policy : Bytes,
) -> Bool {
  @Win32Runtime.bool_from_win32(
    get_current_power_policies(p_global_power_policy, p_power_policy).to_int(),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_get_current_power_policies(
  p_global_power_policy : Bytes,
  p_power_policy : Bytes,
) -> Bool {
  ignore(p_global_power_policy)
  ignore(p_power_policy)
  false
}

///|
#cfg(platform="windows")
pub fn try_is_admin_override_active(papp : Bytes) -> Bool {
  @Win32Runtime.bool_from_win32(is_admin_override_active(papp).to_int())
}

///|
#cfg(not(platform="windows"))
pub fn try_is_admin_override_active(papp : Bytes) -> Bool {
  ignore(papp)
  false
}

///|
#cfg(platform="windows")
pub fn try_device_power_enum_devices(
  query_index : UInt32,
  query_interpretation_flags : UInt32,
  query_flags : UInt32,
  p_return_buffer : UInt64,
  p_buffer_size : Bytes,
) -> Bool {
  @Win32Runtime.bool_from_win32(
    device_power_enum_devices(
      query_index, query_interpretation_flags, query_flags, p_return_buffer, p_buffer_size,
    ).to_int(),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_device_power_enum_devices(
  query_index : UInt32,
  query_interpretation_flags : UInt32,
  query_flags : UInt32,
  p_return_buffer : UInt64,
  p_buffer_size : Bytes,
) -> Bool {
  ignore(query_index)
  ignore(query_interpretation_flags)
  ignore(query_flags)
  ignore(p_return_buffer)
  ignore(p_buffer_size)
  false
}

///|
#cfg(platform="windows")
pub fn replace_default_power_schemes() -> Result[Unit, UInt32] {
  let st = power_replace_default_power_schemes()
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn replace_default_power_schemes() -> Result[Unit, UInt32] {
  Ok(())
}

///|
#cfg(platform="windows")
pub fn restore_default_power_schemes() -> Result[Unit, UInt32] {
  let st = power_restore_default_power_schemes()
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn restore_default_power_schemes() -> Result[Unit, UInt32] {
  Ok(())
}
