///|
#borrow(req_buf, out_buf)
extern "C" fn win32_dwrite_batch_self_test_ffi(
  req_buf : Bytes,
  req_len : Int32,
  out_buf : FixedArray[Byte],
  out_cap : Int32,
) -> Int32 = "win32_dwrite_batch_self_test"

///|
#borrow(req_buf, out_buf)
extern "C" fn win32_dwrite_batch_parallel_self_test_ffi(
  req_buf : Bytes,
  req_len : Int32,
  out_buf : FixedArray[Byte],
  out_cap : Int32,
  max_threads : Int32,
  fail_on_len : Int32,
) -> Int32 = "win32_dwrite_batch_parallel_self_test"

///|
test "Dwrite Wave 21 TextMeasureBatch encoding and C mock COM replay" {
  let batch = TextMeasureBatch::new()
  batch.push_raw(0x1234UL, "Hi", max_width=200.0, max_height=100.0)
  batch.push_raw(0x1234UL, "", max_width=50.0, max_height=50.0)
  // >= 20 UTF-16 code units triggers >8-line E_NOT_SUFFICIENT_BUFFER retry in C mock.
  batch.push_raw(
    0x1234UL,
    "012345678901234567890123",
    max_width=120.0,
    max_height=500.0,
  )
  assert_eq(batch.length(), 3)

  let req = batch.to_bytes()
  assert_eq(@Win32Runtime.read_u32_le(req, 0), 3U)
  assert_eq(@Win32Runtime.read_u64_le(req, 4), 0x1234UL)
  assert_eq(@Win32Runtime.read_f32_le(req, 12), 200.0)
  assert_eq(@Win32Runtime.read_f32_le(req, 16), 100.0)
  assert_eq(@Win32Runtime.read_u32_le(req, 20), 2U)

  let out = FixedArray::make(3 * 16, b'\x00')
  let created = win32_dwrite_batch_self_test_ffi(
    req,
    req.length(),
    out,
    out.length(),
  )
  assert_eq(created, 3)

  let m0 = decode_measure_metrics(out, 0)
  assert_eq(m0.width, 16.0)
  assert_eq(m0.height, 32.0)
  assert_eq(m0.baseline, 12.5)
  assert_eq(m0.line_count, 2U)
  assert_eq(m0.as_tuple(), (16.0, 32.0, 12.5))

  let m1 = decode_measure_metrics(out, 16)
  assert_eq(m1.width, 0.0)
  assert_eq(m1.height, 16.0)
  assert_eq(m1.baseline, 12.5)
  assert_eq(m1.line_count, 1U)

  let m2 = decode_measure_metrics(out, 32)
  assert_eq(m2.width, 120.0)
  assert_eq(m2.height, 160.0)
  assert_eq(m2.baseline, 12.5)
  assert_eq(m2.line_count, 10U)

  // Truncated request buffer is rejected with E_INVALIDARG (0x80070057).
  let bad = Bytes::make(8, b'\x01')
  let bad_rc = win32_dwrite_batch_self_test_ffi(
    bad,
    bad.length(),
    out,
    out.length(),
  )
  assert_eq(bad_rc, 0x80070057U.reinterpret_as_int())

  batch.clear()
  assert_eq(batch.length(), 0)
  assert_eq(batch.to_bytes().length(), 4)
}

