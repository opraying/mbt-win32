///|
/// Typed helpers over Htmlhelp sys bindings.
/// `HtmlHelpW` returns an HWND; wide file via `wide_cstr_ptr`.
#cfg(platform="windows")
#deprecated("use `html_help`")
pub fn help_w(
  hwnd_caller : UInt64,
  file_w_z : Bytes,
  u_command : UInt32,
  dw_data : UInt64,
) -> UInt64 {
  defer @Win32Runtime.keep_alive(file_w_z)
  html_help_w(
    hwnd_caller,
    @Win32Runtime.wide_cstr_ptr(file_w_z),
    u_command,
    dw_data,
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `html_help`")
pub fn help_w(
  hwnd_caller : UInt64,
  file_w_z : Bytes,
  u_command : UInt32,
  dw_data : UInt64,
) -> UInt64 {
  ignore(hwnd_caller)
  ignore(file_w_z)
  ignore(u_command)
  ignore(dw_data)
  0UL
}
