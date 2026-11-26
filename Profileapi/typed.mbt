///|
/// Typed helpers over Profileapi sys bindings.
#cfg(platform="windows")
#deprecated("use `query_performance_counter`")
pub fn performance_counter() -> Result[UInt64, @Win32Runtime.Win32Error] {
  let buf = Bytes::make(SIZEOF_LARGE_INTEGER, 0)
  match @Win32Runtime.result_from_bool(query_performance_counter_sys(buf)) {
    Ok(_) => Ok(@Win32Runtime.read_u64_le(buf, 0))
    Err(e) => Err(e)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `query_performance_counter`")
pub fn performance_counter() -> Result[UInt64, @Win32Runtime.Win32Error] {
  Ok(0UL)
}

///|
#cfg(platform="windows")
#deprecated("use `query_performance_frequency`")
pub fn performance_frequency() -> Result[UInt64, @Win32Runtime.Win32Error] {
  let buf = Bytes::make(SIZEOF_LARGE_INTEGER, 0)
  match @Win32Runtime.result_from_bool(query_performance_frequency_sys(buf)) {
    Ok(_) => Ok(@Win32Runtime.read_u64_le(buf, 0))
    Err(e) => Err(e)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `query_performance_frequency`")
pub fn performance_frequency() -> Result[UInt64, @Win32Runtime.Win32Error] {
  Ok(0UL)
}
