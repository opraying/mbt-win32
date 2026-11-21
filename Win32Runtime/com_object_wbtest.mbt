///|
fn co_counters() -> (Int64, Int, Int64) {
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
  let obj = ComObject::new([iid], [args => for a in args[:5] { seen.push(a) }])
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
  let hits : Ref[Int] = { val: 0 }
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
