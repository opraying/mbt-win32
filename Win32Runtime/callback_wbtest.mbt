///|
extern "C" fn win32_test_invoke_wndproc(
  hwnd : UInt64,
  msg : UInt32,
  wparam : UInt64,
  lparam : UInt64,
) -> Int64 = "win32_test_invoke_wndproc"

///|
test "wndproc_addr returns non-zero trampoline address" {
  let addr = wndproc_addr()
  assert_true(addr != 0UL)
}

///|
test "wndproc per-hwnd dispatch, default fallback, and unregister roundtrip" {
  let hwnd1 : UInt64 = 0x1001UL
  let hwnd2 : UInt64 = 0x2002UL
  let before = registered_wndproc_count()

  // Clear default first to test completely unhandled fallback.
  set_default_wndproc(None)
  assert_eq(win32_test_invoke_wndproc(hwnd1, 0x0401U, 10UL, 20UL), 0L)

  // Install default/create handler (simulates WM_CREATE before HWND is registered).
  let seen_default : Array[UInt32] = []
  set_default_wndproc(
    Some(fn(_h, msg, wp, lp) {
      seen_default.push(msg)
      if msg == 0x0001U {
        // WM_CREATE handled
        (wp + lp).reinterpret_as_int64()
      } else {
        WNDPROC_DEFAULT
      }
    }),
  )
  assert_eq(win32_test_invoke_wndproc(hwnd1, 0x0001U, 3UL, 4UL), 7L)
  // Unhandled message from default returns WNDPROC_DEFAULT -> trampoline returns 0.
  assert_eq(win32_test_invoke_wndproc(hwnd1, 0x0002U, 0UL, 0UL), 0L)
  assert_eq(seen_default.length(), 2)

  // Register per-HWND handler; it takes precedence over default.
  register_wndproc(hwnd1, fn(h, msg, wp, lp) {
    if h == hwnd1 && msg == 0x8001U {
      (wp * 10UL + lp).reinterpret_as_int64()
    } else {
      WNDPROC_DEFAULT
    }
  })
  assert_eq(registered_wndproc_count(), before + 1)
  assert_eq(win32_test_invoke_wndproc(hwnd1, 0x8001U, 4UL, 2UL), 42L)
  // Per-HWND handler returning WNDPROC_DEFAULT does not invoke default handler.
  assert_eq(win32_test_invoke_wndproc(hwnd1, 0x0001U, 5UL, 6UL), 0L)
  assert_eq(seen_default.length(), 2)

  // Unregistered hwnd2 still routes to default handler.
  assert_eq(win32_test_invoke_wndproc(hwnd2, 0x0001U, 10UL, 5UL), 15L)
  assert_eq(seen_default.length(), 3)

  // Re-entrant dispatch (handler invokes C trampoline nested inside GIL).
  register_wndproc(hwnd2, fn(_h, msg, wp, lp) {
    if msg == 0x8002U {
      100L + win32_test_invoke_wndproc(hwnd1, 0x8001U, wp, lp)
    } else {
      WNDPROC_DEFAULT
    }
  })
  assert_eq(win32_test_invoke_wndproc(hwnd2, 0x8002U, 4UL, 2UL), 142L)

  // Cleanup and verify 0 leaked registrations.
  unregister_wndproc(hwnd1)
  unregister_wndproc(hwnd2)
  set_default_wndproc(None)
  assert_eq(registered_wndproc_count(), before)
  assert_eq(win32_test_invoke_wndproc(hwnd1, 0x8001U, 4UL, 2UL), 0L)
}

///|
extern "C" fn win32_test_invoke_subclassproc(
  hwnd : UInt64,
  msg : UInt32,
  wparam : UInt64,
  lparam : UInt64,
  u_id_subclass : UInt64,
  dw_ref_data : UInt64,
) -> Int64 = "win32_test_invoke_subclassproc"

///|
test "subclassproc 6-arg dispatch, default fallback, and unregister" {
  assert_true(subclassproc_addr() != 0UL)
  let hwnd : UInt64 = 0x3003UL
  let sub_id : UInt64 = 42UL
  let before = registered_subclassproc_count()
  assert_eq(
    win32_test_invoke_subclassproc(hwnd, 0x0400U, 1UL, 2UL, sub_id, 99UL),
    0L,
  )
  register_subclassproc(hwnd, sub_id, fn(h, msg, wp, lp, uid, ref_data) {
    if h == hwnd && uid == sub_id && msg == 0x0401U {
      (wp + lp + ref_data).reinterpret_as_int64()
    } else {
      SUBCLASSPROC_DEFAULT
    }
  })
  assert_eq(registered_subclassproc_count(), before + 1)
  assert_eq(
    win32_test_invoke_subclassproc(hwnd, 0x0401U, 10UL, 20UL, sub_id, 70UL),
    100L,
  )
  assert_eq(
    win32_test_invoke_subclassproc(hwnd, 0x0402U, 10UL, 20UL, sub_id, 70UL),
    0L,
  )
  unregister_subclassproc(hwnd, sub_id)
  assert_eq(registered_subclassproc_count(), before)
}

///|
test "EventSubscription idempotent unsubscribe and to_subscription" {
  let revoked : Array[Int64] = []
  let sub = EventSubscription::new(77L, fn(tok) { revoked.push(tok) })
  assert_eq(sub.token(), 77L)
  assert_true(sub.is_active())
  sub.unsubscribe()
  assert_false(sub.is_active())
  assert_eq(revoked, [77L])
  sub.unsubscribe()
  assert_eq(revoked, [77L])

  let revoked2 : Array[Int64] = []
  let sub2 = EventSubscription::new(88L, fn(tok) { revoked2.push(tok) })
  let base = sub2.to_subscription()
  base.cancel()
  base.cancel()
  assert_false(sub2.is_active())
  assert_eq(revoked2, [88L])
}

///|
test "WinRtDelegate::subscribe_token lifecycle and error rollback" {
  let _ : (Int32) -> Unit = exit_process
  let revoked : Array[Int64] = []
  let iid = iid_iunknown()
  let sub = WinRtDelegate::subscribe_token(
    iid,
    fn(_a, _b) { 0 },
    fn(_com) { 99L },
    fn(tok) { revoked.push(tok) },
  )
  assert_eq(sub.token(), 99L)
  assert_true(sub.is_active())
  sub.unsubscribe()
  assert_false(sub.is_active())
  assert_eq(revoked, [99L])
  sub.unsubscribe()
  assert_eq(revoked, [99L])

  let failed = try {
    ignore(
      WinRtDelegate::subscribe_token(
        iid,
        fn(_a, _b) { 0 },
        fn(_com) raise Win32Failure { raise_hresult(-2147467259) },
        fn(tok) { revoked.push(tok) },
      ),
    )
    false
  } catch {
    e => e.code() == 0x80004005U
  }
  assert_true(failed)
  assert_eq(revoked, [99L])
}
