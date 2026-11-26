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
  let luid : Luid = { low_part: 42U, high_part: -1, }
  assert_eq(Luid::from_bytes(luid.to_bytes()), Some(luid))
}

///|
test "Wave 5 traits: Show, Eq, Hash on value structs, Guid, HString, OwnedHandle, ComPtr" {
  // Show + Hash on value structs & pub(all) literal construction
  let pt : Point = { x: 3, y: -4, }
  assert_eq(pt.to_string(), "Point(3, -4)")
  assert_eq(Size::{ cx: 800, cy: 600, }.to_string(), "Size(800x600)")
  assert_eq(
    Rect::{ left: 1, top: 2, right: 3, bottom: 4, }.to_string(),
    "Rect(1, 2, 3, 4)",
  )
  assert_eq(FileTime::{ low: 10U, high: 0U, }.to_string(), "FileTime(10)")
  assert_eq(Luid::{ low_part: 7U, high_part: 2, }.to_string(), "Luid(2:7)")

  // Hash works as Map key for Point and Guid
  let pt_map : Map[Point, String] = Map([])
  pt_map[pt] = "origin-offset"
  assert_eq(pt_map.get(Point::new(3, -4)), Some("origin-offset"))

  let g1 = iid_iunknown()
  let g2 = Guid::parse("00000000-0000-0000-c000-000000000046").unwrap()
  assert_eq(g1, g2)
  assert_eq("\{g1}", "00000000-0000-0000-c000-000000000046")
  let g_map : Map[Guid, String] = Map([])
  g_map[g1] = "IUnknown"
  assert_eq(g_map.get(g2), Some("IUnknown"))

  // HString Eq & Show
  let hs1 = HString::from_string("hello-winrt-🚀")
  let hs2 = HString::from_string("hello-winrt-🚀")
  let hs3 = HString::from_string("other")
  defer hs1.delete()
  defer hs2.delete()
  defer hs3.delete()
  assert_eq(hs1, hs2)
  assert_true(hs1 != hs3)
  assert_eq("\{hs1}", "hello-winrt-🚀")

  // OwnedHandle Eq & Show
  let h1 = OwnedHandle::from_raw(0x1234UL).unwrap()
  let h2 = OwnedHandle::from_raw(0x1234UL).unwrap()
  let h3 = OwnedHandle::from_raw(0x5678UL).unwrap()
  assert_eq(h1, h2)
  assert_true(h1 != h3)
  assert_eq(h1.to_string(), "OwnedHandle(0x1234)")
  let h_map : Map[OwnedHandle, Int32] = Map([])
  h_map[h1] = 1
  assert_eq(h_map.get(h2), Some(1))
  ignore(h1.take())
  ignore(h2.take())
  ignore(h3.take())

  // Error bridge helpers
  assert_eq(win32_error_to_failure(5U), Win32ErrorCode(5U))
  assert_eq(unwrap_win32(Ok(42)), 42)
  let err_caught = try {
    let _ : Int32 = unwrap_win32(Err(5U))
    false
  } catch {
    Win32ErrorCode(5U) => true
    _ => false
  }
  assert_true(err_caught)
}

///|
test "Wave 5 hot-path codecs: FixedArray LE readers and C memcpy UTF-16" {
  let buf = FixedArray::make(16, b'\x00')
  write_u16_le(buf, 0, 0xBEEF)
  write_i16_le(buf, 2, -123)
  write_u32_le(buf, 4, 0xCAFEBABEU)
  write_u64_le(buf, 8, 0x0123456789ABCDEFUL)
  assert_eq(read_u16_le_fixed(buf, 0), 0xBEEF)
  assert_eq(read_i16_le_fixed(buf, 2), -123)
  assert_eq(read_u32_le_fixed(buf, 4), 0xCAFEBABEU)
  assert_eq(read_i32_le_fixed(buf, 4), 0xCAFEBABEU.reinterpret_as_int())
  assert_eq(read_u64_le_fixed(buf, 8), 0x0123456789ABCDEFUL)
  assert_eq(
    read_i64_le_fixed(buf, 8),
    0x0123456789ABCDEFUL.reinterpret_as_int64(),
  )

  // C memcpy UTF-16 roundtrip (ASCII, CJK, emoji surrogate pair, empty)
  for s in ["", "C:\\Windows\\System32", "中文路径", "emoji 🚀🔥 end"] {
    let w = to_wide_cstr(s)
    assert_eq(w.length(), (s.length() + 1) * 2)
    assert_eq(from_wide_cstr(w), s)
    assert_eq(from_wide_slice(w, s.length()), s)
  }
}
