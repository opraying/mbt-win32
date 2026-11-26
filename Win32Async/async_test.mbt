///|
extern "C" fn fake_async_new(
  status : Int32,
  error : Int32,
  result : UInt64,
) -> UInt64 = "win32_test_fake_async_new"

///|
extern "C" fn fake_async_complete(
  raw : UInt64,
  status : Int32,
  error : Int32,
  result : UInt64,
  delay_ms : UInt32,
) -> Int32 = "win32_test_fake_async_complete"

///|
extern "C" fn fake_async_progress_complete(
  raw : UInt64,
  count : UInt32,
  status : Int32,
  error : Int32,
  result : UInt64,
  delay_ms : UInt32,
) -> Int32 = "win32_test_fake_async_progress_complete"

///|
extern "C" fn fake_async_live() -> Int64 = "win32_test_fake_async_live"

///|
fn guid(s : String) -> @Win32Runtime.Guid {
  @Win32Runtime.Guid::parse(s).unwrap()
}

///|
fn fake_op(
  status : Int32,
  result : UInt64,
) -> @Win32Runtime.AsyncOperation[UInt64] {
  @Win32Runtime.AsyncOperation::new(
    @Win32Runtime.ComPtr::from_raw(fake_async_new(status, 0, result)).unwrap(),
    handler_iid=guid("fcdcf02c-e5d8-4478-915a-4d90b74b83a5"),
    completed_slot=6,
    results_slot=8,
    result_size=8,
    b => @Win32Runtime.read_u64_le_fixed(b, 0),
  )
}

///|
fn fake_progress_op() -> @Win32Runtime.AsyncOperationWithProgress[
  UInt64,
  UInt64,
] {
  @Win32Runtime.AsyncOperationWithProgress::new(
    @Win32Runtime.ComPtr::from_raw(fake_async_new(0x200, 0, 0UL)).unwrap(),
    handler_iid=guid("e85df41d-6aa7-46e3-a8e2-f009d840c627"),
    progress_iid=guid("55690902-0aab-421a-8778-f8ce5026d758"),
    result_size=8,
    b => @Win32Runtime.read_u64_le_fixed(b, 0),
    v => v,
  )
}

///|
fn counters() -> (Int64, Int64, Int64, Int64, Int64) {
  (
    fake_async_live(),
    @Win32Runtime.live_winrt_async_handlers(),
    @Win32Runtime.live_winrt_async_wakers(),
    @Win32Runtime.live_winrt_delegates(),
    @Win32Runtime.gil_sources(),
  )
}

///|
async fn settle(base : (Int64, Int64, Int64, Int64, Int64)) -> Unit {
  for _ in 0..<200 {
    if counters() == base {
      return
    }
    @async.sleep(5)
  }
}

///|
async fn finished_and_errors() -> Unit {
  let base = counters()
  let done = fake_op(1, 7UL)
  assert_eq(@Win32Runtime.wait_async(done), 7UL)
  done.release()
  let later = fake_op(0, 0UL)
  assert_eq(fake_async_complete(later.as_com().raw(), 1, 0, 42UL, 20U), 1)
  assert_eq(@Win32Runtime.wait_async(later), 42UL)
  later.release()
  let bad = fake_op(0, 0UL)
  assert_eq(fake_async_complete(bad.as_com().raw(), 3, 0x80070005, 0UL, 10U), 1)
  let code = try {
    ignore(@Win32Runtime.wait_async(bad))
    0
  } catch {
    @Win32Runtime.HResultError(hr) => hr
    _ => -1
  }
  assert_eq(code, 0x80070005)
  bad.release()
  settle(base)
  assert_eq(counters(), base)
}

///|
async fn concurrent_awaits() -> Unit {
  let base = counters()
  let a = fake_op(0, 0UL)
  let b = fake_op(0, 0UL)
  assert_eq(fake_async_complete(a.as_com().raw(), 1, 0, 1UL, 60U), 1)
  assert_eq(fake_async_complete(b.as_com().raw(), 1, 0, 2UL, 30U), 1)
  let ticks : Ref[Int32] = { val: 0, }
  let order : Array[UInt64] = []
  @async.with_task_group(g => {
    g.spawn_bg(() => order.push(@Win32Runtime.wait_async(a)))
    g.spawn_bg(() => order.push(@Win32Runtime.wait_async(b)))
    g.spawn_bg(() => {
      for _ in 0..<5 {
        @async.sleep(5)
        ticks.val += 1
      }
    })
  })
  assert_eq(order, [2UL, 1UL])
  assert_eq(ticks.val, 5)
  a.release()
  b.release()
  settle(base)
  assert_eq(counters(), base)
}

///|
async fn cancellation() -> Unit {
  let base = counters()
  let never = fake_op(0, 0UL)
  let r = @async.with_timeout_opt(20, () => @Win32Runtime.wait_async(never))
  assert_eq(r, None)
  assert_eq(never.status(), Canceled)
  never.release()
  // A timeout racing a slow completion: whichever wins, nothing leaks.
  let slow = fake_op(0, 0UL)
  assert_eq(fake_async_complete(slow.as_com().raw(), 1, 0, 5UL, 30U), 1)
  ignore(@async.with_timeout_opt(10, () => @Win32Runtime.wait_async(slow)))
  slow.release()
  settle(base)
  assert_eq(counters(), base)
}

///|
async fn progress_reports() -> Unit {
  let base = counters()
  let op = fake_progress_op()
  assert_eq(
    fake_async_progress_complete(op.as_com().raw(), 4U, 1, 0, 99UL, 10U),
    1,
  )
  let seen : Array[UInt64] = []
  let v = @Win32Runtime.wait_async_with_progress(op, p => seen.push(p))
  assert_eq(v, 99UL)
  assert_true(seen.length() >= 1)
  assert_eq(seen[seen.length() - 1], 40UL)
  op.release()
  settle(base)
  assert_eq(counters(), base)
}

///|
fn blocking_progress() -> Unit raise {
  let base = counters()
  let op = fake_progress_op()
  let seen : Array[UInt64] = []
  op.on_progress(p => seen.push(p))
  assert_eq(
    fake_async_progress_complete(op.as_com().raw(), 3U, 1, 0, 8UL, 0U),
    1,
  )
  assert_eq(op.wait(), 8UL)
  assert_eq(seen, [10UL, 20UL, 30UL])
  op.release()
  assert_eq(counters(), base)
}

///|
/// Async tests run concurrently; the leak checks need these in sequence.
async test "wait_async: completion, errors, concurrency, cancellation, progress" {
  finished_and_errors()
  concurrent_awaits()
  cancellation()
  progress_reports()
  blocking_progress()
}
