///|
/// Typed helpers over Winscard sys bindings.
/// Smart Card: LONG status (`0` = `SCARD_S_SUCCESS`).
#cfg(platform="windows")
pub fn audit(h_context : UInt64, dw_event : UInt32) -> Result[Unit, Int32] {
  let st = s_card_audit(h_context, dw_event)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn audit(h_context : UInt64, dw_event : UInt32) -> Result[Unit, Int32] {
  ignore(h_context)
  ignore(dw_event)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn begin_transaction(h_card : UInt64) -> Result[Unit, Int32] {
  let st = s_card_begin_transaction(h_card)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn begin_transaction(h_card : UInt64) -> Result[Unit, Int32] {
  ignore(h_card)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn cancel(h_context : UInt64) -> Result[Unit, Int32] {
  let st = s_card_cancel(h_context)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn cancel(h_context : UInt64) -> Result[Unit, Int32] {
  ignore(h_context)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn disconnect(
  h_card : UInt64,
  dw_disposition : UInt32,
) -> Result[Unit, Int32] {
  let st = s_card_disconnect(h_card, dw_disposition)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn disconnect(
  h_card : UInt64,
  dw_disposition : UInt32,
) -> Result[Unit, Int32] {
  ignore(h_card)
  ignore(dw_disposition)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn end_transaction(
  h_card : UInt64,
  dw_disposition : UInt32,
) -> Result[Unit, Int32] {
  let st = s_card_end_transaction(h_card, dw_disposition)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn end_transaction(
  h_card : UInt64,
  dw_disposition : UInt32,
) -> Result[Unit, Int32] {
  ignore(h_card)
  ignore(dw_disposition)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn establish_context(
  dw_scope : UInt32,
  ph_context : Bytes,
) -> Result[Unit, Int32] {
  let st = s_card_establish_context(
    dw_scope,
    @Win32Runtime.null_ptr(),
    @Win32Runtime.null_ptr(),
    ph_context,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn establish_context(
  dw_scope : UInt32,
  ph_context : Bytes,
) -> Result[Unit, Int32] {
  ignore(dw_scope)
  ignore(ph_context)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn free_memory(h_context : UInt64, pv_mem : UInt64) -> Result[Unit, Int32] {
  let st = s_card_free_memory(h_context, pv_mem)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn free_memory(h_context : UInt64, pv_mem : UInt64) -> Result[Unit, Int32] {
  ignore(h_context)
  ignore(pv_mem)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_transmit_count(
  h_card : UInt64,
  pc_transmit_count : Bytes,
) -> Result[Unit, Int32] {
  let st = s_card_get_transmit_count(h_card, pc_transmit_count)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn get_transmit_count(
  h_card : UInt64,
  pc_transmit_count : Bytes,
) -> Result[Unit, Int32] {
  ignore(h_card)
  ignore(pc_transmit_count)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn is_valid_context(h_context : UInt64) -> Result[Unit, Int32] {
  let st = s_card_is_valid_context(h_context)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn is_valid_context(h_context : UInt64) -> Result[Unit, Int32] {
  ignore(h_context)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn reconnect(
  h_card : UInt64,
  dw_share_mode : UInt32,
  dw_preferred_protocols : UInt32,
  dw_initialization : UInt32,
  pdw_active_protocol : UInt64,
) -> Result[Unit, Int32] {
  let st = s_card_reconnect(
    h_card, dw_share_mode, dw_preferred_protocols, dw_initialization, pdw_active_protocol,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn reconnect(
  h_card : UInt64,
  dw_share_mode : UInt32,
  dw_preferred_protocols : UInt32,
  dw_initialization : UInt32,
  pdw_active_protocol : UInt64,
) -> Result[Unit, Int32] {
  ignore(h_card)
  ignore(dw_share_mode)
  ignore(dw_preferred_protocols)
  ignore(dw_initialization)
  ignore(pdw_active_protocol)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn release_context(h_context : UInt64) -> Result[Unit, Int32] {
  let st = s_card_release_context(h_context)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn release_context(h_context : UInt64) -> Result[Unit, Int32] {
  ignore(h_context)
  Ok(())
}
