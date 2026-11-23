///|
#borrow(req_buf, out_buf)
extern "C" fn win32_dwrite_batch_self_test_ffi(
  req_buf : Bytes,
  req_len : Int32,
  out_buf : FixedArray[Byte],
  out_cap : Int32,
) -> Int32 = "win32_dwrite_batch_self_test"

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
  let bad_rc = win32_dwrite_batch_self_test_ffi(bad, bad.length(), out, out.length())
  assert_eq(bad_rc, 0x80070057U.reinterpret_as_int())

  batch.clear()
  assert_eq(batch.length(), 0)
  assert_eq(batch.to_bytes().length(), 4)
}
