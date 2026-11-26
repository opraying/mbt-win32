///|
/// Typed helpers over Powrprof sys bindings.
/// BOOL → `result_from_bool`.
#cfg(platform="windows")
pub fn try_can_user_write_pwr_scheme() -> Bool {
  @Win32Runtime.bool_from_win32(can_user_write_pwr_scheme().to_int())
}

///|
#cfg(not(platform="windows"))
pub fn try_can_user_write_pwr_scheme() -> Bool {
  false
}

///|
#cfg(platform="windows")
#deprecated("use `delete_pwr_scheme`")
pub fn try_delete_pwr_scheme(
  ui_id : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(delete_pwr_scheme_sys(ui_id).to_int())
}

///|
#cfg(not(platform="windows"))
#deprecated("use `delete_pwr_scheme`")
pub fn try_delete_pwr_scheme(
  ui_id : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(ui_id)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_device_power_close() -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(device_power_close().to_int())
}

///|
#cfg(not(platform="windows"))
pub fn try_device_power_close() -> Result[Unit, @Win32Runtime.Win32Error] {
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_device_power_open(
  debug_mask : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(device_power_open(debug_mask).to_int())
}

///|
#cfg(not(platform="windows"))
pub fn try_device_power_open(
  debug_mask : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(debug_mask)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_active_pwr_scheme`")
pub fn try_get_active_pwr_scheme(
  pui_id : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(get_active_pwr_scheme_sys(pui_id).to_int())
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_active_pwr_scheme`")
pub fn try_get_active_pwr_scheme(
  pui_id : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(pui_id)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_pwr_disk_spindown_range`")
pub fn try_get_pwr_disk_spindown_range(
  pui_max : Bytes,
  pui_min : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    get_pwr_disk_spindown_range_sys(pui_max, pui_min).to_int(),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_pwr_disk_spindown_range`")
pub fn try_get_pwr_disk_spindown_range(
  pui_max : Bytes,
  pui_min : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(pui_max)
  ignore(pui_min)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_is_pwr_hibernate_allowed() -> Bool {
  @Win32Runtime.bool_from_win32(is_pwr_hibernate_allowed().to_int())
}

///|
#cfg(not(platform="windows"))
pub fn try_is_pwr_hibernate_allowed() -> Bool {
  false
}

///|
#cfg(platform="windows")
pub fn try_is_pwr_shutdown_allowed() -> Bool {
  @Win32Runtime.bool_from_win32(is_pwr_shutdown_allowed().to_int())
}

///|
#cfg(not(platform="windows"))
pub fn try_is_pwr_shutdown_allowed() -> Bool {
  false
}

///|
#cfg(platform="windows")
pub fn try_is_pwr_suspend_allowed() -> Bool {
  @Win32Runtime.bool_from_win32(is_pwr_suspend_allowed().to_int())
}

///|
#cfg(not(platform="windows"))
pub fn try_is_pwr_suspend_allowed() -> Bool {
  false
}
