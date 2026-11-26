///|
/// Typed helpers over Handleapi sys bindings.
#cfg(platform="windows")
#deprecated("use `close_handle`")
pub fn close(h : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(close_handle_sys(h))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `close_handle`")
pub fn close(h : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn close_checked(h : UInt64) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_win32_bool(close_handle_sys(h))
}

///|
#cfg(not(platform="windows"))
pub fn close_checked(h : UInt64) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(h)
  @Win32Runtime.check_win32_bool(1)
}

///|
pub fn close_owned(
  h : @Win32Runtime.OwnedHandle,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  h.close()
}

///|
pub fn wrap_handle(raw : UInt64) -> @Win32Runtime.OwnedHandle? {
  @Win32Runtime.OwnedHandle::from_raw(raw)
}

///|
pub fn wrap_handle_checked(
  raw : UInt64,
) -> @Win32Runtime.OwnedHandle raise @Win32Runtime.Win32Failure {
  @Win32Runtime.OwnedHandle::from_raw_checked(raw)
}
