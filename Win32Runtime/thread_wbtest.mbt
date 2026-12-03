///|
test "spawn_thread runs closure under GIL and joins exit code" {
  let counter : Ref[Int32] = { val: 0, }
  let held_in_worker : Ref[Bool] = { val: false, }
  let h = spawn_thread(fn() {
    held_in_worker.val = gil_held()
    counter.val += 1
    42U
  })
  // Spawning thread adopted the GIL; the worker cannot run until we release it.
  assert_true(gil_held())
  assert_true(gil_adopted())
  assert_eq(gil_sources(), 1L)
  assert_eq(join_thread(h), 42U)
  assert_true(held_in_worker.val)
  assert_eq(counter.val, 1)
  assert_eq(live_threads(), 0)
  // Last source gone: ownership was given back at the end of join_thread.
  assert_eq(gil_sources(), 0L)
  assert_false(gil_held())
  assert_false(gil_adopted())
  assert_true(h.close() is Ok(_))
}

///|
test "spawn_thread many workers serialize on shared state" {
  let counter : Ref[Int32] = { val: 0, }
  let hs : Array[OwnedHandle] = []
  for i in 0..<8 {
    hs.push(
      spawn_thread(fn() {
        for _ in 0..<1000 {
          counter.val += 1
        }
        i.reinterpret_as_uint()
      }),
    )
  }
  for i, h in hs {
    assert_eq(join_thread(h), i.reinterpret_as_uint())
    assert_true(h.close() is Ok(_))
  }
  assert_eq(counter.val, 8000)
  assert_eq(live_threads(), 0)
}

///|
extern "C" fn test_gil_free_elsewhere_ffi() -> Int32 = "win32_test_gil_free_elsewhere"

///|
extern "C" fn test_gil_foreign_callback_ffi() -> Int32 = "win32_test_gil_foreign_callback"

///|
extern "C" fn test_gil_restore_race_ffi() -> Int32 = "win32_test_gil_restore_race"

///|
test "win32_gil_restore waits for exiting foreign callback when sources drop to 0" {
  assert_false(gil_held())
  assert_eq(test_gil_restore_race_ffi(), 1)
  assert_eq(gil_sources(), 0L)
  assert_false(gil_held())
  assert_eq(test_gil_free_elsewhere_ffi(), 1)
}

///|
test "with_threads adopts on entry, releases on exit, nests" {
  assert_false(gil_held())
  assert_eq(test_gil_free_elsewhere_ffi(), 1)
  let r = with_threads(fn() raise {
    assert_true(gil_held())
    assert_true(gil_adopted())
    assert_eq(gil_sources(), 1L)
    // Another OS thread cannot take the GIL while we own it.
    assert_eq(test_gil_free_elsewhere_ffi(), 0)
    let inner = with_threads(fn() raise {
      assert_eq(gil_sources(), 2L)
      7
    })
    // Inner scope closed: still owned by the outer one.
    assert_eq(gil_sources(), 1L)
    assert_true(gil_held())
    inner + 1
  })
  assert_eq(r, 8)
  assert_eq(gil_sources(), 0L)
  assert_false(gil_held())
  assert_eq(test_gil_free_elsewhere_ffi(), 1)
}

///|
test "with_threads releases when f raises" {
  let held_inside : Ref[Bool] = { val: false, }
  let res : Result[Int32, Win32Failure] = Ok(
    with_threads(fn() -> Int32 raise Win32Failure {
      held_inside.val = gil_held()
      raise Win32ErrorCode(5U)
    }),
  ) catch {
    e => Err(e)
  }
  assert_true(held_inside.val)
  assert_true(res is Err(Win32ErrorCode(5U)))
  assert_eq(gil_sources(), 0L)
  assert_false(gil_held())
}

///|
test "ThreadScope keeps ownership across workers; close is idempotent" {
  let scope = ThreadScope::enter()
  let total : Ref[Int32] = { val: 0, }
  for i in 0..<3 {
    let h = spawn_thread(fn() {
      total.val += i
      0U
    })
    ignore(join_thread(h))
    assert_true(h.close() is Ok(_))
    // Worker finished but the scope is still a source.
    assert_true(gil_held())
    assert_eq(gil_sources(), 1L)
  }
  assert_eq(total.val, 3)
  assert_true(scope.is_open())
  scope.close()
  scope.close()
  assert_false(scope.is_open())
  assert_eq(gil_sources(), 0L)
  assert_false(gil_held())
}

///|
test "worker spawning a nested worker never adopts on the worker thread" {
  let log : Array[String] = []
  let h = spawn_thread(fn() {
    let adopted_before = gil_adopted()
    let inner = spawn_thread(fn() {
      log.push("inner")
      2U
    }) catch {
      _ => return 99U
    }
    // A source created on a worker only counts; the worker never adopts.
    let adopted_after = gil_adopted()
    let code = join_thread(inner) catch { _ => 98U }
    ignore(inner.close())
    log.push("outer")
    if adopted_before || adopted_after {
      97U
    } else {
      code
    }
  })
  assert_eq(join_thread(h), 2U)
  assert_true(h.close() is Ok(_))
  assert_eq(log, ["inner", "outer"])
  assert_eq(gil_sources(), 0L)
  assert_false(gil_held())
  // No thread kept the lock (a worker that adopted would have died holding it).
  assert_eq(test_gil_free_elsewhere_ffi(), 1)
}

///|
test "foreign callback after release acquires the GIL normally" {
  // Own and give back ownership once, then a callback arrives on a new thread.
  let h = spawn_thread(fn() { 0U })
  ignore(join_thread(h))
  assert_true(h.close() is Ok(_))
  assert_false(gil_held())
  // bits: 1 acquired | 2 held inside | 4 foreign-flagged; never 8 (adopted
  // by a source created inside) or 16 (still held after exit).
  assert_eq(test_gil_foreign_callback_ffi(), 7)
  assert_eq(gil_sources(), 0L)
  assert_eq(test_gil_free_elsewhere_ffi(), 1)
  // Main can adopt again afterwards.
  let r = with_threads(fn() { gil_held() })
  assert_true(r)
  assert_false(gil_held())
}

///|
test "is_realtime_thread returns false on normal host thread" {
  assert_false(is_realtime_thread())
}
