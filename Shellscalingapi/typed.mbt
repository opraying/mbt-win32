///|
/// Typed helpers over Shellscalingapi sys bindings.
/// HRESULT → `result_from_hresult`; scale/DPI queries that return values stay raw.
#cfg(platform="windows")
pub fn dpi_for_monitor(
  hmonitor : UInt64,
  dpi_type : Int32,
  dpi_x : Bytes,
  dpi_y : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    get_dpi_for_monitor(hmonitor, dpi_type, dpi_x, dpi_y),
  )
}

///|
#cfg(not(platform="windows"))
pub fn dpi_for_monitor(
  hmonitor : UInt64,
  dpi_type : Int32,
  dpi_x : Bytes,
  dpi_y : Bytes,
) -> Result[Unit, Int32] {
  ignore(hmonitor)
  ignore(dpi_type)
  ignore(dpi_x)
  ignore(dpi_y)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn dpi_for_shell_ui_component(param0 : Int32) -> UInt32 {
  get_dpi_for_shell_ui_component(param0)
}

///|
#cfg(not(platform="windows"))
pub fn dpi_for_shell_ui_component(param0 : Int32) -> UInt32 {
  ignore(param0)
  0U
}

///|
#cfg(platform="windows")
pub fn process_dpi_awareness(
  hprocess : UInt64,
  value : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(get_process_dpi_awareness(hprocess, value))
}

///|
#cfg(not(platform="windows"))
pub fn process_dpi_awareness(
  hprocess : UInt64,
  value : Bytes,
) -> Result[Unit, Int32] {
  ignore(hprocess)
  ignore(value)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn scale_factor_for_device(device_type : Int32) -> Int32 {
  get_scale_factor_for_device(device_type)
}

///|
#cfg(not(platform="windows"))
pub fn scale_factor_for_device(device_type : Int32) -> Int32 {
  ignore(device_type)
  0
}

///|
#cfg(platform="windows")
pub fn scale_factor_for_monitor(
  h_mon : UInt64,
  p_scale : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    get_scale_factor_for_monitor(h_mon, p_scale),
  )
}

///|
#cfg(not(platform="windows"))
pub fn scale_factor_for_monitor(
  h_mon : UInt64,
  p_scale : Bytes,
) -> Result[Unit, Int32] {
  ignore(h_mon)
  ignore(p_scale)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_register_scale_change_event(
  h_event : UInt64,
  pdw_cookie : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    register_scale_change_event(h_event, pdw_cookie),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_register_scale_change_event(
  h_event : UInt64,
  pdw_cookie : Bytes,
) -> Result[Unit, Int32] {
  ignore(h_event)
  ignore(pdw_cookie)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_revoke_scale_change_notifications(
  display_device : Int32,
  dw_cookie : UInt32,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    revoke_scale_change_notifications(display_device, dw_cookie),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_revoke_scale_change_notifications(
  display_device : Int32,
  dw_cookie : UInt32,
) -> Result[Unit, Int32] {
  ignore(display_device)
  ignore(dw_cookie)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_unregister_scale_change_event(
  dw_cookie : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(unregister_scale_change_event(dw_cookie))
}

///|
#cfg(not(platform="windows"))
pub fn try_unregister_scale_change_event(
  dw_cookie : UInt64,
) -> Result[Unit, Int32] {
  ignore(dw_cookie)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_register_scale_change_notifications(
  display_device : Int32,
  hwnd_notify : UInt64,
  u_msg_notify : UInt32,
  pdw_cookie : Bytes,
) -> Result[Unit, Int32] {
  let hr = register_scale_change_notifications(
    display_device, hwnd_notify, u_msg_notify, pdw_cookie,
  )
  if hr == 0 {
    Ok(())
  } else {
    Err(hr)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_register_scale_change_notifications(
  display_device : Int32,
  hwnd_notify : UInt64,
  u_msg_notify : UInt32,
  pdw_cookie : Bytes,
) -> Result[Unit, Int32] {
  ignore(display_device)
  ignore(hwnd_notify)
  ignore(u_msg_notify)
  ignore(pdw_cookie)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_set_process_dpi_awareness_context(
  value : UInt64,
) -> Result[Unit, Int32] {
  let hr = set_process_dpi_awareness_context(value)
  if hr == 0 {
    Ok(())
  } else {
    Err(hr)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_set_process_dpi_awareness_context(
  value : UInt64,
) -> Result[Unit, Int32] {
  ignore(value)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn dpi_for_system() -> UInt32 {
  get_dpi_for_system()
}

///|
#cfg(not(platform="windows"))
pub fn dpi_for_system() -> UInt32 {
  96U
}

///|
#cfg(platform="windows")
pub fn dpi_for_window(hwnd : UInt64) -> UInt32 {
  get_dpi_for_window(hwnd)
}

///|
#cfg(not(platform="windows"))
pub fn dpi_for_window(hwnd : UInt64) -> UInt32 {
  ignore(hwnd)
  96U
}

///|
#cfg(platform="windows")
pub fn system_dpi_for_process(h_process : UInt64) -> UInt32 {
  get_system_dpi_for_process(h_process)
}

///|
#cfg(not(platform="windows"))
pub fn system_dpi_for_process(h_process : UInt64) -> UInt32 {
  ignore(h_process)
  96U
}

///|
#cfg(platform="windows")
pub fn thread_dpi_awareness_context() -> UInt64 {
  get_thread_dpi_awareness_context()
}

///|
#cfg(not(platform="windows"))
pub fn thread_dpi_awareness_context() -> UInt64 {
  0
}

///|
#cfg(platform="windows")
pub fn try_set_thread_dpi_awareness_context(dpi_context : UInt64) -> UInt64 {
  set_thread_dpi_awareness_context(dpi_context)
}

///|
#cfg(not(platform="windows"))
pub fn try_set_thread_dpi_awareness_context(dpi_context : UInt64) -> UInt64 {
  ignore(dpi_context)
  0
}
