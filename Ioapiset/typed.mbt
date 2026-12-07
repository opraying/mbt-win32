///|
/// Typed helpers over Ioapiset sys bindings.
/// I/O completion: BOOL → `result_from_bool`; port HANDLE → `result_from_handle`.
/// Same-signature wrappers use `try_*` to avoid recursing into Sys externs.
#cfg(platform="windows")
#deprecated("use `cancel_io`")
pub fn try_cancel_io(h_file : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(cancel_io_sys(h_file))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cancel_io`")
pub fn try_cancel_io(h_file : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_file)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cancel_io_ex`")
pub fn try_cancel_io_ex(
  h_file : UInt64,
  lp_overlapped : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(cancel_io_ex_sys(h_file, lp_overlapped))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cancel_io_ex`")
pub fn try_cancel_io_ex(
  h_file : UInt64,
  lp_overlapped : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_file)
  ignore(lp_overlapped)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cancel_synchronous_io`")
pub fn try_cancel_synchronous_io(
  h_thread : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(cancel_synchronous_io_sys(h_thread))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cancel_synchronous_io`")
pub fn try_cancel_synchronous_io(
  h_thread : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_thread)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `create_io_completion_port`")
pub fn try_create_io_completion_port(
  file_handle : UInt64,
  existing_completion_port : UInt64,
  completion_key : UInt64,
  number_of_concurrent_threads : UInt32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_handle(
    create_io_completion_port_sys(
      file_handle, existing_completion_port, completion_key, number_of_concurrent_threads,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `create_io_completion_port`")
pub fn try_create_io_completion_port(
  file_handle : UInt64,
  existing_completion_port : UInt64,
  completion_key : UInt64,
  number_of_concurrent_threads : UInt32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(file_handle)
  ignore(existing_completion_port)
  ignore(completion_key)
  ignore(number_of_concurrent_threads)
  Ok(0UL)
}

///|
#cfg(platform="windows")
#deprecated("use `device_io_control`")
pub fn try_device_io_control(
  h_device : UInt64,
  dw_io_control_code : UInt32,
  lp_in_buffer : UInt64,
  n_in_buffer_size : UInt32,
  lp_out_buffer : UInt64,
  n_out_buffer_size : UInt32,
  lp_bytes_returned : UInt64,
  lp_overlapped : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    device_io_control_sys(
      h_device, dw_io_control_code, lp_in_buffer, n_in_buffer_size, lp_out_buffer,
      n_out_buffer_size, lp_bytes_returned, lp_overlapped,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `device_io_control`")
pub fn try_device_io_control(
  h_device : UInt64,
  dw_io_control_code : UInt32,
  lp_in_buffer : UInt64,
  n_in_buffer_size : UInt32,
  lp_out_buffer : UInt64,
  n_out_buffer_size : UInt32,
  lp_bytes_returned : UInt64,
  lp_overlapped : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_device)
  ignore(dw_io_control_code)
  ignore(lp_in_buffer)
  ignore(n_in_buffer_size)
  ignore(lp_out_buffer)
  ignore(n_out_buffer_size)
  ignore(lp_bytes_returned)
  ignore(lp_overlapped)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_overlapped_result`")
pub fn try_get_overlapped_result(
  h_file : UInt64,
  lp_overlapped : UInt64,
  lp_number_of_bytes_transferred : Bytes,
  b_wait : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    get_overlapped_result_sys(
      h_file, lp_overlapped, lp_number_of_bytes_transferred, b_wait,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_overlapped_result`")
pub fn try_get_overlapped_result(
  h_file : UInt64,
  lp_overlapped : UInt64,
  lp_number_of_bytes_transferred : Bytes,
  b_wait : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_file)
  ignore(lp_overlapped)
  ignore(lp_number_of_bytes_transferred)
  ignore(b_wait)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_overlapped_result_ex`")
pub fn try_get_overlapped_result_ex(
  h_file : UInt64,
  lp_overlapped : UInt64,
  lp_number_of_bytes_transferred : Bytes,
  dw_milliseconds : UInt32,
  b_alertable : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    get_overlapped_result_ex_sys(
      h_file, lp_overlapped, lp_number_of_bytes_transferred, dw_milliseconds, b_alertable,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_overlapped_result_ex`")
pub fn try_get_overlapped_result_ex(
  h_file : UInt64,
  lp_overlapped : UInt64,
  lp_number_of_bytes_transferred : Bytes,
  dw_milliseconds : UInt32,
  b_alertable : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_file)
  ignore(lp_overlapped)
  ignore(lp_number_of_bytes_transferred)
  ignore(dw_milliseconds)
  ignore(b_alertable)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_queued_completion_status`")
pub fn try_get_queued_completion_status(
  completion_port : UInt64,
  lp_number_of_bytes_transferred : Bytes,
  lp_completion_key : Bytes,
  lp_overlapped : Bytes,
  dw_milliseconds : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    get_queued_completion_status_sys(
      completion_port, lp_number_of_bytes_transferred, lp_completion_key, lp_overlapped,
      dw_milliseconds,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_queued_completion_status`")
pub fn try_get_queued_completion_status(
  completion_port : UInt64,
  lp_number_of_bytes_transferred : Bytes,
  lp_completion_key : Bytes,
  lp_overlapped : Bytes,
  dw_milliseconds : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(completion_port)
  ignore(lp_number_of_bytes_transferred)
  ignore(lp_completion_key)
  ignore(lp_overlapped)
  ignore(dw_milliseconds)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_queued_completion_status_ex`")
pub fn try_get_queued_completion_status_ex(
  completion_port : UInt64,
  lp_completion_port_entries : Bytes,
  ul_count : UInt32,
  ul_num_entries_removed : Bytes,
  dw_milliseconds : UInt32,
  f_alertable : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    get_queued_completion_status_ex_sys(
      completion_port, lp_completion_port_entries, ul_count, ul_num_entries_removed,
      dw_milliseconds, f_alertable,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_queued_completion_status_ex`")
pub fn try_get_queued_completion_status_ex(
  completion_port : UInt64,
  lp_completion_port_entries : Bytes,
  ul_count : UInt32,
  ul_num_entries_removed : Bytes,
  dw_milliseconds : UInt32,
  f_alertable : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(completion_port)
  ignore(lp_completion_port_entries)
  ignore(ul_count)
  ignore(ul_num_entries_removed)
  ignore(dw_milliseconds)
  ignore(f_alertable)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `post_queued_completion_status`")
pub fn try_post_queued_completion_status(
  completion_port : UInt64,
  dw_number_of_bytes_transferred : UInt32,
  dw_completion_key : UInt64,
  lp_overlapped : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    post_queued_completion_status_sys(
      completion_port, dw_number_of_bytes_transferred, dw_completion_key, lp_overlapped,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `post_queued_completion_status`")
pub fn try_post_queued_completion_status(
  completion_port : UInt64,
  dw_number_of_bytes_transferred : UInt32,
  dw_completion_key : UInt64,
  lp_overlapped : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(completion_port)
  ignore(dw_number_of_bytes_transferred)
  ignore(dw_completion_key)
  ignore(lp_overlapped)
  Ok(())
}

///|
/// One dequeued I/O completion packet (`GetQueuedCompletionStatus` out-params).
/// `overlapped` is the raw `OVERLAPPED*` address (`0` for posts without one).
#derive(Eq)
pub struct CompletionPacket {
  bytes : UInt32
  key : UInt64
  overlapped : UInt64
}

///|
/// Owned I/O completion port (`CreateIoCompletionPort`), closed via `close()`
/// or the `OwnedHandle` finalizer.
pub struct IoCompletionPort {
  handle : @Win32Runtime.OwnedHandle
}

///|
pub extend CompletionPacket with Eq::{equal, not_equal}

///|
pub impl Show for CompletionPacket with fn output(self, logger) {
  logger.write_string(
    "CompletionPacket(bytes=\{self.bytes}, key=\{self.key}, overlapped=\{self.overlapped})",
  )
}

///|
pub extend CompletionPacket with Show::{output, to_string}

///|
pub fn CompletionPacket::new(
  bytes : UInt32,
  key : UInt64,
  overlapped : UInt64,
) -> CompletionPacket {
  { bytes, key, overlapped, }
}

///|
/// Adopt an existing completion-port handle (takes ownership).
pub fn IoCompletionPort::from_owned(
  handle : @Win32Runtime.OwnedHandle,
) -> IoCompletionPort {
  { handle, }
}

///|
const IOCP_INVALID_HANDLE_VALUE : UInt64 = 0xFFFF_FFFF_FFFF_FFFFUL

///|
/// `WAIT_TIMEOUT` (258): `GetQueuedCompletionStatus` timed out with no packet.
const IOCP_WAIT_TIMEOUT : UInt32 = 258U

///|
/// Raise `Win32ErrorCode(code)` (`Win32Failure` is read-only outside Win32Runtime).
fn[T] iocp_fail(code : UInt32) -> T raise @Win32Runtime.Win32Failure {
  @Win32Runtime.set_last_error(code)
  @Win32Runtime.check_win32_bool(0)
  abort("unreachable")
}

///|
/// `ERROR_NOT_SUPPORTED`: non-Windows stubs raise this.
#cfg(not(platform="windows"))
const IOCP_ERROR_NOT_SUPPORTED : UInt32 = 50U

///|
/// Create a new (unassociated) completion port.
/// `concurrency == 0` lets the system use one thread per processor.
#cfg(platform="windows")
pub fn IoCompletionPort::new(
  concurrency : UInt32,
) -> IoCompletionPort raise @Win32Runtime.Win32Failure {
  let h = create_io_completion_port_sys(
    IOCP_INVALID_HANDLE_VALUE,
    0UL,
    0UL,
    concurrency,
  )
  IoCompletionPort::from_owned(@Win32Runtime.OwnedHandle::from_raw_checked(h))
}

///|
#cfg(not(platform="windows"))
pub fn IoCompletionPort::new(
  concurrency : UInt32,
) -> IoCompletionPort raise @Win32Runtime.Win32Failure {
  ignore(concurrency)
  ignore(IOCP_INVALID_HANDLE_VALUE)
  ignore(IOCP_WAIT_TIMEOUT)
  iocp_fail(IOCP_ERROR_NOT_SUPPORTED)
}

///|
/// Raw port `HANDLE` (`0UL` after `close()`).
pub fn IoCompletionPort::raw(self : IoCompletionPort) -> UInt64 {
  self.handle.raw()
}

///|
/// Associate `handle` (opened with `FILE_FLAG_OVERLAPPED`) with this port;
/// completions for it are reported with `key`. The port does not take
/// ownership of `handle`.
#cfg(platform="windows")
pub fn IoCompletionPort::associate(
  self : IoCompletionPort,
  handle : UInt64,
  key : UInt64,
) -> Unit raise @Win32Runtime.Win32Failure {
  defer @Win32Runtime.keep_alive_handle(self.handle)
  let r = create_io_completion_port_sys(handle, self.handle.raw(), key, 0U)
  if r == 0UL {
    iocp_fail(@Win32Runtime.get_last_error())
  }
}

///|
#cfg(not(platform="windows"))
pub fn IoCompletionPort::associate(
  self : IoCompletionPort,
  handle : UInt64,
  key : UInt64,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(self)
  ignore(handle)
  ignore(key)
  iocp_fail(IOCP_ERROR_NOT_SUPPORTED)
}

///|
/// Post a user packet (`PostQueuedCompletionStatus`). `overlapped_ptr` is an
/// opaque address handed back verbatim by `get` (pass `0UL` for none); the
/// kernel never dereferences it for posted packets.
#cfg(platform="windows")
pub fn IoCompletionPort::post(
  self : IoCompletionPort,
  bytes : UInt32,
  key : UInt64,
  overlapped_ptr : UInt64,
) -> Unit raise @Win32Runtime.Win32Failure {
  defer @Win32Runtime.keep_alive_handle(self.handle)
  @Win32Runtime.check_win32_bool(
    post_queued_completion_status_sys(
      self.handle.raw(),
      bytes,
      key,
      overlapped_ptr,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn IoCompletionPort::post(
  self : IoCompletionPort,
  bytes : UInt32,
  key : UInt64,
  overlapped_ptr : UInt64,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(self)
  ignore(bytes)
  ignore(key)
  ignore(overlapped_ptr)
  iocp_fail(IOCP_ERROR_NOT_SUPPORTED)
}

///|
/// Dequeue one packet, waiting up to `timeout_ms` (`0xFFFFFFFF` = INFINITE).
/// Returns `None` on timeout (`WAIT_TIMEOUT` / 258). A dequeued packet for a
/// failed I/O, or any other failure, raises `Win32ErrorCode`.
#cfg(platform="windows")
pub fn IoCompletionPort::get(
  self : IoCompletionPort,
  timeout_ms : UInt32,
) -> CompletionPacket? raise @Win32Runtime.Win32Failure {
  defer @Win32Runtime.keep_alive_handle(self.handle)
  let n = Bytes::make(4, b'\x00')
  let key = Bytes::make(8, b'\x00')
  let ov = Bytes::make(8, b'\x00')
  let ok = get_queued_completion_status_sys(
    self.handle.raw(),
    n,
    key,
    ov,
    timeout_ms,
  )
  if ok == 0 {
    let err = @Win32Runtime.get_last_error()
    if err == IOCP_WAIT_TIMEOUT && @Win32Runtime.read_u64_le(ov, 0) == 0UL {
      return None
    }
    iocp_fail(err)
  }
  Some(
    CompletionPacket::new(
      @Win32Runtime.read_u32_le(n, 0),
      @Win32Runtime.read_u64_le(key, 0),
      @Win32Runtime.read_u64_le(ov, 0),
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn IoCompletionPort::get(
  self : IoCompletionPort,
  timeout_ms : UInt32,
) -> CompletionPacket? raise @Win32Runtime.Win32Failure {
  ignore(self)
  ignore(timeout_ms)
  iocp_fail(IOCP_ERROR_NOT_SUPPORTED)
}

///|
/// Close the port handle. Idempotent.
pub fn IoCompletionPort::close(
  self : IoCompletionPort,
) -> Unit raise @Win32Runtime.Win32Failure {
  match self.handle.close() {
    Ok(_) => ()
    Err(code) => iocp_fail(code)
  }
}
