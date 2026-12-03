///|
fn co_counters() -> (Int64, Int32, Int64) {
  (live_com_objects(), live_com_object_handlers(), gil_sources())
}

///|
test "ComObject: methods, QueryInterface, errors, IInspectable, close" {
  let base = co_counters()
  let iid = Guid::parse("12345678-1234-1234-1234-123456789abc").unwrap()
  let other = Guid::parse("87654321-1234-1234-1234-123456789abc").unwrap()
  let calls : Array[String] = []
  let obj = ComObject::new(
    [iid],
    [
      // Double(x : Int, out Int)
      args => {
        calls.push("double")
        write_result_u32(args[1], (args[0].to_int() * 2).reinterpret_as_uint())
      },
      // Name(out HSTRING)
      args => write_result_u64(args[0], hstring_result("mbt ✓")),
      // Fail()
      _ => raise HResultError(0x80070005),
    ],
    inspectable=true,
    class_name="Test.MoonBitObject",
  )
  assert_eq(co_counters().0, base.0 + 1L)
  // QueryInterface: the IID, IUnknown, IInspectable answer; others do not.
  let p = obj.com().query_interface(iid)
  assert_eq(obj.ref_count(), 2)
  let no = try {
    ignore(obj.com().query_interface(other))
    0
  } catch {
    HResultError(hr) => hr
    _ => -1
  }
  assert_eq(no, 0x80004002)
  // Methods start after IInspectable (slot 6).
  let out = FixedArray::make(8, b'\x00')
  assert_eq(p.call2(6, 21UL, fixed_bytes_ptr(out)), 0)
  assert_eq(read_u32_le_fixed(out, 0), 42U)
  assert_eq(p.call1(7, fixed_bytes_ptr(out)), 0)
  let name = HString::from_raw(read_u64_le_fixed(out, 0))
  assert_eq(name.to_string(), "mbt ✓")
  name.delete()
  assert_eq(p.call0(8), 0x80070005)
  assert_eq(p.call0(9), E_NOTIMPL) // beyond the table
  // Built-in IInspectable::GetRuntimeClassName (slot 4).
  assert_eq(p.call1(4, fixed_bytes_ptr(out)), 0)
  let cls = HString::from_raw(read_u64_le_fixed(out, 0))
  assert_eq(cls.to_string(), "Test.MoonBitObject")
  cls.delete()
  // Null out pointer -> E_POINTER from write_result_*.
  assert_eq(p.call2(6, 1UL, 0UL), 0x80004003)
  assert_eq(calls, ["double", "double"])
  // close(): later calls are refused without entering MoonBit.
  obj.close()
  obj.close()
  assert_eq(p.call2(6, 1UL, fixed_bytes_ptr(out)), 0x80000013)
  assert_eq(calls.length(), 2)
  ignore(p.release())
  assert_eq(co_counters(), base)
}

///|
test "ComObject: arguments are passed through as raw slots" {
  let iid = Guid::parse("12345678-1234-1234-1234-123456789abd").unwrap()
  let seen : Array[UInt64] = []
  let obj = ComObject::new([iid], [
    args => {
      for a in args[:5] {
        seen.push(a)
      }
    },
  ])
  let p = obj.com().query_interface(iid)
  assert_eq(p.call5(3, 1UL, 2UL, 3UL, 4UL, 5UL), 0)
  assert_eq(seen, [1UL, 2UL, 3UL, 4UL, 5UL])
  ignore(p.release())
  obj.close()
  assert_eq(live_com_object_handlers(), 0)
}

///|
test "ComObject: into_com unregisters the closures on the final Release" {
  let base = co_counters()
  let iid = Guid::parse("12345678-1234-1234-1234-123456789abe").unwrap()
  let hits : Ref[Int32] = { val: 0, }
  let obj = ComObject::new([iid], [_ => hits.val += 1])
  let p = obj.into_com()
  obj.close() // no-op after into_com
  assert_eq(live_com_object_handlers(), base.1 + 1)
  let q = p.query_interface(iid)
  ignore(p.release())
  assert_eq(q.call0(3), 0)
  assert_eq(hits.val, 1)
  ignore(q.release())
  assert_eq(co_counters(), base)
}

