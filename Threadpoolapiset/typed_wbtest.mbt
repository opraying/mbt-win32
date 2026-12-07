///|
/// Host & Windows unit tests for Threadpoolapiset typed & GIL-aware wrappers.

///|
#cfg(not(platform="windows"))
test "Threadpoolapiset host creation fails cleanly without leaking callback slots or GIL sources" {
  let base_cbs = live_threadpool_callbacks()
  let base_sources = @Win32Runtime.gil_sources()

  let work_failed = try {
    ignore(ThreadpoolWork::new(fn() { () }))
    false
  } catch {
    _ => true
  }
  assert_true(work_failed)
  assert_eq(live_threadpool_callbacks(), base_cbs)
  assert_eq(@Win32Runtime.gil_sources(), base_sources)

  let submit_failed = try {
    ignore(submit_work(fn() { () }))
    false
  } catch {
    _ => true
  }
  assert_true(submit_failed)
  assert_eq(live_threadpool_callbacks(), base_cbs)
  assert_eq(@Win32Runtime.gil_sources(), base_sources)

  let timer_failed = try {
    ignore(ThreadpoolTimer::new(fn() { () }, 10U, 0U))
    false
  } catch {
    _ => true
  }
  assert_true(timer_failed)
  assert_eq(live_threadpool_callbacks(), base_cbs)
  assert_eq(@Win32Runtime.gil_sources(), base_sources)

  // Host safe stubs do not crash and return expected defaults.
  assert_eq(try_create_threadpool(0UL), Ok(0UL))
  assert_eq(try_create_threadpool_cleanup_group(), Ok(0UL))
  try_close_threadpool(0UL)
  try_close_threadpool_cleanup_group(0UL)
  try_close_threadpool_work(0UL)
  try_close_threadpool_timer(0UL)
  try_close_threadpool_wait(0UL)
  try_close_threadpool_io(0UL)
  try_submit_threadpool_work(0UL)
  try_wait_for_threadpool_work_callbacks(0UL, 0)
  try_wait_for_threadpool_timer_callbacks(0UL, 0)
}

///|
#cfg(platform="windows")
test "Threadpoolapiset ThreadpoolWork submit, wait, close, and GC drop" {
  let base_cbs = live_threadpool_callbacks()
  let base_sources = @Win32Runtime.gil_sources()
  let hits : Ref[Int32] = { val: 0, }

  let w = ThreadpoolWork::new(fn() { hits.val += 1 })
  w.submit()
  w.submit()
  w.wait()
  assert_eq(hits.val, 2)
  w.close()
  // Idempotent close
  w.close()
  assert_eq(live_threadpool_callbacks(), base_cbs)
  assert_eq(@Win32Runtime.gil_sources(), base_sources)
}
