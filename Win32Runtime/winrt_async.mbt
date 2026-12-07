///|
/// Typed WinRT async: `IAsyncAction`, `IAsyncActionWithProgress<P>`,
/// `IAsyncOperation<T>` and `IAsyncOperationWithProgress<T, P>` projected as
/// `AsyncOperation[T]` (`T = Unit` for actions). Generated WinRT methods
/// return it directly; consume it with
///
/// - `wait(timeout_ms?)`: block (GIL released) on a native completion handler
///   and return the typed result, raising `Win32Failure` on failure;
/// - `on_completed(callback)`: run a MoonBit closure with the typed
///   `Result` once the operation finishes (a `WinRtDelegate`, so it runs under
///   the GIL on the home thread's next GIL-releasing call when completion
///   happens on a WinRT thread);
/// - `status()` / `cancel()` / `release()`.
///
/// Errors: `Error` raises `HResultError(IAsyncInfo::ErrorCode)` (its `Show`
/// adds the system message), `Canceled` raises `HResultError(E_ASYNC_CANCELED)`,
/// a timed-out `wait` cancels the operation and raises
/// `HResultError(E_ASYNC_TIMEOUT)`.

///|
#borrow(iid16)
extern "C" fn winrt_async_handler_new_ffi(iid16 : Bytes) -> UInt64 = "win32_winrt_handler_new"

///|
extern "C" fn winrt_async_handler_wait_ffi(
  raw : UInt64,
  timeout_ms : UInt32,
) -> Int32 = "win32_winrt_handler_wait"

///|
extern "C" fn winrt_async_live_handlers_ffi() -> Int64 = "win32_winrt_live_handlers"

///|
#borrow(iid16)
extern "C" fn winrt_progress_handler_new_ffi(iid16 : Bytes) -> UInt64 = "win32_winrt_progress_handler_new"

///|
extern "C" fn winrt_progress_seq_ffi(raw : UInt64) -> Int32 = "win32_winrt_progress_seq"

///|
extern "C" fn winrt_progress_value_ffi(raw : UInt64) -> UInt64 = "win32_winrt_progress_value"

///|
type AsyncWakerHandle

///|
#borrow(waker)
extern "C" fn winrt_handler_set_waker_obj_ffi(
  raw : UInt64,
  waker : AsyncWakerHandle,
) -> Int32 = "win32_winrt_handler_set_waker_obj"

///|
#borrow(read_fd_out8)
extern "C" fn winrt_waker_obj_new_ffi(
  read_fd_out8 : FixedArray[Byte],
) -> AsyncWakerHandle = "win32_winrt_waker_obj_new"

///|
#borrow(w)
extern "C" fn winrt_waker_obj_is_valid_ffi(w : AsyncWakerHandle) -> Int32 = "win32_winrt_waker_obj_is_valid"

///|
extern "C" fn winrt_close_fd_bits_ffi(fd : UInt64) -> Unit = "win32_winrt_close_fd_bits"

///|
#borrow(w)
extern "C" fn winrt_waker_obj_rearm_ffi(w : AsyncWakerHandle) -> Unit = "win32_winrt_waker_obj_rearm"

///|
#borrow(w)
extern "C" fn winrt_waker_obj_signal_ffi(w : AsyncWakerHandle) -> Unit = "win32_winrt_waker_obj_signal"

///|
#borrow(w)
extern "C" fn winrt_waker_obj_close_ffi(w : AsyncWakerHandle) -> Unit = "win32_winrt_waker_obj_close"

///|
extern "C" fn winrt_live_wakers_ffi() -> Int64 = "win32_winrt_live_wakers"

///|
/// `Sleep(ms)` with the GIL released (polling waits).
extern "C" fn sleep_ms_gil_released(ms : UInt32) -> Unit = "win32_winrt_sleep_gil_released"

///|
/// Sleep `ms` milliseconds with the GIL released, so completion callbacks
/// (`AsyncOperation::on_completed`, WinRT events) can run meanwhile on their
/// threads. Use it to park the home thread while waiting for a callback.
pub fn sleep_gil_released(ms : UInt32) -> Unit {
  sleep_ms_gil_released(ms)
}

///|
fn rt_guid(s : String) -> Guid {
  match Guid::parse(s) {
    Some(g) => g
    None => abort("bad GUID literal \{s}")
  }
}

