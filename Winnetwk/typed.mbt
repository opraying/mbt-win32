///|
/// Typed helpers over Winnetwk sys bindings.
/// DWORD/ULONG status (`0` = success) → `Result[Unit, UInt32]`.
#cfg(platform="windows")
pub fn cancel_connection2a(
  lp_name : UInt64,
  dw_flags : UInt32,
  f_force : Int32,
) -> Result[Unit, UInt32] {
  let st = w_net_cancel_connection2a(lp_name, dw_flags, f_force)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn cancel_connection2a(
  lp_name : UInt64,
  dw_flags : UInt32,
  f_force : Int32,
) -> Result[Unit, UInt32] {
  ignore(lp_name)
  ignore(dw_flags)
  ignore(f_force)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn cancel_connection2w(
  lp_name : UInt64,
  dw_flags : UInt32,
  f_force : Int32,
) -> Result[Unit, UInt32] {
  let st = w_net_cancel_connection2w(lp_name, dw_flags, f_force)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn cancel_connection2w(
  lp_name : UInt64,
  dw_flags : UInt32,
  f_force : Int32,
) -> Result[Unit, UInt32] {
  ignore(lp_name)
  ignore(dw_flags)
  ignore(f_force)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn cancel_connection_a(
  lp_name : UInt64,
  f_force : Int32,
) -> Result[Unit, UInt32] {
  let st = w_net_cancel_connection_a(lp_name, f_force)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn cancel_connection_a(
  lp_name : UInt64,
  f_force : Int32,
) -> Result[Unit, UInt32] {
  ignore(lp_name)
  ignore(f_force)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn cancel_connection_w(
  lp_name : UInt64,
  f_force : Int32,
) -> Result[Unit, UInt32] {
  let st = w_net_cancel_connection_w(lp_name, f_force)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn cancel_connection_w(
  lp_name : UInt64,
  f_force : Int32,
) -> Result[Unit, UInt32] {
  ignore(lp_name)
  ignore(f_force)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn close_enum(h_enum : UInt64) -> Result[Unit, UInt32] {
  let st = w_net_close_enum(h_enum)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn close_enum(h_enum : UInt64) -> Result[Unit, UInt32] {
  ignore(h_enum)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_connection_a(
  lp_local_name : UInt64,
  lp_remote_name : UInt64,
  lpn_length : Bytes,
) -> Result[Unit, UInt32] {
  let st = w_net_get_connection_a(lp_local_name, lp_remote_name, lpn_length)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn get_connection_a(
  lp_local_name : UInt64,
  lp_remote_name : UInt64,
  lpn_length : Bytes,
) -> Result[Unit, UInt32] {
  ignore(lp_local_name)
  ignore(lp_remote_name)
  ignore(lpn_length)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_connection_w(
  lp_local_name : UInt64,
  lp_remote_name : UInt64,
  lpn_length : Bytes,
) -> Result[Unit, UInt32] {
  let st = w_net_get_connection_w(lp_local_name, lp_remote_name, lpn_length)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn get_connection_w(
  lp_local_name : UInt64,
  lp_remote_name : UInt64,
  lpn_length : Bytes,
) -> Result[Unit, UInt32] {
  ignore(lp_local_name)
  ignore(lp_remote_name)
  ignore(lpn_length)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_user_a(
  lp_name : UInt64,
  lp_user_name : UInt64,
  lpn_length : Bytes,
) -> Result[Unit, UInt32] {
  let st = w_net_get_user_a(lp_name, lp_user_name, lpn_length)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn get_user_a(
  lp_name : UInt64,
  lp_user_name : UInt64,
  lpn_length : Bytes,
) -> Result[Unit, UInt32] {
  ignore(lp_name)
  ignore(lp_user_name)
  ignore(lpn_length)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_user_w(
  lp_name : UInt64,
  lp_user_name : UInt64,
  lpn_length : Bytes,
) -> Result[Unit, UInt32] {
  let st = w_net_get_user_w(lp_name, lp_user_name, lpn_length)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn get_user_w(
  lp_name : UInt64,
  lp_user_name : UInt64,
  lpn_length : Bytes,
) -> Result[Unit, UInt32] {
  ignore(lp_name)
  ignore(lp_user_name)
  ignore(lpn_length)
  Ok(())
}
