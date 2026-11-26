///|
/// High-load host stress suite (>= 1,000,000 create/release cycles + multi-threaded
/// Scoped GIL stress). Verifies zero leaks (live counters == 0, flat RSS) and
/// strict GIL mutual exclusion under contention.

///|
extern "C" fn stress_gil_ffi(nthreads : Int32, iters : Int32) -> Int64 = "win32_test_gil_stress"

///|
extern "C" fn stress_dummy_handle_ffi() -> UInt64 = "win32_test_create_dummy_handle"

///|
extern "C" fn stress_mock_com_new_ffi(tag : Int32) -> UInt64 = "win32_test_mock_com_new"

///|
extern "C" fn stress_mock_com_live_ffi() -> Int64 = "win32_test_mock_com_live"

///|
test "stress: >= 1M OwnedHandle, ComPtr, HString, and Bytes pinning churn (5 rounds)" {
  let rounds = 5
  let iters_per_round = 50000 // 50k * 4 primitives = 200k cycles/round -> 1,000,000 cycles total
  let out8 = Bytes::make(8, b'\x00')
  defer keep_alive(out8)
  let out8_ptr = bytes_ptr(out8)
  let iid_unk = iid_iunknown()
  let mut total_ops = 0L
  let t_all = monotonic_now_ns()
  for round in 0..<rounds {
    let t0 = monotonic_now_ns()
    for i in 0..<iters_per_round {
      // 1. OwnedHandle wrap + close
      let h = OwnedHandle::from_raw_checked(stress_dummy_handle_ffi())
      assert_true(h.close() is Ok(_))

      // 2. ComPtr create + vtable call3 + callf_i64 + clone + QI + release + keep_alive_com
      let raw_com = stress_mock_com_new_ffi(i)
      let com = match ComPtr::from_raw(raw_com) {
        Some(c) => c
        None => fail("mock com null")
      }
      let hr = com.call3(3, 1UL, 2UL, out8_ptr)
      assert_eq(hr, 0)
      let cloned = com.clone()
      keep_alive_com(cloned)
      if (i & 255) == 0 {
        let qi = com.query_interface(iid_unk)
        ignore(qi.release())
      }
      ignore(cloned.release())
      ignore(com.release())

      // 3. Zero-copy HString create + decode + delete
      let hs = HString::from_string("Win32.Stress.Round/🚀")
      let decoded = hs.to_string()
      hs.delete()
      if decoded.length() != 21 {
        fail("hstring len mismatch")
      }

      // 4. UTF-16LE Bytes pinning (with_wide_cstr + keep_alive)
      let ptr_nz = with_wide_cstr("C:\\temp\\stress.txt", fn(p) { p != 0UL })
      assert_true(ptr_nz)
    }
    let dt_ns = monotonic_now_ns() - t0
    let round_ops = (iters_per_round * 4).to_int64()
    total_ops = total_ops + round_ops
    let ops_per_sec = if dt_ns > 0L {
      round_ops * 1000000000L / dt_ns
    } else {
      0L
    }
    let rss = process_rss_kb()
    assert_eq(live_handles(), 0L)
    assert_eq(live_com_ptrs(), 0L)
    assert_eq(stress_mock_com_live_ffi(), 0L)
    assert_eq(live_hstrings(), 0)
    println(
      "stress round=\{round + 1}/\{rounds} ops=\{round_ops} throughput=\{ops_per_sec} ops/s rss_kb=\{rss} live=(h=0,com=0,mock=0,hs=0)",
    )
  }
  let total_ns = monotonic_now_ns() - t_all
  let avg_ops_s = if total_ns > 0L {
    total_ops * 1000000000L / total_ns
  } else {
    0L
  }
  println(
    "stress churn TOTAL: ops=\{total_ops} avg_throughput=\{avg_ops_s} ops/s",
  )
  assert_eq(total_ops, 1000000L)
}

///|
test "stress: multi-threaded Scoped GIL contention + spawn_thread serialization" {
  // 1. C-level 8-thread Scoped GIL + callback_enter/exit + release/restore stress
  let nthreads = 8
  let iters = 25000
  let t0 = monotonic_now_ns()
  let got = stress_gil_ffi(nthreads, iters)
  let dt_ns = monotonic_now_ns() - t0
  let want = nthreads.to_int64() * iters.to_int64()
  assert_eq(got, want)
  assert_eq(gil_sources(), 0L)
  assert_false(gil_held())
  assert_eq(test_gil_free_elsewhere_ffi(), 1)
  let gil_ops_s = if dt_ns > 0L { want * 1000000000L / dt_ns } else { 0L }
  println(
    "stress gil_c: threads=\{nthreads} ops=\{got} throughput=\{gil_ops_s} ops/s rss_kb=\{process_rss_kb()}",
  )

  // 2. MoonBit spawn_thread + ThreadScope 0 -> N -> 0 transitions across 5 rounds
  let shared : Ref[Int64] = { val: 0L, }
  for round in 0..<5 {
    with_threads(fn() raise {
      assert_true(gil_held())
      let hs : Array[OwnedHandle] = []
      for _ in 0..<8 {
        hs.push(
          spawn_thread(fn() {
            for _ in 0..<2500 {
              shared.val += 1L
            }
            1U
          }),
        )
      }
      for h in hs {
        assert_eq(join_thread(h), 1U)
        assert_true(h.close() is Ok(_))
      }
    })
    // Every round must return to unowned GIL state (sources == 0)
    assert_eq(gil_sources(), 0L)
    assert_false(gil_held())
    assert_eq(live_threads(), 0)
    assert_eq(live_handles(), 0L)
    assert_eq(test_gil_free_elsewhere_ffi(), 1)
    assert_eq(shared.val, (round + 1).to_int64() * 20000L)
  }
  assert_eq(shared.val, 100000L)
  println(
    "stress spawn_thread: 5 rounds x 8 threads = \{shared.val} serialized increments ok, rss_kb=\{process_rss_kb()}",
  )
}

///|
/// Regression test for the Wave 3 `#external` RAII leak bug:
/// Dropping `OwnedHandle`, `ComPtr`, and `HString` WITHOUT explicit
/// `close()`/`release()`/`delete()` must invoke their C finalizers via Perceus RC.
test "RAII finalizers run automatically on drop without explicit close/release/delete" {
  let drop_scope = fn() raise {
    let h = OwnedHandle::from_raw_checked(stress_dummy_handle_ffi())
    let com = match ComPtr::from_raw(stress_mock_com_new_ffi(77)) {
      Some(c) => c
      None => fail("mock com null")
    }
    let hs = HString::from_string("auto-finalized-hstring-🚀")
    assert_eq(live_handles(), 1L)
    assert_eq(live_com_ptrs(), 1L)
    assert_eq(stress_mock_com_live_ffi(), 1L)
    assert_eq(live_hstrings(), 1)
    assert_true(h.is_valid())
    assert_false(com.is_null())
    assert_false(hs.is_empty())
  }
  drop_scope()
  assert_eq(live_handles(), 0L)
  assert_eq(live_com_ptrs(), 0L)
  assert_eq(stress_mock_com_live_ffi(), 0L)
  assert_eq(live_hstrings(), 0)
}
