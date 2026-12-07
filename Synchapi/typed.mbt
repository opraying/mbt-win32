///|
/// Typed helpers over Synchapi sys bindings.

// GIL-aware waits
// ----------------
// While a `@Win32Runtime.spawn_thread` worker, `@Threadpoolapiset` work item /
// timer, WinRT delegate or `with_threads` scope is live, the main thread holds
// the MoonBit GIL and foreign threads only run MoonBit while it is parked in a
// GIL-releasing call (ownership is given back once the last one closes). The blocking Sys externs
// (`sleep`, `sleep_ex`, `wait_for_single_object(_ex)`,
// `wait_for_multiple_objects(_ex)`) are `[nogil]` in translation-config.toml:
// they bind generated trampolines (`nogil.generated.c`) that release the GIL
// around the kernel wait and preserve `GetLastError`. Every blocking helper in
// this file (`sleep_ms`, `wait`, `wait_owned`, `wait_one`, `wait_any`,
// `wait_all`, `Event::wait`) is built on them. `synch_gil.c` only keeps the
// host (non-Windows) `sleep_ms` fallback.
//
// No `CriticalSection` / mutex wrapper for MoonBit data: MoonBit code is
// already serialized by the GIL, so shared `Ref`s / `Map`s touched from
// workers, thread pool callbacks and the main thread need no extra lock. Only
// guard state across a GIL-releasing call (a wait), where other threads can
// interleave -- use an `Event` (or kernel mutex) for that.

///|
/// Host fallback (synch_gil.c: nanosleep); Windows uses the generated `sleep`.
#cfg(not(platform="windows"))
extern "C" fn synch_sleep_ffi(ms : UInt32) -> Unit = "win32_synch_sleep"

///|
/// `INFINITE` timeout for the wait helpers.
pub const INFINITE_WAIT : UInt32 = 0xFFFFFFFFU

///|
/// `Sleep(ms)` with the GIL released, so spawned threads and thread pool
/// callbacks keep running while the caller sleeps.
#cfg(platform="windows")
pub fn sleep_ms(ms : UInt32) -> Unit {
  sleep(ms)
}

///|
#cfg(not(platform="windows"))
pub fn sleep_ms(ms : UInt32) -> Unit {
  synch_sleep_ffi(ms)
}

///|
/// Outcome of a successful wait (`WAIT_FAILED` raises instead).
#derive(Eq)
pub(all) enum WaitResult {
  /// `WAIT_OBJECT_0 + index` (`wait_all` / `wait_one`: index 0).
  Signaled(Int32)
  /// `WAIT_ABANDONED_0 + index`: owning thread exited holding the mutex.
  Abandoned(Int32)
  /// `WAIT_TIMEOUT`.
  TimedOut
}

///|
pub extend WaitResult with Eq::{equal, not_equal}

///|
pub impl Show for WaitResult with fn output(self, logger) {
  match self {
    Signaled(i) => logger.write_string("Signaled(\{i})")
    Abandoned(i) => logger.write_string("Abandoned(\{i})")
    TimedOut => logger.write_string("TimedOut")
  }
}

///|
pub extend WaitResult with Show::{output, to_string}

///|
#cfg(platform="windows")
fn decode_wait(
  r : UInt32,
  count : Int32,
) -> WaitResult raise @Win32Runtime.Win32Failure {
  let n = count.reinterpret_as_uint()
  if r < n {
    Signaled(r.reinterpret_as_int())
  } else if r >= 0x80U && r < 0x80U + n {
    Abandoned((r - 0x80U).reinterpret_as_int())
  } else if r == 258U {
    TimedOut
  } else if r == 0xFFFFFFFFU {
    @Win32Runtime.raise_win32_error(@Win32Runtime.get_last_error())
  } else {
    // WAIT_IO_COMPLETION or other unexpected codes.
    @Win32Runtime.raise_win32_error(r)
  }
}

///|
/// `WaitForSingleObject` with the GIL released. Raises on `WAIT_FAILED`.
#cfg(platform="windows")
pub fn wait_one(
  h : @Win32Runtime.OwnedHandle,
  timeout_ms : UInt32,
) -> WaitResult raise @Win32Runtime.Win32Failure {
  defer @Win32Runtime.keep_alive_handle(h)
  decode_wait(wait_for_single_object(h.raw(), timeout_ms), 1)
}

///|
#cfg(not(platform="windows"))
pub fn wait_one(
  h : @Win32Runtime.OwnedHandle,
  timeout_ms : UInt32,
) -> WaitResult raise @Win32Runtime.Win32Failure {
  ignore(h)
  ignore(timeout_ms)
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}

