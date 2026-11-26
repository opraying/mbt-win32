///|
/// Typed helpers over Qos2 sys bindings.
/// BOOL → `result_from_bool`.
#cfg(platform="windows")
pub fn add_socket_to_flow(
  qos_handle : UInt64,
  socket : UInt64,
  dest_addr : UInt64,
  traffic_type : Int32,
  flags : UInt32,
  flow_id : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    qos_add_socket_to_flow(
      qos_handle, socket, dest_addr, traffic_type, flags, flow_id,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn add_socket_to_flow(
  qos_handle : UInt64,
  socket : UInt64,
  dest_addr : UInt64,
  traffic_type : Int32,
  flags : UInt32,
  flow_id : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(qos_handle)
  ignore(socket)
  ignore(dest_addr)
  ignore(traffic_type)
  ignore(flags)
  ignore(flow_id)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn cancel(
  qos_handle : UInt64,
  overlapped : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(qos_cancel(qos_handle, overlapped))
}

///|
#cfg(not(platform="windows"))
pub fn cancel(
  qos_handle : UInt64,
  overlapped : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(qos_handle)
  ignore(overlapped)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn close_handle(
  qos_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(qos_close_handle(qos_handle))
}

///|
#cfg(not(platform="windows"))
pub fn close_handle(
  qos_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(qos_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn create_handle(
  version : Bytes,
  qos_handle : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(qos_create_handle(version, qos_handle))
}

///|
#cfg(not(platform="windows"))
pub fn create_handle(
  version : Bytes,
  qos_handle : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(version)
  ignore(qos_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn enumerate_flows(
  qos_handle : UInt64,
  size : Bytes,
  buffer : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(qos_enumerate_flows(qos_handle, size, buffer))
}

///|
#cfg(not(platform="windows"))
pub fn enumerate_flows(
  qos_handle : UInt64,
  size : Bytes,
  buffer : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(qos_handle)
  ignore(size)
  ignore(buffer)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn notify_flow(
  qos_handle : UInt64,
  flow_id : UInt32,
  operation : Int32,
  size : UInt64,
  buffer : UInt64,
  flags : UInt32,
  overlapped : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    qos_notify_flow(
      qos_handle, flow_id, operation, size, buffer, flags, overlapped,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn notify_flow(
  qos_handle : UInt64,
  flow_id : UInt32,
  operation : Int32,
  size : UInt64,
  buffer : UInt64,
  flags : UInt32,
  overlapped : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(qos_handle)
  ignore(flow_id)
  ignore(operation)
  ignore(size)
  ignore(buffer)
  ignore(flags)
  ignore(overlapped)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn query_flow(
  qos_handle : UInt64,
  flow_id : UInt32,
  operation : Int32,
  size : Bytes,
  buffer : UInt64,
  flags : UInt32,
  overlapped : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    qos_query_flow(
      qos_handle, flow_id, operation, size, buffer, flags, overlapped,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn query_flow(
  qos_handle : UInt64,
  flow_id : UInt32,
  operation : Int32,
  size : Bytes,
  buffer : UInt64,
  flags : UInt32,
  overlapped : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(qos_handle)
  ignore(flow_id)
  ignore(operation)
  ignore(size)
  ignore(buffer)
  ignore(flags)
  ignore(overlapped)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn remove_socket_from_flow(
  qos_handle : UInt64,
  socket : UInt64,
  flow_id : UInt32,
  flags : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    qos_remove_socket_from_flow(qos_handle, socket, flow_id, flags),
  )
}

///|
#cfg(not(platform="windows"))
pub fn remove_socket_from_flow(
  qos_handle : UInt64,
  socket : UInt64,
  flow_id : UInt32,
  flags : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(qos_handle)
  ignore(socket)
  ignore(flow_id)
  ignore(flags)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn set_flow(
  qos_handle : UInt64,
  flow_id : UInt32,
  operation : Int32,
  size : UInt32,
  buffer : UInt64,
  flags : UInt32,
  overlapped : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    qos_set_flow(
      qos_handle, flow_id, operation, size, buffer, flags, overlapped,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn set_flow(
  qos_handle : UInt64,
  flow_id : UInt32,
  operation : Int32,
  size : UInt32,
  buffer : UInt64,
  flags : UInt32,
  overlapped : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(qos_handle)
  ignore(flow_id)
  ignore(operation)
  ignore(size)
  ignore(buffer)
  ignore(flags)
  ignore(overlapped)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn start_tracking_client(
  qos_handle : UInt64,
  dest_addr : Bytes,
  flags : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    qos_start_tracking_client(qos_handle, dest_addr, flags),
  )
}

///|
#cfg(not(platform="windows"))
pub fn start_tracking_client(
  qos_handle : UInt64,
  dest_addr : Bytes,
  flags : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(qos_handle)
  ignore(dest_addr)
  ignore(flags)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn stop_tracking_client(
  qos_handle : UInt64,
  dest_addr : Bytes,
  flags : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    qos_stop_tracking_client(qos_handle, dest_addr, flags),
  )
}

///|
#cfg(not(platform="windows"))
pub fn stop_tracking_client(
  qos_handle : UInt64,
  dest_addr : Bytes,
  flags : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(qos_handle)
  ignore(dest_addr)
  ignore(flags)
  Ok(())
}
