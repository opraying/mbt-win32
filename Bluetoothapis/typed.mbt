///|
/// Typed helpers over Bluetoothapis sys bindings.
/// BOOL → `result_from_bool`; `BluetoothRemoveDevice` is WIN32_ERROR.
#cfg(platform="windows")
pub fn enable_discovery(
  h_radio : UInt64,
  enabled : Bool,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    bluetooth_enable_discovery(h_radio, if enabled { 1 } else { 0 }),
  )
}

///|
#cfg(not(platform="windows"))
pub fn enable_discovery(
  h_radio : UInt64,
  enabled : Bool,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_radio)
  ignore(enabled)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn enable_incoming_connections(
  h_radio : UInt64,
  enabled : Bool,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    bluetooth_enable_incoming_connections(h_radio, if enabled { 1 } else { 0 }),
  )
}

///|
#cfg(not(platform="windows"))
pub fn enable_incoming_connections(
  h_radio : UInt64,
  enabled : Bool,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_radio)
  ignore(enabled)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn is_connectable(h_radio : UInt64) -> Bool {
  @Win32Runtime.bool_from_win32(bluetooth_is_connectable(h_radio))
}

///|
#cfg(not(platform="windows"))
pub fn is_connectable(h_radio : UInt64) -> Bool {
  ignore(h_radio)
  false
}

///|
#cfg(platform="windows")
pub fn is_discoverable(h_radio : UInt64) -> Bool {
  @Win32Runtime.bool_from_win32(bluetooth_is_discoverable(h_radio))
}

///|
#cfg(not(platform="windows"))
pub fn is_discoverable(h_radio : UInt64) -> Bool {
  ignore(h_radio)
  false
}

///|
#cfg(platform="windows")
pub fn is_version_available(major_version : Byte, minor_version : Byte) -> Bool {
  @Win32Runtime.bool_from_win32(
    bluetooth_is_version_available(major_version, minor_version),
  )
}

///|
#cfg(not(platform="windows"))
pub fn is_version_available(major_version : Byte, minor_version : Byte) -> Bool {
  ignore(major_version)
  ignore(minor_version)
  false
}

