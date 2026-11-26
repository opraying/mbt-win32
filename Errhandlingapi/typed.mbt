///|
/// Typed helpers over Errhandlingapi sys bindings.
/// No `@Win32Runtime` import — Runtime already depends on this package for last-error.
#cfg(platform="windows")
pub fn last_error() -> UInt32 {
  get_last_error()
}

///|
#cfg(not(platform="windows"))
pub fn last_error() -> UInt32 {
  0U
}

///|
#cfg(platform="windows")
pub fn set_error(code : UInt32) -> Unit {
  set_last_error(code)
}

///|
#cfg(not(platform="windows"))
pub fn set_error(code : UInt32) -> Unit {
  ignore(code)
}

///|
#cfg(platform="windows")
pub fn try_fatal_app_exit_w(
  u_action : UInt32,
  lp_message_text : UInt64,
) -> Unit {
  fatal_app_exit_w(u_action, lp_message_text)
}

///|
#cfg(not(platform="windows"))
pub fn try_fatal_app_exit_w(
  u_action : UInt32,
  lp_message_text : UInt64,
) -> Unit {
  ignore(u_action)
  ignore(lp_message_text)
}

///|
#cfg(platform="windows")
pub fn try_fatal_app_exit_a(
  u_action : UInt32,
  lp_message_text : UInt64,
) -> Unit {
  fatal_app_exit_a(u_action, lp_message_text)
}

///|
#cfg(not(platform="windows"))
pub fn try_fatal_app_exit_a(
  u_action : UInt32,
  lp_message_text : UInt64,
) -> Unit {
  ignore(u_action)
  ignore(lp_message_text)
}

///|
#cfg(platform="windows")
pub fn try_set_unhandled_exception_filter(
  lp_top_level_exception_filter : UInt64,
) -> UInt64 {
  set_unhandled_exception_filter(lp_top_level_exception_filter)
}

///|
#cfg(not(platform="windows"))
pub fn try_set_unhandled_exception_filter(
  lp_top_level_exception_filter : UInt64,
) -> UInt64 {
  ignore(lp_top_level_exception_filter)
  0UL
}

///|
#cfg(platform="windows")
pub fn try_add_vectored_exception_handler(
  first : UInt32,
  handler : UInt64,
) -> UInt64 {
  add_vectored_exception_handler(first, handler)
}

///|
#cfg(not(platform="windows"))
pub fn try_add_vectored_exception_handler(
  first : UInt32,
  handler : UInt64,
) -> UInt64 {
  ignore(first)
  ignore(handler)
  0UL
}

///|
#cfg(platform="windows")
pub fn try_remove_vectored_exception_handler(handle : UInt64) -> UInt32 {
  remove_vectored_exception_handler(handle)
}

///|
#cfg(not(platform="windows"))
pub fn try_remove_vectored_exception_handler(handle : UInt64) -> UInt32 {
  ignore(handle)
  0U
}

///|
#cfg(platform="windows")
pub fn try_raise_exception(
  dw_exception_code : UInt32,
  dw_exception_flags : UInt32,
  n_number_of_arguments : UInt32,
  lp_arguments : UInt64,
) -> Unit {
  raise_exception(
    dw_exception_code, dw_exception_flags, n_number_of_arguments, lp_arguments,
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_raise_exception(
  dw_exception_code : UInt32,
  dw_exception_flags : UInt32,
  n_number_of_arguments : UInt32,
  lp_arguments : UInt64,
) -> Unit {
  ignore(dw_exception_code)
  ignore(dw_exception_flags)
  ignore(n_number_of_arguments)
  ignore(lp_arguments)
}

///|
#cfg(platform="windows")
pub fn try_add_vectored_continue_handler(
  first : UInt32,
  handler : UInt64,
) -> UInt64 {
  add_vectored_continue_handler(first, handler)
}

///|
#cfg(not(platform="windows"))
pub fn try_add_vectored_continue_handler(
  first : UInt32,
  handler : UInt64,
) -> UInt64 {
  ignore(first)
  ignore(handler)
  0UL
}

///|
#cfg(platform="windows")
pub fn try_remove_vectored_continue_handler(handle : UInt64) -> UInt32 {
  remove_vectored_continue_handler(handle)
}

///|
#cfg(not(platform="windows"))
pub fn try_remove_vectored_continue_handler(handle : UInt64) -> UInt32 {
  ignore(handle)
  0U
}

///|
#cfg(platform="windows")
pub fn try_unhandled_exception_filter(exception_info : Bytes) -> Int32 {
  unhandled_exception_filter(exception_info)
}

///|
#cfg(not(platform="windows"))
pub fn try_unhandled_exception_filter(exception_info : Bytes) -> Int32 {
  ignore(exception_info)
  0
}
