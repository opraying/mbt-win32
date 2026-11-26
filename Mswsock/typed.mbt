///|
/// Typed helpers over Mswsock sys bindings.
/// AcceptEx / TransmitFile: BOOL; GetAcceptExSockaddrs: Unit; WSARecvEx: bytes or `SOCKET_ERROR`.
#cfg(platform="windows")
#deprecated("use `accept_ex`")
pub fn try_accept_ex(
  s_listen_socket : UInt64,
  s_accept_socket : UInt64,
  lp_output_buffer : UInt64,
  dw_receive_data_length : UInt32,
  dw_local_address_length : UInt32,
  dw_remote_address_length : UInt32,
  lpdw_bytes_received : Bytes,
  lp_overlapped : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    accept_ex_sys(
      s_listen_socket, s_accept_socket, lp_output_buffer, dw_receive_data_length,
      dw_local_address_length, dw_remote_address_length, lpdw_bytes_received, lp_overlapped,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `accept_ex`")
pub fn try_accept_ex(
  s_listen_socket : UInt64,
  s_accept_socket : UInt64,
  lp_output_buffer : UInt64,
  dw_receive_data_length : UInt32,
  dw_local_address_length : UInt32,
  dw_remote_address_length : UInt32,
  lpdw_bytes_received : Bytes,
  lp_overlapped : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(s_listen_socket)
  ignore(s_accept_socket)
  ignore(lp_output_buffer)
  ignore(dw_receive_data_length)
  ignore(dw_local_address_length)
  ignore(dw_remote_address_length)
  ignore(lpdw_bytes_received)
  ignore(lp_overlapped)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn accept_ex_sockaddrs(
  lp_output_buffer : UInt64,
  dw_receive_data_length : UInt32,
  dw_local_address_length : UInt32,
  dw_remote_address_length : UInt32,
  local_sockaddr : Bytes,
  local_sockaddr_length : Bytes,
  remote_sockaddr : Bytes,
  remote_sockaddr_length : Bytes,
) -> Unit {
  get_accept_ex_sockaddrs(
    lp_output_buffer, dw_receive_data_length, dw_local_address_length, dw_remote_address_length,
    local_sockaddr, local_sockaddr_length, remote_sockaddr, remote_sockaddr_length,
  )
}

///|
#cfg(not(platform="windows"))
pub fn accept_ex_sockaddrs(
  lp_output_buffer : UInt64,
  dw_receive_data_length : UInt32,
  dw_local_address_length : UInt32,
  dw_remote_address_length : UInt32,
  local_sockaddr : Bytes,
  local_sockaddr_length : Bytes,
  remote_sockaddr : Bytes,
  remote_sockaddr_length : Bytes,
) -> Unit {
  ignore(lp_output_buffer)
  ignore(dw_receive_data_length)
  ignore(dw_local_address_length)
  ignore(dw_remote_address_length)
  ignore(local_sockaddr)
  ignore(local_sockaddr_length)
  ignore(remote_sockaddr)
  ignore(remote_sockaddr_length)
}

///|
#cfg(platform="windows")
pub fn try_transmit_file(
  h_socket : UInt64,
  h_file : UInt64,
  n_number_of_bytes_to_write : UInt32,
  n_number_of_bytes_per_send : UInt32,
  lp_overlapped : UInt64,
  lp_transmit_buffers : UInt64,
  dw_reserved : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    transmit_file(
      h_socket, h_file, n_number_of_bytes_to_write, n_number_of_bytes_per_send, lp_overlapped,
      lp_transmit_buffers, dw_reserved,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_transmit_file(
  h_socket : UInt64,
  h_file : UInt64,
  n_number_of_bytes_to_write : UInt32,
  n_number_of_bytes_per_send : UInt32,
  lp_overlapped : UInt64,
  lp_transmit_buffers : UInt64,
  dw_reserved : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_socket)
  ignore(h_file)
  ignore(n_number_of_bytes_to_write)
  ignore(n_number_of_bytes_per_send)
  ignore(lp_overlapped)
  ignore(lp_transmit_buffers)
  ignore(dw_reserved)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_wsa_recv_ex(
  s : UInt64,
  buf : UInt64,
  len : Int32,
  flags : Bytes,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  let n = wsa_recv_ex(s, buf, len, flags)
  if n == -1 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_wsa_recv_ex(
  s : UInt64,
  buf : UInt64,
  len : Int32,
  flags : Bytes,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  ignore(s)
  ignore(buf)
  ignore(len)
  ignore(flags)
  Ok(0)
}

///|
/// Deepen additions
#cfg(platform="windows")
pub fn try_enum_protocols_a(
  lpi_protocols : UInt64,
  lp_protocol_buffer : UInt64,
  lpdw_buffer_length : Bytes,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  let n = enum_protocols_a(
    lpi_protocols, lp_protocol_buffer, lpdw_buffer_length,
  )
  if n == -1 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_enum_protocols_a(
  lpi_protocols : UInt64,
  lp_protocol_buffer : UInt64,
  lpdw_buffer_length : Bytes,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  ignore(lpi_protocols)
  ignore(lp_protocol_buffer)
  ignore(lpdw_buffer_length)
  Ok(0)
}

///|
#cfg(platform="windows")
pub fn try_get_address_by_name_a(
  dw_name_space : UInt32,
  lp_service_type : Bytes,
  lp_service_name : UInt64,
  lpi_protocols : UInt64,
  dw_resolution : UInt32,
  lp_service_async_info : UInt64,
  lp_csaddr_buffer : UInt64,
  lpdw_buffer_length : Bytes,
  lp_alias_buffer : UInt64,
  lpdw_alias_buffer_length : Bytes,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  let n = get_address_by_name_a(
    dw_name_space, lp_service_type, lp_service_name, lpi_protocols, dw_resolution,
    lp_service_async_info, lp_csaddr_buffer, lpdw_buffer_length, lp_alias_buffer,
    lpdw_alias_buffer_length,
  )
  if n == -1 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_get_address_by_name_a(
  dw_name_space : UInt32,
  lp_service_type : Bytes,
  lp_service_name : UInt64,
  lpi_protocols : UInt64,
  dw_resolution : UInt32,
  lp_service_async_info : UInt64,
  lp_csaddr_buffer : UInt64,
  lpdw_buffer_length : Bytes,
  lp_alias_buffer : UInt64,
  lpdw_alias_buffer_length : Bytes,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  ignore(dw_name_space)
  ignore(lp_service_type)
  ignore(lp_service_name)
  ignore(lpi_protocols)
  ignore(dw_resolution)
  ignore(lp_service_async_info)
  ignore(lp_csaddr_buffer)
  ignore(lpdw_buffer_length)
  ignore(lp_alias_buffer)
  ignore(lpdw_alias_buffer_length)
  Ok(0)
}

///|
#cfg(platform="windows")
pub fn try_get_name_by_type_a(
  lp_service_type : Bytes,
  lp_service_name : UInt64,
  dw_name_length : UInt32,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  let n = get_name_by_type_a(lp_service_type, lp_service_name, dw_name_length)
  if n == -1 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_get_name_by_type_a(
  lp_service_type : Bytes,
  lp_service_name : UInt64,
  dw_name_length : UInt32,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  ignore(lp_service_type)
  ignore(lp_service_name)
  ignore(dw_name_length)
  Ok(0)
}

///|
#cfg(platform="windows")
pub fn try_get_type_by_name_a(
  lp_service_name : UInt64,
  lp_service_type : Bytes,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  let n = get_type_by_name_a(lp_service_name, lp_service_type)
  if n == -1 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_get_type_by_name_a(
  lp_service_name : UInt64,
  lp_service_type : Bytes,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  ignore(lp_service_name)
  ignore(lp_service_type)
  Ok(0)
}

///|
#cfg(platform="windows")
pub fn try_get_service_a(
  dw_name_space : UInt32,
  lp_guid : Bytes,
  lp_service_name : UInt64,
  dw_properties : UInt32,
  lp_buffer : UInt64,
  lpdw_buffer_size : Bytes,
  lp_service_async_info : UInt64,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  let n = get_service_a(
    dw_name_space, lp_guid, lp_service_name, dw_properties, lp_buffer, lpdw_buffer_size,
    lp_service_async_info,
  )
  if n == -1 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_get_service_a(
  dw_name_space : UInt32,
  lp_guid : Bytes,
  lp_service_name : UInt64,
  dw_properties : UInt32,
  lp_buffer : UInt64,
  lpdw_buffer_size : Bytes,
  lp_service_async_info : UInt64,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  ignore(dw_name_space)
  ignore(lp_guid)
  ignore(lp_service_name)
  ignore(dw_properties)
  ignore(lp_buffer)
  ignore(lpdw_buffer_size)
  ignore(lp_service_async_info)
  Ok(0)
}

///|
#cfg(platform="windows")
pub fn try_set_service_a(
  dw_name_space : UInt32,
  dw_operation : UInt32,
  dw_flags : UInt32,
  lp_service_info : Bytes,
  lp_service_async_info : UInt64,
  lpdw_status_flags : Bytes,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  let n = set_service_a(
    dw_name_space, dw_operation, dw_flags, lp_service_info, lp_service_async_info,
    lpdw_status_flags,
  )
  if n == -1 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_set_service_a(
  dw_name_space : UInt32,
  dw_operation : UInt32,
  dw_flags : UInt32,
  lp_service_info : Bytes,
  lp_service_async_info : UInt64,
  lpdw_status_flags : Bytes,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  ignore(dw_name_space)
  ignore(dw_operation)
  ignore(dw_flags)
  ignore(lp_service_info)
  ignore(lp_service_async_info)
  ignore(lpdw_status_flags)
  Ok(0)
}

///|
#cfg(platform="windows")
pub fn try_enum_protocols_w(
  lpi_protocols : UInt64,
  lp_protocol_buffer : UInt64,
  lpdw_buffer_length : Bytes,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  let n = enum_protocols_w(
    lpi_protocols, lp_protocol_buffer, lpdw_buffer_length,
  )
  if n == -1 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_enum_protocols_w(
  lpi_protocols : UInt64,
  lp_protocol_buffer : UInt64,
  lpdw_buffer_length : Bytes,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  ignore(lpi_protocols)
  ignore(lp_protocol_buffer)
  ignore(lpdw_buffer_length)
  Ok(0)
}

///|
#cfg(platform="windows")
pub fn try_get_address_by_name_w(
  dw_name_space : UInt32,
  lp_service_type : Bytes,
  lp_service_name : UInt64,
  lpi_protocols : UInt64,
  dw_resolution : UInt32,
  lp_service_async_info : UInt64,
  lp_csaddr_buffer : UInt64,
  lpdw_buffer_length : Bytes,
  lp_alias_buffer : UInt64,
  lpdw_alias_buffer_length : Bytes,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  let n = get_address_by_name_w(
    dw_name_space, lp_service_type, lp_service_name, lpi_protocols, dw_resolution,
    lp_service_async_info, lp_csaddr_buffer, lpdw_buffer_length, lp_alias_buffer,
    lpdw_alias_buffer_length,
  )
  if n == -1 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_get_address_by_name_w(
  dw_name_space : UInt32,
  lp_service_type : Bytes,
  lp_service_name : UInt64,
  lpi_protocols : UInt64,
  dw_resolution : UInt32,
  lp_service_async_info : UInt64,
  lp_csaddr_buffer : UInt64,
  lpdw_buffer_length : Bytes,
  lp_alias_buffer : UInt64,
  lpdw_alias_buffer_length : Bytes,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  ignore(dw_name_space)
  ignore(lp_service_type)
  ignore(lp_service_name)
  ignore(lpi_protocols)
  ignore(dw_resolution)
  ignore(lp_service_async_info)
  ignore(lp_csaddr_buffer)
  ignore(lpdw_buffer_length)
  ignore(lp_alias_buffer)
  ignore(lpdw_alias_buffer_length)
  Ok(0)
}

///|
#cfg(platform="windows")
pub fn try_get_name_by_type_w(
  lp_service_type : Bytes,
  lp_service_name : UInt64,
  dw_name_length : UInt32,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  let n = get_name_by_type_w(lp_service_type, lp_service_name, dw_name_length)
  if n == -1 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_get_name_by_type_w(
  lp_service_type : Bytes,
  lp_service_name : UInt64,
  dw_name_length : UInt32,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  ignore(lp_service_type)
  ignore(lp_service_name)
  ignore(dw_name_length)
  Ok(0)
}

///|
#cfg(platform="windows")
pub fn try_get_type_by_name_w(
  lp_service_name : UInt64,
  lp_service_type : Bytes,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  let n = get_type_by_name_w(lp_service_name, lp_service_type)
  if n == -1 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_get_type_by_name_w(
  lp_service_name : UInt64,
  lp_service_type : Bytes,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  ignore(lp_service_name)
  ignore(lp_service_type)
  Ok(0)
}

///|
#cfg(platform="windows")
pub fn try_get_service_w(
  dw_name_space : UInt32,
  lp_guid : Bytes,
  lp_service_name : UInt64,
  dw_properties : UInt32,
  lp_buffer : UInt64,
  lpdw_buffer_size : Bytes,
  lp_service_async_info : UInt64,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  let n = get_service_w(
    dw_name_space, lp_guid, lp_service_name, dw_properties, lp_buffer, lpdw_buffer_size,
    lp_service_async_info,
  )
  if n == -1 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_get_service_w(
  dw_name_space : UInt32,
  lp_guid : Bytes,
  lp_service_name : UInt64,
  dw_properties : UInt32,
  lp_buffer : UInt64,
  lpdw_buffer_size : Bytes,
  lp_service_async_info : UInt64,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  ignore(dw_name_space)
  ignore(lp_guid)
  ignore(lp_service_name)
  ignore(dw_properties)
  ignore(lp_buffer)
  ignore(lpdw_buffer_size)
  ignore(lp_service_async_info)
  Ok(0)
}

///|
#cfg(platform="windows")
pub fn try_set_service_w(
  dw_name_space : UInt32,
  dw_operation : UInt32,
  dw_flags : UInt32,
  lp_service_info : Bytes,
  lp_service_async_info : UInt64,
  lpdw_status_flags : Bytes,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  let n = set_service_w(
    dw_name_space, dw_operation, dw_flags, lp_service_info, lp_service_async_info,
    lpdw_status_flags,
  )
  if n == -1 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_set_service_w(
  dw_name_space : UInt32,
  dw_operation : UInt32,
  dw_flags : UInt32,
  lp_service_info : Bytes,
  lp_service_async_info : UInt64,
  lpdw_status_flags : Bytes,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  ignore(dw_name_space)
  ignore(dw_operation)
  ignore(dw_flags)
  ignore(lp_service_info)
  ignore(lp_service_async_info)
  ignore(lpdw_status_flags)
  Ok(0)
}