///|
/// `Windows.Foundation.AsyncStatus`.
#derive(Eq, Hash, Debug)
pub(all) enum AsyncStatus {
  Started
  Completed
  Canceled
  Error
}

///|
pub extend AsyncStatus with Eq::{equal, not_equal}

///|
pub extend AsyncStatus with Hash::{hash_combine, hash}

///|
pub extend AsyncStatus with @debug.Debug::{to_repr}

///|
/// From the ABI value (`0` Started, `1` Completed, `2` Canceled, `3` Error).
pub fn AsyncStatus::from_int(v : Int32) -> AsyncStatus? {
  match v {
    0 => Some(Started)
    1 => Some(Completed)
    2 => Some(Canceled)
    3 => Some(Error)
    _ => None
  }
}

///|
/// The ABI value.
pub fn AsyncStatus::to_int(self : AsyncStatus) -> Int32 {
  match self {
    Started => 0
    Completed => 1
    Canceled => 2
    Error => 3
  }
}

///|
/// The WinRT member name.
pub fn AsyncStatus::name(self : AsyncStatus) -> String {
  match self {
    Started => "Started"
    Completed => "Completed"
    Canceled => "Canceled"
    Error => "Error"
  }
}

///|
pub impl Show for AsyncStatus with fn output(self, logger) {
  logger.write_string(self.name())
}

///|
pub extend AsyncStatus with Show::{output, to_string}

///|
/// `HRESULT_FROM_WIN32(ERROR_TIMEOUT)`, raised when `wait` times out.
pub const E_ASYNC_TIMEOUT : Int32 = 0x800705B4

///|
/// `HRESULT_FROM_WIN32(ERROR_CANCELLED)`, raised for a canceled operation.
pub const E_ASYNC_CANCELED : Int32 = 0x800704C7

///|
/// `E_ILLEGAL_DELEGATE_ASSIGNMENT`: a completion handler is already attached.
pub const E_ILLEGAL_DELEGATE_ASSIGNMENT : Int32 = 0x80000018

///|
/// `INFINITE` wait (the default `timeout_ms`).
pub const ASYNC_WAIT_INFINITE : UInt32 = 0xFFFFFFFFU

///|
/// `IAsyncInfo` {00000036-0000-0000-C000-000000000046}.
fn iid_iasync_info_rt() -> Guid {
  rt_guid("00000036-0000-0000-C000-000000000046")
}

///|
/// An owned WinRT async object with a typed result. See the module doc.
pub struct AsyncOperation[T] {
  priv ptr : ComPtr
  priv handler_iid : Guid
  priv completed_slot : Int32
  priv results_slot : Int32
  priv result_size : Int32
  priv decode : (FixedArray[Byte]) -> T raise Win32Failure
  priv completion : Ref[ComPtr?]
  priv callback : Ref[WinRtDelegate?]
}

///|
/// Wrap an owned async object (generated code). `handler_iid` is the
/// completion delegate IID, `completed_slot` the vtable slot of
/// `put_Completed` (6, or 8 for `*WithProgress`), `results_slot` the slot of
/// `GetResults` (8, or 10), `result_size` the `GetResults` out buffer size
/// (`0` for actions) and `decode` reads the result from that buffer.
pub fn[T] AsyncOperation::new(
  ptr : ComPtr,
  handler_iid~ : Guid,
  completed_slot~ : Int32,
  results_slot~ : Int32,
  result_size~ : Int32,
  decode : (FixedArray[Byte]) -> T raise Win32Failure,
) -> AsyncOperation[T] {
  {
    ptr,
    handler_iid,
    completed_slot,
    results_slot,
    result_size,
    decode,
    completion: { val: None, },
    callback: { val: None, },
  }
}

///|
/// `AsyncActionCompletedHandler` {a4ed5c81-76c9-40bd-8be6-b1d90fb20ae7}.
pub fn iid_async_action_completed_handler_rt() -> Guid {
  rt_guid("a4ed5c81-76c9-40bd-8be6-b1d90fb20ae7")
}

