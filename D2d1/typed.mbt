///|
/// - **Overlay**: c-procedural
///
/// Typed helpers over D2d1 sys bindings (`d2d1.lib`).
/// Note: `iid_id2d1_factory`, `iid_id2d1_resource`, `iid_id2d1_render_target`,
/// `iid_id2d1_solid_color_brush` and their COM structs are auto-projected in
/// `d2d1.generated.mbt`, as are `SIZEOF_*` / `OFF_*` for every struct in the
/// COM signature closure (e.g. `SIZEOF_D2D1_RENDER_TARGET_PROPERTIES`).

///|
/// `D2D1_DEVICE_CONTEXT_OPTIONS_NONE` (`0`).
pub const D2D1_DEVICE_CONTEXT_OPTIONS_NONE : Int32 = 0

///|
/// `D2D1_DEVICE_CONTEXT_OPTIONS_ENABLE_MULTITHREADED_OPTIMIZATIONS` (`1`).
pub const D2D1_DEVICE_CONTEXT_OPTIONS_ENABLE_MULTITHREADED_OPTIMIZATIONS : Int32 = 1

///|
/// `D2D1_DRAW_TEXT_OPTIONS_NONE` (`0`).
pub const D2D1_DRAW_TEXT_OPTIONS_NONE : Int32 = 0

///|
/// `D2D1_DRAW_TEXT_OPTIONS_NO_SNAP` (`1`).
pub const D2D1_DRAW_TEXT_OPTIONS_NO_SNAP : Int32 = 1

///|
/// `D2D1_DRAW_TEXT_OPTIONS_CLIP` (`2`).
pub const D2D1_DRAW_TEXT_OPTIONS_CLIP : Int32 = 2

///|
/// `D2D1_DRAW_TEXT_OPTIONS_ENABLE_COLOR_FONT` (`4`).
pub const D2D1_DRAW_TEXT_OPTIONS_ENABLE_COLOR_FONT : Int32 = 4

///|
/// `D2D1_DRAW_TEXT_OPTIONS_DISABLE_COLOR_BITMAP_SNAPPING` (`8`).
pub const D2D1_DRAW_TEXT_OPTIONS_DISABLE_COLOR_BITMAP_SNAPPING : Int32 = 8

///|
/// `D2D1_BITMAP_OPTIONS_NONE` (`0`).
pub const D2D1_BITMAP_OPTIONS_NONE : Int32 = 0

///|
/// `D2D1_BITMAP_OPTIONS_TARGET` (`1`).
pub const D2D1_BITMAP_OPTIONS_TARGET : Int32 = 1

///|
/// `D2D1_BITMAP_OPTIONS_CANNOT_DRAW` (`2`).
pub const D2D1_BITMAP_OPTIONS_CANNOT_DRAW : Int32 = 2

///|
/// `D2D1_BITMAP_OPTIONS_CPU_READ` (`4`).
pub const D2D1_BITMAP_OPTIONS_CPU_READ : Int32 = 4

///|
/// `D2D1_BITMAP_OPTIONS_GDI_COMPATIBLE` (`8`).
pub const D2D1_BITMAP_OPTIONS_GDI_COMPATIBLE : Int32 = 8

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
/// `D2D1_ROUNDED_RECT` (24-byte layout: `rect: D2d1RectF` (16B) + `radius_x: Float` (4B) + `radius_y: Float` (4B)).
pub struct D2d1RoundedRect {
  rect : D2d1RectF
  radius_x : Float
  radius_y : Float
}

///|
pub fn D2d1RoundedRect::new(
  rect : D2d1RectF,
  radius_x : Float,
  radius_y : Float,
) -> D2d1RoundedRect {
  { rect, radius_x, radius_y }
}

///|
/// Encode as 24-byte native `D2D1_ROUNDED_RECT` buffer.
pub fn D2d1RoundedRect::to_bytes(self : D2d1RoundedRect) -> Bytes {
  let buf = FixedArray::make(24, b'\x00')
  @Win32Runtime.write_u32_le(buf, 0, self.rect.left.reinterpret_as_uint())
  @Win32Runtime.write_u32_le(buf, 4, self.rect.top.reinterpret_as_uint())
  @Win32Runtime.write_u32_le(buf, 8, self.rect.right.reinterpret_as_uint())
  @Win32Runtime.write_u32_le(buf, 12, self.rect.bottom.reinterpret_as_uint())
  @Win32Runtime.write_u32_le(buf, 16, self.radius_x.reinterpret_as_uint())
  @Win32Runtime.write_u32_le(buf, 20, self.radius_y.reinterpret_as_uint())
  Bytes::from_array(buf)
}