///|
test "ComObject: multi-interface tear-off vtables, identity, and shared refcount" {
  let base = co_counters()
  let iid_a = Guid::parse("aaaaaaaa-1111-2222-3333-444444444444").unwrap()
  let iid_b = Guid::parse("bbbbbbbb-1111-2222-3333-444444444444").unwrap()
  let iid_c = Guid::parse("cccccccc-1111-2222-3333-444444444444").unwrap()
  let log : Array[String] = []
  let obj = ComObject::new_multi(
    [
      {
        iids: [iid_a],
        methods: [args => log.push("A0(\{args[0]})")],
        fp_masks: [0],
        inspectable: false,
      },
      {
        iids: [iid_b],
        methods: [
          _ => log.push("B0"),
          args => log.push("B1(\{args[0]},\{args[1]})"),
        ],
        fp_masks: [0, 0],
        inspectable: false,
      },
    ],
    class_name="Test.Multi",
  )
  let pa = obj.com().query_interface(iid_a)
  let pb = obj.com().query_interface(iid_b)
  // Distinct tear-off pointers for distinct interfaces.
  assert_true(pa.raw() != pb.raw())
  // Canonical COM identity: QI for IUnknown from both returns the exact same pointer.
  let ua = pa.query_interface(iid_iunknown())
  let ub = pb.query_interface(iid_iunknown())
  assert_eq(ua.raw(), ub.raw())
  // Shared atomic refcount: obj(1) + pa + pb + ua + ub = 5.
  assert_eq(obj.ref_count(), 5)
  ignore(ua.release())
  ignore(ub.release())
  assert_eq(obj.ref_count(), 3)
  // Cross-QI from pb -> iid_a works and returns pa's tear-off address.
  let pa2 = pb.query_interface(iid_a)
  assert_eq(pa2.raw(), pa.raw())
  ignore(pa2.release())
  // Unregistered IID fails with E_NOINTERFACE.
  let no = try {
    ignore(pb.query_interface(iid_c))
    0
  } catch {
    HResultError(hr) => hr
    _ => -1
  }
  assert_eq(no, 0x80004002)
  // Each tear-off dispatches its own vtable slot 3+ independently.
  assert_eq(pa.call1(3, 77UL), 0)
  assert_eq(pb.call0(3), 0)
  assert_eq(pb.call2(4, 10UL, 20UL), 0)
  assert_eq(log, ["A0(77)", "B0", "B1(10,20)"])
  ignore(pa.release())
  ignore(pb.release())
  obj.close()
  assert_eq(co_counters(), base)
}

///|
test "ComObject: up to 12 arguments and f32/f64 fp_masks dispatch" {
  let base = co_counters()
  let iid = Guid::parse("dddddddd-1111-2222-3333-444444444444").unwrap()
  let sum12 : Ref[UInt64] = { val: 0UL, }
  let fp_seen : Ref[Double] = { val: 0.0, }
  let obj = ComObject::new(
    [iid],
    [
      // Method 0 (slot 3): 12 integer args
      args => {
        let mut s = 0UL
        for i in 0..<12 {
          s = s + args[i] * (i + 1).to_uint64()
        }
        sum12.val = s
      },
      // Method 1 (slot 4): (ptr_ctx, f32 x, f32 y, i32 mode, f64 z, ... up to 8 args)
      // fp_mask: bit 1 (x), bit 2 (y), bit 4 (z) => 0b00010110 = 22
      args => {
        let ctx = args[0]
        let x = arg_f32(args, 1)
        let y = arg_f32(args, 2)
        let mode = args[3]
        let z = arg_f64(args, 4)
        let tail = args[7]
        fp_seen.val = ctx.to_double() +
          x.to_double() * 10.0 +
          y.to_double() * 100.0 +
          mode.to_double() +
          z * 1000.0 +
          tail.to_double()
      },
    ],
    fp_masks=[0, 22],
  )
  let p = obj.com().query_interface(iid)
  assert_eq(
    p.call12(3, 1UL, 2UL, 3UL, 4UL, 5UL, 6UL, 7UL, 8UL, 9UL, 10UL, 11UL, 12UL),
    0,
  )
  // sum_{i=1..12} i^2 = 12*13*25/6 = 650
  assert_eq(sum12.val, 650UL)
  assert_eq(
    p.callf12_i64(
      4,
      5UL,
      f32_arg((1.5 : Float)),
      f32_arg((2.25 : Float)),
      7UL,
      f64_arg(3.5),
      0UL,
      0UL,
      9UL,
      0UL,
      0UL,
      0UL,
      0UL,
      22,
    ),
    0L,
  )
  // 5 + 15 + 225 + 7 + 3500 + 9 = 3761
  assert_eq(fp_seen.val, 3761.0)
  ignore(p.release())
  obj.close()
  assert_eq(co_counters(), base)
}

