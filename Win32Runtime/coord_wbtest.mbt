///|
test "coord_pack_unpack_roundtrip" {
  let c = coord_pack(10, 20)
  assert_eq(coord_x(c), 10)
  assert_eq(coord_y(c), 20)
  let (x, y) = coord_unpack(c)
  assert_eq(x, 10)
  assert_eq(y, 20)
  // Little-endian memory: X in low 16, Y in high 16.
  assert_eq(c.reinterpret_as_uint(), 0x0014000AU)
}

///|
test "coord_pack_negative_short" {
  let c = coord_pack(-1, 2)
  assert_eq(coord_x(c), -1)
  assert_eq(coord_y(c), 2)
  let c2 = coord_pack(3, -4)
  assert_eq(coord_x(c2), 3)
  assert_eq(coord_y(c2), -4)
}

///|
test "small_rect_pack_layout" {
  let r = small_rect_pack(1, 2, 3, 4)
  // LE i16 words: 1,2,3,4
  assert_eq(r.reinterpret_as_uint64(), 0x0004000300020001UL)
}

///|
test "point_pack_layout" {
  let p = point_pack(0x11, 0x22)
  assert_eq(p.reinterpret_as_uint64(), 0x0000002200000011UL)
  let neg = point_pack(-1, 5)
  assert_eq(neg.reinterpret_as_uint64() & 0xFFFFFFFFUL, 0xFFFFFFFFUL)
  assert_eq(neg.reinterpret_as_uint64() >> 32, 5UL)
}
