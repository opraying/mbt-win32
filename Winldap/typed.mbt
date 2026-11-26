///|
/// Typed helpers over Winldap sys bindings.
#cfg(platform="windows")
pub fn get_last_error() -> Result[Unit, UInt32] {
  let st = ldap_get_last_error()
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn get_last_error() -> Result[Unit, UInt32] {
  Ok(())
}

///|
#cfg(platform="windows")
pub fn map_error_to_win32(ldap_error : UInt32) -> Result[Unit, UInt32] {
  let st = ldap_map_error_to_win32(ldap_error)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn map_error_to_win32(ldap_error : UInt32) -> Result[Unit, UInt32] {
  ignore(ldap_error)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn abandon(ld : Bytes, msgid : UInt32) -> Result[Unit, UInt32] {
  let st = ldap_abandon(ld, msgid)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn abandon(ld : Bytes, msgid : UInt32) -> Result[Unit, UInt32] {
  ignore(ld)
  ignore(msgid)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn cleanup(h_instance : UInt64) -> Result[Unit, UInt32] {
  let st = ldap_cleanup(h_instance)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn cleanup(h_instance : UInt64) -> Result[Unit, UInt32] {
  ignore(h_instance)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn count_entries(ld : Bytes, res : Bytes) -> Result[Unit, UInt32] {
  let st = ldap_count_entries(ld, res)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn count_entries(ld : Bytes, res : Bytes) -> Result[Unit, UInt32] {
  ignore(ld)
  ignore(res)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn count_references(ld : Bytes, res : Bytes) -> Result[Unit, UInt32] {
  let st = ldap_count_references(ld, res)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn count_references(ld : Bytes, res : Bytes) -> Result[Unit, UInt32] {
  ignore(ld)
  ignore(res)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn err2string_w(err : UInt32) -> UInt64 {
  ldap_err2string_w(err)
}

///|
#cfg(not(platform="windows"))
pub fn err2string_w(err : UInt32) -> UInt64 {
  ignore(err)
  0UL
}

///|
#cfg(platform="windows")
pub fn memfree(block : UInt64) -> Unit {
  ldap_memfree(block)
}

///|
#cfg(not(platform="windows"))
pub fn memfree(block : UInt64) -> Unit {
  ignore(block)
  ()
}

///|
#cfg(platform="windows")
pub fn msgfree(res : Bytes) -> Result[Unit, UInt32] {
  let st = ldap_msgfree(res)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn msgfree(res : Bytes) -> Result[Unit, UInt32] {
  ignore(res)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn set_dbg_flags(new_flags : UInt32) -> Result[Unit, UInt32] {
  let st = ldap_set_dbg_flags(new_flags)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn set_dbg_flags(new_flags : UInt32) -> Result[Unit, UInt32] {
  ignore(new_flags)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn unbind(ld : Bytes) -> Result[Unit, UInt32] {
  let st = ldap_unbind(ld)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn unbind(ld : Bytes) -> Result[Unit, UInt32] {
  ignore(ld)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn unbind_s(ld : Bytes) -> Result[Unit, UInt32] {
  let st = ldap_unbind_s(ld)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn unbind_s(ld : Bytes) -> Result[Unit, UInt32] {
  ignore(ld)
  Ok(())
}
