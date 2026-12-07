///|
/// Typed helpers over Namedpipeapi sys bindings.
/// HANDLE / BOOL → `result_from_handle` / `result_from_bool`; wide names via `wide_cstr_ptr`.
#cfg(platform="windows")
#deprecated("use `create_named_pipe`")
pub fn try_create_named_pipe_w(
  name_w_z : Bytes,
  dw_open_mode : UInt32,
  dw_pipe_mode : UInt32,
  n_max_instances : UInt32,
  n_out_buffer_size : UInt32,
  n_in_buffer_size : UInt32,
  n_default_time_out : UInt32,
  lp_security_attributes : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(name_w_z)
  @Win32Runtime.result_from_handle(
    create_named_pipe_w(
      @Win32Runtime.wide_cstr_ptr(name_w_z),
      dw_open_mode,
      dw_pipe_mode,
      n_max_instances,
      n_out_buffer_size,
      n_in_buffer_size,
      n_default_time_out,
      lp_security_attributes,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `create_named_pipe`")
pub fn try_create_named_pipe_w(
  name_w_z : Bytes,
  dw_open_mode : UInt32,
  dw_pipe_mode : UInt32,
  n_max_instances : UInt32,
  n_out_buffer_size : UInt32,
  n_in_buffer_size : UInt32,
  n_default_time_out : UInt32,
  lp_security_attributes : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(name_w_z)
  ignore(dw_open_mode)
  ignore(dw_pipe_mode)
  ignore(n_max_instances)
  ignore(n_out_buffer_size)
  ignore(n_in_buffer_size)
  ignore(n_default_time_out)
  ignore(lp_security_attributes)
  Ok(0UL)
}

///|
#cfg(platform="windows")
#deprecated("use `create_pipe`")
pub fn create_anon_pipe(
  h_read_pipe : Bytes,
  h_write_pipe : Bytes,
  lp_pipe_attributes : UInt64,
  n_size : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    create_pipe_sys(h_read_pipe, h_write_pipe, lp_pipe_attributes, n_size),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `create_pipe`")
pub fn create_anon_pipe(
  h_read_pipe : Bytes,
  h_write_pipe : Bytes,
  lp_pipe_attributes : UInt64,
  n_size : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_read_pipe)
  ignore(h_write_pipe)
  ignore(lp_pipe_attributes)
  ignore(n_size)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `disconnect_named_pipe`")
pub fn disconnect(
  h_named_pipe : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(disconnect_named_pipe_sys(h_named_pipe))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `disconnect_named_pipe`")
pub fn disconnect(
  h_named_pipe : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_named_pipe)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_info(
  h_named_pipe : UInt64,
  lp_flags : UInt64,
  lp_out_buffer_size : UInt64,
  lp_in_buffer_size : UInt64,
  lp_max_instances : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    get_named_pipe_info(
      h_named_pipe, lp_flags, lp_out_buffer_size, lp_in_buffer_size, lp_max_instances,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn get_info(
  h_named_pipe : UInt64,
  lp_flags : UInt64,
  lp_out_buffer_size : UInt64,
  lp_in_buffer_size : UInt64,
  lp_max_instances : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_named_pipe)
  ignore(lp_flags)
  ignore(lp_out_buffer_size)
  ignore(lp_in_buffer_size)
  ignore(lp_max_instances)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `wait_named_pipe`")
pub fn wait_w(
  name_w_z : Bytes,
  n_time_out : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(name_w_z)
  @Win32Runtime.result_from_bool(
    wait_named_pipe_w(@Win32Runtime.wide_cstr_ptr(name_w_z), n_time_out),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `wait_named_pipe`")
pub fn wait_w(
  name_w_z : Bytes,
  n_time_out : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(name_w_z)
  ignore(n_time_out)
  Ok(())
}

///|
/// Raise `Win32ErrorCode(code)` (`Win32Failure` is read-only outside Win32Runtime).
#cfg(not(platform="windows"))
fn[T] pipe_fail(code : UInt32) -> T raise @Win32Runtime.Win32Failure {
  @Win32Runtime.set_last_error(code)
  @Win32Runtime.check_win32_bool(0)
  abort("unreachable")
}

///|
/// Create an anonymous pipe (`CreatePipe`, default buffer size, non-inheritable).
/// Returns `(read_end, write_end)`; close the write end to signal EOF.
#cfg(platform="windows")
pub fn create_anonymous_pipe() -> (
  @Win32Runtime.OwnedHandle,
  @Win32Runtime.OwnedHandle,
) raise @Win32Runtime.Win32Failure {
  let r = Bytes::make(8, b'\x00')
  let w = Bytes::make(8, b'\x00')
  @Win32Runtime.check_win32_bool(
    create_pipe_sys(r, w, @Win32Runtime.null_ptr(), 0U),
  )
  let read_end = @Win32Runtime.OwnedHandle::from_raw_checked(
    @Win32Runtime.read_u64_le(r, 0),
  )
  let write_end = @Win32Runtime.OwnedHandle::from_raw_checked(
    @Win32Runtime.read_u64_le(w, 0),
  )
  (read_end, write_end)
}

///|
#cfg(not(platform="windows"))
pub fn create_anonymous_pipe() -> (
  @Win32Runtime.OwnedHandle,
  @Win32Runtime.OwnedHandle,
) raise @Win32Runtime.Win32Failure {
  // ERROR_NOT_SUPPORTED
  pipe_fail(50U)
}

///|
/// Write all of `data` to a pipe end (`@Fileapi.write_handle`).
pub fn pipe_write(
  h : @Win32Runtime.OwnedHandle,
  data : Bytes,
) -> Int32 raise @Win32Runtime.Win32Failure {
  defer @Win32Runtime.keep_alive_handle(h)
  @Fileapi.write_handle(h.raw(), data)
}

///|
/// One read of up to `max` bytes; empty at EOF (writer closed).
pub fn pipe_read(
  h : @Win32Runtime.OwnedHandle,
  max : Int32,
) -> Bytes raise @Win32Runtime.Win32Failure {
  defer @Win32Runtime.keep_alive_handle(h)
  @Fileapi.read_handle(h.raw(), max)
}

///|
/// Read until the writer closes its end.
pub fn pipe_read_to_end(
  h : @Win32Runtime.OwnedHandle,
) -> Bytes raise @Win32Runtime.Win32Failure {
  defer @Win32Runtime.keep_alive_handle(h)
  @Fileapi.read_handle_to_end(h.raw())
}
