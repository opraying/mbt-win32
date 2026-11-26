///|
/// Documented aliases for common Win32 typedefs.
///
/// Generated packages still emit the underlying MoonBit types (`UInt64` for
/// `HANDLE`, `UInt32` for `DWORD` / `WIN32_ERROR`, `Int32` for `BOOL` /
/// `HRESULT`). These aliases exist for hand-written code and docs — they do
/// not change the generated ABI.

///|
/// Opaque kernel / user object handle (pointer-sized). Sentinel:
/// `@Foundation.INVALID_HANDLE_VALUE`.
pub type HANDLE = UInt64

///|
/// 32-bit unsigned Win32 quantity (`DWORD`, `UINT`, …).
pub type DWORD = UInt32

///|
/// Win32 `BOOL` (`int`). Prefer `@Win32Runtime.bool_from_win32` /
/// `check_bool` over comparing to `@Foundation.TRUE` alone (`TRUE` is usually
/// `1`, but some APIs return `-1`).
pub type BOOL = Int32

///|
/// `GetLastError` / `WIN32_ERROR` code. See `@Winerror` for curated constants
/// and `@Win32Runtime.get_last_error`. For `Result` payloads prefer
/// `@Win32Runtime.Win32Error` + `result_from_bool` / `result_from_handle`.
pub type WIN32_ERROR = UInt32

///|
/// COM / Win32 `HRESULT` (`LONG`). Succeeded when `hr >= 0` (`S_FALSE` is
/// success) — use `@Win32Runtime.hresult_ok` / `succeeded` / `result_from_hresult`.
/// Curated codes in `@Winerror` (`S_OK`, `E_FAIL`, …). Full automatic
/// `HRESULT`→`Result` projection is still Not yet (hand-call the helpers).
pub type HRESULT = Int32
