///|
test "D2d1RoundedRect::to_bytes encodes 24-byte LE layout" {
  let rr = D2d1RoundedRect::new(D2d1RectF::new(1.0, 2.0, 10.5, 20.5), 4.0, 6.0)
  let b = rr.to_bytes()
  assert_eq(b.length(), SIZEOF_D2D1_ROUNDED_RECT)
  assert_eq(b.length(), 24)
  assert_eq(@Win32Runtime.read_f32_le(b, OFF_D2D1_ROUNDED_RECT_rect + 0), 1.0)
  assert_eq(@Win32Runtime.read_f32_le(b, OFF_D2D1_ROUNDED_RECT_rect + 4), 2.0)
  assert_eq(@Win32Runtime.read_f32_le(b, OFF_D2D1_ROUNDED_RECT_rect + 8), 10.5)
  assert_eq(@Win32Runtime.read_f32_le(b, OFF_D2D1_ROUNDED_RECT_rect + 12), 20.5)
  assert_eq(@Win32Runtime.read_f32_le(b, OFF_D2D1_ROUNDED_RECT_radiusX), 4.0)
  assert_eq(@Win32Runtime.read_f32_le(b, OFF_D2D1_ROUNDED_RECT_radiusY), 6.0)
}

///|
test "D2d1LayerParameters::to_bytes encodes 72-byte LE layout" {
  let lp = D2d1LayerParameters::new(
    content_bounds=D2d1RectF::new(1.0, 2.0, 300.0, 200.0),
    geometric_mask=0x1122334455667788UL,
    mask_antialias_mode=1,
    mask_transform=(1.0, 0.5, -0.5, 2.0, 10.0, 20.0),
    opacity=0.75,
    opacity_brush=0x8877665544332211UL,
    layer_options=1,
  )
  let b = lp.to_bytes()
  assert_eq(b.length(), SIZEOF_D2D1_LAYER_PARAMETERS)
  assert_eq(b.length(), 72)
  let cb = OFF_D2D1_LAYER_PARAMETERS_contentBounds
  assert_eq(@Win32Runtime.read_f32_le(b, cb + 0), 1.0)
  assert_eq(@Win32Runtime.read_f32_le(b, cb + 4), 2.0)
  assert_eq(@Win32Runtime.read_f32_le(b, cb + 8), 300.0)
  assert_eq(@Win32Runtime.read_f32_le(b, cb + 12), 200.0)
  assert_eq(
    @Win32Runtime.read_u64_le(b, OFF_D2D1_LAYER_PARAMETERS_geometricMask),
    0x1122334455667788UL,
  )
  assert_eq(
    @Win32Runtime.read_i32_le(b, OFF_D2D1_LAYER_PARAMETERS_maskAntialiasMode),
    1,
  )
  let mt = OFF_D2D1_LAYER_PARAMETERS_maskTransform
  assert_eq(@Win32Runtime.read_f32_le(b, mt + 0), 1.0)
  assert_eq(@Win32Runtime.read_f32_le(b, mt + 4), 0.5)
  assert_eq(@Win32Runtime.read_f32_le(b, mt + 8), -0.5)
  assert_eq(@Win32Runtime.read_f32_le(b, mt + 12), 2.0)
  assert_eq(@Win32Runtime.read_f32_le(b, mt + 16), 10.0)
  assert_eq(@Win32Runtime.read_f32_le(b, mt + 20), 20.0)
  assert_eq(
    @Win32Runtime.read_f32_le(b, OFF_D2D1_LAYER_PARAMETERS_opacity),
    0.75,
  )
  assert_eq(
    @Win32Runtime.read_u64_le(b, OFF_D2D1_LAYER_PARAMETERS_opacityBrush),
    0x8877665544332211UL,
  )
  assert_eq(
    @Win32Runtime.read_i32_le(b, OFF_D2D1_LAYER_PARAMETERS_layerOptions),
    1,
  )

  let def = D2d1LayerParameters::new().to_bytes()
  assert_eq(def.length(), 72)
  assert_eq(
    @Win32Runtime.read_f32_le(def, OFF_D2D1_LAYER_PARAMETERS_opacity),
    1.0,
  )
  assert_eq(@Win32Runtime.read_f32_le(def, mt + 0), 1.0)
  assert_eq(@Win32Runtime.read_f32_le(def, mt + 12), 1.0)
}

