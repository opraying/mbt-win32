///|
extern "C" fn win32_test_create_dummy_handle() -> UInt64 = "win32_test_create_dummy_handle"

///|
test "OwnedHandle invalid, close, idempotency, take, live_handles" {
  let before = live_handles()
  assert_true(OwnedHandle::from_raw(0UL) is None)
  assert_true(OwnedHandle::from_raw(@Foundation.INVALID_HANDLE_VALUE) is None)
  let raw1 = win32_test_create_dummy_handle()
  let h = match OwnedHandle::from_raw(raw1) {
    Some(x) => x
    None => abort("expected valid handle")
  }
  assert_true(h.is_valid())
  assert_eq(h.raw(), raw1)
  assert_eq(live_handles(), before + 1L)
  assert_true(h.close() is Ok(_))
  assert_true(!h.is_valid())
  assert_eq(h.raw(), 0UL)
  assert_eq(live_handles(), before)
  // Idempotent second close
  assert_true(h.close() is Ok(_))
  assert_eq(live_handles(), before)
  // Take transfers ownership without closing; re-wrap and close cleanly
  let raw2 = win32_test_create_dummy_handle()
  let h2 = match OwnedHandle::from_raw(raw2) {
    Some(x) => x
    None => abort("expected valid handle")
  }
  assert_eq(live_handles(), before + 1L)
  let taken = h2.take()
  assert_eq(taken, raw2)
  assert_true(!h2.is_valid())
  assert_eq(h2.raw(), 0UL)
  assert_eq(live_handles(), before)
  match OwnedHandle::from_raw(taken) {
    Some(h3) => assert_true(h3.close() is Ok(_))
    None => abort("expected taken handle")
  }
  assert_eq(live_handles(), before)
}
