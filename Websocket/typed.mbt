///|
/// Typed helpers over Websocket sys bindings.
/// HRESULT → `result_from_hresult`.
#cfg(platform="windows")
pub fn create_client_handle(
  p_properties : Bytes,
  ul_property_count : UInt32,
  ph_web_socket : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    web_socket_create_client_handle(
      p_properties, ul_property_count, ph_web_socket,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn create_client_handle(
  p_properties : Bytes,
  ul_property_count : UInt32,
  ph_web_socket : Bytes,
) -> Result[Unit, Int32] {
  ignore(p_properties)
  ignore(ul_property_count)
  ignore(ph_web_socket)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn create_server_handle(
  p_properties : Bytes,
  ul_property_count : UInt32,
  ph_web_socket : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    web_socket_create_server_handle(
      p_properties, ul_property_count, ph_web_socket,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn create_server_handle(
  p_properties : Bytes,
  ul_property_count : UInt32,
  ph_web_socket : Bytes,
) -> Result[Unit, Int32] {
  ignore(p_properties)
  ignore(ul_property_count)
  ignore(ph_web_socket)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn end_server_handshake(h_web_socket : UInt64) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    web_socket_end_server_handshake(h_web_socket),
  )
}

///|
#cfg(not(platform="windows"))
pub fn end_server_handshake(h_web_socket : UInt64) -> Result[Unit, Int32] {
  ignore(h_web_socket)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_global_property(
  e_type : Int32,
  pv_value : UInt64,
  ul_size : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    web_socket_get_global_property(e_type, pv_value, ul_size),
  )
}

///|
#cfg(not(platform="windows"))
pub fn get_global_property(
  e_type : Int32,
  pv_value : UInt64,
  ul_size : Bytes,
) -> Result[Unit, Int32] {
  ignore(e_type)
  ignore(pv_value)
  ignore(ul_size)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn receive(
  h_web_socket : UInt64,
  p_buffer : UInt64,
  pv_context : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    web_socket_receive(h_web_socket, p_buffer, pv_context),
  )
}

///|
#cfg(not(platform="windows"))
pub fn receive(
  h_web_socket : UInt64,
  p_buffer : UInt64,
  pv_context : UInt64,
) -> Result[Unit, Int32] {
  ignore(h_web_socket)
  ignore(p_buffer)
  ignore(pv_context)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn send(
  h_web_socket : UInt64,
  buffer_type : Int32,
  p_buffer : UInt64,
  context : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    web_socket_send(h_web_socket, buffer_type, p_buffer, context),
  )
}

///|
#cfg(not(platform="windows"))
pub fn send(
  h_web_socket : UInt64,
  buffer_type : Int32,
  p_buffer : UInt64,
  context : UInt64,
) -> Result[Unit, Int32] {
  ignore(h_web_socket)
  ignore(buffer_type)
  ignore(p_buffer)
  ignore(context)
  Ok(())
}
