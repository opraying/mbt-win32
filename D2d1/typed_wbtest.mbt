///|
test "D2d1RoundedRect::to_bytes encodes 24-byte LE layout" {
  let rr = D2d1RoundedRect::new(
    D2d1RectF::new(1.0, 2.0, 10.5, 20.5),
    4.0,
    6.0,
  )
  let b = rr.to_bytes()
  assert_eq(b.length(), SIZEOF_D2D1_ROUNDED_RECT)
  assert_eq(b.length(), 24)
  assert_eq(@Win32Runtime.read_f32_le(b, OFF_D2D1_ROUNDED_RECT_rect + 0), 1.0)
  assert_eq(@Win32Runtime.read_f32_le(b, OFF_D2D1_ROUNDED_RECT_rect + 4), 2.0)
  assert_eq(@Win32Runtime.read_f32_le(b, OFF_D2D1_ROUNDED_RECT_rect + 8), 10.5)
  assert_eq(
    @Win32Runtime.read_f32_le(b, OFF_D2D1_ROUNDED_RECT_rect + 12),
    20.5,
  )
  assert_eq(@Win32Runtime.read_f32_le(b, OFF_D2D1_ROUNDED_RECT_radiusX), 4.0)
  assert_eq(@Win32Runtime.read_f32_le(b, OFF_D2D1_ROUNDED_RECT_radiusY), 6.0)
}
