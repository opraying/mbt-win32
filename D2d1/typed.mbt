///|
/// Typed helpers over D2d1 sys bindings (`d2d1.lib`).
/// Note: `iid_id2d1_factory`, `iid_id2d1_resource`, `iid_id2d1_render_target`,
/// `iid_id2d1_solid_color_brush` and their COM structs are auto-projected in
/// `d2d1.generated.mbt`, as are `SIZEOF_*` / `OFF_*` for every struct in the
/// COM signature closure (e.g. `SIZEOF_D2D1_RENDER_TARGET_PROPERTIES`).

///|
/// `D2D1_COLOR_F` (16-byte layout: 4 x IEEE 754 `Float` LE `{ r, g, b, a }`).
pub struct D2d1ColorF {
  r : Float
  g : Float
  b : Float
  a : Float
}

///|
pub fn D2d1ColorF::new(
  r : Float,
  g : Float,
  b : Float,
  a : Float,
) -> D2d1ColorF {
  { r, g, b, a, }
}

///|
/// Encode as 16-byte native `D2D1_COLOR_F` buffer.
pub fn D2d1ColorF::to_bytes(self : D2d1ColorF) -> Bytes {
  let buf = FixedArray::make(16, b'\x00')
  @Win32Runtime.write_u32_le(buf, 0, self.r.reinterpret_as_uint())
  @Win32Runtime.write_u32_le(buf, 4, self.g.reinterpret_as_uint())
  @Win32Runtime.write_u32_le(buf, 8, self.b.reinterpret_as_uint())
  @Win32Runtime.write_u32_le(buf, 12, self.a.reinterpret_as_uint())
  Bytes::from_array(buf)
}

///|
/// `D2D1_RECT_F` (16-byte layout: 4 x IEEE 754 `Float` LE `{ left, top, right, bottom }`).
pub struct D2d1RectF {
  left : Float
  top : Float
  right : Float
  bottom : Float
}

///|
pub fn D2d1RectF::new(
  left : Float,
  top : Float,
  right : Float,
  bottom : Float,
) -> D2d1RectF {
  { left, top, right, bottom, }
}

///|
/// Encode as 16-byte native `D2D1_RECT_F` buffer.
pub fn D2d1RectF::to_bytes(self : D2d1RectF) -> Bytes {
  let buf = FixedArray::make(16, b'\x00')
  @Win32Runtime.write_u32_le(buf, 0, self.left.reinterpret_as_uint())
  @Win32Runtime.write_u32_le(buf, 4, self.top.reinterpret_as_uint())
  @Win32Runtime.write_u32_le(buf, 8, self.right.reinterpret_as_uint())
  @Win32Runtime.write_u32_le(buf, 12, self.bottom.reinterpret_as_uint())
  Bytes::from_array(buf)
}

///|
/// Default `D2D1_RENDER_TARGET_PROPERTIES` (28 zero bytes, equivalent to
/// `D2D1::RenderTargetProperties()`).
pub fn render_target_properties_default() -> Bytes {
  Bytes::make(SIZEOF_D2D1_RENDER_TARGET_PROPERTIES, b'\x00')
}

///|
#cfg(platform="windows")
pub fn create_factory(
  factory_type : Int32,
  iid : @Win32Runtime.Guid,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  let opts = Bytes::make(SIZEOF_D2D1_FACTORY_OPTIONS, b'\x00')
  defer @Win32Runtime.keep_alive(opts)
  let out = Bytes::make(8, b'\x00')
  let hr = d2d1_create_factory(factory_type, iid.to_bytes(), @Win32Runtime.bytes_ptr(opts), out)
  @Win32Runtime.check_hresult(hr)
  match @Win32Runtime.ComPtr::from_raw(@Win32Runtime.read_u64_le(out, 0)) {
    Some(p) => p
    None => {
      @Win32Runtime.check_hresult(0x80004003U.reinterpret_as_int())
      abort("unreachable")
    }
  }
}

///|
#cfg(not(platform="windows"))
pub fn create_factory(
  factory_type : Int32,
  iid : @Win32Runtime.Guid,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  ignore(factory_type)
  ignore(iid)
  @Win32Runtime.check_hresult(0x80004001U.reinterpret_as_int())
  abort("unreachable")
}

