///|
/// Typed helpers over Consoleapi sys bindings.

#cfg(platform="windows")
#deprecated("use `alloc_console`")
pub fn alloc() -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(alloc_console_sys())
}

#cfg(not(platform="windows"))
#deprecated("use `alloc_console`")
pub fn alloc() -> Result[Unit, @Win32Runtime.Win32Error] {
  Ok(())
}

#cfg(platform="windows")
#deprecated("use `free_console`")
pub fn free() -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(free_console_sys())
}

#cfg(not(platform="windows"))
#deprecated("use `free_console`")
pub fn free() -> Result[Unit, @Win32Runtime.Win32Error] {
  Ok(())
}

#cfg(platform="windows")
#deprecated("use `attach_console`")
pub fn attach(process_id : UInt32) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(attach_console_sys(process_id))
}

#cfg(not(platform="windows"))
#deprecated("use `attach_console`")
pub fn attach(process_id : UInt32) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(process_id)
  Ok(())
}

#cfg(platform="windows")
pub fn input_cp() -> UInt32 {
  get_console_cp()
}

#cfg(not(platform="windows"))
pub fn input_cp() -> UInt32 {
  0U
}

#cfg(platform="windows")
pub fn output_cp() -> UInt32 {
  get_console_output_cp()
}

#cfg(not(platform="windows"))
pub fn output_cp() -> UInt32 {
  0U
}

#cfg(platform="windows")
#deprecated("use `get_console_mode`")
pub fn mode(h_console : UInt64) -> Result[UInt, @Win32Runtime.Win32Error] {
  let buf = Bytes::make(4, 0)
  match @Win32Runtime.result_from_bool(get_console_mode_sys(h_console, buf)) {
    Ok(_) => Ok(@Win32Runtime.read_u32_le(buf, 0))
    Err(e) => Err(e)
  }
}

#cfg(not(platform="windows"))
#deprecated("use `get_console_mode`")
pub fn mode(h_console : UInt64) -> Result[UInt, @Win32Runtime.Win32Error] {
  ignore(h_console)
  Ok(0U)
}

#cfg(platform="windows")
#deprecated("use `set_console_mode`")
pub fn set_mode(h_console : UInt64, dw_mode : UInt) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(set_console_mode_sys(h_console, dw_mode))
}

#cfg(not(platform="windows"))
#deprecated("use `set_console_mode`")
pub fn set_mode(h_console : UInt64, dw_mode : UInt) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_console)
  ignore(dw_mode)
  Ok(())
}

#cfg(platform="windows")
#deprecated("use `read_console`")
pub fn try_read_console_a(h_console_input : UInt64, lp_buffer : UInt64, n_number_of_chars_to_read : UInt32, lp_number_of_chars_read : Bytes, p_input_control : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(read_console_a(h_console_input, lp_buffer, n_number_of_chars_to_read, lp_number_of_chars_read, p_input_control))
}

#cfg(not(platform="windows"))
#deprecated("use `read_console`")
pub fn try_read_console_a(h_console_input : UInt64, lp_buffer : UInt64, n_number_of_chars_to_read : UInt32, lp_number_of_chars_read : Bytes, p_input_control : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_console_input)
  ignore(lp_buffer)
  ignore(n_number_of_chars_to_read)
  ignore(lp_number_of_chars_read)
  ignore(p_input_control)
  Ok(())
}

#cfg(platform="windows")
#deprecated("use `read_console`")
pub fn try_read_console_w(h_console_input : UInt64, lp_buffer : UInt64, n_number_of_chars_to_read : UInt32, lp_number_of_chars_read : Bytes, p_input_control : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(read_console_w(h_console_input, lp_buffer, n_number_of_chars_to_read, lp_number_of_chars_read, p_input_control))
}

#cfg(not(platform="windows"))
#deprecated("use `read_console`")
pub fn try_read_console_w(h_console_input : UInt64, lp_buffer : UInt64, n_number_of_chars_to_read : UInt32, lp_number_of_chars_read : Bytes, p_input_control : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_console_input)
  ignore(lp_buffer)
  ignore(n_number_of_chars_to_read)
  ignore(lp_number_of_chars_read)
  ignore(p_input_control)
  Ok(())
}

#cfg(platform="windows")
#deprecated("use `write_console`")
pub fn try_write_console_a(h_console_output : UInt64, lp_buffer : UInt64, n_number_of_chars_to_write : UInt32, lp_number_of_chars_written : UInt64, lp_reserved : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(write_console_a(h_console_output, lp_buffer, n_number_of_chars_to_write, lp_number_of_chars_written, lp_reserved))
}

#cfg(not(platform="windows"))
#deprecated("use `write_console`")
pub fn try_write_console_a(h_console_output : UInt64, lp_buffer : UInt64, n_number_of_chars_to_write : UInt32, lp_number_of_chars_written : UInt64, lp_reserved : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_console_output)
  ignore(lp_buffer)
  ignore(n_number_of_chars_to_write)
  ignore(lp_number_of_chars_written)
  ignore(lp_reserved)
  Ok(())
}

#cfg(platform="windows")
#deprecated("use `write_console`")
pub fn try_write_console_w(h_console_output : UInt64, lp_buffer : UInt64, n_number_of_chars_to_write : UInt32, lp_number_of_chars_written : UInt64, lp_reserved : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(write_console_w(h_console_output, lp_buffer, n_number_of_chars_to_write, lp_number_of_chars_written, lp_reserved))
}

#cfg(not(platform="windows"))
#deprecated("use `write_console`")
pub fn try_write_console_w(h_console_output : UInt64, lp_buffer : UInt64, n_number_of_chars_to_write : UInt32, lp_number_of_chars_written : UInt64, lp_reserved : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_console_output)
  ignore(lp_buffer)
  ignore(n_number_of_chars_to_write)
  ignore(lp_number_of_chars_written)
  ignore(lp_reserved)
  Ok(())
}

#cfg(platform="windows")
#deprecated("use `set_console_ctrl_handler`")
pub fn try_set_console_ctrl_handler(handler_routine : UInt64, add : Int32) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(set_console_ctrl_handler_sys(handler_routine, add))
}

#cfg(not(platform="windows"))
#deprecated("use `set_console_ctrl_handler`")
pub fn try_set_console_ctrl_handler(handler_routine : UInt64, add : Int32) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(handler_routine)
  ignore(add)
  Ok(())
}