///|
/// Typed helpers over Ddeml sys bindings.
/// BOOL → `result_from_bool`; handle/cmp/query helpers stay value-typed.
#cfg(platform="windows")
pub fn abandon_transaction(
  id_inst : UInt32,
  h_conv : UInt64,
  id_transaction : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    dde_abandon_transaction(id_inst, h_conv, id_transaction),
  )
}

///|
#cfg(not(platform="windows"))
pub fn abandon_transaction(
  id_inst : UInt32,
  h_conv : UInt64,
  id_transaction : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(id_inst)
  ignore(h_conv)
  ignore(id_transaction)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn cmp_string_handles(hsz1 : UInt64, hsz2 : UInt64) -> Int32 {
  dde_cmp_string_handles(hsz1, hsz2)
}

///|
#cfg(not(platform="windows"))
pub fn cmp_string_handles(hsz1 : UInt64, hsz2 : UInt64) -> Int32 {
  ignore(hsz1)
  ignore(hsz2)
  0
}

///|
#cfg(platform="windows")
pub fn create_string_handle_w(
  id_inst : UInt32,
  psz : UInt64,
  i_code_page : Int32,
) -> UInt64 {
  dde_create_string_handle_w(id_inst, psz, i_code_page)
}

///|
#cfg(not(platform="windows"))
pub fn create_string_handle_w(
  id_inst : UInt32,
  psz : UInt64,
  i_code_page : Int32,
) -> UInt64 {
  ignore(id_inst)
  ignore(psz)
  ignore(i_code_page)
  0
}

///|
#cfg(platform="windows")
pub fn disconnect(h_conv : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(dde_disconnect(h_conv))
}

///|
#cfg(not(platform="windows"))
pub fn disconnect(h_conv : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_conv)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn disconnect_list(
  h_conv_list : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(dde_disconnect_list(h_conv_list))
}

///|
#cfg(not(platform="windows"))
pub fn disconnect_list(
  h_conv_list : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_conv_list)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn enable_callback(
  id_inst : UInt32,
  h_conv : UInt64,
  w_cmd : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(dde_enable_callback(id_inst, h_conv, w_cmd))
}

///|
#cfg(not(platform="windows"))
pub fn enable_callback(
  id_inst : UInt32,
  h_conv : UInt64,
  w_cmd : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(id_inst)
  ignore(h_conv)
  ignore(w_cmd)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn free_data_handle(
  h_data : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(dde_free_data_handle(h_data))
}

///|
#cfg(not(platform="windows"))
pub fn free_data_handle(
  h_data : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_data)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn free_string_handle(
  id_inst : UInt32,
  hsz : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(dde_free_string_handle(id_inst, hsz))
}

///|
#cfg(not(platform="windows"))
pub fn free_string_handle(
  id_inst : UInt32,
  hsz : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(id_inst)
  ignore(hsz)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_last_error(id_inst : UInt32) -> UInt32 {
  dde_get_last_error(id_inst)
}

///|
#cfg(not(platform="windows"))
pub fn get_last_error(id_inst : UInt32) -> UInt32 {
  ignore(id_inst)
  0U
}

///|
#cfg(platform="windows")
#deprecated("use `dde_impersonate_client`")
pub fn impersonate_client(
  h_conv : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(dde_impersonate_client_sys(h_conv))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `dde_impersonate_client`")
pub fn impersonate_client(
  h_conv : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_conv)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn keep_string_handle(
  id_inst : UInt32,
  hsz : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(dde_keep_string_handle(id_inst, hsz))
}

///|
#cfg(not(platform="windows"))
pub fn keep_string_handle(
  id_inst : UInt32,
  hsz : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(id_inst)
  ignore(hsz)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn query_string_w(
  id_inst : UInt32,
  hsz : UInt64,
  psz : UInt64,
  cch_max : UInt32,
  i_code_page : Int32,
) -> UInt32 {
  dde_query_string_w(id_inst, hsz, psz, cch_max, i_code_page)
}

///|
#cfg(not(platform="windows"))
pub fn query_string_w(
  id_inst : UInt32,
  hsz : UInt64,
  psz : UInt64,
  cch_max : UInt32,
  i_code_page : Int32,
) -> UInt32 {
  ignore(id_inst)
  ignore(hsz)
  ignore(psz)
  ignore(cch_max)
  ignore(i_code_page)
  0U
}

///|
#cfg(platform="windows")
pub fn reconnect(h_conv : UInt64) -> UInt64 {
  dde_reconnect(h_conv)
}

///|
#cfg(not(platform="windows"))
pub fn reconnect(h_conv : UInt64) -> UInt64 {
  ignore(h_conv)
  0
}

///|
#cfg(platform="windows")
pub fn unaccess_data(h_data : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(dde_unaccess_data(h_data))
}

///|
#cfg(not(platform="windows"))
pub fn unaccess_data(h_data : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_data)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn uninitialize(id_inst : UInt32) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(dde_uninitialize(id_inst))
}

///|
#cfg(not(platform="windows"))
pub fn uninitialize(id_inst : UInt32) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(id_inst)
  Ok(())
}