///|
fn d2d_e_pointer() -> Int32 {
  0x80004003U.reinterpret_as_int()
}

///|
fn d2d_out_com(
  out : Bytes,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  match @Win32Runtime.ComPtr::from_raw(@Win32Runtime.read_u64_le(out, 0)) {
    Some(p) => p
    None => {
      @Win32Runtime.check_hresult(d2d_e_pointer())
      abort("unreachable")
    }
  }
}

///|
/// `ID2D1Factory::CreateWicBitmapRenderTarget(bitmap, default props)`.
/// `wic_bitmap` is a raw `IWICBitmap*` (e.g. `@Wincodec.IWICBitmap::raw_ptr()`).
pub fn ID2D1Factory::wic_render_target(
  self : ID2D1Factory,
  wic_bitmap : UInt64,
) -> ID2D1RenderTarget raise @Win32Runtime.Win32Failure {
  let props = render_target_properties_default()
  let out = Bytes::make(8, b'\x00')
  defer @Win32Runtime.keep_alive(props)
  defer @Win32Runtime.keep_alive(out)
  @Win32Runtime.check_hresult(
    self.create_wic_bitmap_render_target(
      wic_bitmap,
      @Win32Runtime.bytes_ptr(props),
      @Win32Runtime.bytes_ptr(out),
    ),
  )
  ID2D1RenderTarget::from_com_ptr(d2d_out_com(out))
}

///|
/// `ID2D1RenderTarget::CreateSolidColorBrush(color, NULL props)` returning an
/// owned brush (release it with `.release()`).
pub fn ID2D1RenderTarget::solid_brush(
  self : ID2D1RenderTarget,
  color : D2d1ColorF,
) -> ID2D1SolidColorBrush raise @Win32Runtime.Win32Failure {
  let c = color.to_bytes()
  let out = Bytes::make(8, b'\x00')
  defer @Win32Runtime.keep_alive(c)
  defer @Win32Runtime.keep_alive(out)
  @Win32Runtime.check_hresult(
    self.create_solid_color_brush(
      @Win32Runtime.bytes_ptr(c),
      @Win32Runtime.null_ptr(),
      @Win32Runtime.bytes_ptr(out),
    ),
  )
  ID2D1SolidColorBrush::from_com_ptr(d2d_out_com(out))
}

///|
/// `ID2D1RenderTarget::Clear(&color)` with the color buffer pinned.
pub fn ID2D1RenderTarget::clear_color(
  self : ID2D1RenderTarget,
  color : D2d1ColorF,
) -> Unit {
  let c = color.to_bytes()
  defer @Win32Runtime.keep_alive(c)
  self.clear(@Win32Runtime.bytes_ptr(c))
}

///|
/// `ID2D1RenderTarget::FillRectangle(&rect, brush)` with the rect buffer pinned.
pub fn ID2D1RenderTarget::fill_rect(
  self : ID2D1RenderTarget,
  rect : D2d1RectF,
  brush : ID2D1SolidColorBrush,
) -> Unit {
  let r = rect.to_bytes()
  defer @Win32Runtime.keep_alive(r)
  self.fill_rectangle(@Win32Runtime.bytes_ptr(r), brush.raw_ptr())
}

///|
/// `ID2D1RenderTarget::DrawRectangle(rect, brush, stroke_width, NULL)`: outline
/// `rect` with a stroke of `stroke_width` DIPs centered on its edges (default
/// stroke style). `stroke_width` travels in an XMM register (`callf_*`).
pub fn ID2D1RenderTarget::stroke_rect(
  self : ID2D1RenderTarget,
  rect : D2d1RectF,
  brush : ID2D1SolidColorBrush,
  stroke_width : Float,
) -> Unit {
  let r = rect.to_bytes()
  defer @Win32Runtime.keep_alive(r)
  self.draw_rectangle(
    @Win32Runtime.bytes_ptr(r),
    brush.raw_ptr(),
    stroke_width,
    @Win32Runtime.null_ptr(),
  )
}

///|
/// `ID2D1RenderTarget::EndDraw(NULL, NULL)`; a failing HRESULT (e.g.
/// `D2DERR_RECREATE_TARGET`) is raised.
pub fn ID2D1RenderTarget::end_draw_checked(
  self : ID2D1RenderTarget,
) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_hresult(self.end_draw(0UL, 0UL))
}
