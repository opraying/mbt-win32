///|
/// Typed helpers over Newdev sys bindings.
/// Device install: BOOL → `result_from_bool`; wide paths via `wide_cstr_ptr`.

#cfg(platform="windows")
#deprecated("use `di_install_device`")
pub fn try_di_install_device(
  hwnd_parent : UInt64,
  device_info_set : UInt64,
  device_info_data : Bytes,
  driver_info_data : UInt64,
  flags : UInt,
  need_reboot : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    di_install_device_sys(
      hwnd_parent,
      device_info_set,
      device_info_data,
      driver_info_data,
      flags,
      need_reboot,
    ),
  )
}

#cfg(not(platform="windows"))
#deprecated("use `di_install_device`")
pub fn try_di_install_device(
  hwnd_parent : UInt64,
  device_info_set : UInt64,
  device_info_data : Bytes,
  driver_info_data : UInt64,
  flags : UInt,
  need_reboot : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hwnd_parent)
  ignore(device_info_set)
  ignore(device_info_data)
  ignore(driver_info_data)
  ignore(flags)
  ignore(need_reboot)
  Ok(())
}

#cfg(platform="windows")
#deprecated("use `di_install_driver`")
pub fn try_di_install_driver_w(
  hwnd_parent : UInt64,
  inf_path_w_z : Bytes,
  flags : UInt,
  need_reboot : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(inf_path_w_z)
  @Win32Runtime.result_from_bool(
    di_install_driver_w(
      hwnd_parent,
      @Win32Runtime.wide_cstr_ptr(inf_path_w_z),
      flags,
      need_reboot,
    ),
  )
}

#cfg(not(platform="windows"))
#deprecated("use `di_install_driver`")
pub fn try_di_install_driver_w(
  hwnd_parent : UInt64,
  inf_path_w_z : Bytes,
  flags : UInt,
  need_reboot : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hwnd_parent)
  ignore(inf_path_w_z)
  ignore(flags)
  ignore(need_reboot)
  Ok(())
}

#cfg(platform="windows")
#deprecated("use `di_rollback_driver`")
pub fn try_di_rollback_driver(
  device_info_set : UInt64,
  device_info_data : Bytes,
  hwnd_parent : UInt64,
  flags : UInt,
  need_reboot : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    di_rollback_driver_sys(
      device_info_set,
      device_info_data,
      hwnd_parent,
      flags,
      need_reboot,
    ),
  )
}

#cfg(not(platform="windows"))
#deprecated("use `di_rollback_driver`")
pub fn try_di_rollback_driver(
  device_info_set : UInt64,
  device_info_data : Bytes,
  hwnd_parent : UInt64,
  flags : UInt,
  need_reboot : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(device_info_set)
  ignore(device_info_data)
  ignore(hwnd_parent)
  ignore(flags)
  ignore(need_reboot)
  Ok(())
}

#cfg(platform="windows")
#deprecated("use `di_show_update_device`")
pub fn try_di_show_update_device(
  hwnd_parent : UInt64,
  device_info_set : UInt64,
  device_info_data : Bytes,
  flags : UInt32,
  need_reboot : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    di_show_update_device_sys(
      hwnd_parent,
      device_info_set,
      device_info_data,
      flags,
      need_reboot,
    ),
  )
}

#cfg(not(platform="windows"))
#deprecated("use `di_show_update_device`")
pub fn try_di_show_update_device(
  hwnd_parent : UInt64,
  device_info_set : UInt64,
  device_info_data : Bytes,
  flags : UInt32,
  need_reboot : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hwnd_parent)
  ignore(device_info_set)
  ignore(device_info_data)
  ignore(flags)
  ignore(need_reboot)
  Ok(())
}

#cfg(platform="windows")
#deprecated("use `di_uninstall_device`")
pub fn try_di_uninstall_device(
  hwnd_parent : UInt64,
  device_info_set : UInt64,
  device_info_data : Bytes,
  flags : UInt32,
  need_reboot : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    di_uninstall_device_sys(
      hwnd_parent,
      device_info_set,
      device_info_data,
      flags,
      need_reboot,
    ),
  )
}

#cfg(not(platform="windows"))
#deprecated("use `di_uninstall_device`")
pub fn try_di_uninstall_device(
  hwnd_parent : UInt64,
  device_info_set : UInt64,
  device_info_data : Bytes,
  flags : UInt32,
  need_reboot : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hwnd_parent)
  ignore(device_info_set)
  ignore(device_info_data)
  ignore(flags)
  ignore(need_reboot)
  Ok(())
}

#cfg(platform="windows")
#deprecated("use `di_uninstall_driver`")
pub fn try_di_uninstall_driver_w(
  hwnd_parent : UInt64,
  inf_path_w_z : Bytes,
  flags : UInt,
  need_reboot : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(inf_path_w_z)
  @Win32Runtime.result_from_bool(
    di_uninstall_driver_w(
      hwnd_parent,
      @Win32Runtime.wide_cstr_ptr(inf_path_w_z),
      flags,
      need_reboot,
    ),
  )
}

#cfg(not(platform="windows"))
#deprecated("use `di_uninstall_driver`")
pub fn try_di_uninstall_driver_w(
  hwnd_parent : UInt64,
  inf_path_w_z : Bytes,
  flags : UInt,
  need_reboot : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hwnd_parent)
  ignore(inf_path_w_z)
  ignore(flags)
  ignore(need_reboot)
  Ok(())
}

#cfg(platform="windows")
#deprecated("use `update_driver_for_plug_and_play_devices`")
pub fn try_update_driver_for_plug_and_play_devices_w(
  hwnd_parent : UInt64,
  hardware_id_w_z : Bytes,
  full_inf_path_w_z : Bytes,
  install_flags : UInt,
  b_reboot_required : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(hardware_id_w_z)
  defer @Win32Runtime.keep_alive(full_inf_path_w_z)
  @Win32Runtime.result_from_bool(
    update_driver_for_plug_and_play_devices_w(
      hwnd_parent,
      @Win32Runtime.wide_cstr_ptr(hardware_id_w_z),
      @Win32Runtime.wide_cstr_ptr(full_inf_path_w_z),
      install_flags,
      b_reboot_required,
    ),
  )
}

#cfg(not(platform="windows"))
#deprecated("use `update_driver_for_plug_and_play_devices`")
pub fn try_update_driver_for_plug_and_play_devices_w(
  hwnd_parent : UInt64,
  hardware_id_w_z : Bytes,
  full_inf_path_w_z : Bytes,
  install_flags : UInt,
  b_reboot_required : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hwnd_parent)
  ignore(hardware_id_w_z)
  ignore(full_inf_path_w_z)
  ignore(install_flags)
  ignore(b_reboot_required)
  Ok(())
}