///|
/// Adopt an owned `IAsyncAction` pointer (e.g. returned by a non-projected
/// API) as `AsyncOperation[Unit]`.
pub fn async_action_from_com(ptr : ComPtr) -> AsyncOperation[Unit] {
  AsyncOperation::new(
    ptr,
    handler_iid=iid_async_action_completed_handler_rt(),
    completed_slot=6,
    results_slot=8,
    result_size=0,
    fn(_) { () },
  )
}

///|
/// The underlying COM pointer (owned by this `AsyncOperation`).
pub fn[T] AsyncOperation::as_com(self : AsyncOperation[T]) -> ComPtr {
  self.ptr
}

///|
fn[T] AsyncOperation::info(
  self : AsyncOperation[T],
) -> ComPtr raise Win32Failure {
  self.ptr.query_interface(iid_iasync_info_rt())
}

///|
/// `IAsyncInfo::get_Status`.
pub fn[T] AsyncOperation::status(
  self : AsyncOperation[T],
) -> AsyncStatus raise Win32Failure {
  let info = self.info()
  defer ignore(info.release())
  let out = FixedArray::make(8, b'\x00')
  check_hresult(info.call1(7, fixed_bytes_ptr(out)))
  match AsyncStatus::from_int(read_i32_le_fixed(out, 0)) {
    Some(s) => s
    None => raise_hresult(0x80004005U.reinterpret_as_int())
  }
}

///|
/// `IAsyncInfo::get_Id`.
pub fn[T] AsyncOperation::id(
  self : AsyncOperation[T],
) -> UInt32 raise Win32Failure {
  let info = self.info()
  defer ignore(info.release())
  let out = FixedArray::make(8, b'\x00')
  check_hresult(info.call1(6, fixed_bytes_ptr(out)))
  read_u32_le_fixed(out, 0)
}

///|
/// `IAsyncInfo::get_ErrorCode` (`S_OK` unless the status is `Error`).
pub fn[T] AsyncOperation::error_code(
  self : AsyncOperation[T],
) -> Int32 raise Win32Failure {
  let info = self.info()
  defer ignore(info.release())
  let out = FixedArray::make(8, b'\x00')
  check_hresult(info.call1(8, fixed_bytes_ptr(out)))
  read_i32_le_fixed(out, 0)
}

///|
/// `IAsyncInfo::Cancel` (asynchronous: the operation finishes as `Canceled`, or
/// still `Completed` if it was already done; a pending `wait` or
/// `on_completed` callback observes that final status).
pub fn[T] AsyncOperation::cancel(
  self : AsyncOperation[T],
) -> Unit raise Win32Failure {
  let info = self.info()
  defer ignore(info.release())
  check_hresult(info.call0(9))
}

///|
/// `GetResults`: the typed result of a `Completed` operation (raises the
/// operation's failure otherwise).
pub fn[T] AsyncOperation::get_results(
  self : AsyncOperation[T],
) -> T raise Win32Failure {
  if self.result_size == 0 {
    check_hresult(self.ptr.call0(self.results_slot))
    return (self.decode)(FixedArray::make(0, b'\x00'))
  }
  let n = if self.result_size < 8 { 8 } else { self.result_size }
  let out = FixedArray::make(n, b'\x00')
  check_hresult(self.ptr.call1(self.results_slot, fixed_bytes_ptr(out)))
  (self.decode)(out)
}

///|
/// Map a terminal status to the typed result / a raised failure.
fn[T] AsyncOperation::finish(
  self : AsyncOperation[T],
  status : AsyncStatus,
) -> T raise Win32Failure {
  match status {
    Completed => self.get_results()
    Canceled => raise_hresult(E_ASYNC_CANCELED)
    Error => {
      let code = self.error_code()
      raise_hresult(
        if code < 0 {
          code
        } else {
          0x80004005U.reinterpret_as_int()
        },
      )
    }
    Started => raise_hresult(0x8000000EU.reinterpret_as_int()) // E_ILLEGAL_METHOD_CALL
  }
}

///|
fn[T] AsyncOperation::timed_out(
  self : AsyncOperation[T],
) -> T raise Win32Failure {
  self.cancel() catch {
    _ => () // best effort
  }
  raise_hresult(E_ASYNC_TIMEOUT)
}

