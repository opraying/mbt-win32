///|
test "le read/write integers" {
  let buf = FixedArray::make(24, b'\x00')
  write_u16_le(buf, 0, 0x1234)
  write_i16_le(buf, 2, -42)
  write_u32_le(buf, 4, 0xDEADBEEFU)
  write_i32_le(buf, 8, -123456)
  write_u64_le(buf, 12, 0x0102030405060708UL)
  let b = Bytes::from_array(buf)
  assert_eq(read_u16_le(b, 0), 0x1234)
  assert_eq(read_i16_le(b, 2), -42)
  assert_eq(read_u32_le(b, 4), 0xDEADBEEFU)
  assert_eq(read_i32_le(b, 8), -123456)
  assert_eq(read_u64_le(b, 12), 0x0102030405060708UL)
}

///|
test "raw pointer read/write and offset" {
  let buf = FixedArray::make(16, b'\x00')
  defer keep_alive_fixed(buf)
  let base = fixed_bytes_ptr(buf)
  assert_true(!ptr_is_null(base))
  ptr_write_u8(base, b'\xAB')
  ptr_write_u16(ptr_offset(base, 2), 0xBEEF)
  ptr_write_u32(ptr_offset(base, 4), 0x11223344U)
  ptr_write_u64(ptr_offset(base, 8), 0xCAFEBABE12345678UL)
  assert_eq(ptr_read_u8(base), b'\xAB')
  assert_eq(ptr_read_u16(ptr_offset(base, 2)), 0xBEEF)
  assert_eq(ptr_read_u32(ptr_offset(base, 4)), 0x11223344U)
  assert_eq(ptr_read_u64(ptr_offset(base, 8)), 0xCAFEBABE12345678UL)
  let copied = ptr_read_bytes(base, 8)
  assert_eq(copied.length(), 8)
  assert_eq(copied[0], b'\xAB')
  assert_eq(read_u32_le(copied, 4), 0x11223344U)
  assert_eq(buf[0], b'\xAB')
  // Null pointer and non-positive length safety
  assert_eq(ptr_offset(0UL, 8), 0UL)
  assert_eq(ptr_read_u32(0UL), 0U)
  assert_eq(ptr_read_bytes(0UL, 8), b"")
  assert_eq(ptr_read_bytes(base, 0), b"")
  assert_eq(ptr_read_bytes(base, -4), b"")
}

///|
test "ptr_read_bytes and ptr_write_bytes_view slice roundtrip" {
  let dst_buf = FixedArray::make(12, b'\x00')
  defer keep_alive_fixed(dst_buf)
  let base = fixed_bytes_ptr(dst_buf)
  let payload = b"\x00\x11\x22\x33\x44\x55\x66\x77"
  let slice = payload[2:6]
  assert_eq(slice.start_offset(), 2)
  assert_eq(slice.length(), 4)
  ptr_write_bytes_view(ptr_offset(base, 4), slice)
  assert_eq(
    ptr_read_bytes(base, 12),
    b"\x00\x00\x00\x00\x22\x33\x44\x55\x00\x00\x00\x00",
  )
  // Empty slice and null destination are safe no-ops
  ptr_write_bytes_view(base, payload[3:3])
  ptr_write_bytes_view(0UL, slice)
  assert_eq(
    ptr_read_bytes(base, 12),
    b"\x00\x00\x00\x00\x22\x33\x44\x55\x00\x00\x00\x00",
  )
  // Full view overwrite
  ptr_write_bytes_view(base, payload[:])
  assert_eq(ptr_read_bytes(base, 8), payload)
}

///|
test "ptr_read_into_fixed copies directly into FixedArray slice" {
  let src_buf = FixedArray::from_array([
    b'\x10', b'\x20', b'\x30', b'\x40', b'\x50',
  ])
  defer keep_alive_fixed(src_buf)
  let dst = FixedArray::make(8, b'\xAA')
  ptr_read_into_fixed(fixed_bytes_ptr(src_buf), dst, 2, 4)
  assert_eq(Bytes::from_array(dst), b"\xAA\xAA\x10\x20\x30\x40\xAA\xAA")
  // Null / zero-length / out-of-range are safe no-ops
  ptr_read_into_fixed(0UL, dst, 0, 4)
  ptr_read_into_fixed(fixed_bytes_ptr(src_buf), dst, 0, 0)
  ptr_read_into_fixed(fixed_bytes_ptr(src_buf), dst, 6, 4)
  assert_eq(Bytes::from_array(dst), b"\xAA\xAA\x10\x20\x30\x40\xAA\xAA")
}
