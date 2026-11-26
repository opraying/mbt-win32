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
extern "C" fn win32_test_create_kind_handle(kind : Int32) -> UInt64 = "win32_test_create_kind_handle"

///|
/// A real handle of family `kind` (WinHTTP session / memory cert store on
/// Windows, a sentinel elsewhere). Never pass made-up values to the WinHttp or
/// CertStore closers: both dereference the handle and fault on garbage.
fn kind_handle(kind : HandleKind) -> OwnedHandle {
  let idx = match kind {
    Kernel => 0
    WinHttp => 1
    CertStore => 2
  }
  let raw = win32_test_create_kind_handle(idx)
  match OwnedHandle::from_raw_kind(raw, kind) {
    Some(h) => h
    None => abort("could not create a \{kind} test handle")
  }
}

///|
test "OwnedHandle kinds: per-family counters, close_with_flags, take" {
  let total = live_handles()
  let http_before = live_handles_of(WinHttp)
  let store_before = live_handles_of(CertStore)
  let h = kind_handle(WinHttp)
  let s = kind_handle(CertStore)
  assert_eq(h.kind(), WinHttp)
  assert_eq(s.kind(), CertStore)
  assert_eq(OwnedHandle::from_raw(0x10UL).map(x => x.take()), Some(0x10UL))
  assert_eq(live_handles_of(WinHttp), http_before + 1L)
  assert_eq(live_handles_of(CertStore), store_before + 1L)
  assert_eq(live_handles(), total + 2L)
  assert_true(OwnedHandle::from_raw_kind(0UL, WinHttp) is None)
  // CERT_CLOSE_STORE_CHECK_FLAG: Ok only if CertCloseStore (not CloseHandle)
  // received the store and no certificate contexts are still referenced.
  assert_eq(s.close_with_flags(2U), Ok(()))
  assert_eq(s.close_with_flags(2U), Ok(()))
  assert_eq(live_handles_of(CertStore), store_before)
  // take() hands back ownership; close it through a fresh wrapper.
  let raw = h.take()
  assert_true(raw != 0UL)
  assert_eq(live_handles_of(WinHttp), http_before)
  let h2 = OwnedHandle::from_raw_kind(raw, WinHttp).unwrap()
  assert_eq(h2.close(), Ok(()))
  assert_eq(live_handles_of(WinHttp), http_before)
  assert_eq(live_handles(), total)
  assert_eq("\{HandleKind::CertStore}", "CertStore")
}

///|
fn drop_unclosed_kind_handles() -> Unit {
  let h = kind_handle(WinHttp)
  let s = kind_handle(CertStore)
  let k = kind_handle(Kernel)
  ignore((h.is_valid(), s.is_valid(), k.is_valid()))
}

///|
test "OwnedHandle finalizer dispatches on kind (WinHttp, CertStore, Kernel)" {
  // Regression: a WinHttp/CertStore handle must reach its own closer from the
  // C finalizer; feeding CertCloseStore a bogus value crashed the test exe.
  let total = live_handles()
  let http_before = live_handles_of(WinHttp)
  let store_before = live_handles_of(CertStore)
  drop_unclosed_kind_handles()
  assert_eq(live_handles_of(WinHttp), http_before)
  assert_eq(live_handles_of(CertStore), store_before)
  assert_eq(live_handles(), total)
}

///|
test "OwnedHandle::close_checked succeeds and is idempotent" {
  let before = live_handles()
  let raw = win32_test_create_dummy_handle()
  let h = OwnedHandle::from_raw(raw).unwrap()
  assert_eq(live_handles(), before + 1L)
  h.close_checked()
  assert_true(!h.is_valid())
  assert_eq(live_handles(), before)
  // Idempotent second checked close.
  h.close_checked()
  assert_eq(live_handles(), before)
}
