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

///|
test "Wincodec decode_image_pbgra and rgba_to_pbgra conversion" {
  assert_eq(
    guid_wic_pixel_format_32bpp_pbgra(),
    @Win32Runtime.Guid::new(
      0x6fddc324U, 0x4e03, 0x4bfe, b'\xb1', b'\x85', b'\x3d', b'\x77', b'\x76', b'\x8d',
      b'\xc9', b'\x10',
    ),
  )
  assert_true(decode_image_pbgra(b"") is None)
  assert_true(decode_image_pbgra(b"not-a-valid-image") is None)

  // 4 RGBA pixels: opaque red, transparent blue, semi-transparent white, mixed RGB
  let rgba = Bytes::from_array([
    b'\xFF', b'\x10', b'\x20', b'\xFF',
    b'\x12', b'\x34', b'\x56', b'\x00',
    b'\xFF', b'\xFF', b'\xFF', b'\x80',
    b'\xC8', b'\x64', b'\x32', b'\x80',
  ])
  let pbgra = rgba_to_pbgra(rgba)
  assert_eq(pbgra.length(), 16)
  // Pixel 0 (alpha=255): B=0x20, G=0x10, R=0xFF, A=0xFF
  assert_eq(pbgra[0], b'\x20')
  assert_eq(pbgra[1], b'\x10')
  assert_eq(pbgra[2], b'\xFF')
  assert_eq(pbgra[3], b'\xFF')
  // Pixel 1 (alpha=0): zeroed
  assert_eq(pbgra[4], b'\x00')
  assert_eq(pbgra[5], b'\x00')
  assert_eq(pbgra[6], b'\x00')
  assert_eq(pbgra[7], b'\x00')
  // Pixel 2 (255,255,255,128): (255*128 + 127) / 255 = 128 = 0x80
  assert_eq(pbgra[8], b'\x80')
  assert_eq(pbgra[9], b'\x80')
  assert_eq(pbgra[10], b'\x80')
  assert_eq(pbgra[11], b'\x80')
  // Pixel 3 (200,100,50,128): B=(50*128+127)/255=25, G=(100*128+127)/255=50, R=(200*128+127)/255=100
  assert_eq(pbgra[12], (25).to_byte())
  assert_eq(pbgra[13], (50).to_byte())
  assert_eq(pbgra[14], (100).to_byte())
  assert_eq(pbgra[15], b'\x80')
}

///|
#cfg(not(platform="windows"))
fn check_wic_create_factory_as() -> Unit raise {
  let raised = try {
    let f : IWICImagingFactory = create_factory_as()
    ignore(f.release())
    false
  } catch {
    _ => true
  }
  assert_true(raised)
}

///|
#cfg(platform="windows")
fn check_wic_create_factory_as() -> Unit raise {
  @Win32Runtime.co_initialize_apartment() catch {
    _ => ()
  }
  let f : IWICImagingFactory = create_factory_as() catch {
    e => abort("Wincodec::create_factory_as[IWICImagingFactory] failed: \{e}")
  }
  assert_false(f.as_com_ptr().is_null())
  ignore(f.release())
  @Win32Runtime.co_uninitialize()
}

///|
test "Wincodec IsComInterface + create_factory_as" {
  assert_eq(IWICImagingFactory::iid(), iid_iwic_imaging_factory())
  check_wic_create_factory_as()
}
