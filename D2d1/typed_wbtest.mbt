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
