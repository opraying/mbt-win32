///|
/// Typed helpers over Consoleapi3 sys bindings.
/// BOOL → `result_from_bool`; HWND / counts returned directly.
#cfg(platform="windows")
pub fn window() -> UInt64 {
  get_console_window()
}

///|
#cfg(not(platform="windows"))
pub fn window() -> UInt64 {
  0UL
}

///|
#cfg(platform="windows")
pub fn alias_exes_length_w() -> UInt32 {
  get_console_alias_exes_length_w()
}

///|
#cfg(not(platform="windows"))
pub fn alias_exes_length_w() -> UInt32 {
  0U
}

///|
#cfg(platform="windows")
#deprecated("use `get_console_aliases_length`")
pub fn aliases_length_w(exe_name_w_z : Bytes) -> UInt32 {
  defer @Win32Runtime.keep_alive(exe_name_w_z)
  get_console_aliases_length_w(@Win32Runtime.wide_cstr_ptr(exe_name_w_z))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_console_aliases_length`")
pub fn aliases_length_w(exe_name_w_z : Bytes) -> UInt32 {
  ignore(exe_name_w_z)
  0U
}

///|
#cfg(platform="windows")
#deprecated("use `add_console_alias`")
pub fn try_add_alias_w(
  source_w_z : Bytes,
  target_w_z : Bytes,
  exe_name_w_z : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(source_w_z)
  defer @Win32Runtime.keep_alive(target_w_z)
  defer @Win32Runtime.keep_alive(exe_name_w_z)
  @Win32Runtime.result_from_bool(
    add_console_alias_w(
      @Win32Runtime.wide_cstr_ptr(source_w_z),
      @Win32Runtime.wide_cstr_ptr(target_w_z),
      @Win32Runtime.wide_cstr_ptr(exe_name_w_z),
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `add_console_alias`")
pub fn try_add_alias_w(
  source_w_z : Bytes,
  target_w_z : Bytes,
  exe_name_w_z : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(source_w_z)
  ignore(target_w_z)
  ignore(exe_name_w_z)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `expunge_console_command_history`")
pub fn expunge_command_history_w(exe_name_w_z : Bytes) -> Unit {
  defer @Win32Runtime.keep_alive(exe_name_w_z)
  expunge_console_command_history_w(@Win32Runtime.wide_cstr_ptr(exe_name_w_z))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `expunge_console_command_history`")
pub fn expunge_command_history_w(exe_name_w_z : Bytes) -> Unit {
  ignore(exe_name_w_z)
}

///|
#cfg(platform="windows")
#deprecated("use `get_console_alias`")
pub fn alias_w(
  source_w_z : Bytes,
  target_buffer : Bytes,
  exe_name_w_z : Bytes,
) -> UInt32 {
  defer @Win32Runtime.keep_alive(target_buffer)
  defer @Win32Runtime.keep_alive(source_w_z)
  defer @Win32Runtime.keep_alive(exe_name_w_z)
  get_console_alias_w(
    @Win32Runtime.wide_cstr_ptr(source_w_z),
    @Win32Runtime.bytes_ptr(target_buffer),
    target_buffer.length().reinterpret_as_uint(),
    @Win32Runtime.wide_cstr_ptr(exe_name_w_z),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_console_alias`")
pub fn alias_w(
  source_w_z : Bytes,
  target_buffer : Bytes,
  exe_name_w_z : Bytes,
) -> UInt32 {
  ignore(source_w_z)
  ignore(target_buffer)
  ignore(exe_name_w_z)
  0U
}

///|
#cfg(platform="windows")
#deprecated("use `get_console_display_mode`")
pub fn try_get_display_mode(
  lp_mode_flags : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(get_console_display_mode_sys(lp_mode_flags))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_console_display_mode`")
pub fn try_get_display_mode(
  lp_mode_flags : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lp_mode_flags)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn font_size(h_console_output : UInt64, n_font : UInt32) -> Int32 {
  get_console_font_size(h_console_output, n_font)
}

///|
#cfg(not(platform="windows"))
pub fn font_size(h_console_output : UInt64, n_font : UInt32) -> Int32 {
  ignore(h_console_output)
  ignore(n_font)
  0
}

///|
#cfg(platform="windows")
#deprecated("use `get_console_history_info`")
pub fn try_get_history_info(
  lp_console_history_info : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    get_console_history_info_sys(lp_console_history_info),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_console_history_info`")
pub fn try_get_history_info(
  lp_console_history_info : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lp_console_history_info)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `set_console_history_info`")
pub fn try_set_history_info(
  lp_console_history_info : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    set_console_history_info_sys(lp_console_history_info),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `set_console_history_info`")
pub fn try_set_history_info(
  lp_console_history_info : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lp_console_history_info)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn process_list(
  lpdw_process_list : Bytes,
  dw_process_count : UInt32,
) -> UInt32 {
  get_console_process_list(lpdw_process_list, dw_process_count)
}

///|
#cfg(not(platform="windows"))
pub fn process_list(
  lpdw_process_list : Bytes,
  dw_process_count : UInt32,
) -> UInt32 {
  ignore(lpdw_process_list)
  ignore(dw_process_count)
  0U
}

///|
#cfg(platform="windows")
#deprecated("use `get_console_selection_info`")
pub fn try_get_selection_info(
  lp_console_selection_info : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    get_console_selection_info_sys(lp_console_selection_info),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_console_selection_info`")
pub fn try_get_selection_info(
  lp_console_selection_info : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lp_console_selection_info)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_current_console_font`")
pub fn try_get_current_font(
  h_console_output : UInt64,
  b_maximum_window : Bool,
  lp_console_current_font : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    get_current_console_font_sys(
      h_console_output,
      if b_maximum_window {
        1
      } else {
        0
      },
      lp_console_current_font,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_current_console_font`")
pub fn try_get_current_font(
  h_console_output : UInt64,
  b_maximum_window : Bool,
  lp_console_current_font : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_console_output)
  ignore(b_maximum_window)
  ignore(lp_console_current_font)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_current_console_font_ex`")
pub fn try_get_current_font_ex(
  h_console_output : UInt64,
  b_maximum_window : Bool,
  lp_console_current_font_ex : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    get_current_console_font_ex_sys(
      h_console_output,
      if b_maximum_window {
        1
      } else {
        0
      },
      lp_console_current_font_ex,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_current_console_font_ex`")
pub fn try_get_current_font_ex(
  h_console_output : UInt64,
  b_maximum_window : Bool,
  lp_console_current_font_ex : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_console_output)
  ignore(b_maximum_window)
  ignore(lp_console_current_font_ex)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `set_current_console_font_ex`")
pub fn try_set_current_font_ex(
  h_console_output : UInt64,
  b_maximum_window : Bool,
  lp_console_current_font_ex : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    set_current_console_font_ex_sys(
      h_console_output,
      if b_maximum_window {
        1
      } else {
        0
      },
      lp_console_current_font_ex,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `set_current_console_font_ex`")
pub fn try_set_current_font_ex(
  h_console_output : UInt64,
  b_maximum_window : Bool,
  lp_console_current_font_ex : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_console_output)
  ignore(b_maximum_window)
  ignore(lp_console_current_font_ex)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_number_of_console_mouse_buttons`")
pub fn try_get_number_of_mouse_buttons(
  lp_number_of_mouse_buttons : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    get_number_of_console_mouse_buttons_sys(lp_number_of_mouse_buttons),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_number_of_console_mouse_buttons`")
pub fn try_get_number_of_mouse_buttons(
  lp_number_of_mouse_buttons : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lp_number_of_mouse_buttons)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `set_console_display_mode`")
pub fn try_set_display_mode(
  h_console_output : UInt64,
  dw_flags : UInt32,
  lp_new_screen_buffer_dimensions : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    set_console_display_mode_sys(
      h_console_output, dw_flags, lp_new_screen_buffer_dimensions,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `set_console_display_mode`")
pub fn try_set_display_mode(
  h_console_output : UInt64,
  dw_flags : UInt32,
  lp_new_screen_buffer_dimensions : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_console_output)
  ignore(dw_flags)
  ignore(lp_new_screen_buffer_dimensions)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `set_console_number_of_commands`")
pub fn try_set_number_of_commands_w(
  number : UInt32,
  exe_name_w_z : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(exe_name_w_z)
  @Win32Runtime.result_from_bool(
    set_console_number_of_commands_w(
      number,
      @Win32Runtime.wide_cstr_ptr(exe_name_w_z),
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `set_console_number_of_commands`")
pub fn try_set_number_of_commands_w(
  number : UInt32,
  exe_name_w_z : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(number)
  ignore(exe_name_w_z)
  Ok(())
}
