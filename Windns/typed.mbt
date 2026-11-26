///|
/// Typed helpers over Windns sys bindings.
/// status / Winsock (`0` = success) → `Result`.
#cfg(platform="windows")
pub fn acquire_context_handle_w(
  credential_flags : UInt32,
  credentials : UInt64,
  p_context : Bytes,
) -> Result[Unit, Int32] {
  let st = dns_acquire_context_handle_w(
    credential_flags, credentials, p_context,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn acquire_context_handle_w(
  credential_flags : UInt32,
  credentials : UInt64,
  p_context : Bytes,
) -> Result[Unit, Int32] {
  ignore(credential_flags)
  ignore(credentials)
  ignore(p_context)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn cancel_query(p_cancel_handle : Bytes) -> Result[Unit, Int32] {
  let st = dns_cancel_query(p_cancel_handle)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn cancel_query(p_cancel_handle : Bytes) -> Result[Unit, Int32] {
  ignore(p_cancel_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn name_compare_a(p_name1 : UInt64, p_name2 : UInt64) -> Bool {
  @Win32Runtime.bool_from_win32(dns_name_compare_a(p_name1, p_name2))
}

///|
#cfg(not(platform="windows"))
pub fn name_compare_a(p_name1 : UInt64, p_name2 : UInt64) -> Bool {
  ignore(p_name1)
  ignore(p_name2)
  false
}

///|
#cfg(platform="windows")
pub fn name_compare_w(p_name1 : UInt64, p_name2 : UInt64) -> Bool {
  @Win32Runtime.bool_from_win32(dns_name_compare_w(p_name1, p_name2))
}

///|
#cfg(not(platform="windows"))
pub fn name_compare_w(p_name1 : UInt64, p_name2 : UInt64) -> Bool {
  ignore(p_name1)
  ignore(p_name2)
  false
}

///|
#cfg(platform="windows")
pub fn record_compare(p_record1 : Bytes, p_record2 : Bytes) -> Bool {
  @Win32Runtime.bool_from_win32(dns_record_compare(p_record1, p_record2))
}

///|
#cfg(not(platform="windows"))
pub fn record_compare(p_record1 : Bytes, p_record2 : Bytes) -> Bool {
  ignore(p_record1)
  ignore(p_record2)
  false
}

///|
#cfg(platform="windows")
pub fn validate_name_a(
  psz_name : UInt64,
  format : Int32,
) -> Result[Unit, Int32] {
  let st = dns_validate_name_a(psz_name, format)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn validate_name_a(
  psz_name : UInt64,
  format : Int32,
) -> Result[Unit, Int32] {
  ignore(psz_name)
  ignore(format)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn validate_name_w(
  psz_name : UInt64,
  format : Int32,
) -> Result[Unit, Int32] {
  let st = dns_validate_name_w_sys(psz_name, format)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn validate_name_w(
  psz_name : UInt64,
  format : Int32,
) -> Result[Unit, Int32] {
  ignore(psz_name)
  ignore(format)
  Ok(())
}

///|
/// Deepen additions
#cfg(platform="windows")
pub fn acquire_context_handle_a(
  credential_flags : UInt32,
  credentials : UInt64,
  p_context : Bytes,
) -> Result[Unit, Int32] {
  let st = dns_acquire_context_handle_a(
    credential_flags, credentials, p_context,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn acquire_context_handle_a(
  credential_flags : UInt32,
  credentials : UInt64,
  p_context : Bytes,
) -> Result[Unit, Int32] {
  ignore(credential_flags)
  ignore(credentials)
  ignore(p_context)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn query_config(
  config : Int32,
  flag : UInt32,
  pws_adapter_name : UInt64,
  p_reserved : UInt64,
  p_buffer : UInt64,
  p_buf_len : Bytes,
) -> Result[Unit, Int32] {
  let st = dns_query_config_sys(
    config, flag, pws_adapter_name, p_reserved, p_buffer, p_buf_len,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn query_config(
  config : Int32,
  flag : UInt32,
  pws_adapter_name : UInt64,
  p_reserved : UInt64,
  p_buffer : UInt64,
  p_buf_len : Bytes,
) -> Result[Unit, Int32] {
  ignore(config)
  ignore(flag)
  ignore(pws_adapter_name)
  ignore(p_reserved)
  ignore(p_buffer)
  ignore(p_buf_len)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn record_copy_ex(
  p_record : Bytes,
  char_set_in : Int32,
  char_set_out : Int32,
) -> UInt64 {
  dns_record_copy_ex(p_record, char_set_in, char_set_out)
}

///|
#cfg(not(platform="windows"))
pub fn record_copy_ex(
  p_record : Bytes,
  char_set_in : Int32,
  char_set_out : Int32,
) -> UInt64 {
  ignore(p_record)
  ignore(char_set_in)
  ignore(char_set_out)
  0UL
}

///|
#cfg(platform="windows")
pub fn record_set_detach(p_record_list : Bytes) -> UInt64 {
  dns_record_set_detach(p_record_list)
}

///|
#cfg(not(platform="windows"))
pub fn record_set_detach(p_record_list : Bytes) -> UInt64 {
  ignore(p_record_list)
  0UL
}

///|
#cfg(platform="windows")
pub fn try_write_question_to_buffer_w(
  p_dns_buffer : Bytes,
  pdw_buffer_size : Bytes,
  psz_name : UInt64,
  w_type : UInt16,
  xid : UInt16,
  f_recursion_desired : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    dns_write_question_to_buffer_w_sys(
      p_dns_buffer, pdw_buffer_size, psz_name, w_type, xid, f_recursion_desired,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_write_question_to_buffer_w(
  p_dns_buffer : Bytes,
  pdw_buffer_size : Bytes,
  psz_name : UInt64,
  w_type : UInt16,
  xid : UInt16,
  f_recursion_desired : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(p_dns_buffer)
  ignore(pdw_buffer_size)
  ignore(psz_name)
  ignore(w_type)
  ignore(xid)
  ignore(f_recursion_desired)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_write_question_to_buffer_utf8(
  p_dns_buffer : Bytes,
  pdw_buffer_size : Bytes,
  psz_name : UInt64,
  w_type : UInt16,
  xid : UInt16,
  f_recursion_desired : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    dns_write_question_to_buffer_utf8_sys(
      p_dns_buffer, pdw_buffer_size, psz_name, w_type, xid, f_recursion_desired,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_write_question_to_buffer_utf8(
  p_dns_buffer : Bytes,
  pdw_buffer_size : Bytes,
  psz_name : UInt64,
  w_type : UInt16,
  xid : UInt16,
  f_recursion_desired : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(p_dns_buffer)
  ignore(pdw_buffer_size)
  ignore(psz_name)
  ignore(w_type)
  ignore(xid)
  ignore(f_recursion_desired)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn extract_records_from_message_w(
  p_dns_buffer : Bytes,
  w_message_length : UInt16,
  pp_record : Bytes,
) -> Result[Unit, Int32] {
  let st = dns_extract_records_from_message_w(
    p_dns_buffer, w_message_length, pp_record,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn extract_records_from_message_w(
  p_dns_buffer : Bytes,
  w_message_length : UInt16,
  pp_record : Bytes,
) -> Result[Unit, Int32] {
  ignore(p_dns_buffer)
  ignore(w_message_length)
  ignore(pp_record)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn free_custom_servers(pc_servers : Bytes, pp_servers : Bytes) -> Unit {
  dns_free_custom_servers(pc_servers, pp_servers)
}

///|
#cfg(not(platform="windows"))
pub fn free_custom_servers(pc_servers : Bytes, pp_servers : Bytes) -> Unit {
  ignore(pc_servers)
  ignore(pp_servers)
}

///|
#cfg(platform="windows")
pub fn is_flat_record(
  p_record : Bytes,
  ull_flags : UInt64,
  pf_flat : Bytes,
) -> Result[Unit, Int32] {
  let st = dns_is_flat_record(p_record, ull_flags, pf_flat)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn is_flat_record(
  p_record : Bytes,
  ull_flags : UInt64,
  pf_flat : Bytes,
) -> Result[Unit, Int32] {
  ignore(p_record)
  ignore(ull_flags)
  ignore(pf_flat)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn connection_free_name_list(p_name_list : Bytes) -> Unit {
  dns_connection_free_name_list(p_name_list)
}

///|
#cfg(not(platform="windows"))
pub fn connection_free_name_list(p_name_list : Bytes) -> Unit {
  ignore(p_name_list)
}
