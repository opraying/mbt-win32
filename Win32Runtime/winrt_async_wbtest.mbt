///|
extern "C" fn test_fake_async_new(
  status : Int32,
  error : Int32,
  result : UInt64,
) -> UInt64 = "win32_test_fake_async_new"

///|
extern "C" fn test_fake_async_complete(
  raw : UInt64,
  status : Int32,
  error : Int32,
  result : UInt64,
  delay_ms : UInt32,
) -> Int32 = "win32_test_fake_async_complete"

///|
extern "C" fn test_fake_async_live() -> Int64 = "win32_test_fake_async_live"

///|
/// A fake `IAsyncOperation<UInt64>` (`winrt_async.c`) as a typed operation.
fn fake_op(
  status : Int32,
  error : Int32,
  result : UInt64,
) -> AsyncOperation[UInt64] {
  let raw = test_fake_async_new(status, error, result)
  AsyncOperation::new(
    ComPtr::from_raw(raw).unwrap(),
    handler_iid=rt_guid("fcdcf02c-e5d8-4478-915a-4d90b74b83a5"),
    completed_slot=6,
    results_slot=8,
    result_size=8,
    b => read_u64_le_fixed(b, 0),
  )
}

///|
fn async_counters() -> (Int64, Int64, Int64, Int32) {
  (
    test_fake_async_live(),
    live_winrt_async_handlers(),
    live_winrt_delegates(),
    live_winrt_delegate_handlers(),
  )
}

///|
test "AsyncOperation: completed / error / action results" {
  let base = async_counters()
  let ok = fake_op(1, 0, 42UL)
  assert_eq(ok.status(), Completed)
  assert_eq(ok.id(), 7U)
  assert_eq(ok.wait(), 42UL)
  assert_eq(ok.wait(timeout_ms=0), 42UL) // again after completion
  ok.release()
  ok.release() // idempotent
  let bad = fake_op(3, 0x80070002, 0UL)
  let err = try {
    ignore(bad.wait())
    "no error"
  } catch {
    HResultError(hr) => hr.reinterpret_as_uint().to_string(radix=16)
    e => e.to_string()
  }
  assert_eq(err, "80070002")
  assert_eq(bad.error_code(), 0x80070002)
  bad.release()
  // IAsyncAction shape: GetResults without an out value.
  let act = async_action_from_com(
    ComPtr::from_raw(test_fake_async_new(0x101, 0, 0UL)).unwrap(),
  )
  act.wait()
  act.release()
  assert_eq(async_counters(), base)
}

///|
test "AsyncOperation: cancel and timeout raise, nothing leaks" {
  let base = async_counters()
  let op = fake_op(0, 0, 0UL)
  assert_eq(op.status(), Started)
  op.cancel()
  assert_eq(op.status(), Canceled)
  let e1 = try {
    ignore(op.wait())
    0
  } catch {
    HResultError(hr) => hr
    _ => -1
  }
  assert_eq(e1, E_ASYNC_CANCELED)
  op.release()
  // A pending operation that never completes: the timed-out wait cancels it.
  let slow = fake_op(0, 0, 0UL)
  let e2 = try {
    ignore(slow.wait_poll(timeout_ms=5))
    0
  } catch {
    HResultError(hr) => hr
    _ => -1
  }
  assert_eq(e2, E_ASYNC_TIMEOUT)
  assert_eq(slow.status(), Canceled)
  slow.release()
  let slow2 = fake_op(0, 0, 0UL)
  let e3 = try {
    ignore(slow2.wait(timeout_ms=5))
    0
  } catch {
    HResultError(hr) => hr
    _ => -1
  }
  assert_eq(e3, E_ASYNC_TIMEOUT)
  slow2.release()
  assert_eq(async_counters(), base)
}

///|
test "AsyncOperation: completion on another thread (wait / wait_poll)" {
  let base = async_counters()
  let op = fake_op(0, 0, 0UL)
  assert_eq(test_fake_async_complete(op.as_com().raw(), 1, 0, 99UL, 20U), 1)
  assert_eq(op.wait_poll(timeout_ms=5000), 99UL)
  op.release()
  let failing = fake_op(0, 0, 0UL)
  assert_eq(
    test_fake_async_complete(failing.as_com().raw(), 3, 0x80070005, 0UL, 10U),
    1,
  )
  let msg = try {
    ignore(failing.wait_poll(timeout_ms=5000))
    ""
  } catch {
    e => e.to_string()
  }
  assert_true(msg.has_prefix("HResult(0x80070005)"))
  failing.release()
  // Let the completer threads drop their references.
  for _ in 0..<200 {
    if async_counters() == base {
      break
    }
    sleep_ms_gil_released(5)
  }
  assert_eq(async_counters(), base)
}

