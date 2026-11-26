///|
/// Typed helpers over Lmmsg sys bindings.
/// NET_API_STATUS (`0` = success) → `Result[Unit, UInt32]`.
#cfg(platform="windows")
pub fn message_buffer_send(
  servername : UInt64,
  msgname : UInt64,
  fromname : UInt64,
  buf : UInt64,
  buflen : UInt32,
) -> Result[Unit, UInt32] {
  let st = net_message_buffer_send(servername, msgname, fromname, buf, buflen)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn message_buffer_send(
  servername : UInt64,
  msgname : UInt64,
  fromname : UInt64,
  buf : UInt64,
  buflen : UInt32,
) -> Result[Unit, UInt32] {
  ignore(servername)
  ignore(msgname)
  ignore(fromname)
  ignore(buf)
  ignore(buflen)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn message_name_add(
  servername : UInt64,
  msgname : UInt64,
) -> Result[Unit, UInt32] {
  let st = net_message_name_add(servername, msgname)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn message_name_add(
  servername : UInt64,
  msgname : UInt64,
) -> Result[Unit, UInt32] {
  ignore(servername)
  ignore(msgname)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn message_name_del(
  servername : UInt64,
  msgname : UInt64,
) -> Result[Unit, UInt32] {
  let st = net_message_name_del(servername, msgname)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn message_name_del(
  servername : UInt64,
  msgname : UInt64,
) -> Result[Unit, UInt32] {
  ignore(servername)
  ignore(msgname)
  Ok(())
}
