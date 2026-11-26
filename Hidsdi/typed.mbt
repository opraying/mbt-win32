///|
/// Typed helpers over Hidsdi sys bindings.
/// BOOL → `result_from_bool`.
#cfg(platform="windows")
pub fn flush_queue(
  hid_device_object : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(hid_d_flush_queue(hid_device_object).to_int())
}

///|
#cfg(not(platform="windows"))
pub fn flush_queue(
  hid_device_object : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hid_device_object)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn free_preparsed_data(
  preparsed_data : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    hid_d_free_preparsed_data(preparsed_data).to_int(),
  )
}

///|
#cfg(not(platform="windows"))
pub fn free_preparsed_data(
  preparsed_data : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(preparsed_data)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_attributes(
  hid_device_object : UInt64,
  attributes : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    hid_d_get_attributes(hid_device_object, attributes).to_int(),
  )
}

///|
#cfg(not(platform="windows"))
pub fn get_attributes(
  hid_device_object : UInt64,
  attributes : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hid_device_object)
  ignore(attributes)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_feature(
  hid_device_object : UInt64,
  report_buffer : UInt64,
  report_buffer_length : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    hid_d_get_feature(hid_device_object, report_buffer, report_buffer_length).to_int(),
  )
}

///|
#cfg(not(platform="windows"))
pub fn get_feature(
  hid_device_object : UInt64,
  report_buffer : UInt64,
  report_buffer_length : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hid_device_object)
  ignore(report_buffer)
  ignore(report_buffer_length)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_hid_guid(hid_guid : Bytes) -> Unit {
  hid_d_get_hid_guid(hid_guid)
}

///|
#cfg(not(platform="windows"))
pub fn get_hid_guid(hid_guid : Bytes) -> Unit {
  ignore(hid_guid)
  ()
}

///|
#cfg(platform="windows")
pub fn get_input_report(
  hid_device_object : UInt64,
  report_buffer : UInt64,
  report_buffer_length : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    hid_d_get_input_report(
      hid_device_object, report_buffer, report_buffer_length,
    ).to_int(),
  )
}

///|
#cfg(not(platform="windows"))
pub fn get_input_report(
  hid_device_object : UInt64,
  report_buffer : UInt64,
  report_buffer_length : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hid_device_object)
  ignore(report_buffer)
  ignore(report_buffer_length)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_manufacturer_string(
  hid_device_object : UInt64,
  buffer : UInt64,
  buffer_length : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    hid_d_get_manufacturer_string(hid_device_object, buffer, buffer_length).to_int(),
  )
}

///|
#cfg(not(platform="windows"))
pub fn get_manufacturer_string(
  hid_device_object : UInt64,
  buffer : UInt64,
  buffer_length : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hid_device_object)
  ignore(buffer)
  ignore(buffer_length)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `hid_d_get_num_input_buffers`")
pub fn get_num_input_buffers(
  hid_device_object : UInt64,
  number_buffers : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    hid_d_get_num_input_buffers_sys(hid_device_object, number_buffers).to_int(),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `hid_d_get_num_input_buffers`")
pub fn get_num_input_buffers(
  hid_device_object : UInt64,
  number_buffers : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hid_device_object)
  ignore(number_buffers)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `hid_d_get_preparsed_data`")
pub fn get_preparsed_data(
  hid_device_object : UInt64,
  preparsed_data : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    hid_d_get_preparsed_data_sys(hid_device_object, preparsed_data).to_int(),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `hid_d_get_preparsed_data`")
pub fn get_preparsed_data(
  hid_device_object : UInt64,
  preparsed_data : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hid_device_object)
  ignore(preparsed_data)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_product_string(
  hid_device_object : UInt64,
  buffer : UInt64,
  buffer_length : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    hid_d_get_product_string(hid_device_object, buffer, buffer_length).to_int(),
  )
}

///|
#cfg(not(platform="windows"))
pub fn get_product_string(
  hid_device_object : UInt64,
  buffer : UInt64,
  buffer_length : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hid_device_object)
  ignore(buffer)
  ignore(buffer_length)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_serial_number_string(
  hid_device_object : UInt64,
  buffer : UInt64,
  buffer_length : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    hid_d_get_serial_number_string(hid_device_object, buffer, buffer_length).to_int(),
  )
}

///|
#cfg(not(platform="windows"))
pub fn get_serial_number_string(
  hid_device_object : UInt64,
  buffer : UInt64,
  buffer_length : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hid_device_object)
  ignore(buffer)
  ignore(buffer_length)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn set_feature(
  hid_device_object : UInt64,
  report_buffer : UInt64,
  report_buffer_length : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    hid_d_set_feature(hid_device_object, report_buffer, report_buffer_length).to_int(),
  )
}

///|
#cfg(not(platform="windows"))
pub fn set_feature(
  hid_device_object : UInt64,
  report_buffer : UInt64,
  report_buffer_length : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hid_device_object)
  ignore(report_buffer)
  ignore(report_buffer_length)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn set_num_input_buffers(
  hid_device_object : UInt64,
  number_buffers : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    hid_d_set_num_input_buffers(hid_device_object, number_buffers).to_int(),
  )
}

///|
#cfg(not(platform="windows"))
pub fn set_num_input_buffers(
  hid_device_object : UInt64,
  number_buffers : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hid_device_object)
  ignore(number_buffers)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn set_output_report(
  hid_device_object : UInt64,
  report_buffer : UInt64,
  report_buffer_length : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    hid_d_set_output_report(
      hid_device_object, report_buffer, report_buffer_length,
    ).to_int(),
  )
}

///|
#cfg(not(platform="windows"))
pub fn set_output_report(
  hid_device_object : UInt64,
  report_buffer : UInt64,
  report_buffer_length : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hid_device_object)
  ignore(report_buffer)
  ignore(report_buffer_length)
  Ok(())
}
