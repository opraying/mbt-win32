///|
/// Typed helpers over Dbgeng sys bindings.
/// HRESULT → `result_from_hresult` (IDebugClient factories).
#cfg(platform="windows")
#deprecated("use `debug_connect`")
pub fn try_connect(
  remote_options_z : Bytes,
  interface_id : Bytes,
  interface_ : Bytes,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(remote_options_z)
  @Win32Runtime.result_from_hresult(
    debug_connect_sys(
      @Win32Runtime.cstr_ptr(remote_options_z),
      interface_id,
      interface_,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `debug_connect`")
pub fn try_connect(
  remote_options_z : Bytes,
  interface_id : Bytes,
  interface_ : Bytes,
) -> Result[Unit, Int32] {
  ignore(remote_options_z)
  ignore(interface_id)
  ignore(interface_)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `debug_connect_wide`")
pub fn try_connect_wide(
  remote_options_w_z : Bytes,
  interface_id : Bytes,
  interface_ : Bytes,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(remote_options_w_z)
  @Win32Runtime.result_from_hresult(
    debug_connect_wide_sys(
      @Win32Runtime.wide_cstr_ptr(remote_options_w_z),
      interface_id,
      interface_,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `debug_connect_wide`")
pub fn try_connect_wide(
  remote_options_w_z : Bytes,
  interface_id : Bytes,
  interface_ : Bytes,
) -> Result[Unit, Int32] {
  ignore(remote_options_w_z)
  ignore(interface_id)
  ignore(interface_)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `debug_create`")
pub fn try_create(
  interface_id : Bytes,
  interface_ : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(debug_create_sys(interface_id, interface_))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `debug_create`")
pub fn try_create(
  interface_id : Bytes,
  interface_ : Bytes,
) -> Result[Unit, Int32] {
  ignore(interface_id)
  ignore(interface_)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `debug_create_ex`")
pub fn try_create_ex(
  interface_id : Bytes,
  dbg_eng_options : UInt32,
  interface_ : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    debug_create_ex_sys(interface_id, dbg_eng_options, interface_),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `debug_create_ex`")
pub fn try_create_ex(
  interface_id : Bytes,
  dbg_eng_options : UInt32,
  interface_ : Bytes,
) -> Result[Unit, Int32] {
  ignore(interface_id)
  ignore(dbg_eng_options)
  ignore(interface_)
  Ok(())
}
