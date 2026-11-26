///|
/// Typed helpers over Werapi sys bindings.
/// HRESULT → `result_from_hresult`.
#cfg(platform="windows")
pub fn add_excluded_application(
  pwz_exe_name : UInt64,
  b_all_users : Int32,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    wer_add_excluded_application(pwz_exe_name, b_all_users),
  )
}

///|
#cfg(not(platform="windows"))
pub fn add_excluded_application(
  pwz_exe_name : UInt64,
  b_all_users : Int32,
) -> Result[Unit, Int32] {
  ignore(pwz_exe_name)
  ignore(b_all_users)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_flags(h_process : UInt64, pdw_flags : Bytes) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(wer_get_flags(h_process, pdw_flags))
}

///|
#cfg(not(platform="windows"))
pub fn get_flags(h_process : UInt64, pdw_flags : Bytes) -> Result[Unit, Int32] {
  ignore(h_process)
  ignore(pdw_flags)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn register_file(
  pwz_file : UInt64,
  reg_file_type : Int32,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    wer_register_file(pwz_file, reg_file_type, dw_flags),
  )
}

///|
#cfg(not(platform="windows"))
pub fn register_file(
  pwz_file : UInt64,
  reg_file_type : Int32,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  ignore(pwz_file)
  ignore(reg_file_type)
  ignore(dw_flags)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn register_memory_block(
  pv_address : UInt64,
  dw_size : UInt32,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    wer_register_memory_block(pv_address, dw_size),
  )
}

///|
#cfg(not(platform="windows"))
pub fn register_memory_block(
  pv_address : UInt64,
  dw_size : UInt32,
) -> Result[Unit, Int32] {
  ignore(pv_address)
  ignore(dw_size)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn remove_excluded_application(
  pwz_exe_name : UInt64,
  b_all_users : Int32,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    wer_remove_excluded_application(pwz_exe_name, b_all_users),
  )
}

///|
#cfg(not(platform="windows"))
pub fn remove_excluded_application(
  pwz_exe_name : UInt64,
  b_all_users : Int32,
) -> Result[Unit, Int32] {
  ignore(pwz_exe_name)
  ignore(b_all_users)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn report_close_handle(h_report_handle : UInt64) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(wer_report_close_handle(h_report_handle))
}

///|
#cfg(not(platform="windows"))
pub fn report_close_handle(h_report_handle : UInt64) -> Result[Unit, Int32] {
  ignore(h_report_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn set_flags(dw_flags : UInt32) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(wer_set_flags(dw_flags))
}

///|
#cfg(not(platform="windows"))
pub fn set_flags(dw_flags : UInt32) -> Result[Unit, Int32] {
  ignore(dw_flags)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn store_close(h_report_store : UInt64) -> Unit {
  wer_store_close(h_report_store)
}

///|
#cfg(not(platform="windows"))
pub fn store_close(h_report_store : UInt64) -> Unit {
  ignore(h_report_store)
  ()
}

///|
#cfg(platform="windows")
pub fn store_open(
  rep_store_type : Int32,
  ph_report_store : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    wer_store_open(rep_store_type, ph_report_store),
  )
}

///|
#cfg(not(platform="windows"))
pub fn store_open(
  rep_store_type : Int32,
  ph_report_store : Bytes,
) -> Result[Unit, Int32] {
  ignore(rep_store_type)
  ignore(ph_report_store)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn store_purge() -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(wer_store_purge())
}

///|
#cfg(not(platform="windows"))
pub fn store_purge() -> Result[Unit, Int32] {
  Ok(())
}

///|
#cfg(platform="windows")
pub fn unregister_file(pwz_file_path : UInt64) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(wer_unregister_file(pwz_file_path))
}

///|
#cfg(not(platform="windows"))
pub fn unregister_file(pwz_file_path : UInt64) -> Result[Unit, Int32] {
  ignore(pwz_file_path)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn unregister_memory_block(pv_address : UInt64) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(wer_unregister_memory_block(pv_address))
}

///|
#cfg(not(platform="windows"))
pub fn unregister_memory_block(pv_address : UInt64) -> Result[Unit, Int32] {
  ignore(pv_address)
  Ok(())
}
