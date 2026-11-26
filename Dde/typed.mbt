///|
/// Typed helpers over Dde sys bindings.
/// BOOL pack/unpack helpers → `result_from_bool`; LPARAM pack/reuse stay values.
#cfg(platform="windows")
pub fn free_lparam(
  msg : UInt32,
  l_param : Int64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(free_dd_el_param(msg, l_param))
}

///|
#cfg(not(platform="windows"))
pub fn free_lparam(
  msg : UInt32,
  l_param : Int64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(msg)
  ignore(l_param)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `impersonate_dde_client_window`")
pub fn impersonate_client_window(
  h_wnd_client : UInt64,
  h_wnd_server : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    impersonate_dde_client_window_sys(h_wnd_client, h_wnd_server),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `impersonate_dde_client_window`")
pub fn impersonate_client_window(
  h_wnd_client : UInt64,
  h_wnd_server : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_wnd_client)
  ignore(h_wnd_server)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn pack_lparam(msg : UInt32, ui_lo : UInt64, ui_hi : UInt64) -> Int64 {
  pack_dd_el_param(msg, ui_lo, ui_hi)
}

///|
#cfg(not(platform="windows"))
pub fn pack_lparam(msg : UInt32, ui_lo : UInt64, ui_hi : UInt64) -> Int64 {
  ignore(msg)
  ignore(ui_lo)
  ignore(ui_hi)
  0L
}

///|
#cfg(platform="windows")
pub fn reuse_lparam(
  l_param : Int64,
  msg_in : UInt32,
  msg_out : UInt32,
  ui_lo : UInt64,
  ui_hi : UInt64,
) -> Int64 {
  reuse_dd_el_param(l_param, msg_in, msg_out, ui_lo, ui_hi)
}

///|
#cfg(not(platform="windows"))
pub fn reuse_lparam(
  l_param : Int64,
  msg_in : UInt32,
  msg_out : UInt32,
  ui_lo : UInt64,
  ui_hi : UInt64,
) -> Int64 {
  ignore(l_param)
  ignore(msg_in)
  ignore(msg_out)
  ignore(ui_lo)
  ignore(ui_hi)
  0L
}

///|
#cfg(platform="windows")
#deprecated("use `unpack_dd_el_param`")
pub fn unpack_lparam(
  msg : UInt32,
  l_param : Int64,
  pui_lo : Bytes,
  pui_hi : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    unpack_dd_el_param_sys(msg, l_param, pui_lo, pui_hi),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `unpack_dd_el_param`")
pub fn unpack_lparam(
  msg : UInt32,
  l_param : Int64,
  pui_lo : Bytes,
  pui_hi : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(msg)
  ignore(l_param)
  ignore(pui_lo)
  ignore(pui_hi)
  Ok(())
}
