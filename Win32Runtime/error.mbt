///|
/// Structured Win32 / COM failure model (objc2 `CocoaError` / jni `JniError` analogue).
///
/// Complements `Win32Error` (`UInt32`) and `result_from_*` helpers so callers
/// can use MoonBit's `raise` error handling when writing idiomatic Typed code.

///|
/// Error raised by Typed wrappers: a Win32 error code (`GetLastError`) or a
/// failing `HRESULT`. `Show` includes the system message on Windows.
#derive(Eq, Debug)
pub(all) suberror Win32Failure {
  Win32ErrorCode(UInt32)
  HResultError(Int32)
  /// An API newer than the running Windows: (API name, first Windows build
  /// that has it, running build). Raised by the availability guards on
  /// bindings above the floor (`availability.mbt`); `code()` is
  /// `ERROR_OLD_WIN_VERSION` (1150).
  RequiresWindows(String, Int32, Int32)
}

///|
pub extend Win32Failure with Eq::{equal, not_equal}

///|
pub extend Win32Failure with @debug.Debug::{to_repr}

///|
extern "C" fn win32_format_message_ffi(code : UInt32) -> String = "win32_format_message"

///|
/// System message text for a Win32 error code or `HRESULT`
/// (`FormatMessageW(FORMAT_MESSAGE_FROM_SYSTEM)`, e.g. `"Access is denied."`).
/// Empty when the system has no text for `code`, and on non-Windows hosts.
pub fn format_message(code : UInt32) -> String {
  win32_format_message_ffi(code)
}

///|
/// The raw code: the Win32 error, or the `HRESULT` bits as `UInt32`.
pub fn Win32Failure::code(self : Win32Failure) -> UInt32 {
  match self {
    Win32ErrorCode(code) => code
    HResultError(hr) => hr.reinterpret_as_uint()
    RequiresWindows(_, _, _) => 1150U
  }
}

///|
/// The system message text for this failure (see `format_message`).
pub fn Win32Failure::message(self : Win32Failure) -> String {
  format_message(self.code())
}

///|
/// Error domain matching the other platform runtimes: `"win32"`, `"hresult"`,
/// or `"requires-windows"`.
pub fn Win32Failure::domain(self : Win32Failure) -> String {
  match self {
    Win32ErrorCode(_) => "win32"
    HResultError(_) => "hresult"
    RequiresWindows(_, _, _) => "requires-windows"
  }
}

///|
/// Whether the failure indicates an API missing or unavailable on the host/OS
/// (`RequiresWindows`, `ERROR_CALL_NOT_IMPLEMENTED`, `ERROR_PROC_NOT_FOUND`,
/// or `E_NOTIMPL` / `HRESULT_FROM_WIN32` equivalents).
pub fn Win32Failure::is_unavailable(self : Win32Failure) -> Bool {
  match self {
    RequiresWindows(_, _, _) => true
    Win32ErrorCode(code) =>
      match code {
        120U | 127U => true
        _ => false
      }
    HResultError(hr) =>
      match hr.reinterpret_as_uint() {
        0x80004001U | 0x80070078U | 0x8007007FU => true
        _ => false
      }
  }
}

///|
/// Whether the failure represents a timeout (`WAIT_TIMEOUT`, `ERROR_TIMEOUT`,
/// `ERROR_WINHTTP_TIMEOUT`, `E_ASYNC_TIMEOUT`, `RPC_E_TIMEOUT`, or WinHTTP
/// HRESULT timeout).
pub fn Win32Failure::is_timeout(self : Win32Failure) -> Bool {
  match self {
    RequiresWindows(_, _, _) => false
    Win32ErrorCode(code) =>
      match code {
        258U | 1460U | 12002U => true
        _ => false
      }
    HResultError(hr) =>
      match hr.reinterpret_as_uint() {
        0x8001011FU | 0x80072EE2U => true
        _ => hr == E_ASYNC_TIMEOUT
      }
  }
}

