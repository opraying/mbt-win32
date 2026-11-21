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
///|
test "OwnedHandle kinds: per-family counters, close_with_flags, finalizer" {
  let total = live_handles()
  let http_before = live_handles_of(WinHttp)
  let store_before = live_handles_of(CertStore)
  let h = OwnedHandle::from_raw_kind(0x2222UL, WinHttp).unwrap()
  let s = OwnedHandle::from_raw_kind(0x3333UL, CertStore).unwrap()
  assert_eq(h.kind(), WinHttp)
  assert_eq(s.kind(), CertStore)
  assert_eq(OwnedHandle::from_raw(0x10UL).map(x => x.take()), Some(0x10UL))
  assert_eq(live_handles_of(WinHttp), http_before + 1L)
  assert_eq(live_handles_of(CertStore), store_before + 1L)
  assert_eq(live_handles(), total + 2L)
  assert_true(OwnedHandle::from_raw_kind(0UL, WinHttp) is None)
  assert_eq(s.close_with_flags(2U), Ok(()))
  assert_eq(s.close_with_flags(2U), Ok(()))
  assert_eq(live_handles_of(CertStore), store_before)
  assert_eq(h.take(), 0x2222UL)
  assert_eq(live_handles_of(WinHttp), http_before)
  assert_eq(live_handles(), total)
  assert_eq("\{HandleKind::CertStore}", "CertStore")
}
