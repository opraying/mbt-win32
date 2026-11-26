///|
/// Smoke for typed-layer last-error / Result helpers (`@Win32Runtime`) and
/// Foundation aliases / `GENERIC_*` constants. Generate on any host; run on
/// Windows + MSVC.
#cfg(platform="windows")
fn smoke() -> Unit {
  @Win32Runtime.set_last_error(12345678)
  let e = @Win32Runtime.get_last_error()
  println("GetLastError=\{e}")

  // Quiet success path (legacy soft check).
  let ok = @Win32Runtime.check_bool(@Foundation.TRUE, "TRUE")
  println("check_bool(TRUE)=\{ok}")

  // Forced failure: SetLastError then a FALSE BOOL — expect print + false.
  @Win32Runtime.set_last_error(5) // ERROR_ACCESS_DENIED
  let bad = @Win32Runtime.check_bool(@Foundation.FALSE, "forced FALSE")
  println("check_bool(FALSE)=\{bad}")

  // Result API: BOOL / HANDLE / HRESULT.
  match @Win32Runtime.result_from_bool(@Foundation.TRUE) {
    Ok(_) => println("result_from_bool(TRUE)=Ok")
    Err(code) => println("result_from_bool(TRUE)=Err(\{code})")
  }
  @Win32Runtime.set_last_error(5)
  match @Win32Runtime.result_from_bool(@Foundation.FALSE) {
    Ok(_) => println("result_from_bool(FALSE)=Ok (unexpected)")
    Err(code) => println("result_from_bool(FALSE)=Err(\{code})")
  }
  @Win32Runtime.set_last_error(6) // ERROR_INVALID_HANDLE
  match @Win32Runtime.result_from_handle(@Foundation.INVALID_HANDLE_VALUE) {
    Ok(h) => println("result_from_handle(INVALID)=Ok(\{h}) (unexpected)")
    Err(code) => println("result_from_handle(INVALID)=Err(\{code})")
  }
  match @Win32Runtime.result_from_handle(0UL) {
    Ok(h) => println("result_from_handle(0)=Ok(\{h}) (unexpected)")
    Err(code) => println("result_from_handle(0)=Err(\{code})")
  }
  match @Win32Runtime.result_from_handle(0x42UL) {
    Ok(h) => println("result_from_handle(0x42)=Ok(\{h})")
    Err(code) => println("result_from_handle(0x42)=Err(\{code})")
  }

  // Documented aliases / access masks are linkable constants (values only).
  let _h : @Foundation.HANDLE = @Foundation.INVALID_HANDLE_VALUE
  let access : @Foundation.DWORD = @Foundation.GENERIC_READ
  println("GENERIC_READ=\{access}")
  println("INVALID_HANDLE_VALUE non-zero=\{_h != 0UL}")

  // HRESULT helpers (S_OK / S_FALSE succeed; E_FAIL fails).
  println("hresult_ok(S_OK)=\{@Win32Runtime.hresult_ok(0)}")
  println("succeeded(S_FALSE)=\{@Win32Runtime.succeeded(1)}")
  let e_fail : @Foundation.HRESULT = -2147467259
  println("hresult_ok(E_FAIL)=\{@Win32Runtime.hresult_ok(e_fail)}")
  match @Win32Runtime.result_from_hresult(0) {
    Ok(_) => println("result_from_hresult(S_OK)=Ok")
    Err(hr) => println("result_from_hresult(S_OK)=Err(\{hr})")
  }
  match @Win32Runtime.result_from_hresult(e_fail) {
    Ok(_) => println("result_from_hresult(E_FAIL)=Ok (unexpected)")
    Err(hr) => println("result_from_hresult(E_FAIL)=Err(\{hr})")
  }
}

///|
#cfg(not(platform="windows"))
fn smoke() -> Unit {
  println("error_smoke: generate on Mac; run on Windows (MSVC + vcvars64)")
  // Still exercise helpers that are stubbed off-Windows (stub remembers SetLastError).
  @Win32Runtime.set_last_error(1)
  let e = @Win32Runtime.get_last_error()
  println("stub GetLastError=\{e}")
  let ok = @Win32Runtime.check_bool(1, "stub TRUE")
  println("check_bool=\{ok}")
  @Win32Runtime.set_last_error(5)
  match @Win32Runtime.result_from_bool(0) {
    Ok(_) => println("result_from_bool(FALSE)=Ok (unexpected)")
    Err(code) => println("result_from_bool(FALSE)=Err(\{code})")
  }
  match @Win32Runtime.result_from_handle(@Foundation.INVALID_HANDLE_VALUE) {
    Ok(_) => println("result_from_handle(INVALID)=Ok (unexpected)")
    Err(code) => println("result_from_handle(INVALID)=Err(\{code})")
  }
  let access : @Foundation.DWORD = @Foundation.GENERIC_READ
  println("GENERIC_READ=\{access}")
  println("hresult_ok(0)=\{@Win32Runtime.hresult_ok(0)}")
  println("succeeded(-1)=\{@Win32Runtime.succeeded(-1)}")
  match @Win32Runtime.result_from_hresult(-1) {
    Ok(_) => println("result_from_hresult(-1)=Ok (unexpected)")
    Err(hr) => println("result_from_hresult(-1)=Err(\{hr})")
  }
}

///|
fn main {
  smoke()
}
