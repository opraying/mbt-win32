///|
/// Typed-layer helpers around `GetLastError` / `SetLastError`.
///
/// Generated `@Errhandlingapi` exports the raw ABI. Prefer these helpers from
/// hand-written code and examples so last-error is read immediately after a
/// failing BOOL / HANDLE API.
///
/// | Helper | Use when |
/// | --- | --- |
/// | `get_last_error` / `set_last_error` | Read or plant a `WIN32_ERROR` |
/// | `result_from_bool` / `result_from_handle` | Typed `Result` at call sites |
/// | `check_bool` | Soft check: print + return `Bool` (smokes) |
/// | `expect_bool` | Hard check: print + `abort` (smokes) |
/// | `fail_last` | Already failed; abort with `what` + last error |
///
/// Full automatic `HRESULT`→`Result` projection is still Not yet (see
/// `Win32Tools/TRANSLATOR.md`); use `result_from_hresult` by hand for now.

///|
/// `GetLastError` / `WIN32_ERROR` code used as `Result` error payload.
/// Same width as `@Foundation.WIN32_ERROR`.
pub type Win32Error = UInt32

///|
/// `GetLastError` as `UInt32` (`WIN32_ERROR`). On non-Windows hosts returns the
/// value last passed to `set_last_error` (default `0`) so Mac/Linux tests can
/// exercise the Result helpers without a Win32 link.
#cfg(platform="windows")
pub fn get_last_error() -> UInt32 {
  @Errhandlingapi.get_last_error()
}

///|
#cfg(not(platform="windows"))
let stub_last_error : Array[UInt32] = [0U]

///|
/// The calling thread's last Win32 error (`GetLastError`; a test-settable value
/// off Windows).
#cfg(not(platform="windows"))
pub fn get_last_error() -> UInt32 {
  // Touch a always-present `@Errhandlingapi` constant so the import stays
  // live when the Windows-only externs are cfg'd out.
  let _ = @Errhandlingapi.WIN32_PACKAGE
  stub_last_error[0]
}

///|
/// `SetLastError`. On non-Windows, updates the process-local stub cell.
#cfg(platform="windows")
pub fn set_last_error(code : UInt32) -> Unit {
  @Errhandlingapi.set_last_error(code)
}

///|
/// Set the calling thread's last Win32 error (`SetLastError`).
#cfg(not(platform="windows"))
pub fn set_last_error(code : UInt32) -> Unit {
  let _ = @Errhandlingapi.WIN32_PACKAGE
  stub_last_error[0] = code
}

///|
/// Abort with `what` and the current `GetLastError`. Return type is polymorphic
/// so it can sit in `match` arms that must produce a value of any `T`.
pub fn[T] fail_last(what : String) -> T {
  let e = get_last_error()
  abort("\{what}: GetLastError=\{e}")
}

///|
/// Convert a Win32 `BOOL` (`Int32`) into `Result`. On `FALSE`, captures
/// `GetLastError` immediately (do not call other Win32 APIs first).
pub fn result_from_bool(ok : Int32) -> Result[Unit, Win32Error] {
  if bool_from_win32(ok) {
    Ok(())
  } else {
    Err(get_last_error())
  }
}

///|
/// Convert a Win32 `HANDLE` (`UInt64`) into `Result`. Treats both `NULL` (`0`)
/// and `@Foundation.INVALID_HANDLE_VALUE` as failure and captures
/// `GetLastError` immediately.
pub fn result_from_handle(h : UInt64) -> Result[UInt64, Win32Error] {
  if h == 0UL || h == @Foundation.INVALID_HANDLE_VALUE {
    Err(get_last_error())
  } else {
    Ok(h)
  }
}

///|
/// Convert a Win32 `BOOL` (`Int32`). On `FALSE`, print `what` and the current
/// `GetLastError` value, then return `false`. Prefer `result_from_bool` when
/// the caller wants a `Result` instead of a printed soft check.
pub fn check_bool(ok : Int32, what : String) -> Bool {
  match result_from_bool(ok) {
    Ok(_) => true
    Err(e) => {
      println("\{what}: GetLastError=\{e}")
      false
    }
  }
}

///|
/// Like `check_bool`, but `abort` after printing when the BOOL is `FALSE`.
/// Intended for smokes / examples where failure should stop the process.
/// Equivalent to `match result_from_bool(ok) { Ok(_) => …; Err(_) => fail_last(what) }`
/// plus the `check_bool` print line.
pub fn expect_bool(ok : Int32, what : String) -> Bool {
  let good = check_bool(ok, what)
  if !good {
    abort(what)
  }
  good
}

///|
extern "C" fn win32_exit_process_ffi(code : Int32) -> Unit = "win32_exit_process"

///|
/// Immediately terminate the current process with exit status `code`
/// (`ExitProcess` on Windows, `exit` on POSIX hosts).
pub fn exit_process(code : Int32) -> Unit {
  win32_exit_process_ffi(code)
}