///|
#cfg(platform="windows")
fn wait_many(
  handles : ArrayView[@Win32Runtime.OwnedHandle],
  all : Bool,
  timeout_ms : UInt32,
) -> WaitResult raise @Win32Runtime.Win32Failure {
  let n = handles.length()
  if n == 0 || n > 64 {
    @Win32Runtime.raise_win32_error(87U) // ERROR_INVALID_PARAMETER
  }
  // HANDLE[n] as LE bytes; borrowed (pinned) across the GIL-released wait.
  let fa : FixedArray[Byte] = FixedArray::make(n * 8, b'\x00')
  defer (for h in handles {
    @Win32Runtime.keep_alive_handle(h)
  })
  for i, h in handles {
    @Win32Runtime.write_u64_le(fa, i * 8, h.raw())
  }
  let raw = Bytes::makei(n * 8, fn(i) { fa[i] })
  let r = wait_for_multiple_objects(
    n.reinterpret_as_uint(),
    raw,
    if all {
      1
    } else {
      0
    },
    timeout_ms,
  )
  decode_wait(r, n)
}

///|
/// `WaitForMultipleObjects(bWaitAll = FALSE)` with the GIL released:
/// `Signaled(i)` for the lowest signaled index. 1..=64 handles, else raises
/// `ERROR_INVALID_PARAMETER`.
#cfg(platform="windows")
pub fn wait_any(
  handles : ArrayView[@Win32Runtime.OwnedHandle],
  timeout_ms : UInt32,
) -> WaitResult raise @Win32Runtime.Win32Failure {
  wait_many(handles, false, timeout_ms)
}

///|
#cfg(not(platform="windows"))
pub fn wait_any(
  handles : ArrayView[@Win32Runtime.OwnedHandle],
  timeout_ms : UInt32,
) -> WaitResult raise @Win32Runtime.Win32Failure {
  ignore(handles)
  ignore(timeout_ms)
  @Win32Runtime.raise_win32_error(50U)
}

///|
/// `WaitForMultipleObjects(bWaitAll = TRUE)` with the GIL released:
/// `Signaled(0)` once every handle is signaled, or `TimedOut`.
#cfg(platform="windows")
pub fn wait_all(
  handles : ArrayView[@Win32Runtime.OwnedHandle],
  timeout_ms : UInt32,
) -> WaitResult raise @Win32Runtime.Win32Failure {
  wait_many(handles, true, timeout_ms)
}

///|
#cfg(not(platform="windows"))
pub fn wait_all(
  handles : ArrayView[@Win32Runtime.OwnedHandle],
  timeout_ms : UInt32,
) -> WaitResult raise @Win32Runtime.Win32Failure {
  ignore(handles)
  ignore(timeout_ms)
  @Win32Runtime.raise_win32_error(50U)
}

///|
/// Kernel event object (`CreateEventW`), owned via `OwnedHandle`.
/// Close with `close()` (idempotent); the finalizer closes it otherwise.
pub struct Event {
  handle : @Win32Runtime.OwnedHandle
}

///|
/// `CreateEventW(NULL, manual_reset, initial, NULL)`.
#cfg(platform="windows")
pub fn Event::new(
  manual_reset : Bool,
  initial : Bool,
) -> Event raise @Win32Runtime.Win32Failure {
  let h = create_event_w(
    @Win32Runtime.null_ptr(),
    if manual_reset {
      1
    } else {
      0
    },
    if initial {
      1
    } else {
      0
    },
    @Win32Runtime.null_ptr(),
  )
  { handle: @Win32Runtime.OwnedHandle::from_raw_checked(h), }
}

///|
#cfg(not(platform="windows"))
pub fn Event::new(
  manual_reset : Bool,
  initial : Bool,
) -> Event raise @Win32Runtime.Win32Failure {
  ignore(manual_reset)
  ignore(initial)
  // Raises (handle 0 is invalid): no kernel events on the host.
  { handle: @Win32Runtime.OwnedHandle::from_raw_checked(0UL), }
}

///|
/// `SetEvent`.
#cfg(platform="windows")
pub fn Event::set(self : Event) -> Unit raise @Win32Runtime.Win32Failure {
  defer @Win32Runtime.keep_alive_handle(self.handle)
  @Win32Runtime.check_win32_bool(set_event_sys(self.handle.raw()))
}

///|
#cfg(not(platform="windows"))
pub fn Event::set(self : Event) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(self)
  @Win32Runtime.raise_win32_error(50U)
}

///|
/// `ResetEvent`.
#cfg(platform="windows")
pub fn Event::reset(self : Event) -> Unit raise @Win32Runtime.Win32Failure {
  defer @Win32Runtime.keep_alive_handle(self.handle)
  @Win32Runtime.check_win32_bool(reset_event_sys(self.handle.raw()))
}

///|
#cfg(not(platform="windows"))
pub fn Event::reset(self : Event) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(self)
  @Win32Runtime.raise_win32_error(50U)
}

///|
/// Wait (GIL released) until signaled: `true`, or `false` on timeout.
pub fn Event::wait(
  self : Event,
  timeout_ms : UInt32,
) -> Bool raise @Win32Runtime.Win32Failure {
  match wait_one(self.handle, timeout_ms) {
    TimedOut => false
    _ => true
  }
}

///|
/// The underlying handle (still owned by the event).
pub fn Event::handle(self : Event) -> @Win32Runtime.OwnedHandle {
  self.handle
}

///|
/// Close the event handle now. Idempotent.
pub fn Event::close(self : Event) -> Unit {
  ignore(self.handle.close())
}

