///|
test "Subscription cancel is idempotent and tracks active state (W7)" {
  let calls : Ref[Int32] = { val: 0, }
  let sub = Subscription::new(fn() { calls.val += 1 })
  assert_true(sub.is_active())
  sub.cancel()
  assert_true(!sub.is_active())
  sub.cancel()
  assert_eq(calls.val, 1)
}

///|
extern "C" fn win32_test_invoke_timer(timer_id : UInt64) -> Unit = "win32_test_invoke_timer"

///|
test "Subscription::with_active, empty, combine" {
  let empty = Subscription::empty()
  assert_true(!empty.is_active())
  empty.cancel()
  assert_true(!empty.is_active())

  let flag1 : Ref[Bool] = { val: true, }
  let flag2 : Ref[Bool] = { val: true, }
  let c1 : Ref[Int32] = { val: 0, }
  let c2 : Ref[Int32] = { val: 0, }
  let s1 = Subscription::with_active(
    fn() {
      c1.val += 1
      flag1.val = false
    },
    fn() { flag1.val },
  )
  let s2 = Subscription::with_active(
    fn() {
      c2.val += 1
      flag2.val = false
    },
    fn() { flag2.val },
  )
  let combined = Subscription::combine([s1, s2])
  assert_true(combined.is_active())
  s1.cancel()
  assert_true(combined.is_active()) // s2 still active
  combined.cancel()
  assert_true(!combined.is_active())
  assert_true(!s2.is_active())
  assert_eq(c1.val, 1)
  assert_eq(c2.val, 1)
  combined.cancel()
  assert_eq(c1.val, 1)
  assert_eq(c2.val, 1)
}

///|
test "on_timeout one-shot, repeat, and idempotent cancel" {
  let before = registered_timer_count()
  let hits : Ref[Int32] = { val: 0, }
  let sub = on_timeout(25, fn() { hits.val += 1 })
  assert_true(sub.is_active())
  assert_eq(registered_timer_count(), before + 1)
  let mut once_id = 0UL
  match timer_entries.val {
    Some(m) =>
      for id, _ in m {
        once_id = id
      }
    None => ()
  }
  assert_true(once_id != 0UL)
  win32_test_invoke_timer(once_id)
  assert_eq(hits.val, 1)
  assert_true(!sub.is_active())
  assert_eq(registered_timer_count(), before)
  // Second synthetic trigger after once=true is ignored, cancel is idempotent.
  win32_test_invoke_timer(once_id)
  sub.cancel()
  assert_eq(hits.val, 1)

  let rep_hits : Ref[Int32] = { val: 0, }
  let rep = on_timeout(10, fn() { rep_hits.val += 1 }, once=false)
  assert_true(rep.is_active())
  assert_eq(registered_timer_count(), before + 1)
  let mut rep_id = 0UL
  match timer_entries.val {
    Some(m) =>
      for id, _ in m {
        rep_id = id
      }
    None => ()
  }
  win32_test_invoke_timer(rep_id)
  win32_test_invoke_timer(rep_id)
  assert_eq(rep_hits.val, 2)
  assert_true(rep.is_active())
  rep.cancel()
  assert_true(!rep.is_active())
  assert_eq(registered_timer_count(), before)
  win32_test_invoke_timer(rep_id)
  assert_eq(rep_hits.val, 2)
}

///|
#cfg(not(platform="windows"))
test "user_default_locale_name and system_is_dark_mode on host" {
  assert_true(!system_is_dark_mode())
  let unavailable = try {
    ignore(user_default_locale_name())
    false
  } catch {
    e => e.is_unavailable()
  }
  assert_true(unavailable)
}

///|
test "MainLoopWaker coalesces 50 wakes, re-arms, and suppresses after close" {
  let base_sources = gil_source_count()
  let hits : Ref[Int32] = { val: 0, }
  let waker = MainLoopWaker::new(fn() { hits.val += 1 })
  assert_true(waker.is_active())
  // Zero-GIL: creating / waking a MainLoopWaker registers no GIL source.
  assert_eq(gil_source_count(), base_sources)
  for _ in 0..<50 {
    waker.wake()
  }
  assert_eq(drain_main_dispatches(), 1)
  assert_eq(hits.val, 1)

  // Re-arm after dispatch
  waker.wake()
  waker.wake()
  assert_eq(drain_main_dispatches(), 1)
  assert_eq(hits.val, 2)

  // Close suppresses firing and deactivates subscription
  let sub = waker.to_subscription()
  assert_true(sub.is_active())
  sub.cancel()
  assert_true(!waker.is_active())
  assert_true(!sub.is_active())
  waker.wake()
  assert_eq(drain_main_dispatches(), 0)
  assert_eq(hits.val, 2)
  waker.close() // idempotent
  assert_eq(gil_source_count(), base_sources)
}

///|
test "MainThreadMarker, is_main_thread, and dispatch_main (W6)" {
  assert_true(is_main_thread())
  assert_true(MainThreadMarker::obtain() is Some(_))
  ignore(MainThreadMarker::assert_main())
  let v : Int32 = MainThreadMarker::run_on_main(fn(_mtm) { 42 })
  assert_eq(v, 42)
  let worker_is_main : Ref[Bool] = { val: true, }
  let worker_marker_none : Ref[Bool] = { val: false, }
  let h = spawn_thread(fn() {
    worker_is_main.val = is_main_thread()
    worker_marker_none.val = MainThreadMarker::obtain() is None
    0U
  })
  assert_eq(wait_handle(h, 5000U), WAIT_OBJECT_0_RAW)
  assert_true(!worker_is_main.val)
  assert_true(worker_marker_none.val)
  let ran : Array[Int32] = []
  let woke : Ref[Int32] = { val: 0, }
  set_main_dispatcher(Some(fn() { woke.val += 1 }))
  defer set_main_dispatcher(None)
  dispatch_main(fn() { ran.push(1) })
  dispatch_main(fn() { ran.push(2) })
  assert_eq(woke.val, 2)
  assert_eq(drain_main_dispatches(), 2)
  assert_eq(ran, [1, 2])
}

///|
async test "MainThreadMarker::run_on_main_async works on main thread (W6)" {
  let v = MainThreadMarker::run_on_main_async(fn(_mtm) { 77 })
  assert_eq(v, 77)
}
