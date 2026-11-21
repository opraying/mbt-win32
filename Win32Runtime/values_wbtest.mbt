///|
test "Point, Size, Rect, FileTime, SystemTime, Luid codecs" {
  let pt = Point::new(-10, 250)
  assert_eq(Point::unpack(pt.pack()), pt)
  assert_eq(Point::from_bytes(pt.to_bytes()), Some(pt))
  let sz = Size::new(1920, 1080)
  assert_eq(Size::unpack(sz.pack()), sz)
  assert_eq(Size::from_bytes(sz.to_bytes()), Some(sz))
  let rc = Rect::new(10, 20, 110, 220)
  assert_eq(rc.width(), 100)
  assert_eq(rc.height(), 200)
  assert_eq(Rect::from_bytes(rc.to_bytes()), Some(rc))
  let ft = FileTime::from_u64(0x01D9000012345678UL)
  assert_eq(ft.to_u64(), 0x01D9000012345678UL)
  assert_eq(FileTime::from_bytes(ft.to_bytes()), Some(ft))
  let st : SystemTime = {
    year: 2026,
    month: 11,
    day_of_week: 5,
    day: 20,
    hour: 13,
    minute: 45,
    second: 30,
    milliseconds: 123,
  }
  assert_eq(SystemTime::from_bytes(st.to_bytes()), Some(st))
  let luid : Luid = { low_part: 42U, high_part: -1 }
  assert_eq(Luid::from_bytes(luid.to_bytes()), Some(luid))
}
