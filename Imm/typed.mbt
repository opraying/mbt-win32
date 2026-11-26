///|
/// Typed helpers over Imm sys bindings.
#cfg(platform="windows")
pub fn associate_context(param0 : UInt64, param1 : UInt64) -> UInt64 {
  imm_associate_context(param0, param1)
}

///|
#cfg(not(platform="windows"))
pub fn associate_context(param0 : UInt64, param1 : UInt64) -> UInt64 {
  ignore(param0)
  ignore(param1)
  0
}

///|
#cfg(platform="windows")
pub fn create_context() -> UInt64 {
  imm_create_context()
}

///|
#cfg(not(platform="windows"))
pub fn create_context() -> UInt64 {
  0
}

///|
#cfg(platform="windows")
pub fn destroy_context(
  param0 : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(imm_destroy_context(param0))
}

///|
#cfg(not(platform="windows"))
pub fn destroy_context(
  param0 : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(param0)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn disable_ime(param0 : UInt32) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(imm_disable_ime(param0))
}

///|
#cfg(not(platform="windows"))
pub fn disable_ime(param0 : UInt32) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(param0)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn disable_legacy_ime() -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(imm_disable_legacy_ime())
}

///|
#cfg(not(platform="windows"))
pub fn disable_legacy_ime() -> Result[Unit, @Win32Runtime.Win32Error] {
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_context(param0 : UInt64) -> UInt64 {
  imm_get_context(param0)
}

///|
#cfg(not(platform="windows"))
pub fn get_context(param0 : UInt64) -> UInt64 {
  ignore(param0)
  0
}

///|
#cfg(platform="windows")
pub fn get_open_status(param0 : UInt64) -> Bool {
  @Win32Runtime.bool_from_win32(imm_get_open_status(param0))
}

///|
#cfg(not(platform="windows"))
pub fn get_open_status(param0 : UInt64) -> Bool {
  ignore(param0)
  false
}

///|
#cfg(platform="windows")
pub fn get_virtual_key(param0 : UInt64) -> UInt32 {
  imm_get_virtual_key(param0)
}

///|
#cfg(not(platform="windows"))
pub fn get_virtual_key(param0 : UInt64) -> UInt32 {
  ignore(param0)
  0U
}

///|
#cfg(platform="windows")
pub fn is_ime(param0 : UInt64) -> Bool {
  @Win32Runtime.bool_from_win32(imm_is_ime(param0))
}

///|
#cfg(not(platform="windows"))
pub fn is_ime(param0 : UInt64) -> Bool {
  ignore(param0)
  false
}

///|
#cfg(platform="windows")
pub fn notify_ime(
  param0 : UInt64,
  dw_action : UInt32,
  dw_index : UInt32,
  dw_value : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    imm_notify_ime(param0, dw_action, dw_index, dw_value),
  )
}

