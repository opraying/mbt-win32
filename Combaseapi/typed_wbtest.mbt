///|
#cfg(not(platform="windows"))
fn run_combaseapi_stage3_tests() -> Unit raise {
  let ok = try {
    with_com_apartment(fn() { () })
    false
  } catch {
    @Win32Runtime.HResultError(_) => true
    _ => false
  }
  assert_true(ok)
  let ok_mta = try {
    with_com_apartment(multithreaded=true, fn() { () })
    false
  } catch {
    @Win32Runtime.HResultError(_) => true
    _ => false
  }
  assert_true(ok_mta)
}

///|
#cfg(platform="windows")
fn run_combaseapi_stage3_tests() -> Unit raise {
  let v = with_com_apartment(multithreaded=true, fn() { 99 })
  assert_eq(v, 99)
}

///|
test "Combaseapi with_com_apartment scoped helper" {
  run_combaseapi_stage3_tests()
}
