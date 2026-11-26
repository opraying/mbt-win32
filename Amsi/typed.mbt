///|
/// Typed helpers over Amsi sys bindings.
/// HRESULT → `result_from_hresult`; context/session are opaque `Int32`.
#cfg(platform="windows")
#deprecated("use `amsi_initialize`")
pub fn initialize(app_name_w_z : Bytes) -> Result[Int32, Int32] {
  defer @Win32Runtime.keep_alive(app_name_w_z)
  let ctx = Bytes::make(8, 0)
  match
    @Win32Runtime.result_from_hresult(
      amsi_initialize_sys(@Win32Runtime.wide_cstr_ptr(app_name_w_z), ctx),
    ) {
    Ok(_) => Ok(@Win32Runtime.read_u32_le(ctx, 0).reinterpret_as_int())
    Err(hr) => Err(hr)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `amsi_initialize`")
pub fn initialize(app_name_w_z : Bytes) -> Result[Int32, Int32] {
  ignore(app_name_w_z)
  Ok(0)
}

///|
#cfg(platform="windows")
pub fn uninitialize(amsi_context : UInt64) -> Unit {
  amsi_uninitialize(amsi_context)
}

///|
#cfg(not(platform="windows"))
pub fn uninitialize(amsi_context : UInt64) -> Unit {
  ignore(amsi_context)
}

///|
#cfg(platform="windows")
#deprecated("use `amsi_open_session`")
pub fn open_session(amsi_context : UInt64) -> Result[Int32, Int32] {
  let sess = Bytes::make(8, 0)
  match
    @Win32Runtime.result_from_hresult(amsi_open_session_sys(amsi_context, sess)) {
    Ok(_) => Ok(@Win32Runtime.read_u32_le(sess, 0).reinterpret_as_int())
    Err(hr) => Err(hr)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `amsi_open_session`")
pub fn open_session(amsi_context : UInt64) -> Result[Int32, Int32] {
  ignore(amsi_context)
  Ok(0)
}

///|
#cfg(platform="windows")
pub fn close_session(amsi_context : UInt64, amsi_session : UInt64) -> Unit {
  amsi_close_session(amsi_context, amsi_session)
}

///|
#cfg(not(platform="windows"))
pub fn close_session(amsi_context : UInt64, amsi_session : UInt64) -> Unit {
  ignore(amsi_context)
  ignore(amsi_session)
}

///|
#cfg(platform="windows")
#deprecated("use `amsi_scan_buffer`")
pub fn try_scan_buffer(
  amsi_context : UInt64,
  buffer : UInt64,
  length : UInt32,
  content_name_w_z : Bytes,
  amsi_session : UInt64,
  result : Bytes,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(content_name_w_z)
  @Win32Runtime.result_from_hresult(
    amsi_scan_buffer_sys(
      amsi_context,
      buffer,
      length,
      @Win32Runtime.wide_cstr_ptr(content_name_w_z),
      amsi_session,
      result,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `amsi_scan_buffer`")
pub fn try_scan_buffer(
  amsi_context : UInt64,
  buffer : UInt64,
  length : UInt32,
  content_name_w_z : Bytes,
  amsi_session : UInt64,
  result : Bytes,
) -> Result[Unit, Int32] {
  ignore(amsi_context)
  ignore(buffer)
  ignore(length)
  ignore(content_name_w_z)
  ignore(amsi_session)
  ignore(result)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `amsi_scan_string`")
pub fn try_scan_string(
  amsi_context : UInt64,
  string_w_z : Bytes,
  content_name_w_z : Bytes,
  amsi_session : UInt64,
  result : Bytes,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(string_w_z)
  defer @Win32Runtime.keep_alive(content_name_w_z)
  @Win32Runtime.result_from_hresult(
    amsi_scan_string_sys(
      amsi_context,
      @Win32Runtime.wide_cstr_ptr(string_w_z),
      @Win32Runtime.wide_cstr_ptr(content_name_w_z),
      amsi_session,
      result,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `amsi_scan_string`")
pub fn try_scan_string(
  amsi_context : UInt64,
  string_w_z : Bytes,
  content_name_w_z : Bytes,
  amsi_session : UInt64,
  result : Bytes,
) -> Result[Unit, Int32] {
  ignore(amsi_context)
  ignore(string_w_z)
  ignore(content_name_w_z)
  ignore(amsi_session)
  ignore(result)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `amsi_notify_operation`")
pub fn try_notify_operation(
  amsi_context : UInt64,
  buffer : UInt64,
  length : UInt32,
  content_name_w_z : Bytes,
  result : Bytes,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(content_name_w_z)
  @Win32Runtime.result_from_hresult(
    amsi_notify_operation_sys(
      amsi_context,
      buffer,
      length,
      @Win32Runtime.wide_cstr_ptr(content_name_w_z),
      result,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `amsi_notify_operation`")
pub fn try_notify_operation(
  amsi_context : UInt64,
  buffer : UInt64,
  length : UInt32,
  content_name_w_z : Bytes,
  result : Bytes,
) -> Result[Unit, Int32] {
  ignore(amsi_context)
  ignore(buffer)
  ignore(length)
  ignore(content_name_w_z)
  ignore(result)
  Ok(())
}
