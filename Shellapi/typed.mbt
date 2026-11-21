///|
/// Typed helpers over Shellapi sys bindings.

#cfg(platform="windows")
pub fn try_command_line_to_argv_w(lp_cmd_line : Bytes, p_num_args : Bytes) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lp_cmd_line)
  @Win32Runtime.result_from_handle(command_line_to_argv_w(@Win32Runtime.wide_cstr_ptr(lp_cmd_line), p_num_args))
}

#cfg(not(platform="windows"))
pub fn try_command_line_to_argv_w(lp_cmd_line : Bytes, p_num_args : Bytes) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(lp_cmd_line)
  ignore(p_num_args)
  Ok(0UL)
}

#cfg(platform="windows")
pub fn try_drag_finish(h_drop : UInt64) -> Unit {
  drag_finish(h_drop)
}

#cfg(not(platform="windows"))
pub fn try_drag_finish(h_drop : UInt64) -> Unit {
  ignore(h_drop)
  ()
}

#cfg(platform="windows")
pub fn try_drag_query_file_a(h_drop : UInt64, i_file : UInt32, lpsz_file : Bytes, cch : UInt32) -> UInt32 {
  defer @Win32Runtime.keep_alive(lpsz_file)
  drag_query_file_a(h_drop, i_file, @Win32Runtime.bytes_ptr(lpsz_file), cch)
}

#cfg(not(platform="windows"))
pub fn try_drag_query_file_a(h_drop : UInt64, i_file : UInt32, lpsz_file : Bytes, cch : UInt32) -> UInt32 {
  ignore(h_drop)
  ignore(i_file)
  ignore(lpsz_file)
  ignore(cch)
  0U
}

#cfg(platform="windows")
pub fn try_drag_query_file_w(h_drop : UInt64, i_file : UInt32, lpsz_file : Bytes, cch : UInt32) -> UInt32 {
  defer @Win32Runtime.keep_alive(lpsz_file)
  drag_query_file_w(h_drop, i_file, @Win32Runtime.bytes_ptr(lpsz_file), cch)
}

#cfg(not(platform="windows"))
pub fn try_drag_query_file_w(h_drop : UInt64, i_file : UInt32, lpsz_file : Bytes, cch : UInt32) -> UInt32 {
  ignore(h_drop)
  ignore(i_file)
  ignore(lpsz_file)
  ignore(cch)
  0U
}

#cfg(platform="windows")
pub fn try_extract_icon_w(h_inst : UInt64, psz_exe_file_name : Bytes, n_icon_index : UInt32) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(psz_exe_file_name)
  @Win32Runtime.result_from_handle(extract_icon_w(h_inst, @Win32Runtime.wide_cstr_ptr(psz_exe_file_name), n_icon_index))
}

#cfg(not(platform="windows"))
pub fn try_extract_icon_w(h_inst : UInt64, psz_exe_file_name : Bytes, n_icon_index : UInt32) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(h_inst)
  ignore(psz_exe_file_name)
  ignore(n_icon_index)
  Ok(0UL)
}

#cfg(platform="windows")
pub fn try_find_executable_a(lp_file : Bytes, lp_directory : Bytes, lp_result : Bytes) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lp_result)
  defer @Win32Runtime.keep_alive(lp_file)
  defer @Win32Runtime.keep_alive(lp_directory)
  @Win32Runtime.result_from_handle(find_executable_a(@Win32Runtime.cstr_ptr(lp_file), @Win32Runtime.cstr_ptr(lp_directory), @Win32Runtime.bytes_ptr(lp_result)))
}

#cfg(not(platform="windows"))
pub fn try_find_executable_a(lp_file : Bytes, lp_directory : Bytes, lp_result : Bytes) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(lp_file)
  ignore(lp_directory)
  ignore(lp_result)
  Ok(0UL)
}

#cfg(platform="windows")
pub fn try_find_executable_w(lp_file : Bytes, lp_directory : Bytes, lp_result : Bytes) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lp_result)
  defer @Win32Runtime.keep_alive(lp_file)
  defer @Win32Runtime.keep_alive(lp_directory)
  @Win32Runtime.result_from_handle(find_executable_w(@Win32Runtime.wide_cstr_ptr(lp_file), @Win32Runtime.wide_cstr_ptr(lp_directory), @Win32Runtime.bytes_ptr(lp_result)))
}

#cfg(not(platform="windows"))
pub fn try_find_executable_w(lp_file : Bytes, lp_directory : Bytes, lp_result : Bytes) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(lp_file)
  ignore(lp_directory)
  ignore(lp_result)
  Ok(0UL)
}

#cfg(platform="windows")
#deprecated("use `sh_empty_recycle_bin`")
pub fn try_sh_empty_recycle_bin_w(hwnd : UInt64, psz_root_path : Bytes, dw_flags : UInt32) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(psz_root_path)
  @Win32Runtime.result_from_hresult(sh_empty_recycle_bin_w(hwnd, @Win32Runtime.wide_cstr_ptr(psz_root_path), dw_flags))
}

#cfg(not(platform="windows"))
#deprecated("use `sh_empty_recycle_bin`")
pub fn try_sh_empty_recycle_bin_w(hwnd : UInt64, psz_root_path : Bytes, dw_flags : UInt32) -> Result[Unit, Int32] {
  ignore(hwnd)
  ignore(psz_root_path)
  ignore(dw_flags)
  Ok(())
}

