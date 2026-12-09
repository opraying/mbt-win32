///|
/// Whitebox hardening & concurrency stress tests covering:
/// - WIN32-FIN-1..5: Same-thread deferred finalizer queue (ComPtr/ComObject,
///   VARIANT/PROPVARIANT/SAFEARRAY, OwnedHandle Kernel/WinHttp/CertStore,
///   HString, MainLoopWaker) under active worker-thread GIL contention
/// - WIN32-P0-1: MainLoopWaker cross-thread raw wake vs close & GC drop
/// - WIN32-P0-2: get_message_nogil & get_message_nogil_fixed short-buffer guards
/// - WIN32-P0-5: COM query_interface short iid16 guard
/// - WIN32-P1-3 / P1-7: AsyncWaker & WinRtDelegate GC cleanup, Variant set-after-drop,
///   SafeArray bounds & vartype guards.

///|
#borrow(com, iid16, out_ptr)
extern "C" fn test_hardening_com_qi_ffi(
  com : ComPtr,
  iid16 : Bytes,
  out_ptr : FixedArray[UInt64],
) -> Int32 = "win32_com_query_interface"

///|
#borrow(clsid16, iid16, out_ptr)
extern "C" fn test_hardening_cocreate_ffi(
  clsid16 : Bytes,
  ctx : UInt32,
  iid16 : Bytes,
  out_ptr : FixedArray[UInt64],
) -> Int32 = "win32_co_create_instance"

///|
extern "C" fn test_hardening_bg_wait_idle_ffi() -> Unit = "win32_bg_dispose_wait_idle"

///|
test "hardening: deferred finalizers under active worker-thread GIL contention" {
  let base_com_ptrs = live_com_ptrs()
  let base_com_objs = live_com_objects()
  let base_com_handlers = live_com_object_handlers()
  let base_handles = live_handles()
  let base_hstrings = live_hstrings()
  let base_variants = live_variants()
  let base_propvariants = live_propvariants()
  let base_safearrays = live_safearrays()

  let worker_ticks : Ref[Int64] = { val: 0L, }
  let iid_test = Guid::parse("11223344-5566-7788-99aa-bbccddeeff01").unwrap()

  with_threads(fn() raise {
    let workers : Array[OwnedHandle] = []
    for _ in 0..<4 {
      workers.push(
        spawn_thread(fn() {
          for _ in 0..<200 {
            worker_ticks.val += 1L
            sleep_gil_released(0U)
          }
          1U
        }),
      )
    }

    // Drop COM-object-backed ComPtrs, COM-bearing Variants, PropVariants,
    // SafeArrays, HStrings, and all 3 OwnedHandle kinds without explicit close
    // while worker threads are actively contending on the GIL.
    for i in 0..<80 {
      let obj = ComObject::new([iid_test], [fn(_a) { () }])
      let com = obj.into_com()
      // Attach COM object into a VARIANT (VT_UNKNOWN) and drop both without explicit clear/release.
      let v_com = Variant::from_com(com)
      assert_eq(v_com.vt(), VT_UNKNOWN)
      let pv = PropVariant::from_i32(i)
      assert_eq(pv.as_i32(), Some(i))
      let sa = SafeArray::from_i32_array([i, i + 1, i + 2])
      assert_eq(sa.len(), 3)
      let hs = HString::from_string("deferred-\{i}")
      assert_false(hs.is_empty())
      let hk = OwnedHandle::from_raw_checked(stress_dummy_handle_ffi())
      assert_true(hk.is_valid())
      let hw = OwnedHandle::from_raw_kind(
        stress_dummy_handle_ffi(),
        HandleKind::WinHttp,
      ).unwrap()
      assert_true(hw.is_valid())
      let hc = OwnedHandle::from_raw_kind(
        stress_dummy_handle_ffi(),
        HandleKind::CertStore,
      ).unwrap()
      assert_true(hc.is_valid())
      if (i & 7) == 0 {
        sleep_gil_released(0U)
      }
    }

    for w in workers {
      assert_eq(join_thread(w), 1U)
      assert_true(w.close() is Ok(_))
    }
  })

  drain_deferred_releases()
  test_hardening_bg_wait_idle_ffi()
  assert_eq(worker_ticks.val, 800L)
  assert_eq(gil_sources(), 0L)
  assert_false(gil_held())
  assert_eq(live_com_ptrs(), base_com_ptrs)
  assert_eq(live_com_objects(), base_com_objs)
  assert_eq(live_com_object_handlers(), base_com_handlers)
  assert_eq(live_handles(), base_handles)
  assert_eq(live_hstrings(), base_hstrings)
  assert_eq(live_variants(), base_variants)
  assert_eq(live_propvariants(), base_propvariants)
  assert_eq(live_safearrays(), base_safearrays)
}

