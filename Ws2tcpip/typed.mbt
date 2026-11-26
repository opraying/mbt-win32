///|
/// Typed helpers over Ws2tcpip sys bindings.
/// status / Winsock (`0` = success) → `Result`.
#cfg(platform="windows")
pub fn try_get_addr_info_w(
  p_node_name : UInt64,
  p_service_name : UInt64,
  p_hints : UInt64,
  pp_result : Bytes,
) -> Result[Unit, Int32] {
  let st = get_addr_info_w(p_node_name, p_service_name, p_hints, pp_result)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_get_addr_info_w(
  p_node_name : UInt64,
  p_service_name : UInt64,
  p_hints : UInt64,
  pp_result : Bytes,
) -> Result[Unit, Int32] {
  ignore(p_node_name)
  ignore(p_service_name)
  ignore(p_hints)
  ignore(pp_result)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_get_name_info_w(
  p_sockaddr : Bytes,
  sockaddr_length : Int32,
  p_node_buffer : UInt64,
  node_buffer_size : UInt32,
  p_service_buffer : UInt64,
  service_buffer_size : UInt32,
  flags : Int32,
) -> Result[Unit, Int32] {
  let st = get_name_info_w(
    p_sockaddr, sockaddr_length, p_node_buffer, node_buffer_size, p_service_buffer,
    service_buffer_size, flags,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_get_name_info_w(
  p_sockaddr : Bytes,
  sockaddr_length : Int32,
  p_node_buffer : UInt64,
  node_buffer_size : UInt32,
  p_service_buffer : UInt64,
  service_buffer_size : UInt32,
  flags : Int32,
) -> Result[Unit, Int32] {
  ignore(p_sockaddr)
  ignore(sockaddr_length)
  ignore(p_node_buffer)
  ignore(node_buffer_size)
  ignore(p_service_buffer)
  ignore(service_buffer_size)
  ignore(flags)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_inet_ntop_w(
  family : Int32,
  p_addr : UInt64,
  p_string_buf : UInt64,
  string_buf_size : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  let p = inet_ntop_w(family, p_addr, p_string_buf, string_buf_size)
  if p == 0UL {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(p)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_inet_ntop_w(
  family : Int32,
  p_addr : UInt64,
  p_string_buf : UInt64,
  string_buf_size : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(family)
  ignore(p_addr)
  ignore(p_string_buf)
  ignore(string_buf_size)
  Ok(0UL)
}

///|
#cfg(platform="windows")
pub fn try_inet_pton_w(
  family : Int32,
  psz_addr_string : UInt64,
  p_addr_buf : UInt64,
) -> Result[Unit, Int32] {
  let st = inet_pton_w_sys(family, psz_addr_string, p_addr_buf)
  if st == 1 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_inet_pton_w(
  family : Int32,
  psz_addr_string : UInt64,
  p_addr_buf : UInt64,
) -> Result[Unit, Int32] {
  ignore(family)
  ignore(psz_addr_string)
  ignore(p_addr_buf)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_getaddrinfo(
  p_node_name : UInt64,
  p_service_name : UInt64,
  p_hints : UInt64,
  pp_result : Bytes,
) -> Result[Unit, Int32] {
  let st = getaddrinfo_sys(p_node_name, p_service_name, p_hints, pp_result)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_getaddrinfo(
  p_node_name : UInt64,
  p_service_name : UInt64,
  p_hints : UInt64,
  pp_result : Bytes,
) -> Result[Unit, Int32] {
  ignore(p_node_name)
  ignore(p_service_name)
  ignore(p_hints)
  ignore(pp_result)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_inet_ntop(
  family : Int32,
  p_addr : UInt64,
  p_string_buf : UInt64,
  string_buf_size : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  let p = inet_ntop(family, p_addr, p_string_buf, string_buf_size)
  if p == 0UL {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(p)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_inet_ntop(
  family : Int32,
  p_addr : UInt64,
  p_string_buf : UInt64,
  string_buf_size : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(family)
  ignore(p_addr)
  ignore(p_string_buf)
  ignore(string_buf_size)
  Ok(0UL)
}

///|
#cfg(platform="windows")
pub fn try_inet_pton(
  family : Int32,
  psz_addr_string : UInt64,
  p_addr_buf : UInt64,
) -> Result[Unit, Int32] {
  let st = inet_pton_sys(family, psz_addr_string, p_addr_buf)
  if st == 1 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_inet_pton(
  family : Int32,
  psz_addr_string : UInt64,
  p_addr_buf : UInt64,
) -> Result[Unit, Int32] {
  ignore(family)
  ignore(psz_addr_string)
  ignore(p_addr_buf)
  Ok(())
}
