///|
/// Typed helpers over Sddl sys bindings.
/// BOOL → `result_from_bool`; string SIDs / SDs via `wide_cstr_ptr` / `cstr_ptr`.
#cfg(platform="windows")
#deprecated("use `convert_security_descriptor_to_string_security_descriptor`")
pub fn security_descriptor_to_string_a(
  security_descriptor : UInt64,
  requested_string_sd_revision : UInt32,
  security_information : UInt32,
  string_security_descriptor : Bytes,
  string_security_descriptor_len : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    convert_security_descriptor_to_string_security_descriptor_a(
      security_descriptor, requested_string_sd_revision, security_information, string_security_descriptor,
      string_security_descriptor_len,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `convert_security_descriptor_to_string_security_descriptor`")
pub fn security_descriptor_to_string_a(
  security_descriptor : UInt64,
  requested_string_sd_revision : UInt32,
  security_information : UInt32,
  string_security_descriptor : Bytes,
  string_security_descriptor_len : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(security_descriptor)
  ignore(requested_string_sd_revision)
  ignore(security_information)
  ignore(string_security_descriptor)
  ignore(string_security_descriptor_len)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `convert_security_descriptor_to_string_security_descriptor`")
pub fn security_descriptor_to_string_w(
  security_descriptor : UInt64,
  requested_string_sd_revision : UInt32,
  security_information : UInt32,
  string_security_descriptor : Bytes,
  string_security_descriptor_len : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    convert_security_descriptor_to_string_security_descriptor_w(
      security_descriptor, requested_string_sd_revision, security_information, string_security_descriptor,
      string_security_descriptor_len,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `convert_security_descriptor_to_string_security_descriptor`")
pub fn security_descriptor_to_string_w(
  security_descriptor : UInt64,
  requested_string_sd_revision : UInt32,
  security_information : UInt32,
  string_security_descriptor : Bytes,
  string_security_descriptor_len : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(security_descriptor)
  ignore(requested_string_sd_revision)
  ignore(security_information)
  ignore(string_security_descriptor)
  ignore(string_security_descriptor_len)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `convert_sid_to_string_sid`")
pub fn sid_to_string_sid_a(
  sid : UInt64,
  string_sid : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(convert_sid_to_string_sid_a(sid, string_sid))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `convert_sid_to_string_sid`")
pub fn sid_to_string_sid_a(
  sid : UInt64,
  string_sid : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(sid)
  ignore(string_sid)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `convert_sid_to_string_sid`")
pub fn sid_to_string_sid_w(
  sid : UInt64,
  string_sid : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(convert_sid_to_string_sid_w(sid, string_sid))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `convert_sid_to_string_sid`")
pub fn sid_to_string_sid_w(
  sid : UInt64,
  string_sid : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(sid)
  ignore(string_sid)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `convert_string_security_descriptor_to_security_descriptor`")
pub fn string_security_descriptor_to_security_descriptor_a(
  string_security_descriptor_z : Bytes,
  string_sd_revision : UInt32,
  security_descriptor : Bytes,
  security_descriptor_size : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(string_security_descriptor_z)
  @Win32Runtime.result_from_bool(
    convert_string_security_descriptor_to_security_descriptor_a(
      @Win32Runtime.cstr_ptr(string_security_descriptor_z),
      string_sd_revision,
      security_descriptor,
      security_descriptor_size,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `convert_string_security_descriptor_to_security_descriptor`")
pub fn string_security_descriptor_to_security_descriptor_a(
  string_security_descriptor_z : Bytes,
  string_sd_revision : UInt32,
  security_descriptor : Bytes,
  security_descriptor_size : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(string_security_descriptor_z)
  ignore(string_sd_revision)
  ignore(security_descriptor)
  ignore(security_descriptor_size)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `convert_string_security_descriptor_to_security_descriptor`")
pub fn string_security_descriptor_to_security_descriptor_w(
  string_security_descriptor_w_z : Bytes,
  string_sd_revision : UInt32,
  security_descriptor : Bytes,
  security_descriptor_size : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(string_security_descriptor_w_z)
  @Win32Runtime.result_from_bool(
    convert_string_security_descriptor_to_security_descriptor_w(
      @Win32Runtime.wide_cstr_ptr(string_security_descriptor_w_z),
      string_sd_revision,
      security_descriptor,
      security_descriptor_size,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `convert_string_security_descriptor_to_security_descriptor`")
pub fn string_security_descriptor_to_security_descriptor_w(
  string_security_descriptor_w_z : Bytes,
  string_sd_revision : UInt32,
  security_descriptor : Bytes,
  security_descriptor_size : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(string_security_descriptor_w_z)
  ignore(string_sd_revision)
  ignore(security_descriptor)
  ignore(security_descriptor_size)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `convert_string_sid_to_sid`")
pub fn string_sid_to_sid_a(
  string_sid_z : Bytes,
  sid : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(string_sid_z)
  @Win32Runtime.result_from_bool(
    convert_string_sid_to_sid_a(@Win32Runtime.cstr_ptr(string_sid_z), sid),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `convert_string_sid_to_sid`")
pub fn string_sid_to_sid_a(
  string_sid_z : Bytes,
  sid : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(string_sid_z)
  ignore(sid)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `convert_string_sid_to_sid`")
pub fn string_sid_to_sid_w(
  string_sid_w_z : Bytes,
  sid : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(string_sid_w_z)
  @Win32Runtime.result_from_bool(
    convert_string_sid_to_sid_w(
      @Win32Runtime.wide_cstr_ptr(string_sid_w_z),
      sid,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `convert_string_sid_to_sid`")
pub fn string_sid_to_sid_w(
  string_sid_w_z : Bytes,
  sid : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(string_sid_w_z)
  ignore(sid)
  Ok(())
}
