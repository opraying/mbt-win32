///|
/// Typed helpers over Fwpmu sys bindings.
/// WIN32_ERROR (`0` = success) → `Result[Unit, UInt32]`.
#cfg(platform="windows")
pub fn callout_delete_by_id0(
  engine_handle : UInt64,
  id : UInt32,
) -> Result[Unit, UInt32] {
  let st = fwpm_callout_delete_by_id0(engine_handle, id)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn callout_delete_by_id0(
  engine_handle : UInt64,
  id : UInt32,
) -> Result[Unit, UInt32] {
  ignore(engine_handle)
  ignore(id)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn callout_delete_by_key0(
  engine_handle : UInt64,
  key : Bytes,
) -> Result[Unit, UInt32] {
  let st = fwpm_callout_delete_by_key0(engine_handle, key)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn callout_delete_by_key0(
  engine_handle : UInt64,
  key : Bytes,
) -> Result[Unit, UInt32] {
  ignore(engine_handle)
  ignore(key)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn engine_close0(engine_handle : UInt64) -> Result[Unit, UInt32] {
  let st = fwpm_engine_close0(engine_handle)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn engine_close0(engine_handle : UInt64) -> Result[Unit, UInt32] {
  ignore(engine_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn engine_open0(
  server_name : UInt64,
  authn_service : UInt32,
  auth_identity : UInt64,
  session : UInt64,
  engine_handle : Bytes,
) -> Result[Unit, UInt32] {
  let st = fwpm_engine_open0(
    server_name, authn_service, auth_identity, session, engine_handle,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn engine_open0(
  server_name : UInt64,
  authn_service : UInt32,
  auth_identity : UInt64,
  session : UInt64,
  engine_handle : Bytes,
) -> Result[Unit, UInt32] {
  ignore(server_name)
  ignore(authn_service)
  ignore(auth_identity)
  ignore(session)
  ignore(engine_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn filter_add0(
  engine_handle : UInt64,
  filter : Bytes,
  sd : UInt64,
  id : UInt64,
) -> Result[Unit, UInt32] {
  let st = fwpm_filter_add0(engine_handle, filter, sd, id)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn filter_add0(
  engine_handle : UInt64,
  filter : Bytes,
  sd : UInt64,
  id : UInt64,
) -> Result[Unit, UInt32] {
  ignore(engine_handle)
  ignore(filter)
  ignore(sd)
  ignore(id)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn filter_delete_by_id0(
  engine_handle : UInt64,
  id : UInt64,
) -> Result[Unit, UInt32] {
  let st = fwpm_filter_delete_by_id0(engine_handle, id)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn filter_delete_by_id0(
  engine_handle : UInt64,
  id : UInt64,
) -> Result[Unit, UInt32] {
  ignore(engine_handle)
  ignore(id)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn filter_delete_by_key0(
  engine_handle : UInt64,
  key : Bytes,
) -> Result[Unit, UInt32] {
  let st = fwpm_filter_delete_by_key0(engine_handle, key)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn filter_delete_by_key0(
  engine_handle : UInt64,
  key : Bytes,
) -> Result[Unit, UInt32] {
  ignore(engine_handle)
  ignore(key)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn free_memory0(p : Bytes) -> Unit {
  fwpm_free_memory0(p)
}

///|
#cfg(not(platform="windows"))
pub fn free_memory0(p : Bytes) -> Unit {
  ignore(p)
  ()
}

///|
#cfg(platform="windows")
pub fn provider_add0(
  engine_handle : UInt64,
  provider : Bytes,
  sd : UInt64,
) -> Result[Unit, UInt32] {
  let st = fwpm_provider_add0(engine_handle, provider, sd)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn provider_add0(
  engine_handle : UInt64,
  provider : Bytes,
  sd : UInt64,
) -> Result[Unit, UInt32] {
  ignore(engine_handle)
  ignore(provider)
  ignore(sd)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn provider_delete_by_key0(
  engine_handle : UInt64,
  key : Bytes,
) -> Result[Unit, UInt32] {
  let st = fwpm_provider_delete_by_key0(engine_handle, key)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn provider_delete_by_key0(
  engine_handle : UInt64,
  key : Bytes,
) -> Result[Unit, UInt32] {
  ignore(engine_handle)
  ignore(key)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn sub_layer_add0(
  engine_handle : UInt64,
  sub_layer : Bytes,
  sd : UInt64,
) -> Result[Unit, UInt32] {
  let st = fwpm_sub_layer_add0(engine_handle, sub_layer, sd)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn sub_layer_add0(
  engine_handle : UInt64,
  sub_layer : Bytes,
  sd : UInt64,
) -> Result[Unit, UInt32] {
  ignore(engine_handle)
  ignore(sub_layer)
  ignore(sd)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn sub_layer_delete_by_key0(
  engine_handle : UInt64,
  key : Bytes,
) -> Result[Unit, UInt32] {
  let st = fwpm_sub_layer_delete_by_key0(engine_handle, key)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn sub_layer_delete_by_key0(
  engine_handle : UInt64,
  key : Bytes,
) -> Result[Unit, UInt32] {
  ignore(engine_handle)
  ignore(key)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn transaction_abort0(engine_handle : UInt64) -> Result[Unit, UInt32] {
  let st = fwpm_transaction_abort0(engine_handle)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn transaction_abort0(engine_handle : UInt64) -> Result[Unit, UInt32] {
  ignore(engine_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn transaction_begin0(
  engine_handle : UInt64,
  flags : UInt32,
) -> Result[Unit, UInt32] {
  let st = fwpm_transaction_begin0(engine_handle, flags)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn transaction_begin0(
  engine_handle : UInt64,
  flags : UInt32,
) -> Result[Unit, UInt32] {
  ignore(engine_handle)
  ignore(flags)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn transaction_commit0(engine_handle : UInt64) -> Result[Unit, UInt32] {
  let st = fwpm_transaction_commit0(engine_handle)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn transaction_commit0(engine_handle : UInt64) -> Result[Unit, UInt32] {
  ignore(engine_handle)
  Ok(())
}
