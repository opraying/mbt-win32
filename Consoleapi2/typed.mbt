///|
/// Typed helpers over Consoleapi2 sys bindings.
/// BOOL → `result_from_bool`; title getters return char counts.
#cfg(platform="windows")
#deprecated("use `flush_console_input_buffer`")
pub fn flush_input(
  h_console_input : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    flush_console_input_buffer_sys(h_console_input),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `flush_console_input_buffer`")
pub fn flush_input(
  h_console_input : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_console_input)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `generate_console_ctrl_event`")
pub fn generate_ctrl_event(
  dw_ctrl_event : UInt32,
  dw_process_group_id : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    generate_console_ctrl_event_sys(dw_ctrl_event, dw_process_group_id),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `generate_console_ctrl_event`")
pub fn generate_ctrl_event(
  dw_ctrl_event : UInt32,
  dw_process_group_id : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(dw_ctrl_event)
  ignore(dw_process_group_id)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `set_console_active_screen_buffer`")
pub fn set_active_screen_buffer(
  h_console_output : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    set_console_active_screen_buffer_sys(h_console_output),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `set_console_active_screen_buffer`")
pub fn set_active_screen_buffer(
  h_console_output : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_console_output)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `set_console_cp`")
pub fn set_input_cp(
  w_code_page_id : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(set_console_cp_sys(w_code_page_id))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `set_console_cp`")
pub fn set_input_cp(
  w_code_page_id : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(w_code_page_id)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `set_console_output_cp`")
pub fn set_output_cp(
  w_code_page_id : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(set_console_output_cp_sys(w_code_page_id))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `set_console_output_cp`")
pub fn set_output_cp(
  w_code_page_id : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(w_code_page_id)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `set_console_cursor_position`")
pub fn set_cursor_position(
  h_console_output : UInt64,
  dw_cursor_position : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    set_console_cursor_position_sys(h_console_output, dw_cursor_position),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `set_console_cursor_position`")
pub fn set_cursor_position(
  h_console_output : UInt64,
  dw_cursor_position : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_console_output)
  ignore(dw_cursor_position)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `set_console_screen_buffer_size`")
pub fn set_screen_buffer_size(
  h_console_output : UInt64,
  dw_size : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    set_console_screen_buffer_size_sys(h_console_output, dw_size),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `set_console_screen_buffer_size`")
pub fn set_screen_buffer_size(
  h_console_output : UInt64,
  dw_size : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_console_output)
  ignore(dw_size)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `set_console_text_attribute`")
pub fn set_text_attribute(
  h_console_output : UInt64,
  w_attributes : UInt16,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    set_console_text_attribute_sys(h_console_output, w_attributes),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `set_console_text_attribute`")
pub fn set_text_attribute(
  h_console_output : UInt64,
  w_attributes : UInt16,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_console_output)
  ignore(w_attributes)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `set_console_title`")
pub fn set_title_a(title_z : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(title_z)
  @Win32Runtime.result_from_bool(
    set_console_title_a(@Win32Runtime.cstr_ptr(title_z)),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `set_console_title`")
pub fn set_title_a(title_z : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(title_z)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `set_console_title`")
pub fn set_title_w(title_w_z : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(title_w_z)
  @Win32Runtime.result_from_bool(
    set_console_title_w(@Win32Runtime.wide_cstr_ptr(title_w_z)),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `set_console_title`")
pub fn set_title_w(title_w_z : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(title_w_z)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn largest_window_size(h_console_output : UInt64) -> Int32 {
  get_largest_console_window_size(h_console_output)
}

///|
#cfg(not(platform="windows"))
pub fn largest_window_size(h_console_output : UInt64) -> Int32 {
  ignore(h_console_output)
  0
}

///|
#cfg(platform="windows")
pub fn title_a(buf : Bytes) -> UInt32 {
  defer @Win32Runtime.keep_alive(buf)
  get_console_title_a(
    @Win32Runtime.bytes_ptr(buf),
    buf.length().reinterpret_as_uint(),
  )
}

///|
#cfg(not(platform="windows"))
pub fn title_a(buf : Bytes) -> UInt32 {
  ignore(buf)
  0U
}

///|
#cfg(platform="windows")
pub fn title_w(buf : Bytes) -> UInt32 {
  defer @Win32Runtime.keep_alive(buf)
  get_console_title_w(
    @Win32Runtime.bytes_ptr(buf),
    (buf.length() / 2).reinterpret_as_uint(),
  )
}

///|
#cfg(not(platform="windows"))
pub fn title_w(buf : Bytes) -> UInt32 {
  ignore(buf)
  0U
}

///|
#cfg(platform="windows")
pub fn original_title_a(buf : Bytes) -> UInt32 {
  defer @Win32Runtime.keep_alive(buf)
  get_console_original_title_a(
    @Win32Runtime.bytes_ptr(buf),
    buf.length().reinterpret_as_uint(),
  )
}

///|
#cfg(not(platform="windows"))
pub fn original_title_a(buf : Bytes) -> UInt32 {
  ignore(buf)
  0U
}

///|
#cfg(platform="windows")
pub fn original_title_w(buf : Bytes) -> UInt32 {
  defer @Win32Runtime.keep_alive(buf)
  get_console_original_title_w(
    @Win32Runtime.bytes_ptr(buf),
    (buf.length() / 2).reinterpret_as_uint(),
  )
}

///|
#cfg(not(platform="windows"))
pub fn original_title_w(buf : Bytes) -> UInt32 {
  ignore(buf)
  0U
}