///|
/// Block until the operation finishes (GIL released) and return its result.
/// Uses a native completion handler, or `IAsyncInfo` polling when
/// `on_completed` already owns the completion slot (the callback then runs
/// during the wait). Raises `HResultError(ErrorCode)` on `Error`,
/// `HResultError(E_ASYNC_CANCELED)` on `Canceled`; after `timeout_ms` it
/// cancels the operation and raises `HResultError(E_ASYNC_TIMEOUT)`. Calling it
/// again after completion returns the result again.
pub fn[T] AsyncOperation::wait(
  self : AsyncOperation[T],
  timeout_ms~ : UInt32 = ASYNC_WAIT_INFINITE,
) -> T raise Win32Failure {
  let st = self.status()
  if st != Started {
    return self.finish(st)
  }
  if self.callback.val is Some(_) {
    return self.wait_poll(timeout_ms~)
  }
  let h = match self.completion.val {
    Some(h) => h
    None => self.attach_completion()
  }
  defer keep_alive_com(h)
  let r = winrt_async_handler_wait_ffi(h.raw(), timeout_ms)
  if r == -2 {
    raise_win32_error(get_last_error())
  }
  if r == -1 {
    return self.timed_out()
  }
  // get_Status is authoritative once the handler has fired.
  self.finish(self.status())
}

///|
/// Attach a native completion handler (`put_Completed`); the operation holds
/// its own reference, ours is dropped by `release()`.
fn[T] AsyncOperation::attach_completion(
  self : AsyncOperation[T],
) -> ComPtr raise Win32Failure {
  let raw = winrt_async_handler_new_ffi(self.handler_iid.to_bytes())
  guard ComPtr::from_raw(raw) is Some(h) else {
    raise_win32_error(get_last_error())
  }
  errdefer ignore(h.release())
  defer keep_alive_com(h)
  check_hresult(self.ptr.call1(self.completed_slot, h.raw()))
  self.completion.val = Some(h)
  h
}

///|
/// The typed result if the operation has finished (raising like `wait` for
/// `Error` / `Canceled`), `None` while it is still running. Never blocks.
pub fn[T] AsyncOperation::poll_result(
  self : AsyncOperation[T],
) -> T? raise Win32Failure {
  let st = self.status()
  if st == Started {
    None
  } else {
    Some(self.finish(st))
  }
}

///|
/// Signal `waker` (from the completing thread, without the GIL) when the
/// operation finishes, at once if it already has. Used by `@Win32Async` to
/// resume a `moonbitlang/core/async` task; at most one waker per operation.
/// Raises `E_ILLEGAL_DELEGATE_ASSIGNMENT` after `on_completed` or a second
/// waker.
pub fn[T] AsyncOperation::attach_waker(
  self : AsyncOperation[T],
  waker : AsyncWaker,
) -> Unit raise Win32Failure {
  if self.callback.val is Some(_) {
    raise_hresult(E_ILLEGAL_DELEGATE_ASSIGNMENT)
  }
  let h = match self.completion.val {
    Some(h) => h
    None => self.attach_completion()
  }
  defer keep_alive_com(h)
  if winrt_handler_set_waker_obj_ffi(h.raw(), waker.handle) == 0 {
    raise_hresult(E_ILLEGAL_DELEGATE_ASSIGNMENT)
  }
}

///|
/// `wait` by polling `IAsyncInfo::get_Status` with GIL-releasing sleeps (1 ms
/// doubling to 16 ms); no completion handler is attached.
pub fn[T] AsyncOperation::wait_poll(
  self : AsyncOperation[T],
  timeout_ms~ : UInt32 = ASYNC_WAIT_INFINITE,
) -> T raise Win32Failure {
  let mut waited = 0U
  let mut step = 1U
  while true {
    let st = self.status()
    if st != Started {
      return self.finish(st)
    }
    if timeout_ms != ASYNC_WAIT_INFINITE && waited >= timeout_ms {
      return self.timed_out()
    }
    sleep_ms_gil_released(step)
    waited = waited + step
    if step < 16U {
      step = step * 2U
    }
  }
  self.finish(self.status())
}

