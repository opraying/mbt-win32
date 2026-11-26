///|
/// Typed helpers over Objbase sys bindings.
#cfg(platform="windows")
pub fn try_co_initialize() -> Result[Unit, Int32] {
  let hr = co_initialize(@Win32Runtime.null_ptr())
  if hr >= 0 {
    Ok(())
  } else {
    Err(hr)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_co_initialize() -> Result[Unit, Int32] {
  Ok(())
}
