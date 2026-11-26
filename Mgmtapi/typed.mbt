///|
/// Typed helpers over Mgmtapi sys bindings.
/// Typed `Result` wrappers over sys bindings.
#cfg(platform="windows")
pub fn try_snmp_mgr_close(
  session : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(snmp_mgr_close(session))
}

///|
#cfg(not(platform="windows"))
pub fn try_snmp_mgr_close(
  session : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(session)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_snmp_mgr_get_trap(
  enterprise : Bytes,
  ip_address : Bytes,
  generic_trap : Bytes,
  specific_trap : Bytes,
  time_stamp : Bytes,
  variable_bindings : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    snmp_mgr_get_trap(
      enterprise, ip_address, generic_trap, specific_trap, time_stamp, variable_bindings,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_snmp_mgr_get_trap(
  enterprise : Bytes,
  ip_address : Bytes,
  generic_trap : Bytes,
  specific_trap : Bytes,
  time_stamp : Bytes,
  variable_bindings : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(enterprise)
  ignore(ip_address)
  ignore(generic_trap)
  ignore(specific_trap)
  ignore(time_stamp)
  ignore(variable_bindings)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_snmp_mgr_oid_to_str(
  oid : Bytes,
  string : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(snmp_mgr_oid_to_str(oid, string))
}

///|
#cfg(not(platform="windows"))
pub fn try_snmp_mgr_oid_to_str(
  oid : Bytes,
  string : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(oid)
  ignore(string)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_snmp_mgr_open(
  lp_agent_address : Bytes,
  lp_agent_community : Bytes,
  n_time_out : Int32,
  n_retries : Int32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lp_agent_address)
  defer @Win32Runtime.keep_alive(lp_agent_community)
  @Win32Runtime.result_from_handle(
    snmp_mgr_open_sys(
      @Win32Runtime.cstr_ptr(lp_agent_address),
      @Win32Runtime.cstr_ptr(lp_agent_community),
      n_time_out,
      n_retries,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_snmp_mgr_open(
  lp_agent_address : Bytes,
  lp_agent_community : Bytes,
  n_time_out : Int32,
  n_retries : Int32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(lp_agent_address)
  ignore(lp_agent_community)
  ignore(n_time_out)
  ignore(n_retries)
  Ok(0UL)
}

///|
#cfg(platform="windows")
#deprecated("use `snmp_mgr_str_to_oid`")
pub fn try_snmp_mgr_str_to_oid(
  string_z : Bytes,
  oid : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(string_z)
  @Win32Runtime.result_from_bool(
    snmp_mgr_str_to_oid_sys(@Win32Runtime.cstr_ptr(string_z), oid),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `snmp_mgr_str_to_oid`")
pub fn try_snmp_mgr_str_to_oid(
  string_z : Bytes,
  oid : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(string_z)
  ignore(oid)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `snmp_mgr_trap_listen`")
pub fn try_snmp_mgr_trap_listen(
  ph_trap_available : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(snmp_mgr_trap_listen_sys(ph_trap_available))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `snmp_mgr_trap_listen`")
pub fn try_snmp_mgr_trap_listen(
  ph_trap_available : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(ph_trap_available)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_snmp_mgr_request(
  session : UInt64,
  request_type : Byte,
  variable_bindings : Bytes,
  error_status : Bytes,
  error_index : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    snmp_mgr_request(
      session, request_type, variable_bindings, error_status, error_index,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_snmp_mgr_request(
  session : UInt64,
  request_type : Byte,
  variable_bindings : Bytes,
  error_status : Bytes,
  error_index : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(session)
  ignore(request_type)
  ignore(variable_bindings)
  ignore(error_status)
  ignore(error_index)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `snmp_mgr_ctl`")
pub fn try_snmp_mgr_ctl(
  session : UInt64,
  dw_ctl_code : UInt32,
  lpv_in_buffer : UInt64,
  cb_in_buffer : UInt32,
  lpv_out_buffer : UInt64,
  cb_out_buffer : UInt32,
  lpcb_bytes_returned : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    snmp_mgr_ctl_sys(
      session, dw_ctl_code, lpv_in_buffer, cb_in_buffer, lpv_out_buffer, cb_out_buffer,
      lpcb_bytes_returned,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `snmp_mgr_ctl`")
pub fn try_snmp_mgr_ctl(
  session : UInt64,
  dw_ctl_code : UInt32,
  lpv_in_buffer : UInt64,
  cb_in_buffer : UInt32,
  lpv_out_buffer : UInt64,
  cb_out_buffer : UInt32,
  lpcb_bytes_returned : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(session)
  ignore(dw_ctl_code)
  ignore(lpv_in_buffer)
  ignore(cb_in_buffer)
  ignore(lpv_out_buffer)
  ignore(cb_out_buffer)
  ignore(lpcb_bytes_returned)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_snmp_mgr_get_trap_ex(
  enterprise : Bytes,
  agent_address : Bytes,
  source_address : Bytes,
  generic_trap : Bytes,
  specific_trap : Bytes,
  community : Bytes,
  time_stamp : Bytes,
  variable_bindings : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    snmp_mgr_get_trap_ex(
      enterprise, agent_address, source_address, generic_trap, specific_trap, community,
      time_stamp, variable_bindings,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_snmp_mgr_get_trap_ex(
  enterprise : Bytes,
  agent_address : Bytes,
  source_address : Bytes,
  generic_trap : Bytes,
  specific_trap : Bytes,
  community : Bytes,
  time_stamp : Bytes,
  variable_bindings : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(enterprise)
  ignore(agent_address)
  ignore(source_address)
  ignore(generic_trap)
  ignore(specific_trap)
  ignore(community)
  ignore(time_stamp)
  ignore(variable_bindings)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn util_mem_alloc(n_bytes : UInt32) -> UInt64 {
  snmp_util_mem_alloc(n_bytes)
}

///|
#cfg(not(platform="windows"))
pub fn util_mem_alloc(n_bytes : UInt32) -> UInt64 {
  ignore(n_bytes)
  0UL
}

///|
#cfg(platform="windows")
pub fn util_mem_free(p_mem : UInt64) -> Unit {
  snmp_util_mem_free(p_mem)
}

///|
#cfg(not(platform="windows"))
pub fn util_mem_free(p_mem : UInt64) -> Unit {
  ignore(p_mem)
}

///|
#cfg(platform="windows")
pub fn try_util_oid_cpy(
  p_oid_dst : Bytes,
  p_oid_src : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(snmp_util_oid_cpy(p_oid_dst, p_oid_src))
}

///|
#cfg(not(platform="windows"))
pub fn try_util_oid_cpy(
  p_oid_dst : Bytes,
  p_oid_src : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(p_oid_dst)
  ignore(p_oid_src)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn util_oid_free(p_oid : Bytes) -> Unit {
  snmp_util_oid_free(p_oid)
}

///|
#cfg(not(platform="windows"))
pub fn util_oid_free(p_oid : Bytes) -> Unit {
  ignore(p_oid)
}

///|
#cfg(platform="windows")
pub fn util_oid_cmp(p_oid1 : Bytes, p_oid2 : Bytes) -> Int32 {
  snmp_util_oid_cmp(p_oid1, p_oid2)
}

///|
#cfg(not(platform="windows"))
pub fn util_oid_cmp(p_oid1 : Bytes, p_oid2 : Bytes) -> Int32 {
  ignore(p_oid1)
  ignore(p_oid2)
  0
}