///|
test "Dwrite Wave 22 parallel ThreadPool batch shaper parity & error handling" {
  let batch = TextMeasureBatch::new(capacity=4096)
  let long_300 = String::make(300, 'W')
  for i in 0..<64 {
    let text = match i % 4 {
      0 => ""
      1 => "Hello \{i}"
      2 => "012345678901234567890123" // >= 20 code units (>8-line fallback)
      _ => long_300 // >= 256 code units (dyn_wstr malloc path)
    }
    let max_w : Float = if i % 5 == 0 { 100.0 } else { 500.0 }
    batch.push_raw(
      0xABCDUL + i.to_uint64(),
      text,
      max_width=max_w,
      max_height=300.0,
    )
  }
  assert_eq(batch.length(), 64)
  let req = batch.to_bytes()

  let out_serial = FixedArray::make(64 * 16, b'\x00')
  let out_par4 = FixedArray::make(64 * 16, b'\x00')
  let out_par0 = FixedArray::make(64 * 16, b'\x00')
  assert_eq(
    win32_dwrite_batch_self_test_ffi(
      req,
      req.length(),
      out_serial,
      out_serial.length(),
    ),
    64,
  )
  assert_eq(
    win32_dwrite_batch_parallel_self_test_ffi(
      req,
      req.length(),
      out_par4,
      out_par4.length(),
      4,
      -1,
    ),
    64,
  )
  assert_eq(
    win32_dwrite_batch_parallel_self_test_ffi(
      req,
      req.length(),
      out_par0,
      out_par0.length(),
      0,
      -1,
    ),
    64,
  )
  for i in 0..<64 {
    let m_ser = decode_measure_metrics(out_serial, i * 16)
    let m_p4 = decode_measure_metrics(out_par4, i * 16)
    let m_p0 = decode_measure_metrics(out_par0, i * 16)
    assert_eq(m_p4, m_ser)
    assert_eq(m_p0, m_ser)
  }

  // Empty batch and single-item batch.
  let empty = TextMeasureBatch::new()
  let empty_req = empty.to_bytes()
  let empty_out = FixedArray::make(16, b'\x00')
  assert_eq(
    win32_dwrite_batch_parallel_self_test_ffi(
      empty_req,
      empty_req.length(),
      empty_out,
      empty_out.length(),
      4,
      -1,
    ),
    0,
  )
  empty.push_raw(0x1111UL, "Solo", max_width=200.0, max_height=100.0)
  let solo_req = empty.to_bytes()
  assert_eq(
    win32_dwrite_batch_parallel_self_test_ffi(
      solo_req,
      solo_req.length(),
      empty_out,
      empty_out.length(),
      4,
      -1,
    ),
    1,
  )
  assert_eq(decode_measure_metrics(empty_out, 0).width, 32.0)

  // Mid-batch error injection: fails on len==24 with E_FAIL (0x80004005), 0 leaks.
  let err_out = FixedArray::make(64 * 16, b'\x00')
  let err_rc = win32_dwrite_batch_parallel_self_test_ffi(
    req,
    req.length(),
    err_out,
    err_out.length(),
    4,
    24,
  )
  assert_eq(err_rc, 0x80004005U.reinterpret_as_int())

  // Truncated request rejected with E_INVALIDARG (0x80070057).
  let bad = Bytes::make(8, b'\x01')
  assert_eq(
    win32_dwrite_batch_parallel_self_test_ffi(
      bad,
      bad.length(),
      err_out,
      err_out.length(),
      4,
      -1,
    ),
    0x80070057U.reinterpret_as_int(),
  )
}

///|
#cfg(not(platform="windows"))
fn check_dwrite_create_factory_as() -> Unit raise {
  let r0 = try {
    let f : IDWriteFactory = create_factory_as(DWRITE_FACTORY_TYPE_SHARED)
    ignore(f.release())
    false
  } catch {
    _ => true
  }
  let r5 = try {
    let f : IDWriteFactory5 = create_factory_as(DWRITE_FACTORY_TYPE_SHARED)
    ignore(f.release())
    false
  } catch {
    _ => true
  }
  assert_true(r0 && r5)
}

///|
#cfg(platform="windows")
fn check_dwrite_create_factory_as() -> Unit raise {
  let f0 : IDWriteFactory = create_factory_as(DWRITE_FACTORY_TYPE_SHARED) catch {
    e => abort("Dwrite::create_factory_as[IDWriteFactory] failed: \{e}")
  }
  assert_false(f0.as_com_ptr().is_null())
  ignore(f0.release())
  let f5 : IDWriteFactory5 = create_factory_as(DWRITE_FACTORY_TYPE_SHARED) catch {
    e => abort("Dwrite::create_factory_as[IDWriteFactory5] failed: \{e}")
  }
  assert_false(f5.as_com_ptr().is_null())
  ignore(f5.release())
}

///|
test "Dwrite IsComInterface + create_factory_as" {
  assert_eq(IDWriteFactory::iid(), iid_id_write_factory())
  assert_eq(IDWriteFactory5::iid(), iid_id_write_factory5())
  check_dwrite_create_factory_as()
}

///|
test "Dwrite hardening: OOB req_len and out_cap rejected with E_INVALIDARG" {
  let e_invalidarg = 0x80070057U.reinterpret_as_int()
  let batch = TextMeasureBatch::new()
  batch.push_raw(0x1234UL, "Test", max_width=100.0, max_height=50.0)
  let req = batch.to_bytes()
  let out = FixedArray::make(16, b'\x00')

  // req_len > req.length()
  assert_eq(
    win32_dwrite_batch_self_test_ffi(req, req.length() + 100, out, out.length()),
    e_invalidarg,
  )
  assert_eq(
    win32_dwrite_batch_parallel_self_test_ffi(
      req,
      req.length() + 100,
      out,
      out.length(),
      2,
      -1,
    ),
    e_invalidarg,
  )

  // out_cap > out.length()
  assert_eq(
    win32_dwrite_batch_self_test_ffi(req, req.length(), out, 1024),
    e_invalidarg,
  )
  assert_eq(
    win32_dwrite_batch_parallel_self_test_ffi(
      req,
      req.length(),
      out,
      1024,
      2,
      -1,
    ),
    e_invalidarg,
  )

  // Negative out_cap / short out_buf
  assert_eq(
    win32_dwrite_batch_self_test_ffi(req, req.length(), out, -1),
    e_invalidarg,
  )
  let short_out = FixedArray::make(8, b'\x00')
  assert_eq(
    win32_dwrite_batch_parallel_self_test_ffi(
      req,
      req.length(),
      short_out,
      short_out.length(),
      2,
      -1,
    ),
    e_invalidarg,
  )
}
