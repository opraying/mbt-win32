///|
/// Typed helpers over Dbghelp sys bindings.
/// BOOL → `result_from_bool`.
#cfg(platform="windows")
#deprecated("use `make_sure_directory_path_exists`")
pub fn try_make_sure_directory_path_exists(
  dir_path : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(make_sure_directory_path_exists_sys(dir_path))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `make_sure_directory_path_exists`")
pub fn try_make_sure_directory_path_exists(
  dir_path : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(dir_path)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `sym_cleanup`")
pub fn try_sym_cleanup(
  h_process : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(sym_cleanup_sys(h_process))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `sym_cleanup`")
pub fn try_sym_cleanup(
  h_process : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_process)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `sym_initialize_w`")
pub fn try_sym_initialize_w(
  h_process : UInt64,
  user_search_path : UInt64,
  f_invade_process : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    sym_initialize_w_sys(h_process, user_search_path, f_invade_process),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `sym_initialize_w`")
pub fn try_sym_initialize_w(
  h_process : UInt64,
  user_search_path : UInt64,
  f_invade_process : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_process)
  ignore(user_search_path)
  ignore(f_invade_process)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_sym_match_string_w(
  string : UInt64,
  expression : UInt64,
  f_case : Int32,
) -> Bool {
  @Win32Runtime.bool_from_win32(sym_match_string_w(string, expression, f_case))
}

///|
#cfg(not(platform="windows"))
pub fn try_sym_match_string_w(
  string : UInt64,
  expression : UInt64,
  f_case : Int32,
) -> Bool {
  ignore(string)
  ignore(expression)
  ignore(f_case)
  false
}

///|
#cfg(platform="windows")
#deprecated("use `sym_refresh_module_list`")
pub fn try_sym_refresh_module_list(
  h_process : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(sym_refresh_module_list_sys(h_process))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `sym_refresh_module_list`")
pub fn try_sym_refresh_module_list(
  h_process : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_process)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `sym_set_parent_window`")
pub fn try_sym_set_parent_window(
  hwnd : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(sym_set_parent_window_sys(hwnd))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `sym_set_parent_window`")
pub fn try_sym_set_parent_window(
  hwnd : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hwnd)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `sym_unload_module64`")
pub fn try_sym_unload_module64(
  h_process : UInt64,
  base_of_dll : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    sym_unload_module64_sys(h_process, base_of_dll),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `sym_unload_module64`")
pub fn try_sym_unload_module64(
  h_process : UInt64,
  base_of_dll : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_process)
  ignore(base_of_dll)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `un_decorate_symbol_name_w`")
pub fn try_un_decorate_symbol_name_w(
  name : UInt64,
  output_string : UInt64,
  max_string_length : UInt32,
  flags : UInt32,
) -> Result[UInt32, @Win32Runtime.Win32Error] {
  let n = un_decorate_symbol_name_w_sys(
    name, output_string, max_string_length, flags,
  )
  if n == 0U {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `un_decorate_symbol_name_w`")
pub fn try_un_decorate_symbol_name_w(
  name : UInt64,
  output_string : UInt64,
  max_string_length : UInt32,
  flags : UInt32,
) -> Result[UInt32, @Win32Runtime.Win32Error] {
  ignore(name)
  ignore(output_string)
  ignore(max_string_length)
  ignore(flags)
  Ok(0U)
}

///|
/// Deepen additions
#cfg(platform="windows")
pub fn try_sym_initialize(
  h_process : UInt64,
  user_search_path : UInt64,
  f_invade_process : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    sym_initialize(h_process, user_search_path, f_invade_process),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_sym_initialize(
  h_process : UInt64,
  user_search_path : UInt64,
  f_invade_process : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_process)
  ignore(user_search_path)
  ignore(f_invade_process)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn imagehlp_api_version_ptr() -> UInt64 {
  imagehlp_api_version()
}

///|
#cfg(not(platform="windows"))
pub fn imagehlp_api_version_ptr() -> UInt64 {
  0UL
}

///|
#cfg(platform="windows")
pub fn nt_header(base : UInt64) -> UInt64 {
  image_nt_header(base)
}

///|
#cfg(not(platform="windows"))
pub fn nt_header(base : UInt64) -> UInt64 {
  ignore(base)
  0UL
}

///|
#cfg(platform="windows")
pub fn directory_entry_to_data(
  base : UInt64,
  mapped_as_image : Byte,
  directory_entry : UInt16,
  size : Bytes,
) -> UInt64 {
  image_directory_entry_to_data(base, mapped_as_image, directory_entry, size)
}

///|
#cfg(not(platform="windows"))
pub fn directory_entry_to_data(
  base : UInt64,
  mapped_as_image : Byte,
  directory_entry : UInt16,
  size : Bytes,
) -> UInt64 {
  ignore(base)
  ignore(mapped_as_image)
  ignore(directory_entry)
  ignore(size)
  0UL
}

///|
#cfg(platform="windows")
#deprecated("use `sym_get_search_path`")
pub fn try_sym_get_search_path_w(
  h_process : UInt64,
  search_path_a : UInt64,
  search_path_length : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    sym_get_search_path_w(h_process, search_path_a, search_path_length),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `sym_get_search_path`")
pub fn try_sym_get_search_path_w(
  h_process : UInt64,
  search_path_a : UInt64,
  search_path_length : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_process)
  ignore(search_path_a)
  ignore(search_path_length)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `sym_set_search_path`")
pub fn try_sym_set_search_path_w(
  h_process : UInt64,
  search_path_a : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    sym_set_search_path_w(h_process, search_path_a),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `sym_set_search_path`")
pub fn try_sym_set_search_path_w(
  h_process : UInt64,
  search_path_a : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_process)
  ignore(search_path_a)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn module_base64(h_process : UInt64, qw_addr : UInt64) -> UInt64 {
  sym_get_module_base64(h_process, qw_addr)
}

///|
#cfg(not(platform="windows"))
pub fn module_base64(h_process : UInt64, qw_addr : UInt64) -> UInt64 {
  ignore(h_process)
  ignore(qw_addr)
  0UL
}

///|
#cfg(platform="windows")
pub fn un_decorate_symbol_name_a(
  name : UInt64,
  output_string : UInt64,
  max_string_length : UInt32,
  flags : UInt32,
) -> UInt32 {
  un_decorate_symbol_name(name, output_string, max_string_length, flags)
}

///|
#cfg(not(platform="windows"))
pub fn un_decorate_symbol_name_a(
  name : UInt64,
  output_string : UInt64,
  max_string_length : UInt32,
  flags : UInt32,
) -> UInt32 {
  ignore(name)
  ignore(output_string)
  ignore(max_string_length)
  ignore(flags)
  0U
}

///|
#cfg(platform="windows")
pub fn match_file_name_w(
  file_name : UInt64,
  match_ : UInt64,
  file_name_stop : UInt64,
  match_stop : UInt64,
) -> Bool {
  @Win32Runtime.bool_from_win32(
    sym_match_file_name_w(file_name, match_, file_name_stop, match_stop),
  )
}

///|
#cfg(not(platform="windows"))
pub fn match_file_name_w(
  file_name : UInt64,
  match_ : UInt64,
  file_name_stop : UInt64,
  match_stop : UInt64,
) -> Bool {
  ignore(file_name)
  ignore(match_)
  ignore(file_name_stop)
  ignore(match_stop)
  false
}

///|
#cfg(platform="windows")
#deprecated("use `sym_unload_module`")
pub fn try_sym_unload_module(
  h_process : UInt64,
  base_of_dll : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(sym_unload_module_sys(h_process, base_of_dll))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `sym_unload_module`")
pub fn try_sym_unload_module(
  h_process : UInt64,
  base_of_dll : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_process)
  ignore(base_of_dll)
  Ok(())
}