///|
/// Run `callback` with the typed result once the operation finishes (once).
/// The completion delegate is a `WinRtDelegate` (GIL source): when the
/// operation completes on a WinRT thread the callback runs on the next
/// GIL-releasing call of the home thread (`wait`, `@Synchapi.sleep_ms`, a
/// message loop, ...); an already finished operation runs it immediately.
/// The delegate is closed right before the callback runs, and by `release()`
/// if the operation never completes. Raises `E_ILLEGAL_DELEGATE_ASSIGNMENT`
/// when a handler is already attached (a previous `wait` or `on_completed`).
pub fn[T] AsyncOperation::on_completed(
  self : AsyncOperation[T],
  callback : (Result[T, Win32Failure]) -> Unit,
) -> Unit raise Win32Failure {
  if self.callback.val is Some(_) || self.completion.val is Some(_) {
    raise_hresult(E_ILLEGAL_DELEGATE_ASSIGNMENT)
  }
  let me = self
  let d = WinRtDelegate::new(self.handler_iid, fn(_op, status) {
    let r : Result[T, Win32Failure] = match
      AsyncStatus::from_int((status & 0xFFFFFFFFUL).to_int()) {
      Some(st) => Ok(me.finish(st)) catch { e => Err(e) }
      None => Err(HResultError(0x80004005U.reinterpret_as_int()))
    }
    match me.callback.val {
      Some(d) => d.close()
      None => ()
    }
    callback(r)
    0
  })
  self.callback.val = Some(d)
  errdefer {
    d.close()
    self.callback.val = None
  }
  defer keep_alive_com(d.com())
  check_hresult(self.ptr.call1(self.completed_slot, d.com().raw()))
}

///|
/// Release the async object: drops a pending `on_completed` callback (it will
/// not run), the completion handler reference and the COM pointer.
/// Idempotent. Release does not cancel; call `cancel()` first to stop work.
pub fn[T] AsyncOperation::release(self : AsyncOperation[T]) -> Unit {
  match self.callback.val {
    Some(d) => d.close()
    None => ()
  }
  match self.completion.val {
    Some(h) => {
      ignore(h.release())
      self.completion.val = None
    }
    None => ()
  }
  ignore(self.ptr.release())
}

///|
/// Native completion handlers still alive (leak checks).
pub fn live_winrt_async_handlers() -> Int64 {
  winrt_async_live_handlers_ffi()
}

///|
/// Wakes a `moonbitlang/core/async` task from any thread without the GIL: it
/// owns the write end of a private OS pipe and writes one byte when a native
/// completion / progress handler fires; the task reads the other end through
/// `@raw_fd.RawFdStream`. Signals coalesce until `rearm`; `close` closes the
/// write end (a blocked reader sees EOF; late signals are dropped). Built by
/// `@Win32Async`; exposed so other bridges can reuse it.
pub struct AsyncWaker {
  priv handle : AsyncWakerHandle
  priv closed : Ref[Bool]
}

///|
/// A new waker and the raw bits of its pipe's read end (a POSIX fd set
/// nonblocking, or a Windows `HANDLE`), which the caller owns: hand it to
/// `@raw_fd.RawFdStream` or close it with `close_fd_bits`.
pub fn AsyncWaker::new() -> (AsyncWaker, UInt64) raise Win32Failure {
  let out = FixedArray::make(8, b'\x00')
  let handle = winrt_waker_obj_new_ffi(out)
  if winrt_waker_obj_is_valid_ffi(handle) == 0 {
    raise_win32_error(get_last_error())
  }
  ({ handle, closed: { val: false, }, }, read_u64_le_fixed(out, 0))
}

///|
/// Close a raw descriptor from `AsyncWaker::new` that was never handed over.
pub fn close_fd_bits(fd : UInt64) -> Unit {
  winrt_close_fd_bits_ffi(fd)
}

///|
/// The reader consumed the wake byte: let the next signal write again.
pub fn AsyncWaker::rearm(self : AsyncWaker) -> Unit {
  if !self.closed.val {
    winrt_waker_obj_rearm_ffi(self.handle)
  }
}

///|
/// Signal the waker (safe to call when closed: becomes a no-op).
pub fn AsyncWaker::signal(self : AsyncWaker) -> Unit {
  if !self.closed.val {
    winrt_waker_obj_signal_ffi(self.handle)
  }
}

///|
/// Stop writing and drop this reference (handlers holding the waker keep it
/// alive but silent). Idempotent.
pub fn AsyncWaker::close(self : AsyncWaker) -> Unit {
  if !self.closed.val {
    self.closed.val = true
    winrt_waker_obj_close_ffi(self.handle)
  }
}

