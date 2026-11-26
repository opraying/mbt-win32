///|
/// - **Overlay**: c-procedural
///
/// Typed helpers over Consoleapi sys bindings.
#cfg(platform="windows")
#deprecated("use `alloc_console`")
pub fn alloc() -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(alloc_console_sys())
}

///|
#cfg(not(platform="windows"))
#deprecated("use `alloc_console`")
pub fn alloc() -> Result[Unit, @Win32Runtime.Win32Error] {
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `free_console`")
pub fn free() -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(free_console_sys())
}

///|
#cfg(not(platform="windows"))
#deprecated("use `free_console`")
pub fn free() -> Result[Unit, @Win32Runtime.Win32Error] {
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `attach_console`")
pub fn attach(process_id : UInt32) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(attach_console_sys(process_id))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `attach_console`")
pub fn attach(process_id : UInt32) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(process_id)
  Ok(())
}

///|
/// Return the current console input code page (`GetConsoleCP`).
#cfg(platform="windows")
pub fn input_cp() -> UInt32 {
  get_console_cp()
}

///|
#cfg(not(platform="windows"))
pub fn input_cp() -> UInt32 {
  0U
}

///|
/// Return the current console output code page (`GetConsoleOutputCP`).
#cfg(platform="windows")
pub fn output_cp() -> UInt32 {
  get_console_output_cp()
}

///|
#cfg(not(platform="windows"))
pub fn output_cp() -> UInt32 {
  0U
}

