///|
/// Typed helpers over Http sys bindings.
#cfg(platform="windows")
pub fn add_url_to_url_group(
  url_group_id : UInt64,
  p_fully_qualified_url : UInt64,
  url_context : UInt64,
  reserved : UInt32,
) -> Result[Unit, UInt32] {
  let st = http_add_url_to_url_group(
    url_group_id, p_fully_qualified_url, url_context, reserved,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn add_url_to_url_group(
  url_group_id : UInt64,
  p_fully_qualified_url : UInt64,
  url_context : UInt64,
  reserved : UInt32,
) -> Result[Unit, UInt32] {
  ignore(url_group_id)
  ignore(p_fully_qualified_url)
  ignore(url_context)
  ignore(reserved)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn close_request_queue(
  request_queue_handle : UInt64,
) -> Result[Unit, UInt32] {
  let st = http_close_request_queue(request_queue_handle)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn close_request_queue(
  request_queue_handle : UInt64,
) -> Result[Unit, UInt32] {
  ignore(request_queue_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn close_server_session(server_session_id : UInt64) -> Result[Unit, UInt32] {
  let st = http_close_server_session(server_session_id)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn close_server_session(server_session_id : UInt64) -> Result[Unit, UInt32] {
  ignore(server_session_id)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn close_url_group(url_group_id : UInt64) -> Result[Unit, UInt32] {
  let st = http_close_url_group(url_group_id)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn close_url_group(url_group_id : UInt64) -> Result[Unit, UInt32] {
  ignore(url_group_id)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn create_request_queue(
  version : UInt32,
  name : UInt64,
  security_attributes : UInt64,
  flags : UInt32,
  request_queue_handle : Bytes,
) -> Result[Unit, UInt32] {
  let st = http_create_request_queue(
    version, name, security_attributes, flags, request_queue_handle,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn create_request_queue(
  version : UInt32,
  name : UInt64,
  security_attributes : UInt64,
  flags : UInt32,
  request_queue_handle : Bytes,
) -> Result[Unit, UInt32] {
  ignore(version)
  ignore(name)
  ignore(security_attributes)
  ignore(flags)
  ignore(request_queue_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn create_server_session(
  version : UInt32,
  server_session_id : Bytes,
  reserved : UInt32,
) -> Result[Unit, UInt32] {
  let st = http_create_server_session(version, server_session_id, reserved)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn create_server_session(
  version : UInt32,
  server_session_id : Bytes,
  reserved : UInt32,
) -> Result[Unit, UInt32] {
  ignore(version)
  ignore(server_session_id)
  ignore(reserved)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn create_url_group(
  server_session_id : UInt64,
  p_url_group_id : Bytes,
  reserved : UInt32,
) -> Result[Unit, UInt32] {
  let st = http_create_url_group(server_session_id, p_url_group_id, reserved)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn create_url_group(
  server_session_id : UInt64,
  p_url_group_id : Bytes,
  reserved : UInt32,
) -> Result[Unit, UInt32] {
  ignore(server_session_id)
  ignore(p_url_group_id)
  ignore(reserved)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn initialize(
  version : UInt32,
  flags : UInt32,
  p_reserved : UInt64,
) -> Result[Unit, UInt32] {
  let st = http_initialize(version, flags, p_reserved)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn initialize(
  version : UInt32,
  flags : UInt32,
  p_reserved : UInt64,
) -> Result[Unit, UInt32] {
  ignore(version)
  ignore(flags)
  ignore(p_reserved)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn is_feature_supported(feature_id : Int32) -> Bool {
  @Win32Runtime.bool_from_win32(http_is_feature_supported(feature_id))
}

///|
#cfg(not(platform="windows"))
pub fn is_feature_supported(feature_id : Int32) -> Bool {
  ignore(feature_id)
  false
}

///|
#cfg(platform="windows")
pub fn receive_http_request(
  request_queue_handle : UInt64,
  request_id : UInt64,
  flags : UInt32,
  request_buffer : Bytes,
  request_buffer_length : UInt32,
  bytes_returned : UInt64,
  overlapped : UInt64,
) -> Result[Unit, UInt32] {
  let st = http_receive_http_request(
    request_queue_handle, request_id, flags, request_buffer, request_buffer_length,
    bytes_returned, overlapped,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn receive_http_request(
  request_queue_handle : UInt64,
  request_id : UInt64,
  flags : UInt32,
  request_buffer : Bytes,
  request_buffer_length : UInt32,
  bytes_returned : UInt64,
  overlapped : UInt64,
) -> Result[Unit, UInt32] {
  ignore(request_queue_handle)
  ignore(request_id)
  ignore(flags)
  ignore(request_buffer)
  ignore(request_buffer_length)
  ignore(bytes_returned)
  ignore(overlapped)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn receive_request_entity_body(
  request_queue_handle : UInt64,
  request_id : UInt64,
  flags : UInt32,
  entity_buffer : UInt64,
  entity_buffer_length : UInt32,
  bytes_returned : UInt64,
  overlapped : UInt64,
) -> Result[Unit, UInt32] {
  let st = http_receive_request_entity_body(
    request_queue_handle, request_id, flags, entity_buffer, entity_buffer_length,
    bytes_returned, overlapped,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn receive_request_entity_body(
  request_queue_handle : UInt64,
  request_id : UInt64,
  flags : UInt32,
  entity_buffer : UInt64,
  entity_buffer_length : UInt32,
  bytes_returned : UInt64,
  overlapped : UInt64,
) -> Result[Unit, UInt32] {
  ignore(request_queue_handle)
  ignore(request_id)
  ignore(flags)
  ignore(entity_buffer)
  ignore(entity_buffer_length)
  ignore(bytes_returned)
  ignore(overlapped)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn remove_url_from_url_group(
  url_group_id : UInt64,
  p_fully_qualified_url : UInt64,
  flags : UInt32,
) -> Result[Unit, UInt32] {
  let st = http_remove_url_from_url_group(
    url_group_id, p_fully_qualified_url, flags,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn remove_url_from_url_group(
  url_group_id : UInt64,
  p_fully_qualified_url : UInt64,
  flags : UInt32,
) -> Result[Unit, UInt32] {
  ignore(url_group_id)
  ignore(p_fully_qualified_url)
  ignore(flags)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn send_http_response(
  request_queue_handle : UInt64,
  request_id : UInt64,
  flags : UInt32,
  http_response : Bytes,
  cache_policy : UInt64,
  bytes_sent : UInt64,
  reserved1 : UInt64,
  reserved2 : UInt32,
  overlapped : UInt64,
  log_data : UInt64,
) -> Result[Unit, UInt32] {
  let st = http_send_http_response(
    request_queue_handle, request_id, flags, http_response, cache_policy, bytes_sent,
    reserved1, reserved2, overlapped, log_data,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn send_http_response(
  request_queue_handle : UInt64,
  request_id : UInt64,
  flags : UInt32,
  http_response : Bytes,
  cache_policy : UInt64,
  bytes_sent : UInt64,
  reserved1 : UInt64,
  reserved2 : UInt32,
  overlapped : UInt64,
  log_data : UInt64,
) -> Result[Unit, UInt32] {
  ignore(request_queue_handle)
  ignore(request_id)
  ignore(flags)
  ignore(http_response)
  ignore(cache_policy)
  ignore(bytes_sent)
  ignore(reserved1)
  ignore(reserved2)
  ignore(overlapped)
  ignore(log_data)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn send_response_entity_body(
  request_queue_handle : UInt64,
  request_id : UInt64,
  flags : UInt32,
  entity_chunk_count : UInt16,
  entity_chunks : UInt64,
  bytes_sent : UInt64,
  reserved1 : UInt64,
  reserved2 : UInt32,
  overlapped : UInt64,
  log_data : UInt64,
) -> Result[Unit, UInt32] {
  let st = http_send_response_entity_body(
    request_queue_handle, request_id, flags, entity_chunk_count, entity_chunks, bytes_sent,
    reserved1, reserved2, overlapped, log_data,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn send_response_entity_body(
  request_queue_handle : UInt64,
  request_id : UInt64,
  flags : UInt32,
  entity_chunk_count : UInt16,
  entity_chunks : UInt64,
  bytes_sent : UInt64,
  reserved1 : UInt64,
  reserved2 : UInt32,
  overlapped : UInt64,
  log_data : UInt64,
) -> Result[Unit, UInt32] {
  ignore(request_queue_handle)
  ignore(request_id)
  ignore(flags)
  ignore(entity_chunk_count)
  ignore(entity_chunks)
  ignore(bytes_sent)
  ignore(reserved1)
  ignore(reserved2)
  ignore(overlapped)
  ignore(log_data)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn shutdown_request_queue(
  request_queue_handle : UInt64,
) -> Result[Unit, UInt32] {
  let st = http_shutdown_request_queue(request_queue_handle)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn shutdown_request_queue(
  request_queue_handle : UInt64,
) -> Result[Unit, UInt32] {
  ignore(request_queue_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn terminate(flags : UInt32, p_reserved : UInt64) -> Result[Unit, UInt32] {
  let st = http_terminate(flags, p_reserved)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn terminate(flags : UInt32, p_reserved : UInt64) -> Result[Unit, UInt32] {
  ignore(flags)
  ignore(p_reserved)
  Ok(())
}
