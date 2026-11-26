///|
/// Typed helpers over Fibersapi sys bindings.
/// BOOL → `result_from_bool`; fiber pointer is opaque `UInt64` (`0` = fail).
#cfg(platform="windows")
#deprecated("use `convert_fiber_to_thread`")
pub fn try_convert_fiber_to_thread() -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(convert_fiber_to_thread_sys())
}

///|
#cfg(not(platform="windows"))
#deprecated("use `convert_fiber_to_thread`")
pub fn try_convert_fiber_to_thread() -> Result[Unit, @Win32Runtime.Win32Error] {
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_convert_thread_to_fiber(
  lp_parameter : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_handle(convert_thread_to_fiber(lp_parameter))
}

///|
#cfg(not(platform="windows"))
pub fn try_convert_thread_to_fiber(
  lp_parameter : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(lp_parameter)
  Ok(0UL)
}

///|
#cfg(platform="windows")
pub fn delete(lp_fiber : UInt64) -> Unit {
  delete_fiber(lp_fiber)
}

///|
#cfg(not(platform="windows"))
pub fn delete(lp_fiber : UInt64) -> Unit {
  ignore(lp_fiber)
}

///|
#cfg(platform="windows")
pub fn thread_is_fiber() -> Bool {
  @Win32Runtime.bool_from_win32(is_thread_a_fiber())
}

///|
#cfg(not(platform="windows"))
pub fn thread_is_fiber() -> Bool {
  false
}

///|
#cfg(platform="windows")
pub fn switch_to(lp_fiber : UInt64) -> Unit {
  switch_to_fiber(lp_fiber)
}

///|
#cfg(not(platform="windows"))
pub fn switch_to(lp_fiber : UInt64) -> Unit {
  ignore(lp_fiber)
}
