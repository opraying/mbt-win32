///|
/// Host-agnostic checks for last-error / Result helpers (stubbed off-Windows).

///|
test "result_from_bool_ok_and_err" {
  set_last_error(0U)
  match result_from_bool(1) {
    Ok(_) => ()
    Err(e) => abort("expected Ok, got Err(\{e})")
  }
  set_last_error(5U) // ERROR_ACCESS_DENIED
  match result_from_bool(0) {
    Ok(_) => abort("expected Err from FALSE BOOL")
    Err(e) => assert_eq(e, 5U)
  }
}

///|
test "result_from_handle_null_and_invalid" {
  set_last_error(6U) // ERROR_INVALID_HANDLE
  match result_from_handle(0UL) {
    Ok(_) => abort("NULL handle should be Err")
    Err(e) => assert_eq(e, 6U)
  }
  set_last_error(6U)
  match result_from_handle(@Foundation.INVALID_HANDLE_VALUE) {
    Ok(_) => abort("INVALID_HANDLE_VALUE should be Err")
    Err(e) => assert_eq(e, 6U)
  }
  set_last_error(0U)
  match result_from_handle(0x1234UL) {
    Ok(h) => assert_eq(h, 0x1234UL)
    Err(e) => abort("expected Ok handle, got Err(\{e})")
  }
}

///|
test "result_from_hresult_ok_and_fail" {
  match result_from_hresult(0) {
    Ok(_) => ()
    Err(hr) => abort("S_OK should succeed, got \{hr}")
  }
  match result_from_hresult(1) {
    Ok(_) => ()
    Err(hr) => abort("S_FALSE should succeed, got \{hr}")
  }
  let e_fail : Int32 = -2147467259
  match result_from_hresult(e_fail) {
    Ok(_) => abort("E_FAIL should be Err")
    Err(hr) => assert_eq(hr, e_fail)
  }
}

///|
test "check_bool_uses_result_path" {
  set_last_error(0U)
  assert_eq(check_bool(1, "TRUE"), true)
  set_last_error(5U)
  assert_eq(check_bool(0, "FALSE"), false)
}
