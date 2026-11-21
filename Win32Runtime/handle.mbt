///|
/// RAII Win32 `HANDLE` wrapper backed by a MoonBit external object finalizer
/// (mirrors objc2 `CFRetained[T]` and jni `JObject`).
///
/// On Windows, dropping an unclosed `OwnedHandle` calls `CloseHandle` via the
/// C finalizer. Call `close()` for deterministic cleanup (idempotent) or
/// `take()` to transfer ownership of the raw `HANDLE` out without closing.

///|
#external
pub type OwnedHandle

///|
extern "C" fn win32_handle_wrap_ffi(raw : UInt64) -> OwnedHandle = "win32_handle_wrap"

///|
#borrow(h)
extern "C" fn win32_handle_raw_ffi(h : OwnedHandle) -> UInt64 = "win32_handle_raw"

///|
#borrow(h)
extern "C" fn win32_handle_is_valid_ffi(h : OwnedHandle) -> Int32 = "win32_handle_is_valid"

///|
#borrow(h)
extern "C" fn win32_handle_close_ffi(h : OwnedHandle) -> Int32 = "win32_handle_close"

///|
#borrow(h)
extern "C" fn win32_handle_take_ffi(h : OwnedHandle) -> UInt64 = "win32_handle_take"

///|
extern "C" fn win32_live_handles_ffi() -> Int64 = "win32_live_handles"

///|
/// Wrap a raw Win32 `HANDLE` (`UInt64`). Returns `None` if `raw` is `0` or
/// `@Foundation.INVALID_HANDLE_VALUE` (`0xFFFFFFFFFFFFFFFF`).
pub fn OwnedHandle::from_raw(raw : UInt64) -> OwnedHandle? {
  if raw == 0UL || raw == @Foundation.INVALID_HANDLE_VALUE {
    None
  } else {
    Some(win32_handle_wrap_ffi(raw))
  }
}

///|
/// Wrap a raw Win32 `HANDLE`, raising `Win32Failure::Win32ErrorCode(get_last_error())`
/// if `raw` is `0` or `@Foundation.INVALID_HANDLE_VALUE`.
pub fn OwnedHandle::from_raw_checked(
  raw : UInt64,
) -> OwnedHandle raise Win32Failure {
  let valid = check_win32_handle(raw)
  win32_handle_wrap_ffi(valid)
}

///|
/// Borrow the underlying raw `HANDLE` (`0UL` if closed or taken).
pub fn OwnedHandle::raw(self : OwnedHandle) -> UInt64 {
  win32_handle_raw_ffi(self)
}

///|
pub fn OwnedHandle::is_valid(self : OwnedHandle) -> Bool {
  win32_handle_is_valid_ffi(self) != 0
}

///|
/// Deterministically close the handle. Idempotent: subsequent calls return `Ok(())`.
pub fn OwnedHandle::close(self : OwnedHandle) -> Result[Unit, Win32Error] {
  result_from_bool(win32_handle_close_ffi(self))
}

///|
/// Transfer ownership of the raw `HANDLE` out without closing it.
/// The `OwnedHandle` becomes empty (`raw() == 0UL`) and its finalizer is a no-op.
pub fn OwnedHandle::take(self : OwnedHandle) -> UInt64 {
  win32_handle_take_ffi(self)
}

///|
/// Number of currently live (unclosed, untaken) `OwnedHandle` objects.
/// Intended for leak checks in tests (mirrors `jni_live_globals`).
pub fn live_handles() -> Int64 {
  win32_live_handles_ffi()
}
