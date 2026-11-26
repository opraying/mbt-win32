///|
/// COM / flat x64 ABI probes for Win32Tools projections (Wave 7):
/// - by-value struct **returns** from COM methods (MSVC hidden return pointer
///   after `this`): `ID2D1RenderTarget::GetSize` / `GetPixelSize` /
///   `GetPixelFormat`, `ID2D1Bitmap::GetPixelSize`
/// - by-value struct **params** in an integer register: COM
///   `ID2D1RenderTarget::CreateBitmap(D2D_SIZE_U, ...)`,
///   `DrawLine(D2D_POINT_2F, D2D_POINT_2F, ..., FLOAT)` (pixel-probed), and the
///   flat `D2D1MakeRotateMatrix(FLOAT, D2D_POINT_2F, *matrix)`
/// - COM methods with > 6 params: `IDWriteFactory::CreateTextFormat` (8 args,
///   `FLOAT` on the stack -> `callf12_i64`) and `ID2D1RenderTarget::DrawText`
///   (7 args -> `call7`)
/// Every COM object is released (asserts `live_com_ptrs() == 0`).

///|
let width : UInt32 = 64U

///|
let height : UInt32 = 48U

///|
fn point_f(x : Float, y : Float) -> Bytes {
  let buf = FixedArray::make(8, b'\x00')
  @Win32Runtime.write_f32_le(buf, 0, x)
  @Win32Runtime.write_f32_le(buf, 4, y)
  Bytes::from_array(buf)
}

///|
fn size_u(w : UInt32, h : UInt32) -> Bytes {
  let buf = FixedArray::make(8, b'\x00')
  @Win32Runtime.write_u32_le(buf, 0, w)
  @Win32Runtime.write_u32_le(buf, 4, h)
  Bytes::from_array(buf)
}

///|
fn near(a : Float, b : Float) -> Bool {
  let d = a - b
  d < 0.001 && d > -0.001
}

///|
fn check_metadata() -> Unit {
  if @D2d1.SIZEOF_D2D_SIZE_F != 8 ||
    @D2d1.SIZEOF_D2D_SIZE_U != 8 ||
    @D2d1.SIZEOF_D2D1_PIXEL_FORMAT != 8 ||
    @D2d1.SIZEOF_D2D1_BITMAP_PROPERTIES != 16 ||
    @D2d1.SIZEOF_D2D_MATRIX_3X2_F != 24 ||
    @D2d1.SIZEOF_D2D_POINT_2F != 8 {
    abort("D2d1 by-value struct sizes mismatch")
  }
  // struct_arg packs the LE bytes of a by-value struct into register bits.
  let p = point_f(10.0, 20.0)
  if @Win32Runtime.struct_arg(p, 8) != @Win32Runtime.read_u64_le(p, 0) {
    abort("struct_arg packing mismatch")
  }
}

///|
#cfg(platform="windows")
fn create_wic_factory() -> @Wincodec.IWICImagingFactory raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(8, b'\x00')
  let hr = @Combaseapi.co_create_instance(
    @Wincodec.clsid_wic_imaging_factory().to_bytes(),
    0UL,
    @Combaseapi.CLSCTX_INPROC_SERVER,
    @Wincodec.iid_iwic_imaging_factory().to_bytes(),
    out,
  )
  @Win32Runtime.check_hresult(hr)
  match
    @Wincodec.IWICImagingFactory::from_raw(@Win32Runtime.read_u64_le(out, 0)) {
    Some(f) => f
    None => {
      @Win32Runtime.check_hresult(0x80004003U.reinterpret_as_int())
      abort("unreachable")
    }
  }
}

///|
/// Flat by-value struct param: center (10, 20) travels in RDX as 8 raw bytes.
/// Rotation by 90 degrees about (10, 20) = [0 1; -1 0; 30 10].
#cfg(platform="windows")
fn probe_rotate_matrix() -> String {
  let m = Bytes::make(@D2d1.SIZEOF_D2D_MATRIX_3X2_F, b'\x00')
  @D2d1.d2d1_make_rotate_matrix(
    90.0,
    @Win32Runtime.struct_arg(point_f(10.0, 20.0), 8),
    m,
  )
  let v = Array::makei(6, fn(i) { @Win32Runtime.read_f32_le(m, i * 4) })
  if !near(v[0], 0.0) ||
    !near(v[1], 1.0) ||
    !near(v[2], -1.0) ||
    !near(v[3], 0.0) ||
    !near(v[4], 30.0) ||
    !near(v[5], 10.0) {
    abort(
      "D2D1MakeRotateMatrix mismatch: [\{v[0]}, \{v[1]}, \{v[2]}, \{v[3]}, \{v[4]}, \{v[5]}]",
    )
  }
  "rotate=[\{v[4]},\{v[5]}]"
}

