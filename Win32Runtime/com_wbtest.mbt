///|
extern "C" fn win32_test_mock_com_new(tag : Int32) -> UInt64 = "win32_test_mock_com_new"

///|
extern "C" fn win32_test_mock_com_refcount(raw : UInt64) -> Int32 = "win32_test_mock_com_refcount"

///|
extern "C" fn win32_test_mock_com_live() -> Int64 = "win32_test_mock_com_live"

///|
test "Guid binary layout roundtrip" {
  let iid = iid_iunknown()
  let b = iid.to_bytes()
  assert_eq(b.length(), 16)
  assert_eq(b[8], b'\xC0')
  assert_eq(b[15], b'\x46')
  let back = Guid::from_bytes(b)
  assert_eq(back, Some(iid))
}

///|
test "ComPtr lifecycle, AddRef/Release, QueryInterface, vtable call" {
  let base_ptrs = live_com_ptrs()
  let base_mock = win32_test_mock_com_live()
  let raw = win32_test_mock_com_new(100)
  assert_true(raw != 0UL)
  assert_eq(win32_test_mock_com_refcount(raw), 1)
  let p = match ComPtr::from_raw(raw) {
    Some(x) => x
    None => abort("expected ComPtr")
  }
  assert_true(!p.is_null())
  assert_eq(p.raw(), raw)
  assert_eq(live_com_ptrs(), base_ptrs + 1L)
  // Clone calls AddRef
  let p2 = p.clone()
  assert_eq(win32_test_mock_com_refcount(raw), 2)
  assert_eq(live_com_ptrs(), base_ptrs + 2L)
  // QueryInterface(IID_IUnknown) succeeds and bumps refcount to 3
  let qi_ok = try {
    let p3 = p.query_interface(iid_iunknown())
    assert_eq(win32_test_mock_com_refcount(raw), 3)
    let _ = p3.release()
    assert_eq(win32_test_mock_com_refcount(raw), 2)
    true
  } catch {
    _ => false
  }
  assert_true(qi_ok)
  // QueryInterface with unknown IID raises E_NOINTERFACE (0x80004002)
  let bad_iid = Guid::new(
    1U, 2, 3, b'\x01', b'\x02', b'\x03', b'\x04', b'\x05', b'\x06', b'\x07', b'\x08',
  )
  let qi_hr = try {
    let _ = p.query_interface(bad_iid)
    0
  } catch {
    HResultError(hr) => hr
    _ => 0
  }
  assert_eq(qi_hr, 0x80004002U.reinterpret_as_int())
  // Vtable slot 3: mock_add(10, 25, &out) -> tag(100) + 10 + 25 = 135
  let out_buf = FixedArray::make(8, b'\x00')
  let hr_add = p.call3(3, 10UL, 25UL, fixed_bytes_ptr(out_buf))
  assert_eq(hr_add, 0)
  assert_eq(read_u64_le(Bytes::from_array(out_buf), 0), 135UL)
  // Vtable slot 4: mock_fail() -> E_FAIL (0x80004005)
  assert_eq(p.call0(4), 0x80004005U.reinterpret_as_int())
  // Release both wrappers -> mock object freed
  assert_eq(p2.release(), 1U)
  assert_eq(p.release(), 0U)
  assert_eq(p.release(), 0U) // idempotent
  assert_eq(live_com_ptrs(), base_ptrs)
  assert_eq(win32_test_mock_com_live(), base_mock)
}

///|
test "ComPtr callf: mixed int/float args and float/double returns" {
  let base_mock = win32_test_mock_com_live()
  let raw = win32_test_mock_com_new(7)
  let p = match ComPtr::from_raw(raw) {
    Some(x) => x
    None => abort("expected ComPtr")
  }
  // slot 5: mix(a:f32=1.5, b:u64=3, c:f64=0.25, d:f32=2.0, out, f:f32=0.5)
  let out_buf = FixedArray::make(8, b'\x00')
  let r = p.callf_i64(
    5,
    f32_arg(1.5),
    3UL,
    f64_arg(0.25),
    f32_arg(2.0),
    fixed_bytes_ptr(out_buf),
    f32_arg(0.5),
    0b101101,
  )
  assert_eq(r, 6L)
  let bits = read_u64_le(Bytes::from_array(out_buf), 0)
  // 1500 + 3 + 2.5 + 200 + 0.5
  assert_eq(bits.reinterpret_as_double(), 1706.0)
  // slot 6: scale(x:f32=2.5, y:f64=4.0) + tag(7) = 17
  let f = p.callf_f32(6, f32_arg(2.5), f64_arg(4.0), 0UL, 0UL, 0UL, 0UL, 0b11)
  assert_eq(f, 17.0)
  // slot 7: sum_d(1, 2, 3, d=0.5, 4, f=0.25) = 10.75
  let d = p.callf_f64(
    7,
    1UL,
    2UL,
    3UL,
    f64_arg(0.5),
    4UL,
    f64_arg(0.25),
    0b101000,
  )
  assert_eq(d, 10.75)
  assert_eq(p.release(), 0U)
  assert_eq(win32_test_mock_com_live(), base_mock)
}

