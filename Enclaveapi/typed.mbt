///|
/// Typed helpers over Enclaveapi sys bindings.
/// Typed `Result` wrappers over sys bindings.
#cfg(platform="windows")
#deprecated("use `call_enclave`")
pub fn try_call_enclave(
  lp_routine : Int64,
  lp_parameter : UInt64,
  f_wait_for_thread : Int32,
  lp_return_value : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    call_enclave_sys(
      lp_routine, lp_parameter, f_wait_for_thread, lp_return_value,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `call_enclave`")
pub fn try_call_enclave(
  lp_routine : Int64,
  lp_parameter : UInt64,
  f_wait_for_thread : Int32,
  lp_return_value : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lp_routine)
  ignore(lp_parameter)
  ignore(f_wait_for_thread)
  ignore(lp_return_value)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_create_enclave(
  h_process : UInt64,
  lp_address : UInt64,
  dw_size : UInt64,
  dw_initial_commitment : UInt64,
  fl_enclave_type : UInt32,
  lp_enclave_information : UInt64,
  dw_info_length : UInt32,
  lp_enclave_error : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_handle(
    create_enclave(
      h_process, lp_address, dw_size, dw_initial_commitment, fl_enclave_type, lp_enclave_information,
      dw_info_length, lp_enclave_error,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_create_enclave(
  h_process : UInt64,
  lp_address : UInt64,
  dw_size : UInt64,
  dw_initial_commitment : UInt64,
  fl_enclave_type : UInt32,
  lp_enclave_information : UInt64,
  dw_info_length : UInt32,
  lp_enclave_error : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(h_process)
  ignore(lp_address)
  ignore(dw_size)
  ignore(dw_initial_commitment)
  ignore(fl_enclave_type)
  ignore(lp_enclave_information)
  ignore(dw_info_length)
  ignore(lp_enclave_error)
  Ok(0UL)
}

///|
#cfg(platform="windows")
#deprecated("use `delete_enclave`")
pub fn try_delete_enclave(
  lp_address : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(delete_enclave_sys(lp_address))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `delete_enclave`")
pub fn try_delete_enclave(
  lp_address : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lp_address)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `initialize_enclave`")
pub fn try_initialize_enclave(
  h_process : UInt64,
  lp_address : UInt64,
  lp_enclave_information : UInt64,
  dw_info_length : UInt32,
  lp_enclave_error : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    initialize_enclave_sys(
      h_process, lp_address, lp_enclave_information, dw_info_length, lp_enclave_error,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `initialize_enclave`")
pub fn try_initialize_enclave(
  h_process : UInt64,
  lp_address : UInt64,
  lp_enclave_information : UInt64,
  dw_info_length : UInt32,
  lp_enclave_error : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_process)
  ignore(lp_address)
  ignore(lp_enclave_information)
  ignore(dw_info_length)
  ignore(lp_enclave_error)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_is_enclave_type_supported(fl_enclave_type : UInt32) -> Bool {
  @Win32Runtime.bool_from_win32(is_enclave_type_supported(fl_enclave_type))
}

///|
#cfg(not(platform="windows"))
pub fn try_is_enclave_type_supported(fl_enclave_type : UInt32) -> Bool {
  ignore(fl_enclave_type)
  false
}

///|
#cfg(platform="windows")
#deprecated("use `load_enclave_image`")
pub fn try_load_enclave_image_a(
  lp_enclave_address : UInt64,
  lp_image_name : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lp_image_name)
  @Win32Runtime.result_from_bool(
    load_enclave_image_a(
      lp_enclave_address,
      @Win32Runtime.cstr_ptr(lp_image_name),
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `load_enclave_image`")
pub fn try_load_enclave_image_a(
  lp_enclave_address : UInt64,
  lp_image_name : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lp_enclave_address)
  ignore(lp_image_name)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `load_enclave_image`")
pub fn try_load_enclave_image_w(
  lp_enclave_address : UInt64,
  lp_image_name : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lp_image_name)
  @Win32Runtime.result_from_bool(
    load_enclave_image_w(
      lp_enclave_address,
      @Win32Runtime.wide_cstr_ptr(lp_image_name),
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `load_enclave_image`")
pub fn try_load_enclave_image_w(
  lp_enclave_address : UInt64,
  lp_image_name : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lp_enclave_address)
  ignore(lp_image_name)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `terminate_enclave`")
pub fn try_terminate_enclave(
  lp_address : UInt64,
  f_wait : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(terminate_enclave_sys(lp_address, f_wait))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `terminate_enclave`")
pub fn try_terminate_enclave(
  lp_address : UInt64,
  f_wait : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lp_address)
  ignore(f_wait)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `load_enclave_data`")
pub fn try_load_enclave_data(
  h_process : UInt64,
  lp_address : UInt64,
  lp_buffer : UInt64,
  n_size : UInt64,
  fl_protect : UInt32,
  lp_page_information : UInt64,
  dw_info_length : UInt32,
  lp_number_of_bytes_written : Bytes,
  lp_enclave_error : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    load_enclave_data_sys(
      h_process, lp_address, lp_buffer, n_size, fl_protect, lp_page_information,
      dw_info_length, lp_number_of_bytes_written, lp_enclave_error,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `load_enclave_data`")
pub fn try_load_enclave_data(
  h_process : UInt64,
  lp_address : UInt64,
  lp_buffer : UInt64,
  n_size : UInt64,
  fl_protect : UInt32,
  lp_page_information : UInt64,
  dw_info_length : UInt32,
  lp_number_of_bytes_written : Bytes,
  lp_enclave_error : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_process)
  ignore(lp_address)
  ignore(lp_buffer)
  ignore(n_size)
  ignore(fl_protect)
  ignore(lp_page_information)
  ignore(dw_info_length)
  ignore(lp_number_of_bytes_written)
  ignore(lp_enclave_error)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `enclave_copy_into_enclave`")
pub fn try_enclave_copy_into_enclave(
  enclave_address : UInt64,
  unsecure_address : UInt64,
  number_of_bytes : UInt64,
) -> Result[Unit, Int32] {
  let st = enclave_copy_into_enclave_sys(
    enclave_address, unsecure_address, number_of_bytes,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `enclave_copy_into_enclave`")
pub fn try_enclave_copy_into_enclave(
  enclave_address : UInt64,
  unsecure_address : UInt64,
  number_of_bytes : UInt64,
) -> Result[Unit, Int32] {
  ignore(enclave_address)
  ignore(unsecure_address)
  ignore(number_of_bytes)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `enclave_copy_out_of_enclave`")
pub fn try_enclave_copy_out_of_enclave(
  unsecure_address : UInt64,
  enclave_address : UInt64,
  number_of_bytes : UInt64,
) -> Result[Unit, Int32] {
  let st = enclave_copy_out_of_enclave_sys(
    unsecure_address, enclave_address, number_of_bytes,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `enclave_copy_out_of_enclave`")
pub fn try_enclave_copy_out_of_enclave(
  unsecure_address : UInt64,
  enclave_address : UInt64,
  number_of_bytes : UInt64,
) -> Result[Unit, Int32] {
  ignore(unsecure_address)
  ignore(enclave_address)
  ignore(number_of_bytes)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `enclave_get_enclave_information`")
pub fn try_enclave_get_enclave_information(
  information_size : UInt32,
  enclave_information : Bytes,
) -> Result[Unit, Int32] {
  let st = enclave_get_enclave_information_sys(
    information_size, enclave_information,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `enclave_get_enclave_information`")
pub fn try_enclave_get_enclave_information(
  information_size : UInt32,
  enclave_information : Bytes,
) -> Result[Unit, Int32] {
  ignore(information_size)
  ignore(enclave_information)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `enclave_restrict_containing_process_access`")
pub fn try_enclave_restrict_containing_process_access(
  restrict_access : Int32,
  previously_restricted : UInt64,
) -> Result[Unit, Int32] {
  let st = enclave_restrict_containing_process_access_sys(
    restrict_access, previously_restricted,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `enclave_restrict_containing_process_access`")
pub fn try_enclave_restrict_containing_process_access(
  restrict_access : Int32,
  previously_restricted : UInt64,
) -> Result[Unit, Int32] {
  ignore(restrict_access)
  ignore(previously_restricted)
  Ok(())
}
