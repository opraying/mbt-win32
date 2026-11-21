///|
/// Typed helpers over Commdlg sys bindings.
/// Dialog BOOL → `result_from_bool`.

#cfg(platform="windows")
pub fn extended_error() -> UInt {
  comm_dlg_extended_error()
}

#cfg(not(platform="windows"))
pub fn extended_error() -> UInt {
  0
}

#cfg(platform="windows")
pub fn try_choose_color_a(param0 : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(choose_color_a(param0))
}

#cfg(not(platform="windows"))
pub fn try_choose_color_a(param0 : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(param0)
  Ok(())
}

#cfg(platform="windows")
pub fn try_choose_color_w(param0 : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(choose_color_w(param0))
}

#cfg(not(platform="windows"))
pub fn try_choose_color_w(param0 : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(param0)
  Ok(())
}

#cfg(platform="windows")
pub fn try_choose_font_a(param0 : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(choose_font_a(param0))
}

#cfg(not(platform="windows"))
pub fn try_choose_font_a(param0 : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(param0)
  Ok(())
}

#cfg(platform="windows")
pub fn try_choose_font_w(param0 : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(choose_font_w(param0))
}

#cfg(not(platform="windows"))
pub fn try_choose_font_w(param0 : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(param0)
  Ok(())
}

#cfg(platform="windows")
pub fn try_open_file_name_a(param0 : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(get_open_file_name_a(param0))
}

#cfg(not(platform="windows"))
pub fn try_open_file_name_a(param0 : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(param0)
  Ok(())
}

#cfg(platform="windows")
pub fn try_open_file_name_w(param0 : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(get_open_file_name_w(param0))
}

#cfg(not(platform="windows"))
pub fn try_open_file_name_w(param0 : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(param0)
  Ok(())
}

#cfg(platform="windows")
pub fn try_save_file_name_a(param0 : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(get_save_file_name_a(param0))
}

#cfg(not(platform="windows"))
pub fn try_save_file_name_a(param0 : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(param0)
  Ok(())
}

#cfg(platform="windows")
pub fn try_save_file_name_w(param0 : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(get_save_file_name_w(param0))
}

#cfg(not(platform="windows"))
pub fn try_save_file_name_w(param0 : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(param0)
  Ok(())
}

#cfg(platform="windows")
#deprecated("use `get_file_title`")
pub fn file_title_a(path_z : Bytes, buf : Bytes, cch_size : UInt16) -> Int16 {
  defer @Win32Runtime.keep_alive(buf)
  defer @Win32Runtime.keep_alive(path_z)
  get_file_title_a(@Win32Runtime.cstr_ptr(path_z), @Win32Runtime.bytes_ptr(buf), cch_size)
}

#cfg(not(platform="windows"))
#deprecated("use `get_file_title`")
pub fn file_title_a(path_z : Bytes, buf : Bytes, cch_size : UInt16) -> Int16 {
  ignore(path_z)
  ignore(buf)
  ignore(cch_size)
  0
}

#cfg(platform="windows")
#deprecated("use `get_file_title`")
pub fn file_title_w(path_w_z : Bytes, buf : Bytes, cch_size : UInt16) -> Int16 {
  defer @Win32Runtime.keep_alive(buf)
  defer @Win32Runtime.keep_alive(path_w_z)
  get_file_title_w(@Win32Runtime.wide_cstr_ptr(path_w_z), @Win32Runtime.bytes_ptr(buf), cch_size)
}

#cfg(not(platform="windows"))
#deprecated("use `get_file_title`")
pub fn file_title_w(path_w_z : Bytes, buf : Bytes, cch_size : UInt16) -> Int16 {
  ignore(path_w_z)
  ignore(buf)
  ignore(cch_size)
  0
}

///| Deepen additions

#cfg(platform="windows")
pub fn try_find_text_a(param0 : Bytes) -> UInt64 {
  find_text_a(param0)
}

#cfg(not(platform="windows"))
pub fn try_find_text_a(param0 : Bytes) -> UInt64 {
  ignore(param0)
  0UL
}


#cfg(platform="windows")
pub fn try_find_text_w(param0 : Bytes) -> UInt64 {
  find_text_w(param0)
}

#cfg(not(platform="windows"))
pub fn try_find_text_w(param0 : Bytes) -> UInt64 {
  ignore(param0)
  0UL
}


#cfg(platform="windows")
pub fn try_replace_text_a(param0 : Bytes) -> UInt64 {
  replace_text_a(param0)
}

#cfg(not(platform="windows"))
pub fn try_replace_text_a(param0 : Bytes) -> UInt64 {
  ignore(param0)
  0UL
}


#cfg(platform="windows")
pub fn try_replace_text_w(param0 : Bytes) -> UInt64 {
  replace_text_w(param0)
}

#cfg(not(platform="windows"))
pub fn try_replace_text_w(param0 : Bytes) -> UInt64 {
  ignore(param0)
  0UL
}


#cfg(platform="windows")
pub fn try_page_setup_dlg_a(param0 : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(page_setup_dlg_a(param0))
}

#cfg(not(platform="windows"))
pub fn try_page_setup_dlg_a(param0 : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(param0)
  Ok(())
}


#cfg(platform="windows")
pub fn try_page_setup_dlg_w(param0 : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(page_setup_dlg_w(param0))
}

#cfg(not(platform="windows"))
pub fn try_page_setup_dlg_w(param0 : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(param0)
  Ok(())
}


#cfg(platform="windows")
pub fn try_print_dlg_a(param0 : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(print_dlg_a(param0))
}

#cfg(not(platform="windows"))
pub fn try_print_dlg_a(param0 : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(param0)
  Ok(())
}


#cfg(platform="windows")
pub fn try_print_dlg_w(param0 : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(print_dlg_w(param0))
}

#cfg(not(platform="windows"))
pub fn try_print_dlg_w(param0 : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(param0)
  Ok(())
}


#cfg(platform="windows")
#deprecated("use `print_dlg_ex`")
pub fn try_print_dlg_ex_w(p_pd : Bytes) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(print_dlg_ex_w(p_pd))
}

#cfg(not(platform="windows"))
#deprecated("use `print_dlg_ex`")
pub fn try_print_dlg_ex_w(p_pd : Bytes) -> Result[Unit, Int32] {
  ignore(p_pd)
  Ok(())
}