///|
/// Unbounded `D2D1_RECT_F` (`D2D1::InfiniteRect()`).
pub fn D2d1RectF::infinite() -> D2d1RectF {
  let flt_max = Float::reinterpret_from_uint(0x7F7FFFFFU)
  let neg_flt_max = Float::reinterpret_from_uint(0xFF7FFFFFU)
  { left: neg_flt_max, top: neg_flt_max, right: flt_max, bottom: flt_max }
}

///|
/// `D2D1_LAYER_PARAMETERS` (72-byte layout on x64/arm64 matching
/// `OFF_D2D1_LAYER_PARAMETERS_*`).
pub struct D2d1LayerParameters {
  content_bounds : D2d1RectF
  geometric_mask : UInt64
  mask_antialias_mode : Int32
  mask_transform : (Float, Float, Float, Float, Float, Float)
  opacity : Float
  opacity_brush : UInt64
  layer_options : Int32
}

///|
/// Construct `D2d1LayerParameters` with `D2D1::LayerParameters()` defaults:
/// `content_bounds = InfiniteRect()`, `geometric_mask = 0UL`,
/// `mask_antialias_mode = 0` (`D2D1_ANTIALIAS_MODE_PER_PRIMITIVE`),
/// `mask_transform = identity`, `opacity = 1.0`, `opacity_brush = 0UL`,
/// `layer_options = 0` (`D2D1_LAYER_OPTIONS_NONE`).
pub fn D2d1LayerParameters::new(
  content_bounds? : D2d1RectF = D2d1RectF::infinite(),
  geometric_mask? : UInt64 = 0UL,
  mask_antialias_mode? : Int32 = 0,
  mask_transform? : (Float, Float, Float, Float, Float, Float) = (
    1.0, 0.0, 0.0, 1.0, 0.0, 0.0,
  ),
  opacity? : Float = 1.0,
  opacity_brush? : UInt64 = 0UL,
  layer_options? : Int32 = 0,
) -> D2d1LayerParameters {
  {
    content_bounds,
    geometric_mask,
    mask_antialias_mode,
    mask_transform,
    opacity,
    opacity_brush,
    layer_options,
  }
}