///|
test "hardening: MainLoopWaker cross-thread raw wake vs close and GC drop" {
  let base_sources = gil_sources()
  let hits : Ref[Int32] = { val: 0, }
  let waker = MainLoopWaker::new(fn() { hits.val += 1 })
  assert_true(waker.is_active())
  assert_eq(gil_sources(), base_sources) // zero-GIL waker

  let raw = waker.retain_raw()
  assert_true(raw != 0UL)

  with_threads(fn() raise {
    let workers : Array[OwnedHandle] = []
    for _ in 0..<4 {
      workers.push(
        spawn_thread(fn() {
          for _ in 0..<200 {
            waker_wake_raw(raw)
          }
          1U
        }),
      )
    }
    for i in 0..<20 {
      ignore(drain_main_dispatches())
      if i == 10 {
        // Close while worker threads are still calling waker_wake_raw(raw)
        waker.close()
        assert_false(waker.is_active())
        assert_eq(waker.retain_raw(), 0UL)
      }
      sleep_gil_released(0U)
    }
    for w in workers {
      assert_eq(join_thread(w), 1U)
      assert_true(w.close() is Ok(_))
    }
  })

  // Calling wake_raw after close is a safe no-op until release_raw.
  waker_wake_raw(raw)
  waker_release_raw(raw)
  ignore(drain_main_dispatches())
  assert_eq(gil_sources(), base_sources)

  // Dropping an unclosed MainLoopWaker finalizes cleanly; it never held a
  // GIL source, so there is nothing to (defer-)release.
  let drop_waker = fn() raise {
    let w2 = MainLoopWaker::new(fn() { () })
    assert_true(w2.is_active())
    assert_eq(gil_sources(), base_sources)
    w2.wake()
  }
  drop_waker()
  assert_eq(gil_sources(), base_sources)
  drain_deferred_releases()
  assert_eq(gil_sources(), base_sources)
}

///|
extern "C" fn win32_test_call_raw_hook_on_thread_ffi(
  fn_addr : UInt64,
  user_data : UInt64,
  times : Int32,
) -> Int32 = "win32_test_call_raw_hook_on_thread"

///|
test "hardening: MainLoopWaker raw C trampoline is zero-GIL from a foreign thread" {
  drain_deferred_releases()
  let base_sources = gil_source_count()
  let hits : Ref[Int32] = { val: 0, }
  let waker = MainLoopWaker::new(fn() { hits.val += 1 })
  let fn_addr = MainLoopWaker::wake_raw_fn_addr()
  assert_true(fn_addr != 0UL)
  let raw = waker.retain_raw()
  assert_true(raw != 0UL)
  assert_eq(gil_source_count(), base_sources)
  // A plain OS thread (no MoonBit, no GIL) fires the hook 100 times.
  assert_eq(win32_test_call_raw_hook_on_thread_ffi(fn_addr, raw, 100), 0)
  assert_eq(gil_source_count(), base_sources)
  ignore(drain_main_dispatches())
  assert_true(hits.val <= 1) // coalesced; 0 if no message window (non-Windows)
  waker.close()
  // After close the trampoline is a safe no-op until release_raw.
  assert_eq(win32_test_call_raw_hook_on_thread_ffi(fn_addr, raw, 10), 0)
  MainLoopWaker::release_raw(raw)
  assert_eq(drain_main_dispatches(), 0)
  assert_eq(gil_source_count(), base_sources)
}