///|
test "D2d1 Wave 19 constants and struct codecs" {
  assert_eq(D2D1_DEVICE_CONTEXT_OPTIONS_NONE, 0)
  assert_eq(D2D1_DEVICE_CONTEXT_OPTIONS_ENABLE_MULTITHREADED_OPTIMIZATIONS, 1)

  assert_eq(D2D1_DRAW_TEXT_OPTIONS_NONE, 0)
  assert_eq(D2D1_DRAW_TEXT_OPTIONS_NO_SNAP, 1)
  assert_eq(D2D1_DRAW_TEXT_OPTIONS_CLIP, 2)
  assert_eq(D2D1_DRAW_TEXT_OPTIONS_ENABLE_COLOR_FONT, 4)
  assert_eq(D2D1_DRAW_TEXT_OPTIONS_DISABLE_COLOR_BITMAP_SNAPPING, 8)

  assert_eq(D2D1_BITMAP_OPTIONS_NONE, 0)
  assert_eq(D2D1_BITMAP_OPTIONS_TARGET, 1)
  assert_eq(D2D1_BITMAP_OPTIONS_CANNOT_DRAW, 2)
  assert_eq(D2D1_BITMAP_OPTIONS_CPU_READ, 4)
  assert_eq(D2D1_BITMAP_OPTIONS_GDI_COMPATIBLE, 8)

  let c = D2d1ColorF::new(0.25, 0.5, 0.75, 1.0).to_bytes()
  assert_eq(c.length(), 16)
  assert_eq(@Win32Runtime.read_f32_le(c, 0), 0.25)
  assert_eq(@Win32Runtime.read_f32_le(c, 4), 0.5)
  assert_eq(@Win32Runtime.read_f32_le(c, 8), 0.75)
  assert_eq(@Win32Runtime.read_f32_le(c, 12), 1.0)

  let r = D2d1RectF::new(-4.5, 8.0, 120.25, 64.5).to_bytes()
  assert_eq(r.length(), 16)
  assert_eq(@Win32Runtime.read_f32_le(r, 0), -4.5)
  assert_eq(@Win32Runtime.read_f32_le(r, 4), 8.0)
  assert_eq(@Win32Runtime.read_f32_le(r, 8), 120.25)
  assert_eq(@Win32Runtime.read_f32_le(r, 12), 64.5)

  let inf = D2d1RectF::infinite()
  assert_true(inf.left < 0.0 && inf.top < 0.0)
  assert_true(inf.right > 0.0 && inf.bottom > 0.0)
}

///|
#borrow(buf, out_stats_16b)
extern "C" fn win32_d2d1_batch_self_test_ffi(
  buf : Bytes,
  len : Int32,
  out_stats_16b : FixedArray[Byte],
) -> Int32 = "win32_d2d1_batch_self_test"