///|
#cfg(platform="windows")
#deprecated("use `get_console_mode`")
pub fn mode(h_console : UInt64) -> Result[UInt32, @Win32Runtime.Win32Error] {
  let buf = Bytes::make(4, 0)
  match @Win32Runtime.result_from_bool(get_console_mode_sys(h_console, buf)) {
    Ok(_) => Ok(@Win32Runtime.read_u32_le(buf, 0))
    Err(e) => Err(e)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_console_mode`")
pub fn mode(h_console : UInt64) -> Result[UInt32, @Win32Runtime.Win32Error] {
  ignore(h_console)
  Ok(0U)
}

///|
#cfg(platform="windows")
#deprecated("use `set_console_mode`")
pub fn set_mode(
  h_console : UInt64,
  dw_mode : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(set_console_mode_sys(h_console, dw_mode))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `set_console_mode`")
pub fn set_mode(
  h_console : UInt64,
  dw_mode : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_console)
  ignore(dw_mode)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `read_console`")
pub fn try_read_console_a(
  h_console_input : UInt64,
  lp_buffer : UInt64,
  n_number_of_chars_to_read : UInt32,
  lp_number_of_chars_read : Bytes,
  p_input_control : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    read_console_a(
      h_console_input, lp_buffer, n_number_of_chars_to_read, lp_number_of_chars_read,
      p_input_control,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `read_console`")
pub fn try_read_console_a(
  h_console_input : UInt64,
  lp_buffer : UInt64,
  n_number_of_chars_to_read : UInt32,
  lp_number_of_chars_read : Bytes,
  p_input_control : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_console_input)
  ignore(lp_buffer)
  ignore(n_number_of_chars_to_read)
  ignore(lp_number_of_chars_read)
  ignore(p_input_control)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `read_console`")
pub fn try_read_console_w(
  h_console_input : UInt64,
  lp_buffer : UInt64,
  n_number_of_chars_to_read : UInt32,
  lp_number_of_chars_read : Bytes,
  p_input_control : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    read_console_w(
      h_console_input, lp_buffer, n_number_of_chars_to_read, lp_number_of_chars_read,
      p_input_control,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `read_console`")
pub fn try_read_console_w(
  h_console_input : UInt64,
  lp_buffer : UInt64,
  n_number_of_chars_to_read : UInt32,
  lp_number_of_chars_read : Bytes,
  p_input_control : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_console_input)
  ignore(lp_buffer)
  ignore(n_number_of_chars_to_read)
  ignore(lp_number_of_chars_read)
  ignore(p_input_control)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `write_console`")
pub fn try_write_console_a(
  h_console_output : UInt64,
  lp_buffer : UInt64,
  n_number_of_chars_to_write : UInt32,
  lp_number_of_chars_written : UInt64,
  lp_reserved : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    write_console_a(
      h_console_output, lp_buffer, n_number_of_chars_to_write, lp_number_of_chars_written,
      lp_reserved,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `write_console`")
pub fn try_write_console_a(
  h_console_output : UInt64,
  lp_buffer : UInt64,
  n_number_of_chars_to_write : UInt32,
  lp_number_of_chars_written : UInt64,
  lp_reserved : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_console_output)
  ignore(lp_buffer)
  ignore(n_number_of_chars_to_write)
  ignore(lp_number_of_chars_written)
  ignore(lp_reserved)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `write_console`")
pub fn try_write_console_w(
  h_console_output : UInt64,
  lp_buffer : UInt64,
  n_number_of_chars_to_write : UInt32,
  lp_number_of_chars_written : UInt64,
  lp_reserved : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    write_console_w(
      h_console_output, lp_buffer, n_number_of_chars_to_write, lp_number_of_chars_written,
      lp_reserved,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `write_console`")
pub fn try_write_console_w(
  h_console_output : UInt64,
  lp_buffer : UInt64,
  n_number_of_chars_to_write : UInt32,
  lp_number_of_chars_written : UInt64,
  lp_reserved : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_console_output)
  ignore(lp_buffer)
  ignore(n_number_of_chars_to_write)
  ignore(lp_number_of_chars_written)
  ignore(lp_reserved)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `set_console_ctrl_handler`")
pub fn try_set_console_ctrl_handler(
  handler_routine : UInt64,
  add : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    set_console_ctrl_handler_sys(handler_routine, add),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `set_console_ctrl_handler`")
pub fn try_set_console_ctrl_handler(
  handler_routine : UInt64,
  add : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(handler_routine)
  ignore(add)
  Ok(())
}

///|
/// Writes `text` (as UTF-16 code units) to `console_output` via `WriteConsoleW`
/// and returns the number of UTF-16 code units written.
#cfg(platform="windows")
pub fn write_console_text(
  console_output : @Win32Runtime.OwnedHandle,
  text : String,
) -> UInt32 raise @Win32Runtime.Win32Failure {
  write_console(console_output, text, text.length().reinterpret_as_uint())
}

///|
/// Writes `text` to `console_output`.
#cfg(not(platform="windows"))
pub fn write_console_text(
  console_output : @Win32Runtime.OwnedHandle,
  text : String,
) -> UInt32 raise @Win32Runtime.Win32Failure {
  ignore(console_output)
  ignore(text)
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}

///|
/// Reads up to `max_chars` UTF-16 code units from `console_input` via
/// `ReadConsoleW` and returns the decoded `String`.
#cfg(platform="windows")
pub fn read_console_text(
  console_input : @Win32Runtime.OwnedHandle,
  max_chars~ : UInt32 = 4096U,
  input_control~ : UInt64 = 0UL,
) -> String raise @Win32Runtime.Win32Failure {
  if max_chars == 0U {
    return ""
  }
  let cap = max_chars.reinterpret_as_int()
  let buf = FixedArray::make(cap * 2, b'\x00')
  defer @Win32Runtime.keep_alive_fixed(buf)
  let read = read_console(
    console_input,
    @Win32Runtime.fixed_bytes_ptr(buf),
    max_chars,
    input_control~,
  )
  let raw = Bytes::makei(read.reinterpret_as_int() * 2, i => buf[i])
  @Win32Runtime.from_wide_slice(raw, read.reinterpret_as_int())
}

///|
/// Reads up to `max_chars` UTF-16 code units from `console_input`.
#cfg(not(platform="windows"))
pub fn read_console_text(
  console_input : @Win32Runtime.OwnedHandle,
  max_chars~ : UInt32 = 4096U,
  input_control~ : UInt64 = 0UL,
) -> String raise @Win32Runtime.Win32Failure {
  ignore(console_input)
  ignore(max_chars)
  ignore(input_control)
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}
