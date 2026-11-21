///|
/// Typed helpers over Libloaderapi sys bindings.

#cfg(platform="windows")
#deprecated("use `get_module_handle`")
pub fn get_module(ansi_name_z : Bytes) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(ansi_name_z)
  let h = get_module_handle_a(@Win32Runtime.cstr_ptr(ansi_name_z))
  @Win32Runtime.result_from_handle(h)
}

#cfg(not(platform="windows"))
#deprecated("use `get_module_handle`")
pub fn get_module(ansi_name_z : Bytes) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(ansi_name_z)
  Ok(0UL)
}

#cfg(platform="windows")
#deprecated("use `get_proc_address`")
pub fn get_proc(hmodule : UInt64, ansi_name_z : Bytes) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(ansi_name_z)
  let p = get_proc_address_sys(hmodule, @Win32Runtime.cstr_ptr(ansi_name_z))
  @Win32Runtime.result_from_handle(p)
}

#cfg(not(platform="windows"))
#deprecated("use `get_proc_address`")
pub fn get_proc(hmodule : UInt64, ansi_name_z : Bytes) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(hmodule)
  ignore(ansi_name_z)
  Ok(0UL)
}

#cfg(platform="windows")
#deprecated("use `add_dll_directory`")
pub fn try_add_dll_directory(new_directory_w_z : Bytes) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(new_directory_w_z)
  @Win32Runtime.result_from_handle(add_dll_directory_sys(@Win32Runtime.wide_cstr_ptr(new_directory_w_z)))
}

#cfg(not(platform="windows"))
#deprecated("use `add_dll_directory`")
pub fn try_add_dll_directory(new_directory_w_z : Bytes) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(new_directory_w_z)
  Ok(0UL)
}

#cfg(platform="windows")
#deprecated("use `disable_thread_library_calls`")
pub fn try_disable_thread_library_calls(h_lib_module : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(disable_thread_library_calls_sys(h_lib_module))
}

#cfg(not(platform="windows"))
#deprecated("use `disable_thread_library_calls`")
pub fn try_disable_thread_library_calls(h_lib_module : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_lib_module)
  Ok(())
}

#cfg(platform="windows")
#deprecated("use `get_module_handle_ex`")
pub fn try_get_module_handle_ex_a(dw_flags : UInt32, lp_module_name : UInt64, ph_module : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(get_module_handle_ex_a(dw_flags, lp_module_name, ph_module))
}

#cfg(not(platform="windows"))
#deprecated("use `get_module_handle_ex`")
pub fn try_get_module_handle_ex_a(dw_flags : UInt32, lp_module_name : UInt64, ph_module : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(dw_flags)
  ignore(lp_module_name)
  ignore(ph_module)
  Ok(())
}

#cfg(platform="windows")
#deprecated("use `get_module_handle_ex`")
pub fn try_get_module_handle_ex_w(dw_flags : UInt32, lp_module_name : UInt64, ph_module : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(get_module_handle_ex_w(dw_flags, lp_module_name, ph_module))
}

#cfg(not(platform="windows"))
#deprecated("use `get_module_handle_ex`")
pub fn try_get_module_handle_ex_w(dw_flags : UInt32, lp_module_name : UInt64, ph_module : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(dw_flags)
  ignore(lp_module_name)
  ignore(ph_module)
  Ok(())
}

#cfg(platform="windows")
#deprecated("use `load_library_ex`")
pub fn try_load_library_ex_a(lp_lib_file_name_z : Bytes, h_file : UInt64, dw_flags : UInt) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lp_lib_file_name_z)
  @Win32Runtime.result_from_handle(load_library_ex_a(@Win32Runtime.cstr_ptr(lp_lib_file_name_z), h_file, dw_flags))
}

#cfg(not(platform="windows"))
#deprecated("use `load_library_ex`")
pub fn try_load_library_ex_a(lp_lib_file_name_z : Bytes, h_file : UInt64, dw_flags : UInt) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(lp_lib_file_name_z)
  ignore(h_file)
  ignore(dw_flags)
  Ok(0UL)
}

#cfg(platform="windows")
#deprecated("use `load_library_ex`")
pub fn try_load_library_ex_w(lp_lib_file_name_z : Bytes, h_file : UInt64, dw_flags : UInt) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lp_lib_file_name_z)
  @Win32Runtime.result_from_handle(load_library_ex_w(@Win32Runtime.wide_cstr_ptr(lp_lib_file_name_z), h_file, dw_flags))
}

#cfg(not(platform="windows"))
#deprecated("use `load_library_ex`")
pub fn try_load_library_ex_w(lp_lib_file_name_z : Bytes, h_file : UInt64, dw_flags : UInt) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(lp_lib_file_name_z)
  ignore(h_file)
  ignore(dw_flags)
  Ok(0UL)
}

#cfg(platform="windows")
#deprecated("use `remove_dll_directory`")
pub fn try_remove_dll_directory(cookie : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(remove_dll_directory_sys(cookie))
}

#cfg(not(platform="windows"))
#deprecated("use `remove_dll_directory`")
pub fn try_remove_dll_directory(cookie : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(cookie)
  Ok(())
}

#cfg(platform="windows")
#deprecated("use `set_default_dll_directories`")
pub fn try_set_default_dll_directories(directory_flags : UInt) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(set_default_dll_directories_sys(directory_flags))
}

#cfg(not(platform="windows"))
#deprecated("use `set_default_dll_directories`")
pub fn try_set_default_dll_directories(directory_flags : UInt) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(directory_flags)
  Ok(())
}

#cfg(platform="windows")
#deprecated("use `load_resource`")
pub fn try_load_resource(h_module : UInt64, h_res_info : UInt64) -> Result[UInt64, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_handle(load_resource_sys(h_module, h_res_info))
}

#cfg(not(platform="windows"))
#deprecated("use `load_resource`")
pub fn try_load_resource(h_module : UInt64, h_res_info : UInt64) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(h_module)
  ignore(h_res_info)
  Ok(0UL)
}