///|
/// Whether the failure represents cancellation (`ERROR_CANCELLED`,
/// `ERROR_OPERATION_ABORTED`, `E_ABORT`, `E_ASYNC_CANCELED`, or aborted
/// Win32-mapped HRESULT).
pub fn Win32Failure::is_cancelled(self : Win32Failure) -> Bool {
  match self {
    RequiresWindows(_, _, _) => false
    Win32ErrorCode(code) => code == 1223U || code == 995U
    HResultError(hr) => {
      let u = hr.reinterpret_as_uint()
      hr == E_ASYNC_CANCELED || u == 0x80004004U || u == 0x800703E3U
    }
  }
}

///|
/// `Win32Error(5): Access is denied.` / `HResult(0x80070005): Access is denied.`
/// (the message part is omitted when the system has no text, e.g. off Windows).
pub impl Show for Win32Failure with fn output(self, logger) {
  match self {
    Win32ErrorCode(code) => logger.write_string("Win32Error(\{code})")
    HResultError(hr) =>
      logger.write_string(
        "HResult(0x\{hr.reinterpret_as_uint().to_string(radix=16).pad_start(8, '0')})",
      )
    RequiresWindows(api, build, running) =>
      logger.write_string(
        "RequiresWindows(\{api} needs Windows build \{build}; running build \{running})",
      )
  }
  let msg = self.message()
  if msg != "" {
    logger.write_string(": ")
    logger.write_string(msg)
  }
}

///|
pub extend Win32Failure with Show::{output, to_string}

///|
/// `FAILED(hr)` macro: `hr < 0` (sign bit set).
pub fn hresult_failed(hr : Int32) -> Bool {
  hr < 0
}

///|
/// `HRESULT_FROM_WIN32(x)` macro.
/// `0` maps to `S_OK` (`0`); positive Win32 error codes map to
/// `(x & 0x0000FFFF) | (FACILITY_WIN32 << 16) | 0x80000000` (`0x8007xxxx`).
pub fn hresult_from_win32(err : UInt32) -> Int32 {
  if err == 0U {
    0
  } else {
    let low = err & 0xFFFFU
    let hr = low | 0x80070000U
    hr.reinterpret_as_int()
  }
}

///|
/// `HRESULT_FACILITY(hr)`: bits 16..26.
pub fn hresult_facility(hr : Int32) -> Int32 {
  ((hr.reinterpret_as_uint() >> 16) & 0x1FFFU).reinterpret_as_int()
}

///|
/// `HRESULT_CODE(hr)`: low 16 bits.
pub fn hresult_code(hr : Int32) -> Int32 {
  (hr.reinterpret_as_uint() & 0xFFFFU).reinterpret_as_int()
}

///|
/// Raise `Win32Failure::HResultError(hr)` if `hr < 0` (`FAILED(hr)`).
pub fn check_hresult(hr : Int32) -> Unit raise Win32Failure {
  if hr < 0 {
    raise HResultError(hr)
  }
}

///|
/// Unconditionally raise `Win32Failure::HResultError(hr)`.
///
/// `Win32Failure` constructors are read-only outside `Win32Runtime`; Typed
/// code in other packages uses this (and `raise_win32_error`) instead of
/// `check_hresult(E_FAIL); abort("unreachable")`.
pub fn[T] raise_hresult(hr : Int32) -> T raise Win32Failure {
  raise HResultError(hr)
}

///|
/// Unconditionally raise `Win32Failure::Win32ErrorCode(code)`.
pub fn[T] raise_win32_error(code : UInt32) -> T raise Win32Failure {
  raise Win32ErrorCode(code)
}

///|
/// Raise `Win32Failure::Win32ErrorCode(get_last_error())` if Win32 `BOOL` is `FALSE` (`0`).
pub fn check_win32_bool(ok : Int32) -> Unit raise Win32Failure {
  if !bool_from_win32(ok) {
    raise Win32ErrorCode(get_last_error())
  }
}

///|
/// Convert a legacy `Win32Error` (`UInt32`) into a `Win32Failure`.
pub fn win32_error_to_failure(code : Win32Error) -> Win32Failure {
  Win32ErrorCode(code)
}

///|
/// Bridge a `Result[T, Int32]` HRESULT result (`result_from_hresult`) into
/// `raise Win32Failure`.
pub fn[T] unwrap_hresult(r : Result[T, Int32]) -> T raise Win32Failure {
  match r {
    Ok(v) => v
    Err(hr) => raise HResultError(hr)
  }
}

