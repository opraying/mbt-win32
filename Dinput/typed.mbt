///|
/// Typed helpers over Dinput sys bindings.
/// `DirectInput8Create` → HRESULT → `result_from_hresult`.
#cfg(platform="windows")
pub fn create8(
  hinst : UInt64,
  dw_version : UInt32,
  riidltf : Bytes,
  ppv_out : Bytes,
  punk_outer : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    direct_input8_create(hinst, dw_version, riidltf, ppv_out, punk_outer),
  )
}

///|
#cfg(not(platform="windows"))
pub fn create8(
  hinst : UInt64,
  dw_version : UInt32,
  riidltf : Bytes,
  ppv_out : Bytes,
  punk_outer : UInt64,
) -> Result[Unit, Int32] {
  ignore(hinst)
  ignore(dw_version)
  ignore(riidltf)
  ignore(ppv_out)
  ignore(punk_outer)
  Ok(())
}
