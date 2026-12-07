///|
/// Host & Windows unit tests for Synchapi GIL-releasing sleep and wait wrappers.

///|
test "Synchapi sleep_ms releases the MoonBit GIL for concurrent worker threads" {
  let ran : Ref[Int32] = { val: 0, }
  @Win32Runtime.with_threads(fn() raise {
    let worker = @Win32Runtime.spawn_thread(fn() {
      for _ in 0..<20 {
        ran.val += 1
      }
      1U
    })
    // While main thread sleeps in sleep_ms, the GIL is released so the worker
    // thread can enter the GIL and run MoonBit code without deadlocking.
    sleep_ms(20U)
    assert_eq(@Win32Runtime.join_thread(worker), 1U)
    assert_true(worker.close() is Ok(_))
  })
  assert_eq(ran.val, 20)
  assert_eq(@Win32Runtime.gil_sources(), 0L)
}

///|
test "Synchapi WaitResult Eq/Show and host wait error guards" {
  assert_true(WaitResult::Signaled(0) == WaitResult::Signaled(0))
  assert_true(WaitResult::Signaled(0) != WaitResult::TimedOut)
  assert_eq(WaitResult::Signaled(2).to_string(), "Signaled(2)")
  assert_eq(WaitResult::Abandoned(1).to_string(), "Abandoned(1)")
  assert_eq(WaitResult::TimedOut.to_string(), "TimedOut")
  assert_eq(INFINITE_WAIT, 0xFFFFFFFFU)
  check_synchapi_platform()
}

///|
#cfg(not(platform="windows"))
fn check_synchapi_platform() -> Unit raise {
  let ev_err = try {
    ignore(Event::new(true, false))
    false
  } catch {
    _ => true
  }
  assert_true(ev_err)

  let h = @Win32Runtime.OwnedHandle::from_raw(1UL).unwrap()
  defer ignore(h.take())
  let w1_err = try {
    ignore(wait_one(h, 0U))
    false
  } catch {
    e => e.code() == 50U
  }
  assert_true(w1_err)
  assert_eq(wait_owned(h, 0U), 0U)
}

///|
#cfg(platform="windows")
fn check_synchapi_platform() -> Unit raise {
  let ev = Event::new(true, false)
  defer ev.close()
  assert_false(ev.wait(0U))
  ev.set()
  assert_true(ev.wait(100U))
  ev.reset()
  assert_false(ev.wait(0U))
}