///|
/// Bridge a legacy `Result[T, Win32Error]` (from `try_*` helpers or
/// `OwnedHandle::close`) into MoonBit's `raise Win32Failure` error model.
pub fn[T] unwrap_win32(r : Result[T, Win32Error]) -> T raise Win32Failure {
  match r {
    Ok(v) => v
    Err(code) => raise Win32ErrorCode(code)
  }
}

///|
/// Alias for `unwrap_win32`: bridge `Result[T, UInt32]` into `raise Win32Failure`.
pub fn[T] unwrap_or_raise(r : Result[T, UInt32]) -> T raise Win32Failure {
  unwrap_win32(r)
}

///|
/// Raise `Win32Failure::Win32ErrorCode(get_last_error())` if `HANDLE` is `0` or
/// `@Foundation.INVALID_HANDLE_VALUE`; otherwise return `h`.
pub fn check_win32_handle(h : UInt64) -> UInt64 raise Win32Failure {
  if h == 0UL || h == @Foundation.INVALID_HANDLE_VALUE {
    raise Win32ErrorCode(get_last_error())
  }
  h
}

///|
/// Raise `Win32Failure::Win32ErrorCode(code)` unless `code` is `ERROR_SUCCESS`
/// (`0`). For APIs that return a `WIN32_ERROR` / `LSTATUS` (registry, …).
pub fn check_win32_error(code : UInt32) -> Unit raise Win32Failure {
  if code != 0U {
    raise Win32ErrorCode(code)
  }
}

///|
/// Raise `Win32ErrorCode(ERROR_CALL_NOT_IMPLEMENTED)` (120). Generated
/// idiomatic wrappers use it as their body on non-Windows hosts.
pub fn[T] raise_not_implemented() -> T raise Win32Failure {
  raise Win32ErrorCode(120U)
}

///|
/// Raise `Win32Failure::HResultError(HRESULT_FROM_NT(status))` when
/// `!NT_SUCCESS(status)` (`status < 0`). For APIs returning `NTSTATUS`
/// (`BCrypt*`, `Lsa*`).
pub fn check_ntstatus(status : Int32) -> Unit raise Win32Failure {
  if status < 0 {
    raise HResultError(status | 0x10000000)
  }
}

///|
/// Win32 error for a Configuration Manager `CONFIGRET` (the common rows of
/// `CM_MapCrToWin32Err`; anything else is `ERROR_GEN_FAILURE`).
pub fn configret_to_win32(cr : UInt32) -> UInt32 {
  match cr {
    0U => 0U // CR_SUCCESS
    2U => 8U // CR_OUT_OF_MEMORY -> ERROR_NOT_ENOUGH_MEMORY
    3U => 1784U // CR_INVALID_POINTER -> ERROR_INVALID_USER_BUFFER
    4U => 1004U // CR_INVALID_FLAG -> ERROR_INVALID_FLAGS
    5U | 31U => 13U // CR_INVALID_DEVNODE / CR_INVALID_DATA -> ERROR_INVALID_DATA
    13U | 37U => 1168U // CR_NO_SUCH_DEVNODE / CR_NO_SUCH_VALUE -> ERROR_NOT_FOUND
    26U => 122U // CR_BUFFER_SMALL -> ERROR_INSUFFICIENT_BUFFER
    36U | 46U => 2U // CR_DEVICE_NOT_THERE / CR_NO_SUCH_REGISTRY_KEY -> ERROR_FILE_NOT_FOUND
    51U => 5U // CR_ACCESS_DENIED -> ERROR_ACCESS_DENIED
    52U => 120U // CR_CALL_NOT_IMPLEMENTED -> ERROR_CALL_NOT_IMPLEMENTED
    _ => 31U // ERROR_GEN_FAILURE
  }
}

///|
/// Raise `Win32ErrorCode(configret_to_win32(cr))` unless `cr` is `CR_SUCCESS`.
pub fn check_configret(cr : UInt32) -> Unit raise Win32Failure {
  if cr != 0U {
    raise Win32ErrorCode(configret_to_win32(cr))
  }
}