///|
#cfg(not(platform="windows"))
pub fn notify_ime(
  param0 : UInt64,
  dw_action : UInt32,
  dw_index : UInt32,
  dw_value : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(param0)
  ignore(dw_action)
  ignore(dw_index)
  ignore(dw_value)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn release_context(
  param0 : UInt64,
  param1 : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(imm_release_context(param0, param1))
}

///|
#cfg(not(platform="windows"))
pub fn release_context(
  param0 : UInt64,
  param1 : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(param0)
  ignore(param1)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn set_open_status(
  param0 : UInt64,
  param1 : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(imm_set_open_status(param0, param1))
}

///|
#cfg(not(platform="windows"))
pub fn set_open_status(
  param0 : UInt64,
  param1 : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(param0)
  ignore(param1)
  Ok(())
}

///|
/// Deepen additions
#cfg(platform="windows")
pub fn associate_context_ex(
  param0 : UInt64,
  param1 : UInt64,
  param2 : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    imm_associate_context_ex(param0, param1, param2),
  )
}

///|
#cfg(not(platform="windows"))
pub fn associate_context_ex(
  param0 : UInt64,
  param1 : UInt64,
  param2 : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(param0)
  ignore(param1)
  ignore(param2)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `imm_get_conversion_status`")
pub fn get_conversion_status(
  param0 : UInt64,
  lpfdw_conversion : UInt64,
  lpfdw_sentence : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    imm_get_conversion_status_sys(param0, lpfdw_conversion, lpfdw_sentence),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `imm_get_conversion_status`")
pub fn get_conversion_status(
  param0 : UInt64,
  lpfdw_conversion : UInt64,
  lpfdw_sentence : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(param0)
  ignore(lpfdw_conversion)
  ignore(lpfdw_sentence)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn set_conversion_status(
  param0 : UInt64,
  param1 : UInt32,
  param2 : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    imm_set_conversion_status(param0, param1, param2),
  )
}

///|
#cfg(not(platform="windows"))
pub fn set_conversion_status(
  param0 : UInt64,
  param1 : UInt32,
  param2 : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(param0)
  ignore(param1)
  ignore(param2)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_default_ime_wnd(param0 : UInt64) -> UInt64 {
  imm_get_default_ime_wnd(param0)
}

///|
#cfg(not(platform="windows"))
pub fn get_default_ime_wnd(param0 : UInt64) -> UInt64 {
  ignore(param0)
  0
}

///|
#cfg(platform="windows")
pub fn get_description_w(
  param0 : UInt64,
  lpsz_description : UInt64,
  u_buf_len : UInt32,
) -> UInt32 {
  imm_get_description_w(param0, lpsz_description, u_buf_len)
}

///|
#cfg(not(platform="windows"))
pub fn get_description_w(
  param0 : UInt64,
  lpsz_description : UInt64,
  u_buf_len : UInt32,
) -> UInt32 {
  ignore(param0)
  ignore(lpsz_description)
  ignore(u_buf_len)
  0
}

///|
#cfg(platform="windows")
pub fn get_ime_file_name_w(
  param0 : UInt64,
  lpsz_file_name : UInt64,
  u_buf_len : UInt32,
) -> UInt32 {
  imm_get_ime_file_name_w(param0, lpsz_file_name, u_buf_len)
}

///|
#cfg(not(platform="windows"))
pub fn get_ime_file_name_w(
  param0 : UInt64,
  lpsz_file_name : UInt64,
  u_buf_len : UInt32,
) -> UInt32 {
  ignore(param0)
  ignore(lpsz_file_name)
  ignore(u_buf_len)
  0
}

///|
#cfg(platform="windows")
pub fn get_composition_string_w(
  param0 : UInt64,
  param1 : UInt32,
  lp_buf : UInt64,
  dw_buf_len : UInt32,
) -> Int32 {
  imm_get_composition_string_w(param0, param1, lp_buf, dw_buf_len)
}

///|
#cfg(not(platform="windows"))
pub fn get_composition_string_w(
  param0 : UInt64,
  param1 : UInt32,
  lp_buf : UInt64,
  dw_buf_len : UInt32,
) -> Int32 {
  ignore(param0)
  ignore(param1)
  ignore(lp_buf)
  ignore(dw_buf_len)
  0
}

///|
#cfg(platform="windows")
pub fn get_property(param0 : UInt64, param1 : UInt32) -> UInt32 {
  imm_get_property(param0, param1)
}

///|
#cfg(not(platform="windows"))
pub fn get_property(param0 : UInt64, param1 : UInt32) -> UInt32 {
  ignore(param0)
  ignore(param1)
  0
}

///|
#cfg(platform="windows")
pub fn simulate_hot_key(
  param0 : UInt64,
  param1 : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(imm_simulate_hot_key(param0, param1))
}

///|
#cfg(not(platform="windows"))
pub fn simulate_hot_key(
  param0 : UInt64,
  param1 : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(param0)
  ignore(param1)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn disable_text_frame_service(
  id_thread : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(imm_disable_text_frame_service(id_thread))
}

///|
#cfg(not(platform="windows"))
pub fn disable_text_frame_service(
  id_thread : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(id_thread)
  Ok(())
}
