///|
/// RAII Win32 `HANDLE` wrapper backed by a MoonBit external object finalizer
/// (mirrors objc2 `CFRetained[T]` and jni `JObject`).
///
/// On Windows, dropping an unclosed `OwnedHandle` calls `CloseHandle` via the
/// C finalizer. Call `close()` for deterministic cleanup (idempotent) or
/// `take()` to transfer ownership of the raw `HANDLE` out without closing.

///|
/// Owned Win32 handle (`HandleKind` decides the close function); closed by
/// `close()` or by the C finalizer when dropped.
pub type OwnedHandle

///|
/// Which close function an `OwnedHandle` uses (on `close()` and in the
/// finalizer). Non-kernel closers are resolved lazily from their DLL, so
/// `Win32Runtime` itself still only links `kernel32.lib`.
#derive(Eq, Hash, Debug)
pub(all) enum HandleKind {
  /// Kernel `HANDLE` (`CloseHandle`): files, events, processes, threads, ...
  Kernel
  /// WinHTTP `HINTERNET` (`WinHttpCloseHandle`, winhttp.dll).
  WinHttp
  /// `HCERTSTORE` (`CertCloseStore(h, flags)`, crypt32.dll; the finalizer
  /// passes `flags = 0`).
  CertStore
}

///|
pub extend HandleKind with Eq::{equal, not_equal}

///|
pub extend HandleKind with Hash::{hash_combine, hash}

///|
pub impl Show for HandleKind with fn output(self, logger) {
  logger.write_string(
    match self {
      Kernel => "Kernel"
      WinHttp => "WinHttp"
      CertStore => "CertStore"
    },
  )
}

///|
pub extend HandleKind with Show::{output, to_string}

///|
pub extend HandleKind with @debug.Debug::{to_repr}

///|
fn HandleKind::to_code(self : HandleKind) -> Int32 {
  match self {
    Kernel => 0
    WinHttp => 1
    CertStore => 2
  }
}

///|
fn HandleKind::from_code(code : Int32) -> HandleKind {
  match code {
    1 => WinHttp
    2 => CertStore
    _ => Kernel
  }
}

///|
extern "C" fn win32_handle_wrap_kind_ffi(
  raw : UInt64,
  kind : Int32,
) -> OwnedHandle = "win32_handle_wrap_kind"

///|
#borrow(h)
extern "C" fn win32_handle_kind_ffi(h : OwnedHandle) -> Int32 = "win32_handle_kind"

///|
#borrow(h)
extern "C" fn win32_handle_close_flags_ffi(
  h : OwnedHandle,
  flags : UInt32,
) -> Int32 = "win32_handle_close_flags"

///|
extern "C" fn win32_live_handles_kind_ffi(kind : Int32) -> Int64 = "win32_live_handles_kind"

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
/// Wrap a raw handle of family `kind` (closed with that family's close
/// function by `close()` or the finalizer). Returns `None` if `raw` is `0` or
/// `@Foundation.INVALID_HANDLE_VALUE`.
pub fn OwnedHandle::from_raw_kind(
  raw : UInt64,
  kind : HandleKind,
) -> OwnedHandle? {
  if raw == 0UL || raw == @Foundation.INVALID_HANDLE_VALUE {
    None
  } else {
    Some(win32_handle_wrap_kind_ffi(raw, kind.to_code()))
  }
}

///|
/// The handle family (decides the close function).
pub fn OwnedHandle::kind(self : OwnedHandle) -> HandleKind {
  HandleKind::from_code(win32_handle_kind_ffi(self))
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
/// `true` until the handle is closed or taken.
pub fn OwnedHandle::is_valid(self : OwnedHandle) -> Bool {
  win32_handle_is_valid_ffi(self) != 0
}

///|
/// Deterministically close the handle. Idempotent: subsequent calls return `Ok(())`.
pub fn OwnedHandle::close(self : OwnedHandle) -> Result[Unit, Win32Error] {
  result_from_bool(win32_handle_close_ffi(self))
}

///|
/// Deterministically close the handle, raising `Win32Failure` on error.
/// Idempotent: subsequent calls are no-ops.
pub fn OwnedHandle::close_checked(
  self : OwnedHandle,
) -> Unit raise Win32Failure {
  unwrap_win32(self.close())
}

///|
/// `close()` passing `flags` to closers that take them (`CertCloseStore`,
/// e.g. `CERT_CLOSE_STORE_CHECK_FLAG`); ignored for other kinds. Idempotent.
pub fn OwnedHandle::close_with_flags(
  self : OwnedHandle,
  flags : UInt32,
) -> Result[Unit, Win32Error] {
  result_from_bool(win32_handle_close_flags_ffi(self, flags))
}

///|
/// Transfer ownership of the raw `HANDLE` out without closing it.
/// The `OwnedHandle` becomes empty (`raw() == 0UL`) and its finalizer is a no-op.
pub fn OwnedHandle::take(self : OwnedHandle) -> UInt64 {
  win32_handle_take_ffi(self)
}

///|
/// Identity equality on the raw `HANDLE` value (closed/taken handles compare as `0`).
pub impl Eq for OwnedHandle with fn equal(self, other) {
  self.raw() == other.raw()
}

///|
pub extend OwnedHandle with Eq::{equal, not_equal}

///|
/// Hash of the raw `HANDLE` value (consistent with `Eq`).
pub impl Hash for OwnedHandle with fn hash_combine(self, hasher) {
  hasher.combine_uint64(self.raw())
}

///|
pub extend OwnedHandle with Hash::{hash_combine, hash}

///|
/// `OwnedHandle(0x1234)`.
pub impl Show for OwnedHandle with fn output(self, logger) {
  logger.write_string("OwnedHandle(0x\{self.raw().to_string(radix=16)})")
}

///|
pub extend OwnedHandle with Show::{output, to_string}

///|
pub impl @debug.Debug for OwnedHandle with fn to_repr(self) {
  @debug.Repr::ctor("OwnedHandle", [
    (None, @debug.Repr::literal("0x\{self.raw().to_string(radix=16)}")),
  ])
}

///|
pub extend OwnedHandle with @debug.Debug::{to_repr}

///|
/// Number of currently live (unclosed, untaken) `OwnedHandle` objects.
/// Intended for leak checks in tests (mirrors `jni_live_globals`).
/// Counts every `HandleKind`; see `live_handles_of` for one family.
pub fn live_handles() -> Int64 {
  win32_live_handles_ffi()
}

///|
#borrow(h)
extern "C" fn win32_keep_alive_handle_ffi(h : OwnedHandle) -> Unit = "win32_keep_alive_com"

///|
/// Keep `h` (and so its finalizer) alive up to this point; use with `defer`
/// after extracting `raw()` for a native call that outlives the last use.
pub fn keep_alive_handle(h : OwnedHandle) -> Unit {
  win32_keep_alive_handle_ffi(h)
}

///|
/// Number of currently live `OwnedHandle`s of family `kind`.
pub fn live_handles_of(kind : HandleKind) -> Int64 {
  win32_live_handles_kind_ffi(kind.to_code())
}

///|
/// Borrow raw `HANDLE` from an optional `OwnedHandle` (`0UL` when `None`).
pub fn owned_handle_raw_opt(h : OwnedHandle?) -> UInt64 {
  match h {
    Some(x) => x.raw()
    None => 0UL
  }
}

///|
/// Keep an optional `OwnedHandle` alive across a raw call.
pub fn keep_alive_handle_opt(h : OwnedHandle?) -> Unit {
  match h {
    Some(x) => keep_alive_handle(x)
    None => ()
  }
}