///|
test "D2d1 Wave 21 DrawBatch wire encoding, validation, and C mock COM replay" {
  let batch = DrawBatch::new()
  batch.clear_color(0.1, 0.2, 0.3, a=1.0)
  batch.set_transform(1.0, 0.0, 0.0, 1.0, 4.0, 8.0)
  batch.push_clip(0.0, 0.0, 100.0, 100.0)
  batch.fill_rect(10.0, 20.0, 50.0, 60.0, 1.0, 0.0, 0.0, a=1.0)
  // Same color -> brush SetColor is deduplicated in C replay loop.
  batch.stroke_rect(
    10.0,
    20.0,
    50.0,
    60.0,
    1.0,
    0.0,
    0.0,
    a=1.0,
    stroke_width=2.0,
  )
  batch.fill_rounded_rect(5.0, 5.0, 25.0, 25.0, 4.0, 4.0, 0.0, 1.0, 0.0)
  batch.stroke_rounded_rect(
    5.0,
    5.0,
    25.0,
    25.0,
    4.0,
    4.0,
    0.0,
    0.0,
    1.0,
    stroke_width=1.5,
  )
  batch.fill_ellipse(30.0, 30.0, 10.0, 12.0, 0.5, 0.5, 0.5)
  batch.stroke_ellipse(30.0, 30.0, 10.0, 12.0, 0.5, 0.5, 0.5, stroke_width=1.0)
  batch.draw_line(0.0, 0.0, 40.0, 40.0, 1.0, 1.0, 0.0, stroke_width=3.0)
  batch.draw_bitmap(0x1111UL, 0.0, 0.0, 16.0, 16.0, opacity=0.8)
  batch.draw_text_layout(0x2222UL, 12.0, 14.0, 1.0, 1.0, 1.0)
  batch.push_opacity_layer(0.0, 0.0, 80.0, 80.0, 0.5)
  batch.fill_geometry(0x3333UL, 0.25, 0.5, 0.75)
  batch.stroke_geometry(0x3333UL, 0.25, 0.5, 0.75, stroke_width=2.0)
  batch.pop_layer()
  batch.pop_clip()
  batch.reset_transform()

  assert_eq(batch.command_count(), 18)
  let raw = batch.to_bytes()
  assert_eq(validate_draw_batch(raw), 18)

  let stats = FixedArray::make(16, b'\x00')
  let dispatched = win32_d2d1_batch_self_test_ffi(raw, raw.length(), stats)
  assert_eq(dispatched, 18)
  // [0]=dispatched, [1]=SetColor calls, [2]=created temp brushes, [3]=released
  assert_eq(@Win32Runtime.read_i32_le_fixed(stats, 0), 18)
  // 10 brush-using ops, 3 consecutive same-color pairs -> 1 initial Create + 6 SetColor changes
  assert_eq(@Win32Runtime.read_i32_le_fixed(stats, 4), 6)
  assert_eq(@Win32Runtime.read_i32_le_fixed(stats, 8), 1)
  assert_eq(@Win32Runtime.read_i32_le_fixed(stats, 12), 1)

  // Unknown opcode & truncated payload checks
  assert_eq(validate_draw_batch(b"\xFF\x00"), -1)
  assert_eq(validate_draw_batch(b"\x01\x00\x00"), -2)
  assert_eq(validate_draw_batch(Bytes::make(0, b'\x00')), 0)

  // RGBA8 span validation
  assert_eq(validate_rgba8_span(16, 2U, 2U, None), 8U)
  assert_eq(validate_rgba8_span(28, 2U, 2U, Some(16U)), 16U)
  let bad_span = try {
    ignore(validate_rgba8_span(15, 2U, 2U, None))
    false
  } catch {
    _ => true
  }
  assert_true(bad_span)

  batch.clear()
  assert_eq(batch.command_count(), 0)
  assert_eq(batch.byte_length(), 0)
}

///|
#cfg(not(platform="windows"))
fn check_d2d1_create_factory_as() -> Unit raise {
  let raised0 = try {
    let f : ID2D1Factory = create_factory_as(D2D1_FACTORY_TYPE_SINGLE_THREADED)
    ignore(f.release())
    false
  } catch {
    _ => true
  }
  let raised1 = try {
    let f : ID2D1Factory1 = create_factory_as(D2D1_FACTORY_TYPE_SINGLE_THREADED)
    ignore(f.release())
    false
  } catch {
    _ => true
  }
  assert_true(raised0 && raised1)
}

///|
#cfg(platform="windows")
fn check_d2d1_create_factory_as() -> Unit raise {
  let f0 : ID2D1Factory = create_factory_as(D2D1_FACTORY_TYPE_SINGLE_THREADED) catch {
    e => abort("D2d1::create_factory_as[ID2D1Factory] failed: \{e}")
  }
  assert_false(f0.as_com_ptr().is_null())
  ignore(f0.release())
  let f1 : ID2D1Factory1 = create_factory_as(D2D1_FACTORY_TYPE_SINGLE_THREADED) catch {
    e => abort("D2d1::create_factory_as[ID2D1Factory1] failed: \{e}")
  }
  assert_false(f1.as_com_ptr().is_null())
  ignore(f1.release())
}

///|
test "D2d1 IsComInterface + create_factory_as" {
  assert_eq(ID2D1Factory::iid(), iid_id2d1_factory())
  assert_eq(ID2D1Factory1::iid(), iid_id2d1_factory1())
  check_d2d1_create_factory_as()
}

