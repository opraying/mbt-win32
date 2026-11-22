///|
test "Subscription cancel is idempotent and tracks active state (W7)" {
  let calls : Ref[Int] = { val: 0 }
  let sub = Subscription::new(fn() { calls.val += 1 })
  assert_true(sub.is_active())
  sub.cancel()
  assert_true(!sub.is_active())
  sub.cancel()
  assert_eq(calls.val, 1)
}

///|
test "MainThreadMarker, is_main_thread, and dispatch_main (W6)" {
  assert_true(is_main_thread())
  assert_true(MainThreadMarker::obtain() is Some(_))
  ignore(MainThreadMarker::assert_main())
  let v : Int = MainThreadMarker::run_on_main(fn(_mtm) { 42 })
  assert_eq(v, 42)
  let worker_is_main : Ref[Bool] = { val: true }
  let worker_marker_none : Ref[Bool] = { val: false }
  let h = spawn_thread(fn() {
    worker_is_main.val = is_main_thread()
    worker_marker_none.val = MainThreadMarker::obtain() is None
    0U
  })
  assert_eq(wait_handle(h, 5000U), WAIT_OBJECT_0_RAW)
  assert_true(!worker_is_main.val)
  assert_true(worker_marker_none.val)
  let ran : Array[Int] = []
  let woke : Ref[Int] = { val: 0 }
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
