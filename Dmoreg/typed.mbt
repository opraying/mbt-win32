///|
/// Typed helpers over Dmoreg sys bindings.
/// DMO register helpers: HRESULT → `result_from_hresult`.
#cfg(platform="windows")
pub fn get_name(clsid_dmo : Bytes, sz_name : UInt64) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(dmo_get_name(clsid_dmo, sz_name))
}

///|
#cfg(not(platform="windows"))
pub fn get_name(clsid_dmo : Bytes, sz_name : UInt64) -> Result[Unit, Int32] {
  ignore(clsid_dmo)
  ignore(sz_name)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn register(
  sz_name : UInt64,
  clsid_dmo : Bytes,
  guid_category : Bytes,
  dw_flags : UInt32,
  c_in_types : UInt32,
  p_in_types : Bytes,
  c_out_types : UInt32,
  p_out_types : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    dmo_register(
      sz_name, clsid_dmo, guid_category, dw_flags, c_in_types, p_in_types, c_out_types,
      p_out_types,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn register(
  sz_name : UInt64,
  clsid_dmo : Bytes,
  guid_category : Bytes,
  dw_flags : UInt32,
  c_in_types : UInt32,
  p_in_types : Bytes,
  c_out_types : UInt32,
  p_out_types : Bytes,
) -> Result[Unit, Int32] {
  ignore(sz_name)
  ignore(clsid_dmo)
  ignore(guid_category)
  ignore(dw_flags)
  ignore(c_in_types)
  ignore(p_in_types)
  ignore(c_out_types)
  ignore(p_out_types)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn unregister(
  clsid_dmo : Bytes,
  guid_category : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(dmo_unregister(clsid_dmo, guid_category))
}

///|
#cfg(not(platform="windows"))
pub fn unregister(
  clsid_dmo : Bytes,
  guid_category : Bytes,
) -> Result[Unit, Int32] {
  ignore(clsid_dmo)
  ignore(guid_category)
  Ok(())
}
