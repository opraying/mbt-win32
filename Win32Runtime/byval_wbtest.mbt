///|
test "struct_arg / struct_from_bits roundtrip" {
  let buf = FixedArray::make(8, b'\x00')
  write_f32_le(buf, 0, 1.5)
  write_f32_le(buf, 4, -2.0)
  let b = Bytes::from_array(buf)
  let bits = struct_arg(b, 8)
  assert_eq(bits, read_u64_le(b, 0))
  let back = struct_from_bits(bits, 8)
  assert_eq(back, b)
  assert_eq(read_f32_le(back, 0), 1.5)
  assert_eq(read_f32_le(back, 4), -2.0)
  // short sizes / short buffers
  assert_eq(struct_arg(b"\x01\x02\x03\x04\x05", 4), 0x04030201UL)
  assert_eq(struct_arg(b"\x01", 4), 1UL)
  assert_eq(struct_from_bits(0x0201UL, 2), b"\x01\x02")
}

///|
test "struct_copy pads and truncates; struct_alloc zeroes" {
  assert_eq(struct_copy(b"\x01\x02", 4), b"\x01\x02\x00\x00")
  assert_eq(struct_copy(b"\x01\x02\x03", 2), b"\x01\x02")
  assert_eq(struct_alloc(3), b"\x00\x00\x00")
  let d = FixedArray::make(8, b'\x00')
  write_f64_le(d, 0, 0.25)
  assert_eq(read_f64_le(Bytes::from_array(d), 0), 0.25)
}
