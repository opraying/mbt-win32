///|
/// Typed helpers over Dmort sys bindings.
/// HRESULT → `result_from_hresult`.
#cfg(platform="windows")
pub fn try_mo_copy_media_type(
  pmt_dest : Bytes,
  pmt_src : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(mo_copy_media_type(pmt_dest, pmt_src))
}

///|
#cfg(not(platform="windows"))
pub fn try_mo_copy_media_type(
  pmt_dest : Bytes,
  pmt_src : Bytes,
) -> Result[Unit, Int32] {
  ignore(pmt_dest)
  ignore(pmt_src)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_mo_create_media_type(
  ppmt : Bytes,
  cb_format : UInt32,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(mo_create_media_type(ppmt, cb_format))
}

///|
#cfg(not(platform="windows"))
pub fn try_mo_create_media_type(
  ppmt : Bytes,
  cb_format : UInt32,
) -> Result[Unit, Int32] {
  ignore(ppmt)
  ignore(cb_format)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_mo_delete_media_type(pmt : Bytes) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(mo_delete_media_type(pmt))
}

///|
#cfg(not(platform="windows"))
pub fn try_mo_delete_media_type(pmt : Bytes) -> Result[Unit, Int32] {
  ignore(pmt)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_mo_duplicate_media_type(
  ppmt_dest : Bytes,
  pmt_src : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(mo_duplicate_media_type(ppmt_dest, pmt_src))
}

///|
#cfg(not(platform="windows"))
pub fn try_mo_duplicate_media_type(
  ppmt_dest : Bytes,
  pmt_src : Bytes,
) -> Result[Unit, Int32] {
  ignore(ppmt_dest)
  ignore(pmt_src)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_mo_free_media_type(pmt : Bytes) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(mo_free_media_type(pmt))
}

///|
#cfg(not(platform="windows"))
pub fn try_mo_free_media_type(pmt : Bytes) -> Result[Unit, Int32] {
  ignore(pmt)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_mo_init_media_type(
  pmt : Bytes,
  cb_format : UInt32,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(mo_init_media_type(pmt, cb_format))
}

///|
#cfg(not(platform="windows"))
pub fn try_mo_init_media_type(
  pmt : Bytes,
  cb_format : UInt32,
) -> Result[Unit, Int32] {
  ignore(pmt)
  ignore(cb_format)
  Ok(())
}