///|
test "AsyncOperation::on_completed: immediate, cross-thread, dropped on release" {
  let base = async_counters()
  // Already completed: runs during on_completed (put_Completed fires at once).
  let seen : Array[String] = []
  let done = fake_op(1, 0, 5UL)
  done.on_completed(r => {
    seen.push(
      match r {
        Ok(v) => "ok \{v}"
        Err(e) => "err \{e.code()}"
      },
    )
  })
  assert_eq(seen, ["ok 5"])
  // A second handler is refused.
  let again = try {
    done.on_completed(_ => ())
    0
  } catch {
    HResultError(hr) => hr
    _ => -1
  }
  assert_eq(again, E_ILLEGAL_DELEGATE_ASSIGNMENT)
  done.release()
  // Completed on another thread: runs (GIL entered) while this thread parks.
  let later = fake_op(0, 0, 0UL)
  later.on_completed(r => {
    seen.push(
      match r {
        Ok(v) => "ok \{v}"
        Err(e) => "err \{e.code()}"
      },
    )
  })
  assert_eq(
    test_fake_async_complete(later.as_com().raw(), 3, 0x80004004, 0UL, 10U),
    1,
  )
  // wait() with a callback attached polls; the callback runs meanwhile.
  let r = try {
    ignore(later.wait(timeout_ms=5000))
    0
  } catch {
    HResultError(hr) => hr
    _ => -1
  }
  assert_eq(r, 0x80004004)
  for _ in 0..<200 {
    if seen.length() == 2 {
      break
    }
    sleep_ms_gil_released(5)
  }
  assert_eq(seen, ["ok 5", "err 2147500036"])
  later.release()
  // Released before completion: the callback never runs.
  let dropped = fake_op(0, 0, 0UL)
  dropped.on_completed(_ => seen.push("dropped ran"))
  let raw = dropped.as_com().raw()
  assert_eq(test_fake_async_complete(raw, 1, 0, 1UL, 30U), 1)
  dropped.release()
  for _ in 0..<200 {
    if async_counters() == base {
      break
    }
    sleep_ms_gil_released(5)
  }
  assert_eq(seen.length(), 2)
  assert_eq(async_counters(), base)
}

///|
test "AsyncOperationWithProgress::new_struct_progress (>8B ptr & <=8B inline)" {
  let base = async_counters()
  let base_com = live_com_ptrs()
  let iid_op = rt_guid("22222222-3333-4444-5555-666677778888")
  let iid_h = rt_guid("fcdcf02c-e5d8-4478-915a-4d90b74b83a5")
  let iid_p = rt_guid("11111111-2222-3333-4444-555566667777")

  let mut captured_prog : ComPtr? = None
  let obj = ComObject::new(
    [iid_op],
    [
      // slot 6: put_Progress(handler)
      args => captured_prog = Some(borrow_com(args[0])),
      _ => (),
      _ => (),
      _ => (),
      _ => (),
    ],
    inspectable=true,
  )
  let op = AsyncOperationWithProgress::new_struct_progress(
    obj.com().clone(),
    handler_iid=iid_h,
    progress_iid=iid_p,
    result_size=8,
    progress_size=24,
    b => read_u64_le_fixed(b, 0),
    fn(bytes) {
      (read_u32_le(bytes, 0), read_u64_le(bytes, 8), read_u64_le(bytes, 16))
    },
  )
  let reports : Array[(UInt32, UInt64, UInt64)] = []
  op.on_progress(r => reports.push(r))
  let prog_ptr = captured_prog.unwrap()
  let payload = FixedArray::make(24, b'\x00')
  write_u32_le(payload, 0, 7U)
  write_u64_le(payload, 8, 1024UL)
  write_u64_le(payload, 16, 4096UL)
  let pbytes = Bytes::from_array(payload)
  assert_eq(prog_ptr.call2(3, obj.com().raw(), bytes_ptr(pbytes)), 0)
  keep_alive(pbytes)
  assert_eq(reports, [(7U, 1024UL, 4096UL)])
  ignore(prog_ptr.release())
  op.release()
  obj.close()

  // <= 8 byte struct packed in register.
  let mut captured_small : ComPtr? = None
  let obj2 = ComObject::new(
    [iid_op],
    [args => captured_small = Some(borrow_com(args[0]))],
    inspectable=true,
  )
  let op2 = AsyncOperationWithProgress::new_struct_progress(
    obj2.com().clone(),
    handler_iid=iid_h,
    progress_iid=iid_p,
    result_size=8,
    progress_size=4,
    b => read_u64_le_fixed(b, 0),
    fn(bytes) { (bytes.length(), read_u32_le(bytes, 0)) },
  )
  let small_reports : Array[(Int32, UInt32)] = []
  op2.on_progress(r => small_reports.push(r))
  let small_ptr = captured_small.unwrap()
  assert_eq(small_ptr.call2(3, obj2.com().raw(), 0x12345678UL), 0)
  assert_eq(small_reports, [(4, 0x12345678U)])
  ignore(small_ptr.release())
  op2.release()
  obj2.close()

  assert_eq(async_counters(), base)
  assert_eq(live_com_ptrs(), base_com)
}