///|
test "ComObject: GetRuntimeClassName from GIL-released worker and AsComPtr" {
  let base = co_counters()
  let iid = Guid::parse("12345678-1234-1234-1234-123456789abf").unwrap()
  let obj = ComObject::new(
    [iid],
    [_ => ()],
    inspectable=true,
    class_name="Test.WorkerClassName",
  )
  // AsComPtr works on both ComObject and ComPtr, including tap()
  let cp_from_obj : ComPtr = AsComPtr::as_com_ptr(obj)
  let cp_from_ptr : ComPtr = AsComPtr::as_com_ptr(cp_from_obj)
  assert_eq(cp_from_obj.raw(), cp_from_ptr.raw())
  let tapped : Ref[UInt64] = { val: 0UL, }
  let same_ptr = cp_from_ptr.tap(fn(p) { tapped.val = p.raw() })
  assert_eq(tapped.val, cp_from_ptr.raw())
  assert_eq(same_ptr.raw(), cp_from_ptr.raw())
  let obj_tapped : Ref[Bool] = { val: false, }
  let same_obj = obj.tap(fn(o) { obj_tapped.val = !o.is_closed() })
  assert_true(obj_tapped.val)
  assert_eq(same_obj.as_com_ptr().raw(), cp_from_obj.raw())
  let tap_err = try {
    ignore(
      tap(cp_from_ptr, fn(_) -> Unit raise Win32Failure {
        raise_win32_error(5U)
      }),
    )
    false
  } catch {
    Win32ErrorCode(5U) => true
    _ => false
  }
  assert_true(tap_err)
  let p = obj.com().query_interface(iid)
  let out = FixedArray::make(8, b'\x00')
  let p_clone = p.clone()
  let t = spawn_thread(fn() {
    // call1 releases the MoonBit GIL before calling co_get_class_name (slot 4)
    let hr = p_clone.call1(4, fixed_bytes_ptr(out))
    hr.reinterpret_as_uint()
  })
  assert_eq(wait_handle(t, 5000U), WAIT_OBJECT_0_RAW)
  assert_eq(thread_exit_code(t), 0U)
  ignore(p_clone.release())
  let cls = HString::from_raw(read_u64_le_fixed(out, 0))
  assert_eq(cls.to_string(), "Test.WorkerClassName")
  cls.delete()
  ignore(p.release())
  obj.close()
  assert_eq(co_counters(), base)
}

///|
test "ComObject: IStringable QI / cast returns Some vs E_NOINTERFACE returns None (W5)" {
  let base = co_counters()
  let iid_str = Guid::parse("96369f54-8eb6-48f0-abce-c1b211e627c3").unwrap()
  let iid_closable = Guid::parse("30d5a829-7fa4-4026-83bb-d75bae4ea99e").unwrap()
  let obj = ComObject::new(
    [iid_str],
    [args => write_result_u64(args[0], hstring_result("fake stringable"))],
    inspectable=true,
    class_name="Test.FakeStringable",
  )
  fn cast_to(x : ComObject, iid : Guid) -> ComPtr? {
    Some(AsComPtr::as_com_ptr(x).query_interface(iid)) catch {
      _ => None
    }
  }
  match cast_to(obj, iid_str) {
    Some(p) => {
      let out = FixedArray::make(8, b'\x00')
      assert_eq(p.call1(6, fixed_bytes_ptr(out)), 0)
      let hs = HString::from_raw(read_u64_le_fixed(out, 0))
      assert_eq(hs.to_string(), "fake stringable")
      hs.delete()
      ignore(p.release())
    }
    None => fail("expected IStringable QI to succeed")
  }
  assert_true(cast_to(obj, iid_closable) is None)
  obj.close()
  assert_eq(co_counters(), base)
}

