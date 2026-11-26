///|
/// Typed helpers over Setupapi sys bindings.
#cfg(platform="windows")
#deprecated("use `setup_cancel_temporary_source_list`")
pub fn cancel_temporary_source_list() -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(setup_cancel_temporary_source_list_sys())
}

///|
#cfg(not(platform="windows"))
#deprecated("use `setup_cancel_temporary_source_list`")
pub fn cancel_temporary_source_list() -> Result[Unit, @Win32Runtime.Win32Error] {
  Ok(())
}

///|
#cfg(platform="windows")
pub fn close_file_queue(
  queue_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(setup_close_file_queue(queue_handle))
}

///|
#cfg(not(platform="windows"))
pub fn close_file_queue(
  queue_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(queue_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn close_inf_file(inf_handle : UInt64) -> Unit {
  setup_close_inf_file(inf_handle)
}

///|
#cfg(not(platform="windows"))
pub fn close_inf_file(inf_handle : UInt64) -> Unit {
  ignore(inf_handle)
  ()
}

///|
#cfg(platform="windows")
pub fn close_log() -> Unit {
  setup_close_log()
}

///|
#cfg(not(platform="windows"))
pub fn close_log() -> Unit {
  ()
}

///|
#cfg(platform="windows")
#deprecated("use `setup_destroy_disk_space_list`")
pub fn destroy_disk_space_list(
  disk_space : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(setup_destroy_disk_space_list_sys(disk_space))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `setup_destroy_disk_space_list`")
pub fn destroy_disk_space_list(
  disk_space : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(disk_space)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `setup_di_create_device_info_list`")
pub fn di_create_device_info_list(
  class_guid : UInt64,
  hwnd_parent : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  // HDEVINFO; INVALID_HANDLE_VALUE on failure. Free with SetupDiDestroyDeviceInfoList.
  @Win32Runtime.result_from_handle(
    setup_di_create_device_info_list_sys(class_guid, hwnd_parent),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `setup_di_create_device_info_list`")
pub fn di_create_device_info_list(
  class_guid : UInt64,
  hwnd_parent : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(class_guid)
  ignore(hwnd_parent)
  Ok(0UL)
}

///|
#cfg(platform="windows")
#deprecated("use `setup_di_delete_device_info`")
pub fn di_delete_device_info(
  device_info_set : UInt64,
  device_info_data : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    setup_di_delete_device_info_sys(device_info_set, device_info_data),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `setup_di_delete_device_info`")
pub fn di_delete_device_info(
  device_info_set : UInt64,
  device_info_data : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(device_info_set)
  ignore(device_info_data)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `setup_di_destroy_device_info_list`")
pub fn di_destroy_device_info_list(
  device_info_set : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    setup_di_destroy_device_info_list_sys(device_info_set),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `setup_di_destroy_device_info_list`")
pub fn di_destroy_device_info_list(
  device_info_set : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(device_info_set)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_thread_log_token() -> UInt64 {
  setup_get_thread_log_token()
}

///|
#cfg(not(platform="windows"))
pub fn get_thread_log_token() -> UInt64 {
  0UL
}

///|
#cfg(platform="windows")
pub fn open_inf_file_w(
  file_name : Bytes,
  inf_class : Bytes,
  inf_style : UInt32,
  error_line : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(file_name)
  defer @Win32Runtime.keep_alive(inf_class)
  @Win32Runtime.result_from_handle(
    setup_open_inf_file_w(
      @Win32Runtime.wide_cstr_ptr(file_name),
      @Win32Runtime.wide_cstr_ptr(inf_class),
      inf_style,
      error_line,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn open_inf_file_w(
  file_name : Bytes,
  inf_class : Bytes,
  inf_style : UInt32,
  error_line : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(file_name)
  ignore(inf_class)
  ignore(inf_style)
  ignore(error_line)
  Ok(0UL)
}

///|
#cfg(platform="windows")
#deprecated("use `setup_open_log`")
pub fn open_log(erase : Int32) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(setup_open_log_sys(erase))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `setup_open_log`")
pub fn open_log(erase : Int32) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(erase)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn set_thread_log_token(log_token : UInt64) -> Unit {
  setup_set_thread_log_token(log_token)
}

///|
#cfg(not(platform="windows"))
pub fn set_thread_log_token(log_token : UInt64) -> Unit {
  ignore(log_token)
  ()
}

///|
/// Deepen additions
#cfg(platform="windows")
pub fn open_inf_file_a(
  file_name : UInt64,
  inf_class : UInt64,
  inf_style : UInt32,
  error_line : UInt64,
) -> UInt64 {
  setup_open_inf_file_a(file_name, inf_class, inf_style, error_line)
}

///|
#cfg(not(platform="windows"))
pub fn open_inf_file_a(
  file_name : UInt64,
  inf_class : UInt64,
  inf_style : UInt32,
  error_line : UInt64,
) -> UInt64 {
  ignore(file_name)
  ignore(inf_class)
  ignore(inf_style)
  ignore(error_line)
  0UL
}

///|
#cfg(platform="windows")
pub fn open_file_queue() -> UInt64 {
  setup_open_file_queue()
}

///|
#cfg(not(platform="windows"))
pub fn open_file_queue() -> UInt64 {
  0UL
}

///|
#cfg(platform="windows")
#deprecated("use `setup_find_first_line`")
pub fn find_first_line_w(
  inf_handle : UInt64,
  section : UInt64,
  key : UInt64,
  context : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    setup_find_first_line_w(inf_handle, section, key, context),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `setup_find_first_line`")
pub fn find_first_line_w(
  inf_handle : UInt64,
  section : UInt64,
  key : UInt64,
  context : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(inf_handle)
  ignore(section)
  ignore(key)
  ignore(context)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `setup_find_next_line`")
pub fn find_next_line(
  context_in : Bytes,
  context_out : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    setup_find_next_line_sys(context_in, context_out),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `setup_find_next_line`")
pub fn find_next_line(
  context_in : Bytes,
  context_out : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(context_in)
  ignore(context_out)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_line_count_w(inf_handle : UInt64, section : UInt64) -> Int32 {
  setup_get_line_count_w(inf_handle, section)
}

///|
#cfg(not(platform="windows"))
pub fn get_line_count_w(inf_handle : UInt64, section : UInt64) -> Int32 {
  ignore(inf_handle)
  ignore(section)
  0
}

///|
#cfg(platform="windows")
pub fn get_field_count(context : Bytes) -> UInt32 {
  setup_get_field_count(context)
}

///|
#cfg(not(platform="windows"))
pub fn get_field_count(context : Bytes) -> UInt32 {
  ignore(context)
  0U
}

///|
#cfg(platform="windows")
#deprecated("use `setup_terminate_file_log`")
pub fn terminate_file_log(
  file_log_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(setup_terminate_file_log_sys(file_log_handle))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `setup_terminate_file_log`")
pub fn terminate_file_log(
  file_log_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(file_log_handle)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `setup_log_error`")
pub fn log_error_w(
  message_string : UInt64,
  severity : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(setup_log_error_w(message_string, severity))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `setup_log_error`")
pub fn log_error_w(
  message_string : UInt64,
  severity : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(message_string)
  ignore(severity)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `setup_copy_oem_inf`")
pub fn copy_oem_inf_w(
  source_inf_file_name : UInt64,
  oem_source_media_location : UInt64,
  oem_source_media_type : UInt32,
  copy_style : UInt32,
  destination_inf_file_name : UInt64,
  destination_inf_file_name_size : UInt32,
  required_size : UInt64,
  destination_inf_file_name_component : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    setup_copy_oem_inf_w(
      source_inf_file_name, oem_source_media_location, oem_source_media_type, copy_style,
      destination_inf_file_name, destination_inf_file_name_size, required_size, destination_inf_file_name_component,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `setup_copy_oem_inf`")
pub fn copy_oem_inf_w(
  source_inf_file_name : UInt64,
  oem_source_media_location : UInt64,
  oem_source_media_type : UInt32,
  copy_style : UInt32,
  destination_inf_file_name : UInt64,
  destination_inf_file_name_size : UInt32,
  required_size : UInt64,
  destination_inf_file_name_component : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(source_inf_file_name)
  ignore(oem_source_media_location)
  ignore(oem_source_media_type)
  ignore(copy_style)
  ignore(destination_inf_file_name)
  ignore(destination_inf_file_name_size)
  ignore(required_size)
  ignore(destination_inf_file_name_component)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn uninstall_oem_inf_w(
  inf_file_name : UInt64,
  flags : UInt32,
  reserved : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    setup_uninstall_oem_inf_w(inf_file_name, flags, reserved),
  )
}

///|
#cfg(not(platform="windows"))
pub fn uninstall_oem_inf_w(
  inf_file_name : UInt64,
  flags : UInt32,
  reserved : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(inf_file_name)
  ignore(flags)
  ignore(reserved)
  Ok(())
}
