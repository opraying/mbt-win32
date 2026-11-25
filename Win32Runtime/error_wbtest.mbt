///|
test "hresult macros and Win32Failure checks" {
  assert_true(!hresult_failed(0))
  assert_true(!hresult_failed(1))
  let e_fail = (0x80004005U).reinterpret_as_int()
  assert_true(hresult_failed(e_fail))
  assert_eq(hresult_facility(e_fail), 0)
  assert_eq(hresult_code(e_fail), 0x4005)
  // HRESULT_FROM_WIN32(ERROR_ACCESS_DENIED = 5) == 0x80070005
  let hr5 = hresult_from_win32(5U)
  assert_eq(hr5, (0x80070005U).reinterpret_as_int())
  assert_eq(hresult_facility(hr5), 7)
  assert_eq(hresult_code(hr5), 5)
  assert_eq(hresult_from_win32(0U), 0)
}

///|
test "check_hresult and check_win32_bool raise Win32Failure" {
  let ok = try {
    check_hresult(0)
    true
  } catch {
    _ => false
  }
  assert_true(ok)
  let e_fail = (0x80004005U).reinterpret_as_int()
  let got_hr = try {
    check_hresult(e_fail)
    0
  } catch {
    HResultError(hr) => hr
    _ => 0
  }
  assert_eq(got_hr, e_fail)
  set_last_error(2U)
  let got_err = try {
    check_win32_bool(0)
    0U
  } catch {
    Win32ErrorCode(e) => e
    _ => 0U
  }
  assert_eq(got_err, 2U)
  set_last_error(6U)
  let got_h_err = try {
    let _ = check_win32_handle(@Foundation.INVALID_HANDLE_VALUE)
    0U
  } catch {
    Win32ErrorCode(e) => e
    _ => 0U
  }
  assert_eq(got_h_err, 6U)
}

///|
test "raise_hresult / raise_win32_error raise the matching variant" {
  let r1 : Result[Int, Win32Failure] = try Ok(raise_hresult(-2147467259)) catch { e => Err(e) } // E_FAIL
  assert_eq(r1, Err(HResultError(-2147467259)))
  let r2 : Result[String, Win32Failure] = try Ok(raise_win32_error(5U)) catch { e => Err(e) }
  assert_eq(r2, Err(Win32ErrorCode(5U)))
}
///|
test "Win32Failure Show / code / message and Result bridges" {
  let denied : Win32Failure = Win32ErrorCode(5U)
  let hr : Win32Failure = HResultError(0x80004005U.reinterpret_as_int())
  assert_eq(denied.code(), 5U)
  assert_eq(hr.code(), 0x80004005U)
  // Off Windows there is no system message table, so only the code prints.
  let tail = if denied.message() == "" { "" } else { ": " + denied.message() }
  assert_eq(denied.to_string(), "Win32Error(5)" + tail)
  assert_true(hr.to_string().has_prefix("HResult(0x80004005)"))
  assert_eq(HResultError(1).to_string().has_prefix("HResult(0x00000001)"), true)
  assert_eq(unwrap_hresult(Ok(7)), 7)
  let caught = try {
    let _ : Unit = unwrap_hresult(result_from_hresult(-2147467259))
    0
  } catch {
    HResultError(code) => code
    _ => 1
  }
  assert_eq(caught, -2147467259)
  assert_eq(unwrap_or_raise(Ok(9)), 9)
  let err_caught = try {
    let _ : Int = unwrap_or_raise(Err(5U))
    0U
  } catch {
    Win32ErrorCode(code) => code
    _ => 0U
  }
  assert_eq(err_caught, 5U)
}

///|
test "Win32Failure domain, is_unavailable, is_timeout, is_cancelled (W1)" {
  let req : Win32Failure = RequiresWindows("Foo", 22621, 17763)
  assert_eq(req.domain(), "requires-windows")
  assert_true(req.is_unavailable())
  assert_true(!req.is_timeout())
  assert_true(!req.is_cancelled())

  let not_impl : Win32Failure = Win32ErrorCode(120U)
  assert_eq(not_impl.domain(), "win32")
  assert_true(not_impl.is_unavailable())
  assert_true(Win32ErrorCode(127U).is_unavailable())
  assert_true(HResultError((0x80004001U).reinterpret_as_int()).is_unavailable())
  assert_true(HResultError((0x80070078U).reinterpret_as_int()).is_unavailable())
  assert_true(HResultError((0x8007007FU).reinterpret_as_int()).is_unavailable())

  assert_eq(HResultError(E_ASYNC_TIMEOUT).domain(), "hresult")
  assert_true(Win32ErrorCode(258U).is_timeout())
  assert_true(Win32ErrorCode(1460U).is_timeout())
  assert_true(Win32ErrorCode(12002U).is_timeout())
  assert_true(HResultError(E_ASYNC_TIMEOUT).is_timeout())
  assert_true(HResultError((0x8001011FU).reinterpret_as_int()).is_timeout())
  assert_true(!Win32ErrorCode(5U).is_timeout())

  assert_true(Win32ErrorCode(1223U).is_cancelled())
  assert_true(Win32ErrorCode(995U).is_cancelled())
  assert_true(HResultError(E_ASYNC_CANCELED).is_cancelled())
  assert_true(HResultError((0x80004004U).reinterpret_as_int()).is_cancelled())
  assert_true(!Win32ErrorCode(5U).is_cancelled())
}
