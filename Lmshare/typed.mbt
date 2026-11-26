///|
/// Typed helpers over Lmshare sys bindings.
/// NET_API_STATUS (`0` = success) → `Result[Unit, UInt32]`.
#cfg(platform="windows")
pub fn file_close(servername : UInt64, fileid : UInt32) -> Result[Unit, UInt32] {
  let st = net_file_close(servername, fileid)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn file_close(servername : UInt64, fileid : UInt32) -> Result[Unit, UInt32] {
  ignore(servername)
  ignore(fileid)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn file_enum(
  servername : UInt64,
  basepath : UInt64,
  username : UInt64,
  level : UInt32,
  bufptr : Bytes,
  prefmaxlen : UInt32,
  entriesread : Bytes,
  totalentries : Bytes,
  resume_handle : UInt64,
) -> Result[Unit, UInt32] {
  let st = net_file_enum(
    servername, basepath, username, level, bufptr, prefmaxlen, entriesread, totalentries,
    resume_handle,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn file_enum(
  servername : UInt64,
  basepath : UInt64,
  username : UInt64,
  level : UInt32,
  bufptr : Bytes,
  prefmaxlen : UInt32,
  entriesread : Bytes,
  totalentries : Bytes,
  resume_handle : UInt64,
) -> Result[Unit, UInt32] {
  ignore(servername)
  ignore(basepath)
  ignore(username)
  ignore(level)
  ignore(bufptr)
  ignore(prefmaxlen)
  ignore(entriesread)
  ignore(totalentries)
  ignore(resume_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn file_get_info(
  servername : UInt64,
  fileid : UInt32,
  level : UInt32,
  bufptr : Bytes,
) -> Result[Unit, UInt32] {
  let st = net_file_get_info(servername, fileid, level, bufptr)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn file_get_info(
  servername : UInt64,
  fileid : UInt32,
  level : UInt32,
  bufptr : Bytes,
) -> Result[Unit, UInt32] {
  ignore(servername)
  ignore(fileid)
  ignore(level)
  ignore(bufptr)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn session_del(
  servername : UInt64,
  unc_client_name : UInt64,
  username : UInt64,
) -> Result[Unit, UInt32] {
  let st = net_session_del(servername, unc_client_name, username)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn session_del(
  servername : UInt64,
  unc_client_name : UInt64,
  username : UInt64,
) -> Result[Unit, UInt32] {
  ignore(servername)
  ignore(unc_client_name)
  ignore(username)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn session_enum(
  servername : UInt64,
  unc_client_name : UInt64,
  username : UInt64,
  level : UInt32,
  bufptr : Bytes,
  prefmaxlen : UInt32,
  entriesread : Bytes,
  totalentries : Bytes,
  resume_handle : UInt64,
) -> Result[Unit, UInt32] {
  let st = net_session_enum(
    servername, unc_client_name, username, level, bufptr, prefmaxlen, entriesread,
    totalentries, resume_handle,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn session_enum(
  servername : UInt64,
  unc_client_name : UInt64,
  username : UInt64,
  level : UInt32,
  bufptr : Bytes,
  prefmaxlen : UInt32,
  entriesread : Bytes,
  totalentries : Bytes,
  resume_handle : UInt64,
) -> Result[Unit, UInt32] {
  ignore(servername)
  ignore(unc_client_name)
  ignore(username)
  ignore(level)
  ignore(bufptr)
  ignore(prefmaxlen)
  ignore(entriesread)
  ignore(totalentries)
  ignore(resume_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn session_get_info(
  servername : UInt64,
  unc_client_name : UInt64,
  username : UInt64,
  level : UInt32,
  bufptr : Bytes,
) -> Result[Unit, UInt32] {
  let st = net_session_get_info(
    servername, unc_client_name, username, level, bufptr,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn session_get_info(
  servername : UInt64,
  unc_client_name : UInt64,
  username : UInt64,
  level : UInt32,
  bufptr : Bytes,
) -> Result[Unit, UInt32] {
  ignore(servername)
  ignore(unc_client_name)
  ignore(username)
  ignore(level)
  ignore(bufptr)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn share_add(
  servername : UInt64,
  level : UInt32,
  buf : UInt64,
  parm_err : UInt64,
) -> Result[Unit, UInt32] {
  let st = net_share_add(servername, level, buf, parm_err)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn share_add(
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
pub fn share_check(
  servername : UInt64,
  device : UInt64,
  type_ : Bytes,
) -> Result[Unit, UInt32] {
  let st = net_share_check(servername, device, type_)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn share_check(
  servername : UInt64,
  device : UInt64,
  type_ : Bytes,
) -> Result[Unit, UInt32] {
  ignore(servername)
  ignore(device)
  ignore(type_)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn share_del(
  servername : UInt64,
  netname : UInt64,
  reserved : UInt32,
) -> Result[Unit, UInt32] {
  let st = net_share_del(servername, netname, reserved)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn share_del(
  servername : UInt64,
  netname : UInt64,
  reserved : UInt32,
) -> Result[Unit, UInt32] {
  ignore(servername)
  ignore(netname)
  ignore(reserved)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn share_enum(
  servername : UInt64,
  level : UInt32,
  bufptr : Bytes,
  prefmaxlen : UInt32,
  entriesread : Bytes,
  totalentries : Bytes,
  resume_handle : UInt64,
) -> Result[Unit, UInt32] {
  let st = net_share_enum(
    servername, level, bufptr, prefmaxlen, entriesread, totalentries, resume_handle,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn share_enum(
  servername : UInt64,
  level : UInt32,
  bufptr : Bytes,
  prefmaxlen : UInt32,
  entriesread : Bytes,
  totalentries : Bytes,
  resume_handle : UInt64,
) -> Result[Unit, UInt32] {
  ignore(servername)
  ignore(level)
  ignore(bufptr)
  ignore(prefmaxlen)
  ignore(entriesread)
  ignore(totalentries)
  ignore(resume_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn share_get_info(
  servername : UInt64,
  netname : UInt64,
  level : UInt32,
  bufptr : Bytes,
) -> Result[Unit, UInt32] {
  let st = net_share_get_info(servername, netname, level, bufptr)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn share_get_info(
  servername : UInt64,
  netname : UInt64,
  level : UInt32,
  bufptr : Bytes,
) -> Result[Unit, UInt32] {
  ignore(servername)
  ignore(netname)
  ignore(level)
  ignore(bufptr)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn share_set_info(
  servername : UInt64,
  netname : UInt64,
  level : UInt32,
  buf : UInt64,
  parm_err : UInt64,
) -> Result[Unit, UInt32] {
  let st = net_share_set_info(servername, netname, level, buf, parm_err)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn share_set_info(
  servername : UInt64,
  netname : UInt64,
  level : UInt32,
  buf : UInt64,
  parm_err : UInt64,
) -> Result[Unit, UInt32] {
  ignore(servername)
  ignore(netname)
  ignore(level)
  ignore(buf)
  ignore(parm_err)
  Ok(())
}

///|
/// Deepen additions
#cfg(platform="windows")
pub fn connection_enum(
  servername : UInt64,
  qualifier : UInt64,
  level : UInt32,
  bufptr : Bytes,
  prefmaxlen : UInt32,
  entriesread : Bytes,
  totalentries : Bytes,
  resume_handle : UInt64,
) -> Result[Unit, UInt32] {
  let st = net_connection_enum(
    servername, qualifier, level, bufptr, prefmaxlen, entriesread, totalentries,
    resume_handle,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn connection_enum(
  servername : UInt64,
  qualifier : UInt64,
  level : UInt32,
  bufptr : Bytes,
  prefmaxlen : UInt32,
  entriesread : Bytes,
  totalentries : Bytes,
  resume_handle : UInt64,
) -> Result[Unit, UInt32] {
  ignore(servername)
  ignore(qualifier)
  ignore(level)
  ignore(bufptr)
  ignore(prefmaxlen)
  ignore(entriesread)
  ignore(totalentries)
  ignore(resume_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn server_alias_add(
  servername : UInt64,
  level : UInt32,
  buf : UInt64,
) -> Result[Unit, UInt32] {
  let st = net_server_alias_add(servername, level, buf)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn server_alias_add(
  servername : UInt64,
  level : UInt32,
  buf : UInt64,
) -> Result[Unit, UInt32] {
  ignore(servername)
  ignore(level)
  ignore(buf)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn server_alias_del(
  servername : UInt64,
  level : UInt32,
  buf : UInt64,
) -> Result[Unit, UInt32] {
  let st = net_server_alias_del(servername, level, buf)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn server_alias_del(
  servername : UInt64,
  level : UInt32,
  buf : UInt64,
) -> Result[Unit, UInt32] {
  ignore(servername)
  ignore(level)
  ignore(buf)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn server_alias_enum(
  servername : UInt64,
  level : UInt32,
  bufptr : Bytes,
  prefmaxlen : UInt32,
  entriesread : Bytes,
  totalentries : Bytes,
  resumehandle : UInt64,
) -> Result[Unit, UInt32] {
  let st = net_server_alias_enum(
    servername, level, bufptr, prefmaxlen, entriesread, totalentries, resumehandle,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn server_alias_enum(
  servername : UInt64,
  level : UInt32,
  bufptr : Bytes,
  prefmaxlen : UInt32,
  entriesread : Bytes,
  totalentries : Bytes,
  resumehandle : UInt64,
) -> Result[Unit, UInt32] {
  ignore(servername)
  ignore(level)
  ignore(bufptr)
  ignore(prefmaxlen)
  ignore(entriesread)
  ignore(totalentries)
  ignore(resumehandle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn share_del_ex(
  servername : UInt64,
  level : UInt32,
  buf : UInt64,
) -> Result[Unit, UInt32] {
  let st = net_share_del_ex(servername, level, buf)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn share_del_ex(
  servername : UInt64,
  level : UInt32,
  buf : UInt64,
) -> Result[Unit, UInt32] {
  ignore(servername)
  ignore(level)
  ignore(buf)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn share_del_sticky(
  servername : UInt64,
  netname : UInt64,
  reserved : UInt32,
) -> Result[Unit, UInt32] {
  let st = net_share_del_sticky(servername, netname, reserved)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn share_del_sticky(
  servername : UInt64,
  netname : UInt64,
  reserved : UInt32,
) -> Result[Unit, UInt32] {
  ignore(servername)
  ignore(netname)
  ignore(reserved)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn share_enum_sticky(
  servername : UInt64,
  level : UInt32,
  bufptr : Bytes,
  prefmaxlen : UInt32,
  entriesread : Bytes,
  totalentries : Bytes,
  resume_handle : UInt64,
) -> Result[Unit, UInt32] {
  let st = net_share_enum_sticky(
    servername, level, bufptr, prefmaxlen, entriesread, totalentries, resume_handle,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn share_enum_sticky(
  servername : UInt64,
  level : UInt32,
  bufptr : Bytes,
  prefmaxlen : UInt32,
  entriesread : Bytes,
  totalentries : Bytes,
  resume_handle : UInt64,
) -> Result[Unit, UInt32] {
  ignore(servername)
  ignore(level)
  ignore(bufptr)
  ignore(prefmaxlen)
  ignore(entriesread)
  ignore(totalentries)
  ignore(resume_handle)
  Ok(())
}
