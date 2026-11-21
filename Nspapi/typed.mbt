///|
/// Typed helpers over Nspapi sys bindings.
/// INT status (`0` = success) → `Result[Unit, Int32]`.

#cfg(platform="windows")
pub fn address_by_name_w(
  dw_name_space : UInt32,
  lp_service_type : Bytes,
  lp_service_name : UInt64,
  lpi_protocols : UInt64,
  dw_resolution : UInt32,
  lp_service_async_info : UInt64,
  lp_csaddr_buffer : UInt64,
  lpdw_buffer_length : Bytes,
  lp_alias_buffer : UInt64,
  lpdw_alias_buffer_length : Bytes,
) -> Result[Unit, Int32] {
  let st = get_address_by_name_w(
    dw_name_space,
    lp_service_type,
    lp_service_name,
    lpi_protocols,
    dw_resolution,
    lp_service_async_info,
    lp_csaddr_buffer,
    lpdw_buffer_length,
    lp_alias_buffer,
    lpdw_alias_buffer_length,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

#cfg(not(platform="windows"))
pub fn address_by_name_w(
  dw_name_space : UInt32,
  lp_service_type : Bytes,
  lp_service_name : UInt64,
  lpi_protocols : UInt64,
  dw_resolution : UInt32,
  lp_service_async_info : UInt64,
  lp_csaddr_buffer : UInt64,
  lpdw_buffer_length : Bytes,
  lp_alias_buffer : UInt64,
  lpdw_alias_buffer_length : Bytes,
) -> Result[Unit, Int32] {
  ignore(dw_name_space)
  ignore(lp_service_type)
  ignore(lp_service_name)
  ignore(lpi_protocols)
  ignore(dw_resolution)
  ignore(lp_service_async_info)
  ignore(lp_csaddr_buffer)
  ignore(lpdw_buffer_length)
  ignore(lp_alias_buffer)
  ignore(lpdw_alias_buffer_length)
  Ok(())
}

#cfg(platform="windows")
pub fn name_by_type_w(
  lp_service_type : Bytes,
  lp_service_name : UInt64,
  dw_name_length : UInt32,
) -> Result[Unit, Int32] {
  let st = get_name_by_type_w(lp_service_type, lp_service_name, dw_name_length)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

#cfg(not(platform="windows"))
pub fn name_by_type_w(
  lp_service_type : Bytes,
  lp_service_name : UInt64,
  dw_name_length : UInt32,
) -> Result[Unit, Int32] {
  ignore(lp_service_type)
  ignore(lp_service_name)
  ignore(dw_name_length)
  Ok(())
}

#cfg(platform="windows")
pub fn service_w(
  dw_name_space : UInt32,
  lp_guid : Bytes,
  lp_service_name : UInt64,
  dw_properties : UInt32,
  lp_buffer : UInt64,
  lpdw_buffer_size : Bytes,
  lp_service_async_info : UInt64,
) -> Result[Unit, Int32] {
  let st = get_service_w(
    dw_name_space,
    lp_guid,
    lp_service_name,
    dw_properties,
    lp_buffer,
    lpdw_buffer_size,
    lp_service_async_info,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

#cfg(not(platform="windows"))
pub fn service_w(
  dw_name_space : UInt32,
  lp_guid : Bytes,
  lp_service_name : UInt64,
  dw_properties : UInt32,
  lp_buffer : UInt64,
  lpdw_buffer_size : Bytes,
  lp_service_async_info : UInt64,
) -> Result[Unit, Int32] {
  ignore(dw_name_space)
  ignore(lp_guid)
  ignore(lp_service_name)
  ignore(dw_properties)
  ignore(lp_buffer)
  ignore(lpdw_buffer_size)
  ignore(lp_service_async_info)
  Ok(())
}

#cfg(platform="windows")
pub fn type_by_name_w(lp_service_name : UInt64, lp_service_type : Bytes) -> Result[Unit, Int32] {
  let st = get_type_by_name_w(lp_service_name, lp_service_type)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

#cfg(not(platform="windows"))
pub fn type_by_name_w(lp_service_name : UInt64, lp_service_type : Bytes) -> Result[Unit, Int32] {
  ignore(lp_service_name)
  ignore(lp_service_type)
  Ok(())
}
