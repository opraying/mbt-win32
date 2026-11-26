///|
/// Typed helpers over Webservices sys bindings.
/// HRESULT → `result_from_hresult`; free helpers are Unit.
#cfg(platform="windows")
pub fn copy_error(source : Bytes, destination : Bytes) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(ws_copy_error(source, destination))
}

///|
#cfg(not(platform="windows"))
pub fn copy_error(source : Bytes, destination : Bytes) -> Result[Unit, Int32] {
  ignore(source)
  ignore(destination)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn create_error(
  properties : UInt64,
  property_count : UInt32,
  error : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    ws_create_error(properties, property_count, error),
  )
}

///|
#cfg(not(platform="windows"))
pub fn create_error(
  properties : UInt64,
  property_count : UInt32,
  error : Bytes,
) -> Result[Unit, Int32] {
  ignore(properties)
  ignore(property_count)
  ignore(error)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn create_heap(
  max_size : UInt64,
  trim_size : UInt64,
  properties : UInt64,
  property_count : UInt32,
  heap : Bytes,
  error : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    ws_create_heap(max_size, trim_size, properties, property_count, heap, error),
  )
}

///|
#cfg(not(platform="windows"))
pub fn create_heap(
  max_size : UInt64,
  trim_size : UInt64,
  properties : UInt64,
  property_count : UInt32,
  heap : Bytes,
  error : UInt64,
) -> Result[Unit, Int32] {
  ignore(max_size)
  ignore(trim_size)
  ignore(properties)
  ignore(property_count)
  ignore(heap)
  ignore(error)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn create_reader(
  properties : UInt64,
  property_count : UInt32,
  reader : Bytes,
  error : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    ws_create_reader(properties, property_count, reader, error),
  )
}

///|
#cfg(not(platform="windows"))
pub fn create_reader(
  properties : UInt64,
  property_count : UInt32,
  reader : Bytes,
  error : UInt64,
) -> Result[Unit, Int32] {
  ignore(properties)
  ignore(property_count)
  ignore(reader)
  ignore(error)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn create_writer(
  properties : UInt64,
  property_count : UInt32,
  writer : Bytes,
  error : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    ws_create_writer(properties, property_count, writer, error),
  )
}

///|
#cfg(not(platform="windows"))
pub fn create_writer(
  properties : UInt64,
  property_count : UInt32,
  writer : Bytes,
  error : UInt64,
) -> Result[Unit, Int32] {
  ignore(properties)
  ignore(property_count)
  ignore(writer)
  ignore(error)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn free_channel(channel : Bytes) -> Unit {
  ws_free_channel(channel)
}

///|
#cfg(not(platform="windows"))
pub fn free_channel(channel : Bytes) -> Unit {
  ignore(channel)
  ()
}

///|
#cfg(platform="windows")
pub fn free_error(error : Bytes) -> Unit {
  ws_free_error(error)
}

///|
#cfg(not(platform="windows"))
pub fn free_error(error : Bytes) -> Unit {
  ignore(error)
  ()
}

///|
#cfg(platform="windows")
pub fn free_heap(heap : Bytes) -> Unit {
  ws_free_heap(heap)
}

///|
#cfg(not(platform="windows"))
pub fn free_heap(heap : Bytes) -> Unit {
  ignore(heap)
  ()
}

///|
#cfg(platform="windows")
pub fn free_listener(listener : Bytes) -> Unit {
  ws_free_listener(listener)
}

///|
#cfg(not(platform="windows"))
pub fn free_listener(listener : Bytes) -> Unit {
  ignore(listener)
  ()
}

///|
#cfg(platform="windows")
pub fn free_message(message : Bytes) -> Unit {
  ws_free_message(message)
}

///|
#cfg(not(platform="windows"))
pub fn free_message(message : Bytes) -> Unit {
  ignore(message)
  ()
}

///|
#cfg(platform="windows")
pub fn free_metadata(metadata : Bytes) -> Unit {
  ws_free_metadata(metadata)
}

///|
#cfg(not(platform="windows"))
pub fn free_metadata(metadata : Bytes) -> Unit {
  ignore(metadata)
  ()
}

///|
#cfg(platform="windows")
pub fn free_reader(reader : Bytes) -> Unit {
  ws_free_reader(reader)
}

///|
#cfg(not(platform="windows"))
pub fn free_reader(reader : Bytes) -> Unit {
  ignore(reader)
  ()
}

///|
#cfg(platform="windows")
pub fn free_service_host(service_host : Bytes) -> Unit {
  ws_free_service_host(service_host)
}

///|
#cfg(not(platform="windows"))
pub fn free_service_host(service_host : Bytes) -> Unit {
  ignore(service_host)
  ()
}

///|
#cfg(platform="windows")
pub fn free_service_proxy(service_proxy : Bytes) -> Unit {
  ws_free_service_proxy(service_proxy)
}

///|
#cfg(not(platform="windows"))
pub fn free_service_proxy(service_proxy : Bytes) -> Unit {
  ignore(service_proxy)
  ()
}

///|
#cfg(platform="windows")
pub fn free_writer(writer : Bytes) -> Unit {
  ws_free_writer(writer)
}

///|
#cfg(not(platform="windows"))
pub fn free_writer(writer : Bytes) -> Unit {
  ignore(writer)
  ()
}

///|
#cfg(platform="windows")
pub fn reset_error(error : Bytes) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(ws_reset_error(error))
}

///|
#cfg(not(platform="windows"))
pub fn reset_error(error : Bytes) -> Result[Unit, Int32] {
  ignore(error)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn reset_heap(heap : Bytes, error : UInt64) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(ws_reset_heap(heap, error))
}

///|
#cfg(not(platform="windows"))
pub fn reset_heap(heap : Bytes, error : UInt64) -> Result[Unit, Int32] {
  ignore(heap)
  ignore(error)
  Ok(())
}
