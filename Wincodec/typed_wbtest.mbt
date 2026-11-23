///|
test "Wincodec decode_image_rgba rejects empty input and verifies RGBA GUID" {
  assert_eq(
    guid_wic_pixel_format32bpp_rgba(),
    @Win32Runtime.Guid::new(
      0xF5C7AD2DU, 0x6A8D, 0x43DD, b'\xA7', b'\xA8', b'\xA2', b'\x99', b'\x35', b'\x26',
      b'\x1A', b'\xE9',
    ),
  )
  let empty_failed = try {
    ignore(decode_image_rgba(b""))
    false
  } catch {
    @Win32Runtime.HResultError(hr) => hr == 0x80070057U.reinterpret_as_int()
    _ => false
  }
  assert_true(empty_failed)
}
