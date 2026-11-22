///|
/// Typed helpers over Schannel sys bindings.
/// Schannel SSL helpers: HRESULT → `result_from_hresult`.

#cfg(platform="windows")
pub fn deserialize_certificate_store(
  serialized_certificate_store : Bytes,
  pp_cert_context : Bytes,
) -> Result[Unit, Int32] {
  // Windows 10 1903+ (bound lazily): HRESULT_FROM_WIN32(ERROR_OLD_WIN_VERSION) below that.
  let hr = ssl_deserialize_certificate_store(
    serialized_certificate_store,
    pp_cert_context,
  ) catch {
    _ => return Err(@Win32Runtime.hresult_from_win32(1150U))
  }
  @Win32Runtime.result_from_hresult(hr)
}

#cfg(not(platform="windows"))
pub fn deserialize_certificate_store(
  serialized_certificate_store : Bytes,
  pp_cert_context : Bytes,
) -> Result[Unit, Int32] {
  ignore(serialized_certificate_store)
  ignore(pp_cert_context)
  Ok(())
}

#cfg(platform="windows")
pub fn get_extensions(
  client_hello : UInt64,
  client_hello_byte_size : UInt32,
  generic_extensions : Bytes,
  generic_extensions_count : Byte,
  bytes_to_read : Bytes,
  flags : Int32,
) -> Result[Unit, Int32] {
  let hr = ssl_get_extensions(
    client_hello,
    client_hello_byte_size,
    generic_extensions,
    generic_extensions_count,
    bytes_to_read,
    flags,
  ) catch {
    _ => return Err(@Win32Runtime.hresult_from_win32(1150U))
  }
  @Win32Runtime.result_from_hresult(hr)
}

#cfg(not(platform="windows"))
pub fn get_extensions(
  client_hello : UInt64,
  client_hello_byte_size : UInt32,
  generic_extensions : Bytes,
  generic_extensions_count : Byte,
  bytes_to_read : Bytes,
  flags : Int32,
) -> Result[Unit, Int32] {
  ignore(client_hello)
  ignore(client_hello_byte_size)
  ignore(generic_extensions)
  ignore(generic_extensions_count)
  ignore(bytes_to_read)
  ignore(flags)
  Ok(())
}

#cfg(platform="windows")
pub fn get_server_identity(
  client_hello : UInt64,
  client_hello_size : UInt32,
  server_identity : Bytes,
  server_identity_size : Bytes,
  flags : UInt32,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    ssl_get_server_identity(
      client_hello,
      client_hello_size,
      server_identity,
      server_identity_size,
      flags,
    ),
  )
}

#cfg(not(platform="windows"))
pub fn get_server_identity(
  client_hello : UInt64,
  client_hello_size : UInt32,
  server_identity : Bytes,
  server_identity_size : Bytes,
  flags : UInt32,
) -> Result[Unit, Int32] {
  ignore(client_hello)
  ignore(client_hello_size)
  ignore(server_identity)
  ignore(server_identity_size)
  ignore(flags)
  Ok(())
}