///|
#cfg(platform="windows")
#deprecated("use `bluetooth_find_device_close`")
pub fn close_find_device(
  h_find : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(bluetooth_find_device_close_sys(h_find))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `bluetooth_find_device_close`")
pub fn close_find_device(
  h_find : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_find)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `bluetooth_find_radio_close`")
pub fn close_find_radio(
  h_find : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(bluetooth_find_radio_close_sys(h_find))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `bluetooth_find_radio_close`")
pub fn close_find_radio(
  h_find : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_find)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `bluetooth_find_next_device`")
pub fn try_find_next_device(
  h_find : UInt64,
  pbtdi : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(bluetooth_find_next_device_sys(h_find, pbtdi))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `bluetooth_find_next_device`")
pub fn try_find_next_device(
  h_find : UInt64,
  pbtdi : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_find)
  ignore(pbtdi)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `bluetooth_find_next_radio`")
pub fn try_find_next_radio(
  h_find : UInt64,
  ph_radio : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    bluetooth_find_next_radio_sys(h_find, ph_radio),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `bluetooth_find_next_radio`")
pub fn try_find_next_radio(
  h_find : UInt64,
  ph_radio : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_find)
  ignore(ph_radio)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_remove_device(p_address : Bytes) -> Result[Unit, UInt32] {
  let st = bluetooth_remove_device(p_address)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_remove_device(p_address : Bytes) -> Result[Unit, UInt32] {
  ignore(p_address)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `bluetooth_find_first_device`")
pub fn try_find_first_device(
  pbtsp : Bytes,
  pbtdi : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  let h = bluetooth_find_first_device_sys(pbtsp, pbtdi)
  if h == 0 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(h)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `bluetooth_find_first_device`")
pub fn try_find_first_device(
  pbtsp : Bytes,
  pbtdi : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(pbtsp)
  ignore(pbtdi)
  Ok(0)
}

///|
#cfg(platform="windows")
#deprecated("use `bluetooth_find_first_radio`")
pub fn try_find_first_radio(
  pbtfrp : Bytes,
  ph_radio : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  let h = bluetooth_find_first_radio_sys(pbtfrp, ph_radio)
  if h == 0 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(h)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `bluetooth_find_first_radio`")
pub fn try_find_first_radio(
  pbtfrp : Bytes,
  ph_radio : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(pbtfrp)
  ignore(ph_radio)
  Ok(0)
}

///|
/// Deepen additions
#cfg(platform="windows")
pub fn get_device_info(h_radio : UInt64, pbtdi : Bytes) -> Result[Unit, UInt32] {
  let st = bluetooth_get_device_info(h_radio, pbtdi)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn get_device_info(h_radio : UInt64, pbtdi : Bytes) -> Result[Unit, UInt32] {
  ignore(h_radio)
  ignore(pbtdi)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_radio_info(
  h_radio : UInt64,
  p_radio_info : Bytes,
) -> Result[Unit, UInt32] {
  let st = bluetooth_get_radio_info(h_radio, p_radio_info)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn get_radio_info(
  h_radio : UInt64,
  p_radio_info : Bytes,
) -> Result[Unit, UInt32] {
  ignore(h_radio)
  ignore(p_radio_info)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn update_device_record(pbtdi : Bytes) -> Result[Unit, UInt32] {
  let st = bluetooth_update_device_record(pbtdi)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn update_device_record(pbtdi : Bytes) -> Result[Unit, UInt32] {
  ignore(pbtdi)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn enumerate_installed_services(
  h_radio : UInt64,
  pbtdi : Bytes,
  pc_service_inout : Bytes,
  p_guid_services : UInt64,
) -> Result[Unit, UInt32] {
  let st = bluetooth_enumerate_installed_services(
    h_radio, pbtdi, pc_service_inout, p_guid_services,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn enumerate_installed_services(
  h_radio : UInt64,
  pbtdi : Bytes,
  pc_service_inout : Bytes,
  p_guid_services : UInt64,
) -> Result[Unit, UInt32] {
  ignore(h_radio)
  ignore(pbtdi)
  ignore(pc_service_inout)
  ignore(p_guid_services)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn set_service_state(
  h_radio : UInt64,
  pbtdi : Bytes,
  p_guid_service : Bytes,
  dw_service_flags : UInt32,
) -> Result[Unit, UInt32] {
  let st = bluetooth_set_service_state(
    h_radio, pbtdi, p_guid_service, dw_service_flags,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn set_service_state(
  h_radio : UInt64,
  pbtdi : Bytes,
  p_guid_service : Bytes,
  dw_service_flags : UInt32,
) -> Result[Unit, UInt32] {
  ignore(h_radio)
  ignore(pbtdi)
  ignore(p_guid_service)
  ignore(dw_service_flags)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `bluetooth_unregister_authentication`")
pub fn unregister_authentication(
  h_reg_handle : Int64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    bluetooth_unregister_authentication_sys(h_reg_handle),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `bluetooth_unregister_authentication`")
pub fn unregister_authentication(
  h_reg_handle : Int64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_reg_handle)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `bluetooth_display_device_properties`")
pub fn display_device_properties(
  hwnd_parent : UInt64,
  pbtdi : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    bluetooth_display_device_properties_sys(hwnd_parent, pbtdi),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `bluetooth_display_device_properties`")
pub fn display_device_properties(
  hwnd_parent : UInt64,
  pbtdi : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hwnd_parent)
  ignore(pbtdi)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn select_devices_free(
  pbtsdp : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(bluetooth_select_devices_free(pbtsdp))
}

///|
#cfg(not(platform="windows"))
pub fn select_devices_free(
  pbtsdp : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(pbtsdp)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn set_local_service_info(
  h_radio_in : UInt64,
  p_class_guid : Bytes,
  ul_instance : UInt32,
  p_service_info_in : Bytes,
) -> Result[Unit, UInt32] {
  let st = bluetooth_set_local_service_info(
    h_radio_in, p_class_guid, ul_instance, p_service_info_in,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn set_local_service_info(
  h_radio_in : UInt64,
  p_class_guid : Bytes,
  ul_instance : UInt32,
  p_service_info_in : Bytes,
) -> Result[Unit, UInt32] {
  ignore(h_radio_in)
  ignore(p_class_guid)
  ignore(ul_instance)
  ignore(p_service_info_in)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn authenticate_device_ex(
  hwnd_parent_in : UInt64,
  h_radio_in : UInt64,
  pbtdi_inout : Bytes,
  pbt_oob_data : UInt64,
  authentication_requirement : Int32,
) -> Result[Unit, UInt32] {
  let st = bluetooth_authenticate_device_ex(
    hwnd_parent_in, h_radio_in, pbtdi_inout, pbt_oob_data, authentication_requirement,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn authenticate_device_ex(
  hwnd_parent_in : UInt64,
  h_radio_in : UInt64,
  pbtdi_inout : Bytes,
  pbt_oob_data : UInt64,
  authentication_requirement : Int32,
) -> Result[Unit, UInt32] {
  ignore(hwnd_parent_in)
  ignore(h_radio_in)
  ignore(pbtdi_inout)
  ignore(pbt_oob_data)
  ignore(authentication_requirement)
  Ok(())
}
