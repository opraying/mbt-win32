///|
/// Typed helpers over Secext sys bindings.
/// BOOL → `result_from_bool`; account names via `wide_cstr_ptr`.
#cfg(platform="windows")
#deprecated("use `get_computer_object_name`")
pub fn computer_object_name_w(
  name_format : Int32,
  lp_name_buffer : UInt64,
  n_size : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    get_computer_object_name_w(name_format, lp_name_buffer, n_size).to_int(),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_computer_object_name`")
pub fn computer_object_name_w(
  name_format : Int32,
  lp_name_buffer : UInt64,
  n_size : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(name_format)
  ignore(lp_name_buffer)
  ignore(n_size)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_user_name_ex`")
pub fn user_name_ex_w(
  name_format : Int32,
  lp_name_buffer : UInt64,
  n_size : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    get_user_name_ex_w(name_format, lp_name_buffer, n_size).to_int(),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_user_name_ex`")
pub fn user_name_ex_w(
  name_format : Int32,
  lp_name_buffer : UInt64,
  n_size : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(name_format)
  ignore(lp_name_buffer)
  ignore(n_size)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `translate_name`")
pub fn try_translate_name_w(
  account_name_w_z : Bytes,
  account_name_format : Int32,
  desired_name_format : Int32,
  lp_translated_name : UInt64,
  n_size : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(account_name_w_z)
  @Win32Runtime.result_from_bool(
    translate_name_w(
      @Win32Runtime.wide_cstr_ptr(account_name_w_z),
      account_name_format,
      desired_name_format,
      lp_translated_name,
      n_size,
    ).to_int(),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `translate_name`")
pub fn try_translate_name_w(
  account_name_w_z : Bytes,
  account_name_format : Int32,
  desired_name_format : Int32,
  lp_translated_name : UInt64,
  n_size : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(account_name_w_z)
  ignore(account_name_format)
  ignore(desired_name_format)
  ignore(lp_translated_name)
  ignore(n_size)
  Ok(())
}