///|
#cfg(platform="windows")
#deprecated("use `create_event`")
pub fn create_manual_reset_event() -> Result[UInt64, @Win32Runtime.Win32Error] {
  let h = create_event_a(@Win32Runtime.null_ptr(), 1, 0, 0UL)
  @Win32Runtime.result_from_handle(h)
}

///|
#cfg(not(platform="windows"))
#deprecated("use `create_event`")
pub fn create_manual_reset_event() -> Result[UInt64, @Win32Runtime.Win32Error] {
  Ok(0UL)
}

///|
#cfg(platform="windows")
#deprecated("use `set_event`")
pub fn set(h : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(set_event_sys(h))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `set_event`")
pub fn set(h : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `reset_event`")
pub fn reset(h : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(reset_event_sys(h))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `reset_event`")
pub fn reset(h : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h)
  Ok(())
}

///|
/// `WaitForSingleObject` with the GIL released; returns the raw `WAIT_*` code.
#cfg(platform="windows")
pub fn wait(h : UInt64, milliseconds : UInt32) -> UInt32 {
  wait_for_single_object(h, milliseconds)
}

///|
#cfg(not(platform="windows"))
pub fn wait(h : UInt64, milliseconds : UInt32) -> UInt32 {
  ignore(h)
  ignore(milliseconds)
  0
}

///|
#cfg(platform="windows")
#deprecated("use `create_mutex`")
pub fn try_create_mutex_w(
  initial_owner : Bool,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  let h = create_mutex_w(
    @Win32Runtime.null_ptr(),
    if initial_owner {
      1
    } else {
      0
    },
    0UL,
  )
  @Win32Runtime.result_from_handle(h)
}

///|
#cfg(not(platform="windows"))
#deprecated("use `create_mutex`")
pub fn try_create_mutex_w(
  initial_owner : Bool,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(initial_owner)
  Ok(0UL)
}

///|
#cfg(platform="windows")
#deprecated("use `release_mutex`")
pub fn release(h_mutex : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(release_mutex_sys(h_mutex))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `release_mutex`")
pub fn release(h_mutex : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_mutex)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn create_manual_reset_event_owned(
  name : String?,
) -> @Win32Runtime.OwnedHandle raise @Win32Runtime.Win32Failure {
  let h = match name {
    Some(s) =>
      @Win32Runtime.with_wide_cstr(s, fn(ptr) {
        create_event_w(@Win32Runtime.null_ptr(), 1, 0, ptr)
      })
    None =>
      create_event_w(@Win32Runtime.null_ptr(), 1, 0, @Win32Runtime.null_ptr())
  }
  @Win32Runtime.OwnedHandle::from_raw_checked(h)
}

///|
#cfg(not(platform="windows"))
pub fn create_manual_reset_event_owned(
  name : String?,
) -> @Win32Runtime.OwnedHandle raise @Win32Runtime.Win32Failure {
  ignore(name)
  @Win32Runtime.OwnedHandle::from_raw_checked(0UL)
}

///|
#cfg(platform="windows")
pub fn create_auto_reset_event_owned(
  name : String?,
) -> @Win32Runtime.OwnedHandle raise @Win32Runtime.Win32Failure {
  let h = match name {
    Some(s) =>
      @Win32Runtime.with_wide_cstr(s, fn(ptr) {
        create_event_w(@Win32Runtime.null_ptr(), 0, 0, ptr)
      })
    None =>
      create_event_w(@Win32Runtime.null_ptr(), 0, 0, @Win32Runtime.null_ptr())
  }
  @Win32Runtime.OwnedHandle::from_raw_checked(h)
}

///|
#cfg(not(platform="windows"))
pub fn create_auto_reset_event_owned(
  name : String?,
) -> @Win32Runtime.OwnedHandle raise @Win32Runtime.Win32Failure {
  ignore(name)
  @Win32Runtime.OwnedHandle::from_raw_checked(0UL)
}

///|
#cfg(platform="windows")
pub fn create_mutex_owned(
  initial_owner : Bool,
  name : String?,
) -> @Win32Runtime.OwnedHandle raise @Win32Runtime.Win32Failure {
  let owner = if initial_owner { 1 } else { 0 }
  let h = match name {
    Some(s) =>
      @Win32Runtime.with_wide_cstr(s, fn(ptr) {
        create_mutex_w(@Win32Runtime.null_ptr(), owner, ptr)
      })
    None =>
      create_mutex_w(@Win32Runtime.null_ptr(), owner, @Win32Runtime.null_ptr())
  }
  @Win32Runtime.OwnedHandle::from_raw_checked(h)
}

///|
#cfg(not(platform="windows"))
pub fn create_mutex_owned(
  initial_owner : Bool,
  name : String?,
) -> @Win32Runtime.OwnedHandle raise @Win32Runtime.Win32Failure {
  ignore(initial_owner)
  ignore(name)
  @Win32Runtime.OwnedHandle::from_raw_checked(0UL)
}

///|
pub fn wait_owned(
  h : @Win32Runtime.OwnedHandle,
  milliseconds : UInt32,
) -> UInt32 {
  defer @Win32Runtime.keep_alive_handle(h)
  wait(h.raw(), milliseconds)
}
