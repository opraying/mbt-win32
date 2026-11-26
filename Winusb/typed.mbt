///|
/// Typed helpers over Winusb sys bindings.
/// BOOL → `result_from_bool`.
#cfg(platform="windows")
#deprecated("use `win_usb_abort_pipe`")
pub fn abort_pipe(
  interface_handle : UInt64,
  pipe_id : Byte,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    win_usb_abort_pipe_sys(interface_handle, pipe_id),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `win_usb_abort_pipe`")
pub fn abort_pipe(
  interface_handle : UInt64,
  pipe_id : Byte,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(interface_handle)
  ignore(pipe_id)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `win_usb_control_transfer`")
pub fn control_transfer(
  interface_handle : UInt64,
  setup_packet : UInt64,
  buffer : UInt64,
  buffer_length : UInt32,
  length_transferred : UInt64,
  overlapped : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    win_usb_control_transfer_sys(
      interface_handle, setup_packet, buffer, buffer_length, length_transferred,
      overlapped,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `win_usb_control_transfer`")
pub fn control_transfer(
  interface_handle : UInt64,
  setup_packet : UInt64,
  buffer : UInt64,
  buffer_length : UInt32,
  length_transferred : UInt64,
  overlapped : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(interface_handle)
  ignore(setup_packet)
  ignore(buffer)
  ignore(buffer_length)
  ignore(length_transferred)
  ignore(overlapped)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `win_usb_flush_pipe`")
pub fn flush_pipe(
  interface_handle : UInt64,
  pipe_id : Byte,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    win_usb_flush_pipe_sys(interface_handle, pipe_id),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `win_usb_flush_pipe`")
pub fn flush_pipe(
  interface_handle : UInt64,
  pipe_id : Byte,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(interface_handle)
  ignore(pipe_id)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn free(
  interface_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(win_usb_free(interface_handle))
}

///|
#cfg(not(platform="windows"))
pub fn free(
  interface_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(interface_handle)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `win_usb_get_associated_interface`")
pub fn get_associated_interface(
  interface_handle : UInt64,
  associated_interface_index : Byte,
  associated_interface_handle : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    win_usb_get_associated_interface_sys(
      interface_handle, associated_interface_index, associated_interface_handle,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `win_usb_get_associated_interface`")
pub fn get_associated_interface(
  interface_handle : UInt64,
  associated_interface_index : Byte,
  associated_interface_handle : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(interface_handle)
  ignore(associated_interface_index)
  ignore(associated_interface_handle)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `win_usb_get_descriptor`")
pub fn get_descriptor(
  interface_handle : UInt64,
  descriptor_type : Byte,
  index : Byte,
  language_id : UInt16,
  buffer : UInt64,
  buffer_length : UInt32,
  length_transferred : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    win_usb_get_descriptor_sys(
      interface_handle, descriptor_type, index, language_id, buffer, buffer_length,
      length_transferred,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `win_usb_get_descriptor`")
pub fn get_descriptor(
  interface_handle : UInt64,
  descriptor_type : Byte,
  index : Byte,
  language_id : UInt16,
  buffer : UInt64,
  buffer_length : UInt32,
  length_transferred : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(interface_handle)
  ignore(descriptor_type)
  ignore(index)
  ignore(language_id)
  ignore(buffer)
  ignore(buffer_length)
  ignore(length_transferred)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `win_usb_get_pipe_policy`")
pub fn get_pipe_policy(
  interface_handle : UInt64,
  pipe_id : Byte,
  policy_type : UInt32,
  value_length : Bytes,
  value : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    win_usb_get_pipe_policy_sys(
      interface_handle, pipe_id, policy_type, value_length, value,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `win_usb_get_pipe_policy`")
pub fn get_pipe_policy(
  interface_handle : UInt64,
  pipe_id : Byte,
  policy_type : UInt32,
  value_length : Bytes,
  value : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(interface_handle)
  ignore(pipe_id)
  ignore(policy_type)
  ignore(value_length)
  ignore(value)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `win_usb_initialize`")
pub fn initialize(
  device_handle : UInt64,
  interface_handle : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    win_usb_initialize_sys(device_handle, interface_handle),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `win_usb_initialize`")
pub fn initialize(
  device_handle : UInt64,
  interface_handle : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(device_handle)
  ignore(interface_handle)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `win_usb_query_device_information`")
pub fn query_device_information(
  interface_handle : UInt64,
  information_type : UInt32,
  buffer_length : Bytes,
  buffer : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    win_usb_query_device_information_sys(
      interface_handle, information_type, buffer_length, buffer,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `win_usb_query_device_information`")
pub fn query_device_information(
  interface_handle : UInt64,
  information_type : UInt32,
  buffer_length : Bytes,
  buffer : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(interface_handle)
  ignore(information_type)
  ignore(buffer_length)
  ignore(buffer)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `win_usb_query_interface_settings`")
pub fn query_interface_settings(
  interface_handle : UInt64,
  alternate_interface_number : Byte,
  usb_alt_interface_descriptor : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    win_usb_query_interface_settings_sys(
      interface_handle, alternate_interface_number, usb_alt_interface_descriptor,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `win_usb_query_interface_settings`")
pub fn query_interface_settings(
  interface_handle : UInt64,
  alternate_interface_number : Byte,
  usb_alt_interface_descriptor : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(interface_handle)
  ignore(alternate_interface_number)
  ignore(usb_alt_interface_descriptor)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `win_usb_query_pipe`")
pub fn query_pipe(
  interface_handle : UInt64,
  alternate_interface_number : Byte,
  pipe_index : Byte,
  pipe_information : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    win_usb_query_pipe_sys(
      interface_handle, alternate_interface_number, pipe_index, pipe_information,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `win_usb_query_pipe`")
pub fn query_pipe(
  interface_handle : UInt64,
  alternate_interface_number : Byte,
  pipe_index : Byte,
  pipe_information : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(interface_handle)
  ignore(alternate_interface_number)
  ignore(pipe_index)
  ignore(pipe_information)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `win_usb_read_pipe`")
pub fn read_pipe(
  interface_handle : UInt64,
  pipe_id : Byte,
  buffer : UInt64,
  buffer_length : UInt32,
  length_transferred : UInt64,
  overlapped : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    win_usb_read_pipe_sys(
      interface_handle, pipe_id, buffer, buffer_length, length_transferred, overlapped,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `win_usb_read_pipe`")
pub fn read_pipe(
  interface_handle : UInt64,
  pipe_id : Byte,
  buffer : UInt64,
  buffer_length : UInt32,
  length_transferred : UInt64,
  overlapped : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(interface_handle)
  ignore(pipe_id)
  ignore(buffer)
  ignore(buffer_length)
  ignore(length_transferred)
  ignore(overlapped)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `win_usb_reset_pipe`")
pub fn reset_pipe(
  interface_handle : UInt64,
  pipe_id : Byte,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    win_usb_reset_pipe_sys(interface_handle, pipe_id),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `win_usb_reset_pipe`")
pub fn reset_pipe(
  interface_handle : UInt64,
  pipe_id : Byte,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(interface_handle)
  ignore(pipe_id)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `win_usb_set_current_alternate_setting`")
pub fn set_current_alternate_setting(
  interface_handle : UInt64,
  setting_number : Byte,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    win_usb_set_current_alternate_setting_sys(interface_handle, setting_number),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `win_usb_set_current_alternate_setting`")
pub fn set_current_alternate_setting(
  interface_handle : UInt64,
  setting_number : Byte,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(interface_handle)
  ignore(setting_number)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `win_usb_set_pipe_policy`")
pub fn set_pipe_policy(
  interface_handle : UInt64,
  pipe_id : Byte,
  policy_type : UInt32,
  value_length : UInt32,
  value : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    win_usb_set_pipe_policy_sys(
      interface_handle, pipe_id, policy_type, value_length, value,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `win_usb_set_pipe_policy`")
pub fn set_pipe_policy(
  interface_handle : UInt64,
  pipe_id : Byte,
  policy_type : UInt32,
  value_length : UInt32,
  value : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(interface_handle)
  ignore(pipe_id)
  ignore(policy_type)
  ignore(value_length)
  ignore(value)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `win_usb_write_pipe`")
pub fn write_pipe(
  interface_handle : UInt64,
  pipe_id : Byte,
  buffer : UInt64,
  buffer_length : UInt32,
  length_transferred : UInt64,
  overlapped : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    win_usb_write_pipe_sys(
      interface_handle, pipe_id, buffer, buffer_length, length_transferred, overlapped,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `win_usb_write_pipe`")
pub fn write_pipe(
  interface_handle : UInt64,
  pipe_id : Byte,
  buffer : UInt64,
  buffer_length : UInt32,
  length_transferred : UInt64,
  overlapped : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(interface_handle)
  ignore(pipe_id)
  ignore(buffer)
  ignore(buffer_length)
  ignore(length_transferred)
  ignore(overlapped)
  Ok(())
}
