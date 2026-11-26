///|
/// Typed helpers over Dsrole sys bindings.
/// DWORD status (`0` = success); `DsRoleFreeMemory` stays Unit.
#cfg(platform="windows")
pub fn free_memory(buffer : UInt64) -> Unit {
  ds_role_free_memory(buffer)
}

///|
#cfg(not(platform="windows"))
pub fn free_memory(buffer : UInt64) -> Unit {
  ignore(buffer)
}

///|
#cfg(platform="windows")
pub fn get_primary_domain_information(
  lp_server : UInt64,
  info_level : Int32,
  buffer : Bytes,
) -> Result[Unit, UInt32] {
  let st = ds_role_get_primary_domain_information(lp_server, info_level, buffer)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn get_primary_domain_information(
  lp_server : UInt64,
  info_level : Int32,
  buffer : Bytes,
) -> Result[Unit, UInt32] {
  ignore(lp_server)
  ignore(info_level)
  ignore(buffer)
  Ok(())
}