#cfg(platform="windows")
pub fn try_shell_about_w(h_wnd : UInt64, sz_app : Bytes, sz_other_stuff : Bytes, h_icon : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(sz_app)
  defer @Win32Runtime.keep_alive(sz_other_stuff)
  @Win32Runtime.result_from_bool(shell_about_w(h_wnd, @Win32Runtime.wide_cstr_ptr(sz_app), @Win32Runtime.wide_cstr_ptr(sz_other_stuff), h_icon))
}

#cfg(not(platform="windows"))
pub fn try_shell_about_w(h_wnd : UInt64, sz_app : Bytes, sz_other_stuff : Bytes, h_icon : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_wnd)
  ignore(sz_app)
  ignore(sz_other_stuff)
  ignore(h_icon)
  Ok(())
}

#cfg(platform="windows")
pub fn try_shell_execute_a(hwnd : UInt64, lp_operation : Bytes, lp_file : Bytes, lp_parameters : Bytes, lp_directory : Bytes, n_show_cmd : Int32) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lp_operation)
  defer @Win32Runtime.keep_alive(lp_file)
  defer @Win32Runtime.keep_alive(lp_parameters)
  defer @Win32Runtime.keep_alive(lp_directory)
  @Win32Runtime.result_from_handle(shell_execute_a(hwnd, @Win32Runtime.cstr_ptr(lp_operation), @Win32Runtime.cstr_ptr(lp_file), @Win32Runtime.cstr_ptr(lp_parameters), @Win32Runtime.cstr_ptr(lp_directory), n_show_cmd))
}

#cfg(not(platform="windows"))
pub fn try_shell_execute_a(hwnd : UInt64, lp_operation : Bytes, lp_file : Bytes, lp_parameters : Bytes, lp_directory : Bytes, n_show_cmd : Int32) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(hwnd)
  ignore(lp_operation)
  ignore(lp_file)
  ignore(lp_parameters)
  ignore(lp_directory)
  ignore(n_show_cmd)
  Ok(0UL)
}

#cfg(platform="windows")
pub fn try_shell_execute_w(hwnd : UInt64, lp_operation : Bytes, lp_file : Bytes, lp_parameters : Bytes, lp_directory : Bytes, n_show_cmd : Int32) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lp_operation)
  defer @Win32Runtime.keep_alive(lp_file)
  defer @Win32Runtime.keep_alive(lp_parameters)
  defer @Win32Runtime.keep_alive(lp_directory)
  @Win32Runtime.result_from_handle(shell_execute_w(hwnd, @Win32Runtime.wide_cstr_ptr(lp_operation), @Win32Runtime.wide_cstr_ptr(lp_file), @Win32Runtime.wide_cstr_ptr(lp_parameters), @Win32Runtime.wide_cstr_ptr(lp_directory), n_show_cmd))
}

#cfg(not(platform="windows"))
pub fn try_shell_execute_w(hwnd : UInt64, lp_operation : Bytes, lp_file : Bytes, lp_parameters : Bytes, lp_directory : Bytes, n_show_cmd : Int32) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(hwnd)
  ignore(lp_operation)
  ignore(lp_file)
  ignore(lp_parameters)
  ignore(lp_directory)
  ignore(n_show_cmd)
  Ok(0UL)
}

///| Command-line splitting (Win32Failure)

///|
/// Read `argc` `LPWSTR`s from a `CommandLineToArgvW` block, then `LocalFree` it.
#cfg(platform="windows")
fn take_argv(argv : UInt64, argc_buf : Bytes) -> Array[String] raise @Win32Runtime.Win32Failure {
  if argv == 0UL {
    @Win32Runtime.raise_win32_error(@Win32Runtime.get_last_error())
  }
  let argc = @Win32Runtime.read_u32_le(argc_buf, 0).reinterpret_as_int()
  let out : Array[String] = []
  for i in 0..<argc {
    let p = @Win32Runtime.ptr_read_u64(@Win32Runtime.ptr_offset(argv, i * 8))
    out.push(@Win32Runtime.ptr_read_wide_cstr(p))
  }
  @Winbase.local_free_checked(argv)
  out
}

///|
/// The current process arguments: `CommandLineToArgvW(GetCommandLineW())`
/// (`argv[0]` is the program). The argv block is released with `LocalFree`.
#cfg(platform="windows")
pub fn command_line_args() -> Array[String] raise @Win32Runtime.Win32Failure {
  let argc = Bytes::make(4, 0)
  let argv = command_line_to_argv_w(@Processenv.get_command_line_w(), argc)
  take_argv(argv, argc)
}

///|
#cfg(not(platform="windows"))
pub fn command_line_args() -> Array[String] raise @Win32Runtime.Win32Failure {
  let _ = @Processenv.WIN32_PACKAGE
  let _ = @Winbase.WIN32_PACKAGE
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}

///|
/// Split `cmdline` with the Windows argv rules (`CommandLineToArgvW`).
/// An empty string yields the current executable path (Win32 behaviour).
#cfg(platform="windows")
pub fn split_command_line(cmdline : String) -> Array[String] raise @Win32Runtime.Win32Failure {
  let argc = Bytes::make(4, 0)
  let argv = @Win32Runtime.with_wide_cstr(cmdline, p => command_line_to_argv_w(p, argc))
  take_argv(argv, argc)
}

///|
#cfg(not(platform="windows"))
pub fn split_command_line(cmdline : String) -> Array[String] raise @Win32Runtime.Win32Failure {
  ignore(cmdline)
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}