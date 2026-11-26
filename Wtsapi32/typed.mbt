///|
/// Typed helpers over Wtsapi32 sys bindings.
#cfg(platform="windows")
#deprecated("use `wts_active_session_exists`")
pub fn active_session_exists(
  pb_active_session_exists : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    wts_active_session_exists_sys(pb_active_session_exists),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `wts_active_session_exists`")
pub fn active_session_exists(
  pb_active_session_exists : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(pb_active_session_exists)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn close_server(h_server : UInt64) -> Unit {
  wts_close_server(h_server)
}

///|
#cfg(not(platform="windows"))
pub fn close_server(h_server : UInt64) -> Unit {
  ignore(h_server)
  ()
}

///|
#cfg(platform="windows")
#deprecated("use `wts_disconnect_session`")
pub fn disconnect_session(
  h_server : UInt64,
  session_id : UInt32,
  b_wait : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    wts_disconnect_session_sys(h_server, session_id, b_wait),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `wts_disconnect_session`")
pub fn disconnect_session(
  h_server : UInt64,
  session_id : UInt32,
  b_wait : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_server)
  ignore(session_id)
  ignore(b_wait)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn enable_child_sessions(
  b_enable : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(wts_enable_child_sessions(b_enable))
}

///|
#cfg(not(platform="windows"))
pub fn enable_child_sessions(
  b_enable : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(b_enable)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn free_memory(p_memory : UInt64) -> Unit {
  wts_free_memory(p_memory)
}

///|
#cfg(not(platform="windows"))
pub fn free_memory(p_memory : UInt64) -> Unit {
  ignore(p_memory)
  ()
}

///|
#cfg(platform="windows")
#deprecated("use `wts_get_child_session_id`")
pub fn get_child_session_id(
  p_session_id : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(wts_get_child_session_id_sys(p_session_id))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `wts_get_child_session_id`")
pub fn get_child_session_id(
  p_session_id : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(p_session_id)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `wts_is_child_sessions_enabled`")
pub fn is_child_sessions_enabled(
  pb_enabled : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(wts_is_child_sessions_enabled_sys(pb_enabled))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `wts_is_child_sessions_enabled`")
pub fn is_child_sessions_enabled(
  pb_enabled : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(pb_enabled)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `wts_logoff_session`")
pub fn logoff_session(
  h_server : UInt64,
  session_id : UInt32,
  b_wait : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    wts_logoff_session_sys(h_server, session_id, b_wait),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `wts_logoff_session`")
pub fn logoff_session(
  h_server : UInt64,
  session_id : UInt32,
  b_wait : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_server)
  ignore(session_id)
  ignore(b_wait)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn open_server_a(
  p_server_name : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(p_server_name)
  @Win32Runtime.result_from_handle(
    wts_open_server_a(@Win32Runtime.cstr_ptr(p_server_name)),
  )
}

///|
#cfg(not(platform="windows"))
pub fn open_server_a(
  p_server_name : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(p_server_name)
  Ok(0UL)
}

///|
#cfg(platform="windows")
pub fn open_server_w(
  p_server_name : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(p_server_name)
  @Win32Runtime.result_from_handle(
    wts_open_server_w(@Win32Runtime.wide_cstr_ptr(p_server_name)),
  )
}

///|
#cfg(not(platform="windows"))
pub fn open_server_w(
  p_server_name : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(p_server_name)
  Ok(0UL)
}

///|
#cfg(platform="windows")
#deprecated("use `wts_un_register_session_notification`")
pub fn un_register_session_notification(
  h_wnd : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    wts_un_register_session_notification_sys(h_wnd),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `wts_un_register_session_notification`")
pub fn un_register_session_notification(
  h_wnd : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_wnd)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `wts_virtual_channel_close`")
pub fn virtual_channel_close(
  h_channel_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    wts_virtual_channel_close_sys(h_channel_handle),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `wts_virtual_channel_close`")
pub fn virtual_channel_close(
  h_channel_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_channel_handle)
  Ok(())
}