///|
priv struct FakeComWrapper {
  ptr : ComPtr
}

///|
let fake_com_iid : Guid = Guid::new(
  0x22334455U, 0x6677, 0x8899, b'\xAA', b'\xBB', b'\xCC', b'\xDD', b'\xEE', b'\xFF',
  b'\x00', b'\x11',
)

///|
impl IsComInterface for FakeComWrapper with fn iid() {
  fake_com_iid
}

///|
impl IsComInterface for FakeComWrapper with fn from_com_ptr(ptr) {
  { ptr, }
}

///|
impl IsComInterface for FakeComWrapper with fn as_com_ptr(self) {
  self.ptr
}

///|
test "IsComInterface + ArrayView slice inputs in Win32Runtime" {
  let base = co_counters()
  let extra_iid = Guid::parse("99887766-5544-3322-1100-aabbccddeeff").unwrap()
  let all_iids = [extra_iid, fake_com_iid]
  let calls : Ref[Int32] = { val: 0, }
  let all_methods : Array[ComMethod] = [_ => (), _ => calls.val += 1]
  // Pass ArrayView slices directly to ComObject::new
  let obj = ComObject::new(all_iids[1:], all_methods[1:])
  let typed : FakeComWrapper = obj.com().query_interface_as()
  assert_eq(IsComInterface::as_com_ptr(typed).call0(3), 0)
  assert_eq(calls.val, 1)
  ignore(IsComInterface::as_com_ptr(typed).release())
  obj.close()
  assert_eq(co_counters(), base)

  // ArrayView slices for WinRT IID helpers & Subscription::combine
  let sig_args = ["ignored", WINRT_SIG_STRING, WINRT_SIG_I32]
  assert_eq(
    winrt_sig_pinterface(fake_com_iid, sig_args[1:]),
    "pinterface(\{winrt_sig_guid(fake_com_iid)};string;i4)",
  )
  assert_eq(
    winrt_parameterized_iid(fake_com_iid, sig_args[1:]),
    winrt_parameterized_iid(fake_com_iid, [WINRT_SIG_STRING, WINRT_SIG_I32]),
  )
  let fired : Ref[Int32] = { val: 0, }
  let subs = [
    Subscription::new(fn() { fired.val += 1 }),
    Subscription::new(fn() { fired.val += 10 }),
  ]
  let combined = Subscription::combine(subs[:1])
  combined.cancel()
  assert_eq(fired.val, 1)
  subs[1].cancel()
  assert_eq(fired.val, 11)
}

///|
test "ComObject: un-handed-over final Release unregisters closures without leak" {
  let base = co_counters()
  let iid = Guid::parse("12345678-1234-1234-1234-123456789abf").unwrap()
  let hits : Ref[Int32] = { val: 0, }
  // 1. Direct release without close() or into_com(): co_release must still
  // drop the closure slot and GIL source.
  let obj = ComObject::new([iid], [_ => hits.val += 1])
  assert_eq(live_com_objects(), base.0 + 1L)
  assert_eq(live_com_object_handlers(), base.1 + 1)
  assert_eq(obj.com().call0(3), 0)
  assert_eq(hits.val, 1)
  ignore(obj.com().release())
  assert_eq(co_counters(), base)

  // 2. Dropped ComObject whose Perceus ComPtr finalizer performs the final
  // Release (same lifecycle as dropped WebView2 event subscriptions).
  fn make_and_drop() -> Unit raise {
    let transient = ComObject::new([iid], [_ => hits.val += 10])
    assert_eq(live_com_object_handlers(), base.1 + 1)
    assert_eq(transient.com().call0(3), 0)
  }
  make_and_drop()
  assert_eq(hits.val, 11)
  assert_eq(co_counters(), base)
}
