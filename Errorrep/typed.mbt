///|
/// Typed helpers over Errorrep sys bindings (faultrep.dll).
/// BOOL → `result_from_bool`; wide app names via `wide_cstr_ptr`.
#cfg(platform="windows")
#deprecated("use `add_er_excluded_application`")
pub fn try_add_er_excluded_application_w(
  application_w_z : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(application_w_z)
  @Win32Runtime.result_from_bool(
    add_er_excluded_application_w(@Win32Runtime.wide_cstr_ptr(application_w_z)),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `add_er_excluded_application`")
pub fn try_add_er_excluded_application_w(
  application_w_z : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(application_w_z)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `wer_report_hang`")
pub fn try_wer_report_hang(
  hwnd_hung_app : UInt64,
  pwz_hung_application_name : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    wer_report_hang_sys(hwnd_hung_app, pwz_hung_application_name),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `wer_report_hang`")
pub fn try_wer_report_hang(
  hwnd_hung_app : UInt64,
  pwz_hung_application_name : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hwnd_hung_app)
  ignore(pwz_hung_application_name)
  Ok(())
}