///|
#cfg(platform="windows")
fn run_probes() -> String raise @Win32Runtime.Win32Failure {
  let rot = probe_rotate_matrix()
  let wic = create_wic_factory()
  defer ignore(wic.release())
  let bitmap = wic.new_bitmap(
    width,
    height,
    @Wincodec.guid_wic_pixel_format_32bpp_pbgra(),
  )
  defer ignore(bitmap.release())
  let d2d = @D2d1.ID2D1Factory::from_com_ptr(
    @D2d1.create_factory(
      @D2d1.D2D1_FACTORY_TYPE_SINGLE_THREADED,
      @D2d1.iid_id2d1_factory(),
    ),
  )
  defer ignore(d2d.release())
  let rt = d2d.wic_render_target(bitmap.raw_ptr())
  defer ignore(rt.release())

  // 1. COM by-value struct returns (hidden return pointer after this).
  let size = rt.get_size()
  let sw = @Win32Runtime.read_f32_le(size, 0)
  let sh = @Win32Runtime.read_f32_le(size, 4)
  if !near(sw, 64.0) || !near(sh, 48.0) {
    abort("ID2D1RenderTarget::GetSize mismatch: \{sw}x\{sh}")
  }
  let psize = rt.get_pixel_size()
  let pw = @Win32Runtime.read_u32_le(psize, 0)
  let ph = @Win32Runtime.read_u32_le(psize, 4)
  if pw != width || ph != height {
    abort("ID2D1RenderTarget::GetPixelSize mismatch: \{pw}x\{ph}")
  }
  let pf = rt.get_pixel_format()
  let fmt = @Win32Runtime.read_u32_le(pf, 0)
  let alpha = @Win32Runtime.read_u32_le(pf, 4)
  // DXGI_FORMAT_B8G8R8A8_UNORM (87), D2D1_ALPHA_MODE_PREMULTIPLIED (1)
  if fmt != 87U ||
    alpha != @D2d1.D2D1_ALPHA_MODE_PREMULTIPLIED.reinterpret_as_uint() {
    abort(
      "ID2D1RenderTarget::GetPixelFormat mismatch: format=\{fmt} alpha=\{alpha}",
    )
  }

  // 2. COM by-value struct param: CreateBitmap(D2D_SIZE_U{16, 8} in RDX, ...).
  let props = FixedArray::make(@D2d1.SIZEOF_D2D1_BITMAP_PROPERTIES, b'\x00')
  @Win32Runtime.write_u32_le(
    props,
    @D2d1.OFF_D2D1_BITMAP_PROPERTIES_pixelFormat,
    87U,
  )
  @Win32Runtime.write_u32_le(
    props,
    @D2d1.OFF_D2D1_BITMAP_PROPERTIES_pixelFormat + 4,
    @D2d1.D2D1_ALPHA_MODE_PREMULTIPLIED.reinterpret_as_uint(),
  )
  @Win32Runtime.write_f32_le(props, @D2d1.OFF_D2D1_BITMAP_PROPERTIES_dpiX, 96.0)
  @Win32Runtime.write_f32_le(props, @D2d1.OFF_D2D1_BITMAP_PROPERTIES_dpiY, 96.0)
  let props_b = Bytes::from_array(props)
  let bmp_out = Bytes::make(8, b'\x00')
  let hr_bmp = rt.create_bitmap(
    size_u(16U, 8U),
    0UL,
    0U,
    @Win32Runtime.bytes_ptr(props_b),
    @Win32Runtime.bytes_ptr(bmp_out),
  )
  @Win32Runtime.keep_alive(props_b)
  @Win32Runtime.keep_alive(bmp_out)
  @Win32Runtime.check_hresult(hr_bmp)
  let d2d_bitmap = match
    @D2d1.ID2D1Bitmap::from_raw(@Win32Runtime.read_u64_le(bmp_out, 0)) {
    Some(b) => b
    None => abort("ID2D1RenderTarget::CreateBitmap returned null")
  }
  defer ignore(d2d_bitmap.release())
  let bps = d2d_bitmap.get_pixel_size()
  let bw = @Win32Runtime.read_u32_le(bps, 0)
  let bh = @Win32Runtime.read_u32_le(bps, 4)
  let bsz = d2d_bitmap.get_size()
  if bw != 16U ||
    bh != 8U ||
    !near(@Win32Runtime.read_f32_le(bsz, 0), 16.0) ||
    !near(@Win32Runtime.read_f32_le(bsz, 4), 8.0) {
    abort("ID2D1Bitmap size mismatch: \{bw}x\{bh}")
  }

  // 3. > 6 params: IDWriteFactory::CreateTextFormat (8 args, FLOAT on stack).
  let dw = @Dwrite.IDWriteFactory::from_com_ptr(
    @Dwrite.create_factory(
      @Dwrite.DWRITE_FACTORY_TYPE_SHARED,
      @Dwrite.iid_idwrite_factory(),
    ),
  )
  defer ignore(dw.release())
  let family = @Win32Runtime.to_wide_cstr("Segoe UI")
  let locale = @Win32Runtime.to_wide_cstr("en-us")
  let tf_out = Bytes::make(8, b'\x00')
  let hr_tf = dw.create_text_format(
    @Win32Runtime.wide_cstr_ptr(family),
    0UL,
    700, // DWRITE_FONT_WEIGHT_BOLD
    0, // DWRITE_FONT_STYLE_NORMAL
    5, // DWRITE_FONT_STRETCH_NORMAL
    13.5,
    @Win32Runtime.wide_cstr_ptr(locale),
    @Win32Runtime.bytes_ptr(tf_out),
  )
  @Win32Runtime.keep_alive(family)
  @Win32Runtime.keep_alive(locale)
  @Win32Runtime.keep_alive(tf_out)
  @Win32Runtime.check_hresult(hr_tf)
  let tf = match
    @Dwrite.IDWriteTextFormat::from_raw(@Win32Runtime.read_u64_le(tf_out, 0)) {
    Some(t) => t
    None => abort("IDWriteFactory::CreateTextFormat returned null")
  }
  defer ignore(tf.release())
  let font_size = tf.get_font_size()
  let weight = tf.get_font_weight()
  let stretch = tf.get_font_stretch()
  let fam_len = tf.get_font_family_name_length()
  let loc_len = tf.get_locale_name_length()
  if !near(font_size, 13.5) ||
    weight != 700 ||
    stretch != 5 ||
    fam_len != 8U ||
    loc_len != 5U {
    abort(
      "CreateTextFormat mismatch: size=\{font_size} weight=\{weight} stretch=\{stretch} family_len=\{fam_len} locale_len=\{loc_len}",
    )
  }

  // 4. Draw: DrawText (7 args) + DrawLine (2 by-value D2D_POINT_2F + FLOAT).
  let black = rt.solid_brush(@D2d1.D2d1ColorF::new(0.0, 0.0, 0.0, 1.0))
  defer ignore(black.release())
  let red = rt.solid_brush(@D2d1.D2d1ColorF::new(1.0, 0.0, 0.0, 1.0))
  defer ignore(red.release())
  let text = @Win32Runtime.to_wide_cstr("MMMM")
  let layout = @D2d1.D2d1RectF::new(0.0, 0.0, 64.0, 24.0).to_bytes()
  rt.begin_draw()
  rt.clear_color(@D2d1.D2d1ColorF::new(1.0, 1.0, 1.0, 1.0))
  rt.draw_text(
    @Win32Runtime.wide_cstr_ptr(text),
    4U,
    tf.raw_ptr(),
    @Win32Runtime.bytes_ptr(layout),
    black.raw_ptr(),
    0,
    0,
  )
  rt.draw_line(point_f(0.0, 36.0), point_f(64.0, 36.0), red.raw_ptr(), 4.0, 0UL)
  @Win32Runtime.keep_alive(text)
  @Win32Runtime.keep_alive(layout)
  rt.end_draw_checked()
  let on_line = bitmap.read_pixel_u32(32, 35)
  let above = bitmap.read_pixel_u32(32, 30)
  if on_line != 0xFFFF0000U || above != 0xFFFFFFFFU {
    abort("DrawLine pixel mismatch: on_line=\{on_line} above=\{above}")
  }
  let mut dark = 0
  for y = 2; y < 22; y = y + 1 {
    for x = 0; x < 48; x = x + 1 {
      if (bitmap.read_pixel_u32(x, y) & 0xFFU) < 0x80U {
        dark = dark + 1
      }
    }
  }
  if dark == 0 {
    abort("DrawText rendered no glyph pixels")
  }
  "size=\{sw}x\{sh} pixel=\{pw}x\{ph} format=\{fmt}/\{alpha} bitmap=\{bw}x\{bh} text_format=\{font_size}pt/\{weight} glyph_px=\{dark} line=ok \{rot}"
}

///|
#cfg(platform="windows")
fn run() -> Unit {
  check_metadata()
  @Combaseapi.co_init_sta() catch {
    e => abort("co_init_sta failed: \{e}")
  }
  let summary = run_probes() catch {
    e => {
      @Combaseapi.co_uninit()
      abort("com_abi_smoke failed: \{e}")
    }
  }
  let live = @Win32Runtime.live_com_ptrs()
  @Combaseapi.co_uninit()
  if live != 0L {
    abort("ComPtr leak detected: live_com_ptrs=\{live}")
  }
  println("com_abi_smoke ok: \{summary} live_com=\{live}")
}

///|
#cfg(not(platform="windows"))
fn run() -> Unit {
  check_metadata()
  let _ = @Combaseapi.WIN32_PACKAGE
  let _ = @Wincodec.WIN32_PACKAGE
  let _ = @Dwrite.DWRITE_FACTORY_TYPE_SHARED
  let _ = size_u(width, height)
  let _ = near(0.0, 0.0)
  let live = @Win32Runtime.live_com_ptrs()
  println(
    "com_abi_smoke: run on Windows (MSVC + vcvars64) for the COM/flat by-value struct and >6-param probes (live_com=\{live})",
  )
}

///|
fn main {
  run()
}
