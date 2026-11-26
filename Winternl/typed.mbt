///|
/// Typed helpers over Winternl sys bindings.
/// Rtl*: NTSTATUS (`0` = success) / BOOLEAN → `Bool` / value returns.
#cfg(platform="windows")
pub fn char_to_integer(
  string : UInt64,
  base : UInt32,
  value : Bytes,
) -> Result[Unit, UInt32] {
  let st = rtl_char_to_integer(string, base, value)
  let st = st.reinterpret_as_uint()
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn char_to_integer(
  string : UInt64,
  base : UInt32,
  value : Bytes,
) -> Result[Unit, UInt32] {
  ignore(string)
  ignore(base)
  ignore(value)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn convert_sid_to_unicode_string(
  unicode_string : Bytes,
  sid : UInt64,
  allocate_destination_string : Byte,
) -> Result[Unit, UInt32] {
  let st = rtl_convert_sid_to_unicode_string(
    unicode_string, sid, allocate_destination_string,
  )
  let st = st.reinterpret_as_uint()
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn convert_sid_to_unicode_string(
  unicode_string : Bytes,
  sid : UInt64,
  allocate_destination_string : Byte,
) -> Result[Unit, UInt32] {
  ignore(unicode_string)
  ignore(sid)
  ignore(allocate_destination_string)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn free_ansi_string(ansi_string : Bytes) -> Unit {
  rtl_free_ansi_string(ansi_string)
}

///|
#cfg(not(platform="windows"))
pub fn free_ansi_string(ansi_string : Bytes) -> Unit {
  ignore(ansi_string)
}

///|
#cfg(platform="windows")
pub fn free_oem_string(oem_string : Bytes) -> Unit {
  rtl_free_oem_string(oem_string)
}

///|
#cfg(not(platform="windows"))
pub fn free_oem_string(oem_string : Bytes) -> Unit {
  ignore(oem_string)
}

///|
#cfg(platform="windows")
pub fn free_unicode_string(unicode_string : Bytes) -> Unit {
  rtl_free_unicode_string(unicode_string)
}

///|
#cfg(not(platform="windows"))
pub fn free_unicode_string(unicode_string : Bytes) -> Unit {
  ignore(unicode_string)
}

///|
#cfg(platform="windows")
pub fn is_name_legal_dos8_dot3(
  name : Bytes,
  oem_name : Bytes,
  name_contains_spaces : UInt64,
) -> Bool {
  @Win32Runtime.bool_from_win32(
    rtl_is_name_legal_dos8_dot3(name, oem_name, name_contains_spaces).to_int(),
  )
}

///|
#cfg(not(platform="windows"))
pub fn is_name_legal_dos8_dot3(
  name : Bytes,
  oem_name : Bytes,
  name_contains_spaces : UInt64,
) -> Bool {
  ignore(name)
  ignore(oem_name)
  ignore(name_contains_spaces)
  false
}

///|
#cfg(platform="windows")
pub fn local_time_to_system_time(
  local_time : Bytes,
  system_time : Bytes,
) -> Result[Unit, UInt32] {
  let st = rtl_local_time_to_system_time(local_time, system_time)
  let st = st.reinterpret_as_uint()
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn local_time_to_system_time(
  local_time : Bytes,
  system_time : Bytes,
) -> Result[Unit, UInt32] {
  ignore(local_time)
  ignore(system_time)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn nt_status_to_dos_error(status : Int32) -> UInt32 {
  rtl_nt_status_to_dos_error(status)
}

///|
#cfg(not(platform="windows"))
pub fn nt_status_to_dos_error(status : Int32) -> UInt32 {
  ignore(status)
  0U
}

///|
#cfg(platform="windows")
pub fn time_to_seconds_since1970(time : Bytes, elapsed_seconds : Bytes) -> Bool {
  @Win32Runtime.bool_from_win32(
    rtl_time_to_seconds_since1970(time, elapsed_seconds).to_int(),
  )
}

///|
#cfg(not(platform="windows"))
pub fn time_to_seconds_since1970(time : Bytes, elapsed_seconds : Bytes) -> Bool {
  ignore(time)
  ignore(elapsed_seconds)
  false
}

///|
#cfg(platform="windows")
pub fn unicode_to_multi_byte_size(
  bytes_in_multi_byte_string : Bytes,
  unicode_string : UInt64,
  bytes_in_unicode_string : UInt32,
) -> Result[Unit, UInt32] {
  let st = rtl_unicode_to_multi_byte_size(
    bytes_in_multi_byte_string, unicode_string, bytes_in_unicode_string,
  )
  let st = st.reinterpret_as_uint()
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn unicode_to_multi_byte_size(
  bytes_in_multi_byte_string : Bytes,
  unicode_string : UInt64,
  bytes_in_unicode_string : UInt32,
) -> Result[Unit, UInt32] {
  ignore(bytes_in_multi_byte_string)
  ignore(unicode_string)
  ignore(bytes_in_unicode_string)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn uniform(seed : Bytes) -> UInt32 {
  rtl_uniform(seed)
}

///|
#cfg(not(platform="windows"))
pub fn uniform(seed : Bytes) -> UInt32 {
  ignore(seed)
  0U
}
