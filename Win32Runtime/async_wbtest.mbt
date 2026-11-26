///|
async test "async kit: sleep_ms, yield_now, with_timeout*, all_async, any_async (W4)" {
  sleep_ms(1)
  yield_now()
  let some_v = with_timeout_ms(200, fn() { 11 })
  assert_eq(some_v, Some(11))
  let none_v = with_timeout_ms(10, async fn() {
    sleep_ms(200)
    11
  })
  assert_eq(none_v, None)
  let ok_v = with_timeout(200, fn() { 22 })
  assert_eq(ok_v, 22)
  let timed_out = try {
    ignore(
      with_timeout(10, async fn() {
        sleep_ms(200)
        22
      }),
    )
    false
  } catch {
    e => e.is_timeout()
  }
  assert_true(timed_out)
  let all_res = all_async([
    async fn() {
      sleep_ms(5)
      1
    },
    fn() { 2 },
    fn() { 3 },
  ])
  assert_eq(all_res, [1, 2, 3])
  let first = any_async([
    async fn() {
      sleep_ms(200)
      "slow"
    },
    async fn() {
      sleep_ms(1)
      "fast"
    },
  ])
  assert_eq(first, "fast")
}

///|
test "run_async executes async entrypoint synchronously on host" {
  let done : Ref[Bool] = { val: false, }
  run_async(async fn() {
    sleep_ms(1)
    done.val = true
  })
  assert_true(done.val)
}

///|
async test "with_async_scope, AsyncTask, and AsyncQueue" {
  let q : AsyncQueue[Int32] = AsyncQueue::unbounded()
  assert_true(q.try_put(10))
  assert_eq(q.try_get(), Some(10))
  assert_eq(q.try_get(), None)
  let bq : AsyncQueue[String] = AsyncQueue::bounded(2)
  assert_true(bq.try_put("a"))
  assert_true(bq.try_put("b"))
  assert_true(!bq.try_put("c"))
  assert_eq(bq.get(), "a")
  assert_eq(bq.get(), "b")
  bq.close()

  let deferred : Ref[Bool] = { val: false, }
  let sum : Ref[Int32] = { val: 0, }
  with_async_scope(async fn(scope) {
    scope.add_defer(fn() nocancel { deferred.val = true })
    let t1 = scope.spawn(async fn() {
      sleep_ms(1)
      q.put(7)
      20
    })
    let t2 = scope.spawn(async fn() {
      let v = q.get()
      v + 2
    })
    scope.spawn_bg(async fn() {
      sleep_ms(1)
      sum.val += 1
    })
    let r1 = t1.wait()
    let r2 = t2.wait()
    sum.val += r1 + r2
  })
  assert_true(deferred.val)
  assert_eq(sum.val, 30)
}

///|
async test "all_async and any_async respect max_concurrent" {
  let active : Ref[Int32] = { val: 0, }
  let max_seen : Ref[Int32] = { val: 0, }
  let tasks : Array[async () -> Int32] = Array::makei(8, fn(i) {
    async fn() {
      active.val += 1
      if active.val > max_seen.val {
        max_seen.val = active.val
      }
      defer {
        active.val -= 1
      }
      sleep_ms(5)
      i * 3
    }
  })
  let all_res = all_async(tasks[:], max_concurrent=2)
  assert_eq(all_res, [0, 3, 6, 9, 12, 15, 18, 21])
  assert_true(max_seen.val >= 1 && max_seen.val <= 2)

  active.val = 0
  max_seen.val = 0
  let any_tasks : Array[async () -> String] = Array::makei(6, fn(i) {
    async fn() {
      active.val += 1
      if active.val > max_seen.val {
        max_seen.val = active.val
      }
      defer {
        active.val -= 1
      }
      if i < 2 {
        sleep_ms(5)
        fail("skip")
      }
      sleep_ms(if i == 3 { 1 } else { 30 })
      "ok-\{i}"
    }
  })
  let first = any_async(any_tasks[:], max_concurrent=2, allow_failure=true)
  assert_eq(first, "ok-3")
  assert_true(max_seen.val >= 1 && max_seen.val <= 2)
}
