///|
/// Typed helpers over Ntsecapi sys bindings.
/// Audit*: BOOL → `result_from_bool`; Lsa*: NTSTATUS (`0` = success).
#cfg(platform="windows")
pub fn free_audit(buffer : UInt64) -> Unit {
  audit_free(buffer)
}

///|
#cfg(not(platform="windows"))
pub fn free_audit(buffer : UInt64) -> Unit {
  ignore(buffer)
}

///|
#cfg(platform="windows")
#deprecated("use `audit_set_global_sacl`")
pub fn set_global_sacl_a(
  object_type_name_z : Bytes,
  acl : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(object_type_name_z)
  @Win32Runtime.result_from_bool(
    audit_set_global_sacl_a(@Win32Runtime.cstr_ptr(object_type_name_z), acl).to_int(),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `audit_set_global_sacl`")
pub fn set_global_sacl_a(
  object_type_name_z : Bytes,
  acl : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(object_type_name_z)
  ignore(acl)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `audit_set_global_sacl`")
pub fn set_global_sacl_w(
  object_type_name_w_z : Bytes,
  acl : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(object_type_name_w_z)
  @Win32Runtime.result_from_bool(
    audit_set_global_sacl_w(
      @Win32Runtime.wide_cstr_ptr(object_type_name_w_z),
      acl,
    ).to_int(),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `audit_set_global_sacl`")
pub fn set_global_sacl_w(
  object_type_name_w_z : Bytes,
  acl : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(object_type_name_w_z)
  ignore(acl)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `lsa_connect_untrusted`")
pub fn connect_untrusted(lsa_handle : Bytes) -> Result[Unit, UInt32] {
  let st = lsa_connect_untrusted_sys(lsa_handle)
  let st = st.reinterpret_as_uint()
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `lsa_connect_untrusted`")
pub fn connect_untrusted(lsa_handle : Bytes) -> Result[Unit, UInt32] {
  ignore(lsa_handle)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `lsa_deregister_logon_process`")
pub fn deregister_logon_process(lsa_handle : UInt64) -> Result[Unit, UInt32] {
  let st = lsa_deregister_logon_process_sys(lsa_handle)
  let st = st.reinterpret_as_uint()
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `lsa_deregister_logon_process`")
pub fn deregister_logon_process(lsa_handle : UInt64) -> Result[Unit, UInt32] {
  ignore(lsa_handle)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `lsa_enumerate_logon_sessions`")
pub fn enumerate_logon_sessions(
  logon_session_count : Bytes,
  logon_session_list : Bytes,
) -> Result[Unit, UInt32] {
  let st = lsa_enumerate_logon_sessions_sys(
    logon_session_count, logon_session_list,
  )
  let st = st.reinterpret_as_uint()
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `lsa_enumerate_logon_sessions`")
pub fn enumerate_logon_sessions(
  logon_session_count : Bytes,
  logon_session_list : Bytes,
) -> Result[Unit, UInt32] {
  ignore(logon_session_count)
  ignore(logon_session_list)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `lsa_free_memory`")
pub fn free_memory(buffer : UInt64) -> Result[Unit, UInt32] {
  let st = lsa_free_memory_sys(buffer)
  let st = st.reinterpret_as_uint()
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `lsa_free_memory`")
pub fn free_memory(buffer : UInt64) -> Result[Unit, UInt32] {
  ignore(buffer)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `lsa_free_return_buffer`")
pub fn free_return_buffer(buffer : UInt64) -> Result[Unit, UInt32] {
  let st = lsa_free_return_buffer_sys(buffer)
  let st = st.reinterpret_as_uint()
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `lsa_free_return_buffer`")
pub fn free_return_buffer(buffer : UInt64) -> Result[Unit, UInt32] {
  ignore(buffer)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn nt_status_to_win_error(status : Int32) -> UInt32 {
  lsa_nt_status_to_win_error(status)
}

///|
#cfg(not(platform="windows"))
pub fn nt_status_to_win_error(status : Int32) -> UInt32 {
  ignore(status)
  0U
}