///|
test "hardening: get_message_nogil and get_message_nogil_fixed buffer validation" {
  // Short Bytes (< 48B) must be rejected with -1 without OOB write.
  let short_b = Bytes::make(16, b'\x00')
  assert_eq(get_message_nogil(short_b, 0UL, 0U, 0U), -1)
  let ok_b = Bytes::make(48, b'\x00')
  assert_eq(get_message_nogil(ok_b, 0UL, 0U, 0U), 0)

  // Short FixedArray[Byte] (< 48B) must be rejected with -1 without OOB write.
  let short_f = FixedArray::make(8, b'\x00')
  assert_eq(get_message_nogil_fixed(short_f, 0UL, 0U, 0U), -1)
  let ok_f = FixedArray::make(48, b'\x00')
  assert_eq(get_message_nogil_fixed(ok_f, 0UL, 0U, 0U), 0)
}

///|
test "hardening: AsyncWaker and WinRtDelegate GC cleanup + short iid16 rejection" {
  let base_wakers = live_winrt_async_wakers()
  let base_del = live_winrt_delegates()
  let base_del_h = live_winrt_delegate_handlers()

  // Drop AsyncWaker without calling close() -> Perceus finalizer closes it.
  let drop_async_waker = fn() raise {
    let (aw, read_fd) = AsyncWaker::new()
    aw.signal()
    assert_eq(live_winrt_async_wakers(), base_wakers + 1L)
    aw.rearm()
    close_fd_bits(read_fd)
  }
  drop_async_waker()
  assert_eq(live_winrt_async_wakers(), base_wakers)

  // Drop WinRtDelegate without calling close() -> deferred release cleans ev_slots.
  let iid_ev = Guid::parse("aabbccdd-1122-3344-5566-778899aabbcc").unwrap()
  let drop_delegate = fn() raise {
    let d = WinRtDelegate::new(iid_ev, fn(_a, _b) { 0 })
    assert_eq(live_winrt_delegates(), base_del + 1L)
    assert_eq(live_winrt_delegate_handlers(), base_del_h + 1)
    assert_false(d.is_closed())
  }
  drop_delegate()
  drain_deferred_releases()
  assert_eq(live_winrt_delegates(), base_del)
  assert_eq(live_winrt_delegate_handlers(), base_del_h)

  // Short iid16 / clsid16 (< 16B) rejected with E_INVALIDARG (0x80070057).
  let com = ComPtr::from_raw(stress_mock_com_new_ffi(99)).unwrap()
  defer ignore(com.release())
  let out1 : FixedArray[UInt64] = FixedArray::make(1, 0UL)
  let short_iid = Bytes::make(4, b'\x00')
  assert_eq(
    test_hardening_com_qi_ffi(com, short_iid, out1),
    0x80070057U.reinterpret_as_int(),
  )
  assert_eq(
    test_hardening_cocreate_ffi(short_iid, 1U, short_iid, out1),
    0x80070057U.reinterpret_as_int(),
  )
}

///|
test "hardening: Variant set-after-drop and SafeArray bounds/vartype validation" {
  let v = Variant::from_i32(42)
  assert_eq(v.as_i32(), Some(42))
  v.drop()
  // Setting values on a dropped Variant must be a safe no-op (v->alive == 0).
  win32_variant_set_u64_ffi(v, VT_I4, 123UL)
  assert_eq(v.vt(), VT_EMPTY)
  assert_eq(v.raw_ptr(), 0UL)

  // SafeArray out-of-bounds & mismatched vartype rejection.
  let sa = SafeArray::from_i32_array([10, 20, 30])
  assert_eq(win32_safearray_get_i32_ffi(sa, 1), 20)
  assert_eq(win32_safearray_get_i32_ffi(sa, -1), 0)
  assert_eq(win32_safearray_get_i32_ffi(sa, 3), 0)
  assert_true(win32_safearray_set_i32_ffi(sa, -1, 99) < 0)
  assert_true(win32_safearray_set_i32_ffi(sa, 3, 99) < 0)
  assert_eq(win32_safearray_get_bstr_ffi(sa, 0), "")
  assert_true(win32_safearray_set_bstr_ffi(sa, 0, "wrong-vt") < 0)
  sa.destroy()
}