///|
/// Live wakers (leak checks).
pub fn live_winrt_async_wakers() -> Int64 {
  winrt_live_wakers_ffi()
}

///|
/// `IAsyncOperationWithProgress<T, P>` / `IAsyncActionWithProgress<P>`: an
/// `AsyncOperation[T]` plus progress reports of type `P` (integer `P` of at
/// most 8 bytes: `UInt`, `UInt64`, `Int`, `Int64`). `put_Progress` is slot 6,
/// `put_Completed` 8, `GetResults` 10.
pub struct AsyncOperationWithProgress[T, P] {
  priv op : AsyncOperation[T]
  priv progress_iid : Guid
  priv decode_progress : (UInt64) -> P
  priv progress : Ref[WinRtDelegate?]
  priv probe : Ref[ComPtr?]
}

///|
/// Adopt `ptr` (an owned `*WithProgress` object). `progress_iid` is the
/// `AsyncOperationProgressHandler<T, P>` / `AsyncActionProgressHandler<P>`
/// IID; `decode_progress` turns the raw 64-bit argument into `P`.
pub fn[T, P] AsyncOperationWithProgress::new(
  ptr : ComPtr,
  handler_iid~ : Guid,
  progress_iid~ : Guid,
  result_size~ : Int32,
  decode : (FixedArray[Byte]) -> T raise Win32Failure,
  decode_progress : (UInt64) -> P,
) -> AsyncOperationWithProgress[T, P] {
  {
    op: AsyncOperation::new(
      ptr,
      handler_iid~,
      completed_slot=8,
      results_slot=10,
      result_size~,
      decode,
    ),
    progress_iid,
    decode_progress,
    progress: { val: None, },
    probe: { val: None, },
  }
}

///|
/// Adopt `ptr` (`IAsyncOperationWithProgress<T, P>`) whose progress type `P`
/// is a struct (e.g. `HttpProgress` > 8 bytes). On x64 WinRT ABI, `Invoke`
/// receives `P` by pointer when `progress_size > 8` or in the 64-bit register
/// when `progress_size <= 8`; `decode_progress` always receives a `Bytes` view
/// of size `progress_size`.
pub fn[T, P] AsyncOperationWithProgress::new_struct_progress(
  ptr : ComPtr,
  handler_iid~ : Guid,
  progress_iid~ : Guid,
  result_size~ : Int32,
  progress_size~ : Int32,
  decode : (FixedArray[Byte]) -> T raise Win32Failure,
  decode_progress : (Bytes) -> P,
) -> AsyncOperationWithProgress[T, P] {
  AsyncOperationWithProgress::new(
    ptr,
    handler_iid~,
    progress_iid~,
    result_size~,
    decode,
    fn(raw) {
      let sz = if progress_size < 0 { 0 } else { progress_size }
      if sz == 0 {
        decode_progress(Bytes::make(0, b'\x00'))
      } else if sz > 8 {
        if raw == 0UL {
          decode_progress(Bytes::make(sz, b'\x00'))
        } else {
          decode_progress(ptr_read_bytes(raw, sz))
        }
      } else {
        let buf = FixedArray::make(8, b'\x00')
        write_u64_le(buf, 0, raw)
        let res = Bytes::from_array(buf[:sz])
        keep_alive_fixed(buf)
        decode_progress(res)
      }
    },
  )
}

///|
/// The underlying operation (shares ownership; `release` either one once).
pub fn[T, P] AsyncOperationWithProgress::operation(
  self : AsyncOperationWithProgress[T, P],
) -> AsyncOperation[T] {
  self.op
}

///|
pub fn[T, P] AsyncOperationWithProgress::as_com(
  self : AsyncOperationWithProgress[T, P],
) -> ComPtr {
  self.op.as_com()
}

///|
pub fn[T, P] AsyncOperationWithProgress::status(
  self : AsyncOperationWithProgress[T, P],
) -> AsyncStatus raise Win32Failure {
  self.op.status()
}

///|
pub fn[T, P] AsyncOperationWithProgress::cancel(
  self : AsyncOperationWithProgress[T, P],
) -> Unit raise Win32Failure {
  self.op.cancel()
}

