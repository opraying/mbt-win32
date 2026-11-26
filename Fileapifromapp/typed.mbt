///|
/// Typed helpers over Fileapifromapp sys bindings.
/// Typed `Result` wrappers over sys bindings.
#cfg(platform="windows")
pub fn try_copy_file_from_app_w(
  lp_existing_file_name : Bytes,
  lp_new_file_name : Bytes,
  b_fail_if_exists : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lp_existing_file_name)
  defer @Win32Runtime.keep_alive(lp_new_file_name)
  @Win32Runtime.result_from_bool(
    copy_file_from_app_w(
      @Win32Runtime.wide_cstr_ptr(lp_existing_file_name),
      @Win32Runtime.wide_cstr_ptr(lp_new_file_name),
      b_fail_if_exists,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_copy_file_from_app_w(
  lp_existing_file_name : Bytes,
  lp_new_file_name : Bytes,
  b_fail_if_exists : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lp_existing_file_name)
  ignore(lp_new_file_name)
  ignore(b_fail_if_exists)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_create_directory_from_app_w(
  lp_path_name : Bytes,
  lp_security_attributes : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lp_path_name)
  @Win32Runtime.result_from_bool(
    create_directory_from_app_w(
      @Win32Runtime.wide_cstr_ptr(lp_path_name),
      lp_security_attributes,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_create_directory_from_app_w(
  lp_path_name : Bytes,
  lp_security_attributes : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lp_path_name)
  ignore(lp_security_attributes)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_create_file_from_app_w(
  lp_file_name : Bytes,
  dw_desired_access : UInt32,
  dw_share_mode : UInt32,
  lp_security_attributes : UInt64,
  dw_creation_disposition : UInt32,
  dw_flags_and_attributes : UInt32,
  h_template_file : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lp_file_name)
  @Win32Runtime.result_from_handle(
    create_file_from_app_w(
      @Win32Runtime.wide_cstr_ptr(lp_file_name),
      dw_desired_access,
      dw_share_mode,
      lp_security_attributes,
      dw_creation_disposition,
      dw_flags_and_attributes,
      h_template_file,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_create_file_from_app_w(
  lp_file_name : Bytes,
  dw_desired_access : UInt32,
  dw_share_mode : UInt32,
  lp_security_attributes : UInt64,
  dw_creation_disposition : UInt32,
  dw_flags_and_attributes : UInt32,
  h_template_file : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(lp_file_name)
  ignore(dw_desired_access)
  ignore(dw_share_mode)
  ignore(lp_security_attributes)
  ignore(dw_creation_disposition)
  ignore(dw_flags_and_attributes)
  ignore(h_template_file)
  Ok(0UL)
}

///|
#cfg(platform="windows")
pub fn try_delete_file_from_app_w(
  lp_file_name : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lp_file_name)
  @Win32Runtime.result_from_bool(
    delete_file_from_app_w(@Win32Runtime.wide_cstr_ptr(lp_file_name)),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_delete_file_from_app_w(
  lp_file_name : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lp_file_name)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_get_file_attributes_ex_from_app_w(
  lp_file_name : Bytes,
  f_info_level_id : Int32,
  lp_file_information : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lp_file_name)
  @Win32Runtime.result_from_bool(
    get_file_attributes_ex_from_app_w(
      @Win32Runtime.wide_cstr_ptr(lp_file_name),
      f_info_level_id,
      lp_file_information,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_get_file_attributes_ex_from_app_w(
  lp_file_name : Bytes,
  f_info_level_id : Int32,
  lp_file_information : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lp_file_name)
  ignore(f_info_level_id)
  ignore(lp_file_information)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_move_file_from_app_w(
  lp_existing_file_name : Bytes,
  lp_new_file_name : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lp_existing_file_name)
  defer @Win32Runtime.keep_alive(lp_new_file_name)
  @Win32Runtime.result_from_bool(
    move_file_from_app_w(
      @Win32Runtime.wide_cstr_ptr(lp_existing_file_name),
      @Win32Runtime.wide_cstr_ptr(lp_new_file_name),
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_move_file_from_app_w(
  lp_existing_file_name : Bytes,
  lp_new_file_name : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lp_existing_file_name)
  ignore(lp_new_file_name)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_remove_directory_from_app_w(
  lp_path_name : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lp_path_name)
  @Win32Runtime.result_from_bool(
    remove_directory_from_app_w(@Win32Runtime.wide_cstr_ptr(lp_path_name)),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_remove_directory_from_app_w(
  lp_path_name : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lp_path_name)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_set_file_attributes_from_app_w(
  lp_file_name : Bytes,
  dw_file_attributes : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lp_file_name)
  @Win32Runtime.result_from_bool(
    set_file_attributes_from_app_w(
      @Win32Runtime.wide_cstr_ptr(lp_file_name),
      dw_file_attributes,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_set_file_attributes_from_app_w(
  lp_file_name : Bytes,
  dw_file_attributes : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lp_file_name)
  ignore(dw_file_attributes)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_create_file2_from_app_w(
  lp_file_name : Bytes,
  dw_desired_access : UInt32,
  dw_share_mode : UInt32,
  dw_creation_disposition : UInt32,
  p_create_ex_params : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lp_file_name)
  @Win32Runtime.result_from_handle(
    create_file2_from_app_w(
      @Win32Runtime.wide_cstr_ptr(lp_file_name),
      dw_desired_access,
      dw_share_mode,
      dw_creation_disposition,
      p_create_ex_params,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_create_file2_from_app_w(
  lp_file_name : Bytes,
  dw_desired_access : UInt32,
  dw_share_mode : UInt32,
  dw_creation_disposition : UInt32,
  p_create_ex_params : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(lp_file_name)
  ignore(dw_desired_access)
  ignore(dw_share_mode)
  ignore(dw_creation_disposition)
  ignore(p_create_ex_params)
  Ok(0UL)
}

///|
#cfg(platform="windows")
pub fn try_replace_file_from_app_w(
  lp_replaced_file_name : Bytes,
  lp_replacement_file_name : Bytes,
  lp_backup_file_name : UInt64,
  dw_replace_flags : UInt32,
  lp_exclude : UInt64,
  lp_reserved : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lp_replaced_file_name)
  defer @Win32Runtime.keep_alive(lp_replacement_file_name)
  @Win32Runtime.result_from_bool(
    replace_file_from_app_w(
      @Win32Runtime.wide_cstr_ptr(lp_replaced_file_name),
      @Win32Runtime.wide_cstr_ptr(lp_replacement_file_name),
      lp_backup_file_name,
      dw_replace_flags,
      lp_exclude,
      lp_reserved,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_replace_file_from_app_w(
  lp_replaced_file_name : Bytes,
  lp_replacement_file_name : Bytes,
  lp_backup_file_name : UInt64,
  dw_replace_flags : UInt32,
  lp_exclude : UInt64,
  lp_reserved : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lp_replaced_file_name)
  ignore(lp_replacement_file_name)
  ignore(lp_backup_file_name)
  ignore(dw_replace_flags)
  ignore(lp_exclude)
  ignore(lp_reserved)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `create_file_mapping_from_app`")
pub fn try_create_file_mapping_from_app(
  h_file : UInt64,
  security_attributes : UInt64,
  page_protection : UInt32,
  maximum_size : UInt64,
  name : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_handle(
    create_file_mapping_from_app_sys(
      h_file, security_attributes, page_protection, maximum_size, name,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `create_file_mapping_from_app`")
pub fn try_create_file_mapping_from_app(
  h_file : UInt64,
  security_attributes : UInt64,
  page_protection : UInt32,
  maximum_size : UInt64,
  name : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(h_file)
  ignore(security_attributes)
  ignore(page_protection)
  ignore(maximum_size)
  ignore(name)
  Ok(0UL)
}

///|
#cfg(platform="windows")
pub fn try_virtual_alloc_from_app(
  base_address : UInt64,
  size : UInt64,
  allocation_type : UInt32,
  protection : UInt32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_handle(
    virtual_alloc_from_app(base_address, size, allocation_type, protection),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_virtual_alloc_from_app(
  base_address : UInt64,
  size : UInt64,
  allocation_type : UInt32,
  protection : UInt32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(base_address)
  ignore(size)
  ignore(allocation_type)
  ignore(protection)
  Ok(0UL)
}

///|
#cfg(platform="windows")
#deprecated("use `virtual_protect_from_app`")
pub fn try_virtual_protect_from_app(
  address : UInt64,
  size : UInt64,
  new_protection : UInt32,
  old_protection : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    virtual_protect_from_app_sys(address, size, new_protection, old_protection),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `virtual_protect_from_app`")
pub fn try_virtual_protect_from_app(
  address : UInt64,
  size : UInt64,
  new_protection : UInt32,
  old_protection : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(address)
  ignore(size)
  ignore(new_protection)
  ignore(old_protection)
  Ok(())
}
