///|
/// Typed helpers over Errors sys bindings.
/// `AMGetErrorTextW` returns wchar count; `0` → `Err(get_last_error())`.
#cfg(platform="windows")
pub fn am_error_text_w(
  hr : Int32,
  pbuffer : UInt64,
  max_len : UInt32,
) -> Result[UInt32, @Win32Runtime.Win32Error] {
  let n = am_get_error_text_w(hr, pbuffer, max_len)
  if n == 0U {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn am_error_text_w(
  hr : Int32,
  pbuffer : UInt64,
  max_len : UInt32,
) -> Result[UInt32, @Win32Runtime.Win32Error] {
  ignore(hr)
  ignore(pbuffer)
  ignore(max_len)
  Ok(0U)
}
