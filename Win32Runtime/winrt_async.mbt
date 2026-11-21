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
) -> Int = "win32_winrt_handler_wait"

///|
extern "C" fn winrt_async_live_handlers_ffi() -> Int64 = "win32_winrt_live_handlers"

///|
/// `Sleep(ms)` with the GIL released (polling waits).
extern "C" fn sleep_ms_gil_released(ms : UInt) -> Unit = "win32_winrt_sleep_gil_released"

///|
/// Sleep `ms` milliseconds with the GIL released, so completion callbacks
/// (`AsyncOperation::on_completed`, WinRT events) can run meanwhile on their
/// threads. Use it to park the home thread while waiting for a callback.
pub fn sleep_gil_released(ms : UInt) -> Unit {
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
pub fn AsyncStatus::from_int(v : Int) -> AsyncStatus? {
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
pub fn AsyncStatus::to_int(self : AsyncStatus) -> Int {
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
pub impl Show for AsyncStatus with output(self, logger) {
  logger.write_string(self.name())
}

///|
pub extend AsyncStatus with Show::{output, to_string}

///|
/// `HRESULT_FROM_WIN32(ERROR_TIMEOUT)`, raised when `wait` times out.
pub const E_ASYNC_TIMEOUT : Int = 0x800705B4

///|
/// `HRESULT_FROM_WIN32(ERROR_CANCELLED)`, raised for a canceled operation.
pub const E_ASYNC_CANCELED : Int = 0x800704C7

///|
/// `E_ILLEGAL_DELEGATE_ASSIGNMENT`: a completion handler is already attached.
pub const E_ILLEGAL_DELEGATE_ASSIGNMENT : Int = 0x80000018

///|
/// `INFINITE` wait (the default `timeout_ms`).
pub const ASYNC_WAIT_INFINITE : UInt = 0xFFFFFFFFU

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
  priv completed_slot : Int
  priv results_slot : Int
  priv result_size : Int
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
  completed_slot~ : Int,
  results_slot~ : Int,
  result_size~ : Int,
  decode : (FixedArray[Byte]) -> T raise Win32Failure,
) -> AsyncOperation[T] {
  {
    ptr,
    handler_iid,
    completed_slot,
    results_slot,
    result_size,
    decode,
    completion: { val: None },
    callback: { val: None },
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
fn[T] AsyncOperation::info(self : AsyncOperation[T]) -> ComPtr raise Win32Failure {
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
    None => raise_hresult((0x80004005U).reinterpret_as_int())
  }
}

///|
/// `IAsyncInfo::get_Id`.
pub fn[T] AsyncOperation::id(self : AsyncOperation[T]) -> UInt raise Win32Failure {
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
) -> Int raise Win32Failure {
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
pub fn[T] AsyncOperation::cancel(self : AsyncOperation[T]) -> Unit raise Win32Failure {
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
      raise_hresult(if code < 0 { code } else { (0x80004005U).reinterpret_as_int() })
    }
    Started => raise_hresult((0x8000000EU).reinterpret_as_int()) // E_ILLEGAL_METHOD_CALL
  }
}

///|
fn[T] AsyncOperation::timed_out(self : AsyncOperation[T]) -> T raise Win32Failure {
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
  timeout_ms? : UInt = ASYNC_WAIT_INFINITE,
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
  let r = winrt_async_handler_wait_ffi(h.raw(), timeout_ms)
  keep_alive_com(h)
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
  check_hresult(self.ptr.call1(self.completed_slot, h.raw()))
  self.completion.val = Some(h)
  h
}

///|
/// `wait` by polling `IAsyncInfo::get_Status` with GIL-releasing sleeps (1 ms
/// doubling to 16 ms); no completion handler is attached.
pub fn[T] AsyncOperation::wait_poll(
  self : AsyncOperation[T],
  timeout_ms? : UInt = ASYNC_WAIT_INFINITE,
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
      Some(st) => try Ok(me.finish(st)) catch { e => Err(e) }
      None => Err(HResultError((0x80004005U).reinterpret_as_int()))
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