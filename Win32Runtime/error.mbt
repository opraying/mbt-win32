///|
/// Structured Win32 / COM failure model (objc2 `CocoaError` / jni `JniError` analogue).
///
/// Complements `Win32Error` (`UInt32`) and `result_from_*` helpers so callers
/// can use MoonBit's `raise` error handling when writing idiomatic Typed code.

///|
#derive(Eq, Debug)
pub suberror Win32Failure {
  Win32ErrorCode(UInt32)
  HResultError(Int32)
}

///|
pub extend Win32Failure with Eq::{equal, not_equal}

///|
pub extend Win32Failure with @debug.Debug::{to_repr}

///|
pub impl Show for Win32Failure with output(self, logger) {
  match self {
    Win32ErrorCode(code) => logger.write_string("Win32Error(\{code})")
    HResultError(hr) => logger.write_string("HResult(\{hr})")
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
pub fn hresult_facility(hr : Int32) -> Int {
  ((hr.reinterpret_as_uint() >> 16) & 0x1FFFU).reinterpret_as_int()
}

///|
/// `HRESULT_CODE(hr)`: low 16 bits.
pub fn hresult_code(hr : Int32) -> Int {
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
/// Raise `Win32Failure::Win32ErrorCode(get_last_error())` if `HANDLE` is `0` or
/// `@Foundation.INVALID_HANDLE_VALUE`; otherwise return `h`.
pub fn check_win32_handle(h : UInt64) -> UInt64 raise Win32Failure {
  if h == 0UL || h == @Foundation.INVALID_HANDLE_VALUE {
    raise Win32ErrorCode(get_last_error())
  }
  h
}