///|
test "D2d1 Stage 3 matrix, bitflags, and bitmap properties" {
  let id = D2d1Matrix3x2F::identity()
  assert_eq(id, D2d1Matrix3x2F::new(1.0, 0.0, 0.0, 1.0, 0.0, 0.0))
  let tr = D2d1Matrix3x2F::translation(12.5, -4.0)
  assert_eq(tr.dx, 12.5)
  assert_eq(tr.dy, -4.0)
  let sc = D2d1Matrix3x2F::scale(2.0, 3.0, center_x=10.0, center_y=20.0)
  assert_eq(sc, D2d1Matrix3x2F::new(2.0, 0.0, 0.0, 3.0, -10.0, -40.0))
  let mb = tr.to_bytes()
  assert_eq(mb.length(), 24)
  assert_eq(@Win32Runtime.read_f32_le(mb, 0), 1.0)
  assert_eq(@Win32Runtime.read_f32_le(mb, 16), 12.5)
  assert_eq(@Win32Runtime.read_f32_le(mb, 20), -4.0)

  let dt_none = D2d1DrawTextOptions::empty()
  assert_true(dt_none.is_empty())
  let dt = D2d1DrawTextOptions::no_snap() | D2d1DrawTextOptions::clip()
  assert_true(!dt.is_empty())
  assert_true(dt.contains(D2d1DrawTextOptions::no_snap()))
  assert_true(dt.contains(D2d1DrawTextOptions::clip()))
  assert_eq(dt ^ D2d1DrawTextOptions::clip(), D2d1DrawTextOptions::no_snap())
  assert_eq(
    dt.without(D2d1DrawTextOptions::no_snap()),
    D2d1DrawTextOptions::clip(),
  )
  assert_eq(
    dt & D2d1DrawTextOptions::enable_color_font(),
    D2d1DrawTextOptions::empty(),
  )

  let bo = D2d1BitmapOptions::target() | D2d1BitmapOptions::gdi_compatible()
  assert_true(bo.contains(D2d1BitmapOptions::target()))
  assert_eq(
    bo.without(D2d1BitmapOptions::target()),
    D2d1BitmapOptions::gdi_compatible(),
  )
  assert_eq(
    bo ^ D2d1BitmapOptions::gdi_compatible(),
    D2d1BitmapOptions::target(),
  )

  let dco = D2d1DeviceContextOptions::enable_multithreaded_optimizations()
  assert_true(!dco.is_empty())
  assert_eq(dco.without(dco), D2d1DeviceContextOptions::empty())

  let props = d2d_bitmap_props_bgra8(96.0, 144.0)
  assert_eq(props.length(), SIZEOF_D2D1_BITMAP_PROPERTIES)
  assert_eq(
    @Win32Runtime.read_u32_le(
      props,
      OFF_D2D1_BITMAP_PROPERTIES_pixelFormat + OFF_D2D1_PIXEL_FORMAT_format,
    ),
    87U,
  )
  assert_eq(
    @Win32Runtime.read_u32_le(
      props,
      OFF_D2D1_BITMAP_PROPERTIES_pixelFormat + OFF_D2D1_PIXEL_FORMAT_alphaMode,
    ),
    1U,
  )
  assert_eq(
    @Win32Runtime.read_f32_le(props, OFF_D2D1_BITMAP_PROPERTIES_dpiX),
    96.0,
  )
  assert_eq(
    @Win32Runtime.read_f32_le(props, OFF_D2D1_BITMAP_PROPERTIES_dpiY),
    144.0,
  )
}

///|
test "D2d1 hardening: OOB len and short output buffer rejection" {
  let tiny = b"\x01\x00\x00"
  // len > Moonbit_array_length(buf) must return -2 without OOB read
  assert_eq(win32_d2d1_batch_validate_ffi(tiny, 64), -2)
  assert_eq(win32_d2d1_batch_validate_ffi(tiny, -1), -2)

  // Short out_stats_16b (< 16B) and OOB len in self_test must return -2
  let short_stats = FixedArray::make(8, b'\x00')
  let valid_empty = Bytes::make(0, b'\x00')
  assert_eq(win32_d2d1_batch_self_test_ffi(valid_empty, 0, short_stats), -2)
  assert_eq(
    win32_d2d1_batch_self_test_ffi(tiny, 64, FixedArray::make(16, b'\x00')),
    -2,
  )

  // Short out_hr_4b (< 4B) in batch_execute must return -2 without OOB write
  let short_hr = FixedArray::make(2, b'\x00')
  assert_eq(
    win32_d2d1_batch_execute_ffi(0UL, valid_empty, 0, 0UL, short_hr),
    -2,
  )
  assert_eq(
    win32_d2d1_batch_execute_ffi(
      0UL,
      tiny,
      64,
      0UL,
      FixedArray::make(4, b'\x00'),
    ),
    -2,
  )
}