///|
pub fn[T, P] AsyncOperationWithProgress::wait(
  self : AsyncOperationWithProgress[T, P],
  timeout_ms~ : UInt32 = ASYNC_WAIT_INFINITE,
) -> T raise Win32Failure {
  self.op.wait(timeout_ms~)
}

///|
pub fn[T, P] AsyncOperationWithProgress::wait_poll(
  self : AsyncOperationWithProgress[T, P],
  timeout_ms~ : UInt32 = ASYNC_WAIT_INFINITE,
) -> T raise Win32Failure {
  self.op.wait_poll(timeout_ms~)
}

///|
pub fn[T, P] AsyncOperationWithProgress::on_completed(
  self : AsyncOperationWithProgress[T, P],
  callback : (Result[T, Win32Failure]) -> Unit,
) -> Unit raise Win32Failure {
  self.op.on_completed(callback)
}

///|
/// Run `callback` for each progress report (a `WinRtDelegate`: under the GIL
/// on the reporting thread, so the home thread must be in a GIL-releasing call
/// such as `wait`). One progress consumer per operation: raises
/// `E_ILLEGAL_DELEGATE_ASSIGNMENT` when one is attached.
pub fn[T, P] AsyncOperationWithProgress::on_progress(
  self : AsyncOperationWithProgress[T, P],
  callback : (P) -> Unit,
) -> Unit raise Win32Failure {
  if self.progress.val is Some(_) || self.probe.val is Some(_) {
    raise_hresult(E_ILLEGAL_DELEGATE_ASSIGNMENT)
  }
  let decode = self.decode_progress
  let d = WinRtDelegate::new(self.progress_iid, fn(_op, value) {
    callback(decode(value))
    0
  })
  self.progress.val = Some(d)
  errdefer {
    d.close()
    self.progress.val = None
  }
  defer keep_alive_com(d.com())
  check_hresult(self.op.as_com().call1(6, d.com().raw()))
}

///|
/// Native (GIL-free) progress handler recording the latest report and
/// signalling `waker`; poll it with the returned probe (`@Win32Async`).
pub fn[T, P] AsyncOperationWithProgress::attach_progress_waker(
  self : AsyncOperationWithProgress[T, P],
  waker : AsyncWaker,
) -> AsyncProgressProbe[P] raise Win32Failure {
  if self.progress.val is Some(_) || self.probe.val is Some(_) {
    raise_hresult(E_ILLEGAL_DELEGATE_ASSIGNMENT)
  }
  let raw = winrt_progress_handler_new_ffi(self.progress_iid.to_bytes())
  guard ComPtr::from_raw(raw) is Some(h) else {
    raise_win32_error(get_last_error())
  }
  errdefer ignore(h.release())
  defer keep_alive_com(h)
  if winrt_handler_set_waker_obj_ffi(raw, waker.handle) == 0 {
    raise_hresult(E_ILLEGAL_DELEGATE_ASSIGNMENT)
  }
  check_hresult(self.op.as_com().call1(6, raw))
  self.probe.val = Some(h)
  { h, decode: self.decode_progress, seen: { val: 0, }, }
}

///|
/// Release the operation, its progress delegate / handler and any pending
/// completion callback. Idempotent.
pub fn[T, P] AsyncOperationWithProgress::release(
  self : AsyncOperationWithProgress[T, P],
) -> Unit {
  match self.progress.val {
    Some(d) => {
      d.close()
      self.progress.val = None
    }
    None => ()
  }
  match self.probe.val {
    Some(h) => {
      ignore(h.release())
      self.probe.val = None
    }
    None => ()
  }
  self.op.release()
}

///|
/// Latest progress report of a native progress handler (see
/// `attach_progress_waker`). Owned by the operation.
pub struct AsyncProgressProbe[P] {
  priv h : ComPtr
  priv decode : (UInt64) -> P
  priv seen : Ref[Int32]
}

///|
/// The latest report if one arrived since the previous `poll` (reports in
/// between are coalesced), else `None`.
pub fn[P] AsyncProgressProbe::poll(self : AsyncProgressProbe[P]) -> P? {
  defer keep_alive_com(self.h)
  let seq = winrt_progress_seq_ffi(self.h.raw())
  if seq == self.seen.val {
    None
  } else {
    self.seen.val = seq
    Some((self.decode)(winrt_progress_value_ffi(self.h.raw())))
  }
}
