///|
/// Typed helpers over Appmodel sys bindings.
/// Package APIs return WIN32_ERROR (`0` = success); `CheckIsMSIXPackage` is HRESULT.
#cfg(platform="windows")
fn result_from_win32_error(st : UInt32) -> Result[Unit, UInt32] {
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(platform="windows")
#deprecated("use `get_current_package_full_name`")
pub fn try_get_current_package_full_name(
  package_full_name_length : Bytes,
  package_full_name : UInt64,
) -> Result[Unit, UInt32] {
  result_from_win32_error(
    get_current_package_full_name_sys(
      package_full_name_length, package_full_name,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_current_package_full_name`")
pub fn try_get_current_package_full_name(
  package_full_name_length : Bytes,
  package_full_name : UInt64,
) -> Result[Unit, UInt32] {
  ignore(package_full_name_length)
  ignore(package_full_name)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_current_package_family_name`")
pub fn try_get_current_package_family_name(
  package_family_name_length : Bytes,
  package_family_name : UInt64,
) -> Result[Unit, UInt32] {
  result_from_win32_error(
    get_current_package_family_name_sys(
      package_family_name_length, package_family_name,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_current_package_family_name`")
pub fn try_get_current_package_family_name(
  package_family_name_length : Bytes,
  package_family_name : UInt64,
) -> Result[Unit, UInt32] {
  ignore(package_family_name_length)
  ignore(package_family_name)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_current_package_path`")
pub fn try_get_current_package_path(
  path_length : Bytes,
  path : UInt64,
) -> Result[Unit, UInt32] {
  result_from_win32_error(get_current_package_path_sys(path_length, path))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_current_package_path`")
pub fn try_get_current_package_path(
  path_length : Bytes,
  path : UInt64,
) -> Result[Unit, UInt32] {
  ignore(path_length)
  ignore(path)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_current_package_id`")
pub fn try_get_current_package_id(
  buffer_length : Bytes,
  buffer : UInt64,
) -> Result[Unit, UInt32] {
  result_from_win32_error(get_current_package_id_sys(buffer_length, buffer))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_current_package_id`")
pub fn try_get_current_package_id(
  buffer_length : Bytes,
  buffer : UInt64,
) -> Result[Unit, UInt32] {
  ignore(buffer_length)
  ignore(buffer)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_current_application_user_model_id`")
pub fn try_get_current_application_user_model_id(
  application_user_model_id_length : Bytes,
  application_user_model_id : UInt64,
) -> Result[Unit, UInt32] {
  result_from_win32_error(
    get_current_application_user_model_id_sys(
      application_user_model_id_length, application_user_model_id,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_current_application_user_model_id`")
pub fn try_get_current_application_user_model_id(
  application_user_model_id_length : Bytes,
  application_user_model_id : UInt64,
) -> Result[Unit, UInt32] {
  ignore(application_user_model_id_length)
  ignore(application_user_model_id)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `close_package_info`")
pub fn try_close_package_info(
  package_info_reference : Bytes,
) -> Result[Unit, UInt32] {
  result_from_win32_error(close_package_info_sys(package_info_reference))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `close_package_info`")
pub fn try_close_package_info(
  package_info_reference : Bytes,
) -> Result[Unit, UInt32] {
  ignore(package_info_reference)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `open_package_info_by_full_name`")
pub fn try_open_package_info_by_full_name(
  package_full_name_w_z : Bytes,
  package_info_reference : Bytes,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(package_full_name_w_z)
  result_from_win32_error(
    open_package_info_by_full_name_sys(
      @Win32Runtime.wide_cstr_ptr(package_full_name_w_z),
      0U,
      package_info_reference,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `open_package_info_by_full_name`")
pub fn try_open_package_info_by_full_name(
  package_full_name_w_z : Bytes,
  package_info_reference : Bytes,
) -> Result[Unit, UInt32] {
  ignore(package_full_name_w_z)
  ignore(package_info_reference)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_package_path_by_full_name`")
pub fn try_get_package_path_by_full_name(
  package_full_name_w_z : Bytes,
  path_length : Bytes,
  path : UInt64,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(package_full_name_w_z)
  result_from_win32_error(
    get_package_path_by_full_name_sys(
      @Win32Runtime.wide_cstr_ptr(package_full_name_w_z),
      path_length,
      path,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_package_path_by_full_name`")
pub fn try_get_package_path_by_full_name(
  package_full_name_w_z : Bytes,
  path_length : Bytes,
  path : UInt64,
) -> Result[Unit, UInt32] {
  ignore(package_full_name_w_z)
  ignore(path_length)
  ignore(path)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `package_family_name_from_full_name`")
pub fn try_package_family_name_from_full_name(
  package_full_name_w_z : Bytes,
  package_family_name_length : Bytes,
  package_family_name : UInt64,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(package_full_name_w_z)
  result_from_win32_error(
    package_family_name_from_full_name_sys(
      @Win32Runtime.wide_cstr_ptr(package_full_name_w_z),
      package_family_name_length,
      package_family_name,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `package_family_name_from_full_name`")
pub fn try_package_family_name_from_full_name(
  package_full_name_w_z : Bytes,
  package_family_name_length : Bytes,
  package_family_name : UInt64,
) -> Result[Unit, UInt32] {
  ignore(package_full_name_w_z)
  ignore(package_family_name_length)
  ignore(package_family_name)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `check_is_msix_package`")
pub fn try_check_is_msix_package(
  package_full_name_w_z : Bytes,
  is_msix_package : Bytes,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(package_full_name_w_z)
  @Win32Runtime.result_from_hresult(
    check_is_msix_package_sys(
      @Win32Runtime.wide_cstr_ptr(package_full_name_w_z),
      is_msix_package,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `check_is_msix_package`")
pub fn try_check_is_msix_package(
  package_full_name_w_z : Bytes,
  is_msix_package : Bytes,
) -> Result[Unit, Int32] {
  ignore(package_full_name_w_z)
  ignore(is_msix_package)
  Ok(())
}
