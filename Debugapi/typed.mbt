///|
/// Typed helpers over Debugapi sys bindings.
/// BOOL → `result_from_bool`; query helpers return `Bool`.
#cfg(platform="windows")
#deprecated("use `check_remote_debugger_present`")
pub fn try_check_remote_debugger_present(
  h_process : UInt64,
  pb_debugger_present : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    check_remote_debugger_present_sys(h_process, pb_debugger_present),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `check_remote_debugger_present`")
pub fn try_check_remote_debugger_present(
  h_process : UInt64,
  pb_debugger_present : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_process)
  ignore(pb_debugger_present)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `continue_debug_event`")
pub fn try_continue_debug_event(
  dw_process_id : UInt32,
  dw_thread_id : UInt32,
  dw_continue_status : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    continue_debug_event_sys(dw_process_id, dw_thread_id, dw_continue_status),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `continue_debug_event`")
pub fn try_continue_debug_event(
  dw_process_id : UInt32,
  dw_thread_id : UInt32,
  dw_continue_status : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(dw_process_id)
  ignore(dw_thread_id)
  ignore(dw_continue_status)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `debug_active_process`")
pub fn try_debug_active_process(
  dw_process_id : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(debug_active_process_sys(dw_process_id))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `debug_active_process`")
pub fn try_debug_active_process(
  dw_process_id : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(dw_process_id)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `debug_active_process_stop`")
pub fn try_debug_active_process_stop(
  dw_process_id : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(debug_active_process_stop_sys(dw_process_id))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `debug_active_process_stop`")
pub fn try_debug_active_process_stop(
  dw_process_id : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(dw_process_id)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn break_() -> Unit {
  debug_break()
}

///|
#cfg(not(platform="windows"))
pub fn break_() -> Unit {
  ()
}

///|
#cfg(platform="windows")
pub fn debugger_present() -> Bool {
  @Win32Runtime.bool_from_win32(is_debugger_present())
}

///|
#cfg(not(platform="windows"))
pub fn debugger_present() -> Bool {
  false
}

///|
#cfg(platform="windows")
#deprecated("use `output_debug_string`")
pub fn output_string_a(msg_z : Bytes) -> Unit {
  defer @Win32Runtime.keep_alive(msg_z)
  output_debug_string_a(@Win32Runtime.cstr_ptr(msg_z))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `output_debug_string`")
pub fn output_string_a(msg_z : Bytes) -> Unit {
  ignore(msg_z)
}

///|
#cfg(platform="windows")
#deprecated("use `output_debug_string`")
pub fn output_string_w(msg_w_z : Bytes) -> Unit {
  defer @Win32Runtime.keep_alive(msg_w_z)
  output_debug_string_w(@Win32Runtime.wide_cstr_ptr(msg_w_z))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `output_debug_string`")
pub fn output_string_w(msg_w_z : Bytes) -> Unit {
  ignore(msg_w_z)
}

///|
#cfg(platform="windows")
#deprecated("use `wait_for_debug_event`")
pub fn try_wait_for_debug_event(
  lp_debug_event : Bytes,
  dw_milliseconds : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    wait_for_debug_event_sys(lp_debug_event, dw_milliseconds),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `wait_for_debug_event`")
pub fn try_wait_for_debug_event(
  lp_debug_event : Bytes,
  dw_milliseconds : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lp_debug_event)
  ignore(dw_milliseconds)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `wait_for_debug_event_ex`")
pub fn try_wait_for_debug_event_ex(
  lp_debug_event : Bytes,
  dw_milliseconds : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    wait_for_debug_event_ex_sys(lp_debug_event, dw_milliseconds),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `wait_for_debug_event_ex`")
pub fn try_wait_for_debug_event_ex(
  lp_debug_event : Bytes,
  dw_milliseconds : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lp_debug_event)
  ignore(dw_milliseconds)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `debug_break_process`")
pub fn try_debug_break_process(
  process : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(debug_break_process_sys(process))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `debug_break_process`")
pub fn try_debug_break_process(
  process : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(process)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `debug_set_process_kill_on_exit`")
pub fn try_debug_set_process_kill_on_exit(
  kill_on_exit : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    debug_set_process_kill_on_exit_sys(kill_on_exit),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `debug_set_process_kill_on_exit`")
pub fn try_debug_set_process_kill_on_exit(
  kill_on_exit : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(kill_on_exit)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `flush_instruction_cache`")
pub fn try_flush_instruction_cache(
  h_process : UInt64,
  lp_base_address : UInt64,
  dw_size : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    flush_instruction_cache_sys(h_process, lp_base_address, dw_size),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `flush_instruction_cache`")
pub fn try_flush_instruction_cache(
  h_process : UInt64,
  lp_base_address : UInt64,
  dw_size : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_process)
  ignore(lp_base_address)
  ignore(dw_size)
  Ok(())
}
