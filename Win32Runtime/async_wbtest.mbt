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
  let done : Ref[Bool] = { val: false }
  run_async(async fn() {
    sleep_ms(1)
    done.val = true
  })
  assert_true(done.val)
}