///|
test "ComPtr call12 / callf12: >6 args incl. FP stack slots" {
  let base_mock = win32_test_mock_com_live()
  let raw = win32_test_mock_com_new(5)
  let p = match ComPtr::from_raw(raw) {
    Some(x) => x
    None => abort("expected ComPtr")
  }
  // slot 9: sum12(1..12) = sum(i*i) = 650
  let s = p.call12(
    9, 1UL, 2UL, 3UL, 4UL, 5UL, 6UL, 7UL, 8UL, 9UL, 10UL, 11UL, 12UL,
  )
  assert_eq(s, 650)
  // slot 8: wide(a=1, b=0.5, c=2, d=0.25, e=3, f=4, g=0.125, h=6, out) + tag 5
  let out_buf = FixedArray::make(8, b'\x00')
  let r = p.callf12_i64(
    8,
    1UL,
    f64_arg(0.5),
    2UL,
    f32_arg(0.25),
    3UL,
    4UL,
    f64_arg(0.125),
    6UL,
    fixed_bytes_ptr(out_buf),
    0UL,
    0UL,
    0UL,
    0b1001010,
  )
  assert_eq(r, 5L)
  // 1 + 5 + 2 + 25 + 3 + 4 + 125 + 6 + 5 = 176
  assert_eq(
    read_u64_le(Bytes::from_array(out_buf), 0).reinterpret_as_double(),
    176.0,
  )
  // callf12_f64 on a <=6-arg FP method still works (slot 7)
  let d = p.callf12_f64(
    7,
    1UL,
    2UL,
    3UL,
    f64_arg(0.5),
    4UL,
    f64_arg(0.25),
    0UL,
    0UL,
    0UL,
    0UL,
    0UL,
    0UL,
    0b101000,
  )
  assert_eq(d, 10.75)
  assert_eq(p.release(), 0U)
  assert_eq(win32_test_mock_com_live(), base_mock)
}

///|
test "ComPtr by-value struct ABI: hidden return pointer and struct args" {
  let base_mock = win32_test_mock_com_live()
  let raw = win32_test_mock_com_new(3)
  let p = match ComPtr::from_raw(raw) {
    Some(x) => x
    None => abort("expected ComPtr")
  }
  // slot 10: get_size(&ret) -> {3.0, 6.0}; returns the ret pointer
  let ret = struct_alloc(8)
  let rp = p.callf_i64(10, bytes_ptr(ret), 0UL, 0UL, 0UL, 0UL, 0UL, 0)
  keep_alive(ret)
  assert_eq(rp.reinterpret_as_uint64(), bytes_ptr(ret))
  assert_eq(read_f32_le(ret, 0), 3.0)
  assert_eq(read_f32_le(ret, 4), 6.0)
  // slot 11: struct_args(size by value, &copy(rect))
  let sz = FixedArray::make(8, b'\x00')
  write_f32_le(sz, 0, 2.0)
  write_f32_le(sz, 4, 9.0)
  let rect = FixedArray::make(16, b'\x00')
  write_i32_le(rect, 0, 1)
  write_i32_le(rect, 4, 2)
  write_i32_le(rect, 8, 3)
  write_i32_le(rect, 12, 4)
  let rect_b = Bytes::from_array(rect)
  let copy = struct_copy(rect_b, 16)
  let sum = p.call2(11, struct_arg(Bytes::from_array(sz), 8), bytes_ptr(copy))
  keep_alive(copy)
  assert_eq(sum, 2010)
  // the callee scribbled on the copy, not on the caller's value
  assert_eq(read_i32_le(copy, 0), -1)
  assert_eq(read_i32_le(rect_b, 0), 1)
  // slot 12: HFA {float x, float y} passed via f32_arg+fp_mask on ARM64, packed bits on x64
  let hfa_res = if is_arm64() {
    p.callf_f64(12, f32_arg(3.5), f32_arg(7.25), 0UL, 0UL, 0UL, 0UL, 0b11)
  } else {
    let hfa_b = FixedArray::make(8, b'\x00')
    write_f32_le(hfa_b, 0, 3.5)
    write_f32_le(hfa_b, 4, 7.25)
    p.callf_f64(12, struct_arg_fixed(hfa_b, 8), 0UL, 0UL, 0UL, 0UL, 0UL, 0)
  }
  assert_eq(hfa_res, 357.25)
  assert_eq(p.release(), 0U)
  assert_eq(win32_test_mock_com_live(), base_mock)
}

///|
#cfg(not(platform="windows"))
test "co_initialize_apartment and co_create_instance host fallback" {
  assert_eq(CLSCTX_INPROC_SERVER, 0x1U)
  assert_eq(CLSCTX_ALL, 0x17U)
  let init_res = try {
    co_initialize_apartment()
    0
  } catch {
    HResultError(hr) => hr
    _ => 0
  }
  assert_eq(init_res, 0x80004001U.reinterpret_as_int())
  co_uninitialize()
  let inst_res = try {
    let _ = co_create_instance(iid_iunknown(), iid_iunknown())
    0
  } catch {
    HResultError(hr) => hr
    _ => 0
  }
  assert_eq(inst_res, 0x80004001U.reinterpret_as_int())

  // Verify zero-heap-allocation TLS out-slot stack (including >16 deep heap fallback + mock COM write)
  let base_mock = win32_test_mock_com_live()
  let p = match ComPtr::from_raw(win32_test_mock_com_new(3)) {
    Some(x) => x
    None => abort("expected ComPtr")
  }
  let qi_p = p.query_interface(iid_iunknown()) catch { _ => abort("qi failed") }
  assert_eq(qi_p.release(), 1U)
  let addrs : Array[UInt64] = []
  for _ in 0..<20 {
    let a = com_out_slot_alloc()
    assert_true(a != 0UL)
    assert_eq(com_out_slot_read_u64(a), 0UL)
    ignore(p.callf_i64(10, a, 0UL, 0UL, 0UL, 0UL, 0UL, 0))
    assert_eq(com_out_slot_read_f32(a), 3.0)
    addrs.push(a)
  }
  for i = 19; i >= 0; i = i - 1 {
    let a = addrs[i]
    assert_eq(com_out_slot_read_f32(a), 3.0)
    com_out_slot_free(a)
  }
  assert_eq(p.release(), 0U)
  assert_eq(win32_test_mock_com_live(), base_mock)
}
