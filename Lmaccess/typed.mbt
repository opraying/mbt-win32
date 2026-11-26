///|
/// Typed helpers over Lmaccess sys bindings.
/// NET_API_STATUS (`0` = success) → `Result[Unit, UInt32]`.
#cfg(platform="windows")
pub fn group_add_user(
  servername : UInt64,
  group_name : UInt64,
  username : UInt64,
) -> Result[Unit, UInt32] {
  let st = net_group_add_user(servername, group_name, username)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn group_add_user(
  servername : UInt64,
  group_name : UInt64,
  username : UInt64,
) -> Result[Unit, UInt32] {
  ignore(servername)
  ignore(group_name)
  ignore(username)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn group_del(
  servername : UInt64,
  groupname : UInt64,
) -> Result[Unit, UInt32] {
  let st = net_group_del(servername, groupname)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn group_del(
  servername : UInt64,
  groupname : UInt64,
) -> Result[Unit, UInt32] {
  ignore(servername)
  ignore(groupname)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn group_del_user(
  servername : UInt64,
  group_name : UInt64,
  username : UInt64,
) -> Result[Unit, UInt32] {
  let st = net_group_del_user(servername, group_name, username)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn group_del_user(
  servername : UInt64,
  group_name : UInt64,
  username : UInt64,
) -> Result[Unit, UInt32] {
  ignore(servername)
  ignore(group_name)
  ignore(username)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn local_group_del(
  servername : UInt64,
  groupname : UInt64,
) -> Result[Unit, UInt32] {
  let st = net_local_group_del(servername, groupname)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn local_group_del(
  servername : UInt64,
  groupname : UInt64,
) -> Result[Unit, UInt32] {
  ignore(servername)
  ignore(groupname)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn user_del(servername : UInt64, username : UInt64) -> Result[Unit, UInt32] {
  let st = net_user_del(servername, username)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn user_del(servername : UInt64, username : UInt64) -> Result[Unit, UInt32] {
  ignore(servername)
  ignore(username)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_user_change_password(
  domainname : UInt64,
  username : UInt64,
  oldpassword : UInt64,
  newpassword : UInt64,
) -> Result[Unit, UInt32] {
  let st = net_user_change_password(
    domainname, username, oldpassword, newpassword,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_user_change_password(
  domainname : UInt64,
  username : UInt64,
  oldpassword : UInt64,
  newpassword : UInt64,
) -> Result[Unit, UInt32] {
  ignore(domainname)
  ignore(username)
  ignore(oldpassword)
  ignore(newpassword)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_group_add(
  servername : UInt64,
  level : UInt32,
  buf : UInt64,
  parm_err : UInt64,
) -> Result[Unit, UInt32] {
  let st = net_group_add(servername, level, buf, parm_err)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_group_add(
  servername : UInt64,
  level : UInt32,
  buf : UInt64,
  parm_err : UInt64,
) -> Result[Unit, UInt32] {
  ignore(servername)
  ignore(level)
  ignore(buf)
  ignore(parm_err)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_local_group_add(
  servername : UInt64,
  level : UInt32,
  buf : UInt64,
  parm_err : UInt64,
) -> Result[Unit, UInt32] {
  let st = net_local_group_add(servername, level, buf, parm_err)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_local_group_add(
  servername : UInt64,
  level : UInt32,
  buf : UInt64,
  parm_err : UInt64,
) -> Result[Unit, UInt32] {
  ignore(servername)
  ignore(level)
  ignore(buf)
  ignore(parm_err)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_user_add(
  servername : UInt64,
  level : UInt32,
  buf : UInt64,
  parm_err : UInt64,
) -> Result[Unit, UInt32] {
  let st = net_user_add(servername, level, buf, parm_err)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_user_add(
  servername : UInt64,
  level : UInt32,
  buf : UInt64,
  parm_err : UInt64,
) -> Result[Unit, UInt32] {
  ignore(servername)
  ignore(level)
  ignore(buf)
  ignore(parm_err)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_get_dc_name(
  servername : UInt64,
  domainname : UInt64,
  bufptr : Bytes,
) -> Result[Unit, UInt32] {
  let st = net_get_dc_name(servername, domainname, bufptr)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_get_dc_name(
  servername : UInt64,
  domainname : UInt64,
  bufptr : Bytes,
) -> Result[Unit, UInt32] {
  ignore(servername)
  ignore(domainname)
  ignore(bufptr)
  Ok(())
}