///|
/// Encode as 72-byte native `D2D1_LAYER_PARAMETERS` buffer matching
/// `SIZEOF_D2D1_LAYER_PARAMETERS` and `OFF_D2D1_LAYER_PARAMETERS_*`.
pub fn D2d1LayerParameters::to_bytes(self : D2d1LayerParameters) -> Bytes {
  let buf = FixedArray::make(SIZEOF_D2D1_LAYER_PARAMETERS, b'\x00')
  let cb = OFF_D2D1_LAYER_PARAMETERS_contentBounds
  @Win32Runtime.write_f32_le(buf, cb + 0, self.content_bounds.left)
  @Win32Runtime.write_f32_le(buf, cb + 4, self.content_bounds.top)
  @Win32Runtime.write_f32_le(buf, cb + 8, self.content_bounds.right)
  @Win32Runtime.write_f32_le(buf, cb + 12, self.content_bounds.bottom)
  @Win32Runtime.write_u64_le(
    buf,
    OFF_D2D1_LAYER_PARAMETERS_geometricMask,
    self.geometric_mask,
  )
  @Win32Runtime.write_i32_le(
    buf,
    OFF_D2D1_LAYER_PARAMETERS_maskAntialiasMode,
    self.mask_antialias_mode,
  )
  let (m11, m12, m21, m22, dx, dy) = self.mask_transform
  let mt = OFF_D2D1_LAYER_PARAMETERS_maskTransform
  @Win32Runtime.write_f32_le(buf, mt + 0, m11)
  @Win32Runtime.write_f32_le(buf, mt + 4, m12)
  @Win32Runtime.write_f32_le(buf, mt + 8, m21)
  @Win32Runtime.write_f32_le(buf, mt + 12, m22)
  @Win32Runtime.write_f32_le(buf, mt + 16, dx)
  @Win32Runtime.write_f32_le(buf, mt + 20, dy)
  @Win32Runtime.write_f32_le(
    buf,
    OFF_D2D1_LAYER_PARAMETERS_opacity,
    self.opacity,
  )
  @Win32Runtime.write_u64_le(
    buf,
    OFF_D2D1_LAYER_PARAMETERS_opacityBrush,
    self.opacity_brush,
  )
  @Win32Runtime.write_i32_le(
    buf,
    OFF_D2D1_LAYER_PARAMETERS_layerOptions,
    self.layer_options,
  )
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
/// Create a typed Direct2D factory interface `T` (e.g. `ID2D1Factory`,
/// `ID2D1Factory1`) using `T::iid()` and `T::from_com_ptr(...)`.
pub fn[T : @Win32Runtime.IsComInterface] create_factory_as(
  factory_type : Int32,
) -> T raise @Win32Runtime.Win32Failure {
  T::from_com_ptr(create_factory(factory_type, T::iid()))
}

///|
/// Create an `ID2D1Device` associated with `dxgi_device` (`D2D1CreateDevice`).
#cfg(platform="windows")
pub fn create_device(
  dxgi_device : @Win32Runtime.ComPtr,
  creation_properties? : Bytes,
) -> ID2D1Device raise @Win32Runtime.Win32Failure {
  defer @Win32Runtime.keep_alive_com(dxgi_device)
  defer @Win32Runtime.keep_alive_opt(creation_properties)
  let props_ptr = match creation_properties {
    Some(p) => @Win32Runtime.bytes_ptr(p)
    None => 0UL
  }
  let out = Bytes::make(8, b'\x00')
  defer @Win32Runtime.keep_alive(out)
  let hr = d2d1_create_device(dxgi_device.raw(), props_ptr, out)
  @Win32Runtime.check_hresult(hr)
  ID2D1Device::from_com_ptr(d2d_out_com(out))
}

///|
#cfg(not(platform="windows"))
pub fn create_device(
  dxgi_device : @Win32Runtime.ComPtr,
  creation_properties? : Bytes,
) -> ID2D1Device raise @Win32Runtime.Win32Failure {
  ignore(dxgi_device)
  ignore(creation_properties)
  @Win32Runtime.raise_hresult(0x80004001U.reinterpret_as_int())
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
/// `ID2D1RenderTarget::FillRoundedRectangle(&rounded_rect, brush)` with buffers pinned.
pub fn ID2D1RenderTarget::fill_rounded_rect(
  self : ID2D1RenderTarget,
  rounded_rect : D2d1RoundedRect,
  brush : ID2D1SolidColorBrush,
) -> Unit {
  let r = rounded_rect.to_bytes()
  defer @Win32Runtime.keep_alive(r)
  defer @Win32Runtime.keep_alive_com(brush.as_com_ptr())
  self.fill_rounded_rectangle(@Win32Runtime.bytes_ptr(r), brush.raw_ptr())
}

///|
/// `ID2D1RenderTarget::DrawRoundedRectangle(&rounded_rect, brush, stroke_width, NULL)` with buffers pinned.
pub fn ID2D1RenderTarget::stroke_rounded_rect(
  self : ID2D1RenderTarget,
  rounded_rect : D2d1RoundedRect,
  brush : ID2D1SolidColorBrush,
  stroke_width : Float,
) -> Unit {
  let r = rounded_rect.to_bytes()
  defer @Win32Runtime.keep_alive(r)
  defer @Win32Runtime.keep_alive_com(brush.as_com_ptr())
  self.draw_rounded_rectangle(
    @Win32Runtime.bytes_ptr(r),
    brush.raw_ptr(),
    stroke_width,
    @Win32Runtime.null_ptr(),
  )
}

///|
/// `ID2D1DeviceContext::FillRoundedRectangle(&rounded_rect, brush)` with buffers pinned.
pub fn ID2D1DeviceContext::fill_rounded_rect(
  self : ID2D1DeviceContext,
  rounded_rect : D2d1RoundedRect,
  brush : ID2D1SolidColorBrush,
) -> Unit {
  let r = rounded_rect.to_bytes()
  defer @Win32Runtime.keep_alive(r)
  defer @Win32Runtime.keep_alive_com(brush.as_com_ptr())
  self.fill_rounded_rectangle(@Win32Runtime.bytes_ptr(r), brush.raw_ptr())
}

///|
/// `ID2D1DeviceContext::DrawRoundedRectangle(&rounded_rect, brush, stroke_width, NULL)` with buffers pinned.
pub fn ID2D1DeviceContext::stroke_rounded_rect(
  self : ID2D1DeviceContext,
  rounded_rect : D2d1RoundedRect,
  brush : ID2D1SolidColorBrush,
  stroke_width : Float,
) -> Unit {
  let r = rounded_rect.to_bytes()
  defer @Win32Runtime.keep_alive(r)
  defer @Win32Runtime.keep_alive_com(brush.as_com_ptr())
  self.draw_rounded_rectangle(
    @Win32Runtime.bytes_ptr(r),
    brush.raw_ptr(),
    stroke_width,
    @Win32Runtime.null_ptr(),
  )
}

///|
/// `ID2D1DeviceContext::CreateSolidColorBrush({r, g, b, a}, NULL)` returning an
/// owned brush (release it with `.release()`).
pub fn ID2D1DeviceContext::create_solid_color_brush_rgba(
  self : ID2D1DeviceContext,
  r : Float,
  g : Float,
  b : Float,
  a~ : Float = 1.0,
) -> ID2D1SolidColorBrush raise @Win32Runtime.Win32Failure {
  let c = D2d1ColorF::new(r, g, b, a).to_bytes()
  defer @Win32Runtime.keep_alive(c)
  self.create_solid_color_brush_checked(
    @Win32Runtime.bytes_ptr(c),
    @Win32Runtime.null_ptr(),
  )
}

///|
/// `ID2D1DeviceContext::Clear(&color)` from RGBA float components.
pub fn ID2D1DeviceContext::clear_rgba(
  self : ID2D1DeviceContext,
  r : Float,
  g : Float,
  b : Float,
  a~ : Float = 1.0,
) -> Unit {
  let c = D2d1ColorF::new(r, g, b, a).to_bytes()
  defer @Win32Runtime.keep_alive(c)
  self.clear(@Win32Runtime.bytes_ptr(c))
}

///|
/// `ID2D1DeviceContext::DrawTextLayout({x, y}, text_layout, brush, options)`.
/// `text_layout` is a raw `IDWriteTextLayout*` (`raw_ptr()`).
pub fn ID2D1DeviceContext::draw_text_layout_at(
  self : ID2D1DeviceContext,
  x : Float,
  y : Float,
  text_layout : UInt64,
  brush : ID2D1SolidColorBrush,
  options~ : Int32 = D2D1_DRAW_TEXT_OPTIONS_NONE,
) -> Unit {
  let origin = D2D_POINT_2F::{ x, y }.to_bytes()
  defer @Win32Runtime.keep_alive(origin)
  defer @Win32Runtime.keep_alive_com(brush.as_com_ptr())
  self.draw_text_layout(origin, text_layout, brush.raw_ptr(), options)
}

///|
/// `ID2D1DeviceContext::PushLayer` bounded to `rect` with optional `opacity`
/// and optional `ID2D1Layer` (`NULL` allocates an internal layer in D2D 1.1+).
/// Pair with `ID2D1DeviceContext::pop_layer()`.
pub fn ID2D1DeviceContext::push_layer_rect(
  self : ID2D1DeviceContext,
  rect : D2d1RectF,
  opacity~ : Float = 1.0,
  layer? : ID2D1Layer,
) -> Unit {
  let params = D2d1LayerParameters::new(content_bounds=rect, opacity~).to_bytes()
  defer @Win32Runtime.keep_alive(params)
  let layer_ptr = match layer {
    Some(l) => l.raw_ptr()
    None => 0UL
  }
  self.push_layer(@Win32Runtime.bytes_ptr(params), layer_ptr)
  match layer {
    Some(l) => @Win32Runtime.keep_alive_com(l.as_com_ptr())
    None => ()
  }
}

// `ID2D1RenderTarget::end_draw_checked(self, tag1?=0UL, tag2?=0UL)` is auto-generated in `d2d1.generated.mbt`.

///|
/// `D2D1_MATRIX_3X2_F` (24-byte layout: 6 x IEEE 754 `Float` LE).
#derive(Eq, Debug)
pub(all) struct D2d1Matrix3x2F {
  m11 : Float
  m12 : Float
  m21 : Float
  m22 : Float
  dx : Float
  dy : Float
}

///|
pub extend D2d1Matrix3x2F with Eq::{equal, not_equal}

///|
pub extend D2d1Matrix3x2F with @debug.Debug::{to_repr}

///|
pub fn D2d1Matrix3x2F::new(
  m11 : Float,
  m12 : Float,
  m21 : Float,
  m22 : Float,
  dx : Float,
  dy : Float,
) -> D2d1Matrix3x2F {
  { m11, m12, m21, m22, dx, dy }
}

///|
pub fn D2d1Matrix3x2F::identity() -> D2d1Matrix3x2F {
  { m11: 1.0, m12: 0.0, m21: 0.0, m22: 1.0, dx: 0.0, dy: 0.0 }
}

///|
pub fn D2d1Matrix3x2F::translation(x : Float, y : Float) -> D2d1Matrix3x2F {
  { m11: 1.0, m12: 0.0, m21: 0.0, m22: 1.0, dx: x, dy: y }
}

///|
pub fn D2d1Matrix3x2F::scale(
  sx : Float,
  sy : Float,
  center_x? : Float = 0.0,
  center_y? : Float = 0.0,
) -> D2d1Matrix3x2F {
  {
    m11: sx,
    m12: 0.0,
    m21: 0.0,
    m22: sy,
    dx: center_x - sx * center_x,
    dy: center_y - sy * center_y,
  }
}

///|
pub fn D2d1Matrix3x2F::to_bytes(self : D2d1Matrix3x2F) -> Bytes {
  let buf = FixedArray::make(24, b'\x00')
  @Win32Runtime.write_f32_le(buf, 0, self.m11)
  @Win32Runtime.write_f32_le(buf, 4, self.m12)
  @Win32Runtime.write_f32_le(buf, 8, self.m21)
  @Win32Runtime.write_f32_le(buf, 12, self.m22)
  @Win32Runtime.write_f32_le(buf, 16, self.dx)
  @Win32Runtime.write_f32_le(buf, 20, self.dy)
  Bytes::from_array(buf)
}

///|
/// Typed bitflags for `D2D1_DRAW_TEXT_OPTIONS`.
#derive(Eq, Hash, Debug)
pub(all) struct D2d1DrawTextOptions(Int32)

///|
pub extend D2d1DrawTextOptions with Eq::{equal, not_equal}

///|
pub extend D2d1DrawTextOptions with Hash::{hash_combine, hash}

///|
pub extend D2d1DrawTextOptions with @debug.Debug::{to_repr}

///|
pub fn D2d1DrawTextOptions::empty() -> D2d1DrawTextOptions {
  D2d1DrawTextOptions(0)
}

///|
pub fn D2d1DrawTextOptions::no_snap() -> D2d1DrawTextOptions {
  D2d1DrawTextOptions(D2D1_DRAW_TEXT_OPTIONS_NO_SNAP)
}

///|
pub fn D2d1DrawTextOptions::clip() -> D2d1DrawTextOptions {
  D2d1DrawTextOptions(D2D1_DRAW_TEXT_OPTIONS_CLIP)
}

///|
pub fn D2d1DrawTextOptions::enable_color_font() -> D2d1DrawTextOptions {
  D2d1DrawTextOptions(D2D1_DRAW_TEXT_OPTIONS_ENABLE_COLOR_FONT)
}

///|
pub fn D2d1DrawTextOptions::disable_color_bitmap_snapping() -> D2d1DrawTextOptions {
  D2d1DrawTextOptions(D2D1_DRAW_TEXT_OPTIONS_DISABLE_COLOR_BITMAP_SNAPPING)
}

///|
pub fn D2d1DrawTextOptions::from_bits(bits : Int32) -> D2d1DrawTextOptions {
  D2d1DrawTextOptions(bits)
}

///|
pub fn D2d1DrawTextOptions::bits(self : D2d1DrawTextOptions) -> Int32 {
  self.0
}

///|
pub fn D2d1DrawTextOptions::is_empty(self : D2d1DrawTextOptions) -> Bool {
  self.0 == 0
}

///|
pub fn D2d1DrawTextOptions::contains(
  self : D2d1DrawTextOptions,
  other : D2d1DrawTextOptions,
) -> Bool {
  (self.0 & other.0) == other.0
}

///|
pub fn D2d1DrawTextOptions::without(
  self : D2d1DrawTextOptions,
  other : D2d1DrawTextOptions,
) -> D2d1DrawTextOptions {
  D2d1DrawTextOptions(self.0 & (other.0 ^ -1))
}

///|
pub impl BitOr for D2d1DrawTextOptions with lor(a, b) {
  D2d1DrawTextOptions(a.0 | b.0)
}

///|
pub extend D2d1DrawTextOptions with BitOr::{lor}

///|
pub impl BitAnd for D2d1DrawTextOptions with land(a, b) {
  D2d1DrawTextOptions(a.0 & b.0)
}

///|
pub extend D2d1DrawTextOptions with BitAnd::{land}

///|
pub impl BitXOr for D2d1DrawTextOptions with lxor(a, b) {
  D2d1DrawTextOptions(a.0 ^ b.0)
}

///|
pub extend D2d1DrawTextOptions with BitXOr::{lxor}

///|
/// Typed bitflags for `D2D1_BITMAP_OPTIONS`.
#derive(Eq, Hash, Debug)
pub(all) struct D2d1BitmapOptions(Int32)

///|
pub extend D2d1BitmapOptions with Eq::{equal, not_equal}

///|
pub extend D2d1BitmapOptions with Hash::{hash_combine, hash}

///|
pub extend D2d1BitmapOptions with @debug.Debug::{to_repr}

///|
pub fn D2d1BitmapOptions::empty() -> D2d1BitmapOptions {
  D2d1BitmapOptions(0)
}

///|
pub fn D2d1BitmapOptions::target() -> D2d1BitmapOptions {
  D2d1BitmapOptions(D2D1_BITMAP_OPTIONS_TARGET)
}

///|
pub fn D2d1BitmapOptions::cannot_draw() -> D2d1BitmapOptions {
  D2d1BitmapOptions(D2D1_BITMAP_OPTIONS_CANNOT_DRAW)
}

///|
pub fn D2d1BitmapOptions::cpu_read() -> D2d1BitmapOptions {
  D2d1BitmapOptions(D2D1_BITMAP_OPTIONS_CPU_READ)
}

///|
pub fn D2d1BitmapOptions::gdi_compatible() -> D2d1BitmapOptions {
  D2d1BitmapOptions(D2D1_BITMAP_OPTIONS_GDI_COMPATIBLE)
}

///|
pub fn D2d1BitmapOptions::from_bits(bits : Int32) -> D2d1BitmapOptions {
  D2d1BitmapOptions(bits)
}

///|
pub fn D2d1BitmapOptions::bits(self : D2d1BitmapOptions) -> Int32 {
  self.0
}

///|
pub fn D2d1BitmapOptions::is_empty(self : D2d1BitmapOptions) -> Bool {
  self.0 == 0
}

///|
pub fn D2d1BitmapOptions::contains(
  self : D2d1BitmapOptions,
  other : D2d1BitmapOptions,
) -> Bool {
  (self.0 & other.0) == other.0
}

///|
pub fn D2d1BitmapOptions::without(
  self : D2d1BitmapOptions,
  other : D2d1BitmapOptions,
) -> D2d1BitmapOptions {
  D2d1BitmapOptions(self.0 & (other.0 ^ -1))
}

///|
pub impl BitOr for D2d1BitmapOptions with lor(a, b) {
  D2d1BitmapOptions(a.0 | b.0)
}

///|
pub extend D2d1BitmapOptions with BitOr::{lor}

///|
pub impl BitAnd for D2d1BitmapOptions with land(a, b) {
  D2d1BitmapOptions(a.0 & b.0)
}

///|
pub extend D2d1BitmapOptions with BitAnd::{land}

///|
pub impl BitXOr for D2d1BitmapOptions with lxor(a, b) {
  D2d1BitmapOptions(a.0 ^ b.0)
}

///|
pub extend D2d1BitmapOptions with BitXOr::{lxor}

///|
/// Typed bitflags for `D2D1_DEVICE_CONTEXT_OPTIONS`.
#derive(Eq, Hash, Debug)
pub(all) struct D2d1DeviceContextOptions(Int32)

///|
pub extend D2d1DeviceContextOptions with Eq::{equal, not_equal}

///|
pub extend D2d1DeviceContextOptions with Hash::{hash_combine, hash}

///|
pub extend D2d1DeviceContextOptions with @debug.Debug::{to_repr}

///|
pub fn D2d1DeviceContextOptions::empty() -> D2d1DeviceContextOptions {
  D2d1DeviceContextOptions(0)
}

///|
pub fn D2d1DeviceContextOptions::enable_multithreaded_optimizations() -> D2d1DeviceContextOptions {
  D2d1DeviceContextOptions(
    D2D1_DEVICE_CONTEXT_OPTIONS_ENABLE_MULTITHREADED_OPTIMIZATIONS,
  )
}

///|
pub fn D2d1DeviceContextOptions::from_bits(
  bits : Int32,
) -> D2d1DeviceContextOptions {
  D2d1DeviceContextOptions(bits)
}

///|
pub fn D2d1DeviceContextOptions::bits(
  self : D2d1DeviceContextOptions,
) -> Int32 {
  self.0
}

///|
pub fn D2d1DeviceContextOptions::is_empty(
  self : D2d1DeviceContextOptions,
) -> Bool {
  self.0 == 0
}

///|
pub fn D2d1DeviceContextOptions::contains(
  self : D2d1DeviceContextOptions,
  other : D2d1DeviceContextOptions,
) -> Bool {
  (self.0 & other.0) == other.0
}

///|
pub fn D2d1DeviceContextOptions::without(
  self : D2d1DeviceContextOptions,
  other : D2d1DeviceContextOptions,
) -> D2d1DeviceContextOptions {
  D2d1DeviceContextOptions(self.0 & (other.0 ^ -1))
}

///|
pub impl BitOr for D2d1DeviceContextOptions with lor(a, b) {
  D2d1DeviceContextOptions(a.0 | b.0)
}

///|
pub extend D2d1DeviceContextOptions with BitOr::{lor}

///|
pub impl BitAnd for D2d1DeviceContextOptions with land(a, b) {
  D2d1DeviceContextOptions(a.0 & b.0)
}

///|
pub extend D2d1DeviceContextOptions with BitAnd::{land}

///|
pub impl BitXOr for D2d1DeviceContextOptions with lxor(a, b) {
  D2d1DeviceContextOptions(a.0 ^ b.0)
}

///|
pub extend D2d1DeviceContextOptions with BitXOr::{lxor}

///|
fn d2d_draw_bitmap_with(
  draw_fn : (UInt64, UInt64, Float, Int32, UInt64) -> Unit,
  bitmap : ID2D1Bitmap,
  dst : D2d1RectF,
  opacity : Float,
  interpolation_mode : Int32,
  src : D2d1RectF?,
) -> Unit {
  let dst_b = dst.to_bytes()
  let src_b = match src {
    Some(r) => Some(r.to_bytes())
    None => None
  }
  defer @Win32Runtime.keep_alive(dst_b)
  defer @Win32Runtime.keep_alive_opt(src_b)
  defer @Win32Runtime.keep_alive_com(bitmap.as_com_ptr())
  draw_fn(
    bitmap.raw_ptr(),
    @Win32Runtime.bytes_ptr(dst_b),
    opacity,
    interpolation_mode,
    @Win32Runtime.bytes_ptr_opt(src_b),
  )
}

///|
fn d2d_bitmap_props_bgra8(dpi_x : Float, dpi_y : Float) -> Bytes {
  let props = FixedArray::make(SIZEOF_D2D1_BITMAP_PROPERTIES, b'\x00')
  let pf = OFF_D2D1_BITMAP_PROPERTIES_pixelFormat
  // DXGI_FORMAT_B8G8R8A8_UNORM = 87, D2D1_ALPHA_MODE_PREMULTIPLIED = 1
  @Win32Runtime.write_u32_le(
    props,
    pf + OFF_D2D1_PIXEL_FORMAT_format,
    87U,
  )
  @Win32Runtime.write_u32_le(
    props,
    pf + OFF_D2D1_PIXEL_FORMAT_alphaMode,
    1U,
  )
  @Win32Runtime.write_f32_le(
    props,
    OFF_D2D1_BITMAP_PROPERTIES_dpiX,
    dpi_x,
  )
  @Win32Runtime.write_f32_le(
    props,
    OFF_D2D1_BITMAP_PROPERTIES_dpiY,
    dpi_y,
  )
  Bytes::from_array(props)
}

///|
fn d2d_create_bitmap_bgra8_with(
  create_fn : (D2D_SIZE_U, UInt64, UInt32, UInt64) -> ID2D1Bitmap raise @Win32Runtime.Win32Failure,
  width : UInt32,
  height : UInt32,
  pixels : BytesView,
  stride : UInt32?,
  dpi_x : Float,
  dpi_y : Float,
) -> ID2D1Bitmap raise @Win32Runtime.Win32Failure {
  if width == 0U || height == 0U {
    @Win32Runtime.raise_hresult(0x80070057U.reinterpret_as_int())
  }
  let pitch = match stride {
    Some(s) => s
    None => width * 4U
  }
  let min_pitch = width * 4U
  if pitch < min_pitch ||
    pixels.length().to_uint64() < pitch.to_uint64() * height.to_uint64() {
    @Win32Runtime.raise_hresult(0x80070057U.reinterpret_as_int())
  }
  let props = d2d_bitmap_props_bgra8(dpi_x, dpi_y)
  let backing = pixels.data()
  defer @Win32Runtime.keep_alive(props)
  defer @Win32Runtime.keep_alive(backing)
  let src_ptr = @Win32Runtime.ptr_offset(
    @Win32Runtime.bytes_ptr(backing),
    pixels.start_offset(),
  )
  create_fn(
    D2D_SIZE_U::{ width, height },
    src_ptr,
    pitch,
    @Win32Runtime.bytes_ptr(props),
  )
}

///|
/// Execute `f()` inside `BeginDraw()` / `EndDraw()`, always calling `EndDraw`
/// before returning or propagating an error, and checking the `EndDraw` `HRESULT`.
pub fn[R] ID2D1DeviceContext::with_draw(
  self : ID2D1DeviceContext,
  f : () -> R raise @Win32Runtime.Win32Failure,
) -> R raise @Win32Runtime.Win32Failure {
  self.begin_draw()
  errdefer ignore(self.end_draw(0UL, 0UL))
  let res = f()
  self.end_draw_checked()
  res
}

///|
/// `ID2D1DeviceContext::DrawBitmap` with typed `D2d1RectF` buffers kept alive.
pub fn ID2D1DeviceContext::draw_bitmap_rect(
  self : ID2D1DeviceContext,
  bitmap : ID2D1Bitmap,
  dst : D2d1RectF,
  opacity? : Float = 1.0,
  interpolation_mode? : Int32 = 1,
  src? : D2d1RectF,
) -> Unit {
  d2d_draw_bitmap_with(
    fn(b, d, o, m, s) { self.draw_bitmap(b, d, o, m, s) },
    bitmap,
    dst,
    opacity,
    interpolation_mode,
    src,
  )
}

///|
/// `ID2D1DeviceContext::SetTransform` with a `D2d1Matrix3x2F` buffer kept alive.
pub fn ID2D1DeviceContext::set_transform_matrix(
  self : ID2D1DeviceContext,
  matrix : D2d1Matrix3x2F,
) -> Unit {
  let buf = matrix.to_bytes()
  defer @Win32Runtime.keep_alive(buf)
  self.set_transform(@Win32Runtime.bytes_ptr(buf))
}

///|
/// Reset `ID2D1DeviceContext` transform to `D2d1Matrix3x2F::identity()`.
pub fn ID2D1DeviceContext::set_identity_transform(
  self : ID2D1DeviceContext,
) -> Unit {
  self.set_transform_matrix(D2d1Matrix3x2F::identity())
}

///|
/// Create a premultiplied BGRA8 (`DXGI_FORMAT_B8G8R8A8_UNORM`) `ID2D1Bitmap`
/// directly from `pixels : BytesView` without an intermediate `Bytes` copy.
pub fn ID2D1DeviceContext::create_bitmap_bgra8(
  self : ID2D1DeviceContext,
  width : UInt32,
  height : UInt32,
  pixels : BytesView,
  stride? : UInt32,
  dpi_x? : Float = 96.0,
  dpi_y? : Float = 96.0,
) -> ID2D1Bitmap raise @Win32Runtime.Win32Failure {
  d2d_create_bitmap_bgra8_with(
    fn(sz, p, pitch, props) raise @Win32Runtime.Win32Failure {
      self.create_bitmap_checked(sz, p, pitch, props)
    },
    width,
    height,
    pixels,
    stride,
    dpi_x,
    dpi_y,
  )
}

///|
/// Execute `f()` inside `BeginDraw()` / `EndDraw()`, always calling `EndDraw`
/// before returning or propagating an error, and checking the `EndDraw` `HRESULT`.
pub fn[R] ID2D1HwndRenderTarget::with_draw(
  self : ID2D1HwndRenderTarget,
  f : () -> R raise @Win32Runtime.Win32Failure,
) -> R raise @Win32Runtime.Win32Failure {
  self.begin_draw()
  errdefer ignore(self.end_draw(0UL, 0UL))
  let res = f()
  self.end_draw_checked()
  res
}

///|
/// `ID2D1HwndRenderTarget::DrawBitmap` with typed `D2d1RectF` buffers kept alive.
pub fn ID2D1HwndRenderTarget::draw_bitmap_rect(
  self : ID2D1HwndRenderTarget,
  bitmap : ID2D1Bitmap,
  dst : D2d1RectF,
  opacity? : Float = 1.0,
  interpolation_mode? : Int32 = 1,
  src? : D2d1RectF,
) -> Unit {
  d2d_draw_bitmap_with(
    fn(b, d, o, m, s) { self.draw_bitmap(b, d, o, m, s) },
    bitmap,
    dst,
    opacity,
    interpolation_mode,
    src,
  )
}

///|
/// `ID2D1HwndRenderTarget::SetTransform` with a `D2d1Matrix3x2F` buffer kept alive.
pub fn ID2D1HwndRenderTarget::set_transform_matrix(
  self : ID2D1HwndRenderTarget,
  matrix : D2d1Matrix3x2F,
) -> Unit {
  let buf = matrix.to_bytes()
  defer @Win32Runtime.keep_alive(buf)
  self.set_transform(@Win32Runtime.bytes_ptr(buf))
}

///|
/// Reset `ID2D1HwndRenderTarget` transform to `D2d1Matrix3x2F::identity()`.
pub fn ID2D1HwndRenderTarget::set_identity_transform(
  self : ID2D1HwndRenderTarget,
) -> Unit {
  self.set_transform_matrix(D2d1Matrix3x2F::identity())
}

///|
/// Create a premultiplied BGRA8 (`DXGI_FORMAT_B8G8R8A8_UNORM`) `ID2D1Bitmap`
/// directly from `pixels : BytesView` without an intermediate `Bytes` copy.
pub fn ID2D1HwndRenderTarget::create_bitmap_bgra8(
  self : ID2D1HwndRenderTarget,
  width : UInt32,
  height : UInt32,
  pixels : BytesView,
  stride? : UInt32,
  dpi_x? : Float = 96.0,
  dpi_y? : Float = 96.0,
) -> ID2D1Bitmap raise @Win32Runtime.Win32Failure {
  d2d_create_bitmap_bgra8_with(
    fn(sz, p, pitch, props) raise @Win32Runtime.Win32Failure {
      self.create_bitmap_checked(sz, p, pitch, props)
    },
    width,
    height,
    pixels,
    stride,
    dpi_x,
    dpi_y,
  )
}
