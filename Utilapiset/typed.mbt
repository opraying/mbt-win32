///|
/// Typed helpers over Utilapiset sys bindings.
/// `Beep` → `result_from_bool`; Encode/DecodePointer are pass-through.
#cfg(platform="windows")
#deprecated("use `beep`")
pub fn try_beep(
  dw_freq : UInt32,
  dw_duration : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(beep_sys(dw_freq, dw_duration))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `beep`")
pub fn try_beep(
  dw_freq : UInt32,
  dw_duration : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(dw_freq)
  ignore(dw_duration)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_decode_pointer(ptr : UInt64) -> UInt64 {
  decode_pointer(ptr)
}

///|
#cfg(not(platform="windows"))
pub fn try_decode_pointer(ptr : UInt64) -> UInt64 {
  ignore(ptr)
  0UL
}

///|
#cfg(platform="windows")
pub fn try_decode_system_pointer(ptr : UInt64) -> UInt64 {
  decode_system_pointer(ptr)
}

///|
#cfg(not(platform="windows"))
pub fn try_decode_system_pointer(ptr : UInt64) -> UInt64 {
  ignore(ptr)
  0UL
}

///|
#cfg(platform="windows")
pub fn try_encode_pointer(ptr : UInt64) -> UInt64 {
  encode_pointer(ptr)
}

///|
#cfg(not(platform="windows"))
pub fn try_encode_pointer(ptr : UInt64) -> UInt64 {
  ignore(ptr)
  0UL
}

///|
#cfg(platform="windows")
pub fn try_encode_system_pointer(ptr : UInt64) -> UInt64 {
  encode_system_pointer(ptr)
}

///|
#cfg(not(platform="windows"))
pub fn try_encode_system_pointer(ptr : UInt64) -> UInt64 {
  ignore(ptr)
  0UL
}

///|
#cfg(platform="windows")
#deprecated("use `encode_remote_pointer`")
pub fn try_encode_remote_pointer(
  process_handle : UInt64,
  ptr : UInt64,
  encoded_ptr : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    encode_remote_pointer_sys(process_handle, ptr, encoded_ptr),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `encode_remote_pointer`")
pub fn try_encode_remote_pointer(
  process_handle : UInt64,
  ptr : UInt64,
  encoded_ptr : Bytes,
) -> Result[Unit, Int32] {
  ignore(process_handle)
  ignore(ptr)
  ignore(encoded_ptr)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `decode_remote_pointer`")
pub fn try_decode_remote_pointer(
  process_handle : UInt64,
  ptr : UInt64,
  decoded_ptr : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    decode_remote_pointer_sys(process_handle, ptr, decoded_ptr),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `decode_remote_pointer`")
pub fn try_decode_remote_pointer(
  process_handle : UInt64,
  ptr : UInt64,
  decoded_ptr : Bytes,
) -> Result[Unit, Int32] {
  ignore(process_handle)
  ignore(ptr)
  ignore(decoded_ptr)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn bad_read_ptr(lp : UInt64, ucb : UInt64) -> Bool {
  is_bad_read_ptr(lp, ucb) != 0
}

///|
#cfg(not(platform="windows"))
pub fn bad_read_ptr(lp : UInt64, ucb : UInt64) -> Bool {
  ignore(lp)
  ignore(ucb)
  false
}

///|
#cfg(platform="windows")
pub fn bad_write_ptr(lp : UInt64, ucb : UInt64) -> Bool {
  is_bad_write_ptr(lp, ucb) != 0
}

///|
#cfg(not(platform="windows"))
pub fn bad_write_ptr(lp : UInt64, ucb : UInt64) -> Bool {
  ignore(lp)
  ignore(ucb)
  false
}

///|
#cfg(platform="windows")
pub fn bad_string_ptr_w(lpsz : UInt64, ucch_max : UInt64) -> Bool {
  is_bad_string_ptr_w(lpsz, ucch_max) != 0
}

///|
#cfg(not(platform="windows"))
pub fn bad_string_ptr_w(lpsz : UInt64, ucch_max : UInt64) -> Bool {
  ignore(lpsz)
  ignore(ucch_max)
  false
}
