///|
/// Typed helpers over Wingdi sys bindings.
#cfg(platform="windows")
pub fn compatible_dc(hdc : UInt64) -> Result[UInt64, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_handle(create_compatible_dc(hdc))
}

///|
#cfg(not(platform="windows"))
pub fn compatible_dc(hdc : UInt64) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(hdc)
  Ok(0UL)
}

///|
#cfg(platform="windows")
pub fn delete_dc_h(hdc : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(delete_dc(hdc))
}

///|
#cfg(not(platform="windows"))
pub fn delete_dc_h(hdc : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hdc)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn delete_obj(ho : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(delete_object(ho))
}

///|
#cfg(not(platform="windows"))
pub fn delete_obj(ho : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(ho)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `bit_blt`")
pub fn blt(
  hdc : UInt64,
  x : Int32,
  y : Int32,
  cx : Int32,
  cy : Int32,
  hdc_src : UInt64,
  x1 : Int32,
  y1 : Int32,
  rop : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    bit_blt_sys(hdc, x, y, cx, cy, hdc_src, x1, y1, rop),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `bit_blt`")
pub fn blt(
  hdc : UInt64,
  x : Int32,
  y : Int32,
  cx : Int32,
  cy : Int32,
  hdc_src : UInt64,
  x1 : Int32,
  y1 : Int32,
  rop : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hdc)
  ignore(x)
  ignore(y)
  ignore(cx)
  ignore(cy)
  ignore(hdc_src)
  ignore(x1)
  ignore(y1)
  ignore(rop)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn device_caps(hdc : UInt64, index : Int32) -> Int32 {
  get_device_caps(hdc, index)
}

///|
#cfg(not(platform="windows"))
pub fn device_caps(hdc : UInt64, index : Int32) -> Int32 {
  ignore(hdc)
  ignore(index)
  0
}

///|
#cfg(platform="windows")
pub fn solid_brush(color : UInt32) -> Result[UInt64, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_handle(create_solid_brush(color))
}

///|
#cfg(not(platform="windows"))
pub fn solid_brush(color : UInt32) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(color)
  Ok(0UL)
}

///|
#cfg(platform="windows")
pub fn stock_object(i : Int32) -> UInt64 {
  get_stock_object(i)
}

///|
#cfg(not(platform="windows"))
pub fn stock_object(i : Int32) -> UInt64 {
  ignore(i)
  0
}

///|
#cfg(platform="windows")
pub fn select(hdc : UInt64, h : UInt64) -> UInt64 {
  select_object(hdc, h)
}

///|
#cfg(not(platform="windows"))
pub fn select(hdc : UInt64, h : UInt64) -> UInt64 {
  ignore(hdc)
  ignore(h)
  0
}

///|
#cfg(platform="windows")
pub fn bk_mode(hdc : UInt64, mode : Int32) -> Int32 {
  set_bk_mode(hdc, mode)
}

///|
#cfg(not(platform="windows"))
pub fn bk_mode(hdc : UInt64, mode : Int32) -> Int32 {
  ignore(hdc)
  ignore(mode)
  0
}

///|
#cfg(platform="windows")
pub fn text_color(hdc : UInt64, color : UInt32) -> UInt32 {
  set_text_color(hdc, color)
}

///|
#cfg(not(platform="windows"))
pub fn text_color(hdc : UInt64, color : UInt32) -> UInt32 {
  ignore(hdc)
  ignore(color)
  0
}

///|
#cfg(platform="windows")
pub fn pixel(hdc : UInt64, x : Int32, y : Int32) -> UInt32 {
  get_pixel(hdc, x, y)
}

///|
#cfg(not(platform="windows"))
pub fn pixel(hdc : UInt64, x : Int32, y : Int32) -> UInt32 {
  ignore(hdc)
  ignore(x)
  ignore(y)
  0
}
// ===========================================================================
// Owned GDI objects + MemoryDC (DIB-backed offscreen rendering).
//
// Platform-neutral logic over private `gs_*` shims; on non-Windows hosts the
// shims fail with ERROR_NOT_SUPPORTED (50) so every Typed call raises.

///|
#cfg(platform="windows")
fn gs_create_compatible_dc(hdc : UInt64) -> UInt64 {
  create_compatible_dc(hdc)
}

///|
#cfg(not(platform="windows"))
fn gs_create_compatible_dc(hdc : UInt64) -> UInt64 {
  ignore(hdc)
  gs_unsupported()
  0UL
}

///|
#cfg(platform="windows")
fn gs_create_dib_section(hdc : UInt64, bmi : Bytes, ppv : Bytes) -> UInt64 {
  create_dib_section(hdc, bmi, DIB_RGB_COLORS, ppv, 0UL, 0U)
}

///|
#cfg(not(platform="windows"))
fn gs_create_dib_section(hdc : UInt64, bmi : Bytes, ppv : Bytes) -> UInt64 {
  ignore(hdc)
  ignore(bmi)
  ignore(ppv)
  let _ = DIB_RGB_COLORS
  gs_unsupported()
  0UL
}

///|
#cfg(platform="windows")
fn gs_select(hdc : UInt64, h : UInt64) -> UInt64 {
  select_object(hdc, h)
}

///|
#cfg(not(platform="windows"))
fn gs_select(hdc : UInt64, h : UInt64) -> UInt64 {
  ignore(hdc)
  ignore(h)
  gs_unsupported()
  0UL
}

///|
#cfg(platform="windows")
fn gs_delete_object(h : UInt64) -> Bool {
  delete_object(h) != 0
}

///|
#cfg(not(platform="windows"))
fn gs_delete_object(h : UInt64) -> Bool {
  ignore(h)
  gs_unsupported()
  false
}

///|
#cfg(platform="windows")
fn gs_delete_dc(h : UInt64) -> Bool {
  delete_dc(h) != 0
}

///|
#cfg(not(platform="windows"))
fn gs_delete_dc(h : UInt64) -> Bool {
  ignore(h)
  gs_unsupported()
  false
}

///|
#cfg(platform="windows")
fn gs_create_pen(style : Int32, width : Int32, color : UInt32) -> UInt64 {
  create_pen(style, width, color)
}

///|
#cfg(not(platform="windows"))
fn gs_create_pen(style : Int32, width : Int32, color : UInt32) -> UInt64 {
  ignore(style)
  ignore(width)
  ignore(color)
  gs_unsupported()
  0UL
}

///|
#cfg(platform="windows")
fn gs_create_solid_brush(color : UInt32) -> UInt64 {
  create_solid_brush(color)
}

///|
#cfg(not(platform="windows"))
fn gs_create_solid_brush(color : UInt32) -> UInt64 {
  ignore(color)
  gs_unsupported()
  0UL
}

///|
#cfg(platform="windows")
fn gs_create_font_indirect(lf : Bytes) -> UInt64 {
  create_font_indirect_w(lf)
}

///|
#cfg(not(platform="windows"))
fn gs_create_font_indirect(lf : Bytes) -> UInt64 {
  ignore(lf)
  gs_unsupported()
  0UL
}

///|
/// Shape primitives: 0 = Rectangle, 1 = Ellipse, 2 = LineTo, 3 = MoveToEx.
#cfg(platform="windows")
fn gs_shape(
  kind : Int32,
  hdc : UInt64,
  l : Int32,
  t : Int32,
  r : Int32,
  b : Int32,
) -> Bool {
  match kind {
    0 => rectangle(hdc, l, t, r, b) != 0
    1 => ellipse(hdc, l, t, r, b) != 0
    2 => line_to(hdc, l, t) != 0
    _ => move_to_ex(hdc, l, t, 0UL) != 0
  }
}

///|
#cfg(not(platform="windows"))
fn gs_shape(
  kind : Int32,
  hdc : UInt64,
  l : Int32,
  t : Int32,
  r : Int32,
  b : Int32,
) -> Bool {
  ignore(kind)
  ignore(hdc)
  ignore(l)
  ignore(t)
  ignore(r)
  ignore(b)
  gs_unsupported()
  false
}

///|
/// 0 = SetTextColor, 1 = SetBkColor, 2 = SetBkMode. Returns the raw result
/// (`CLR_INVALID` = 0xFFFFFFFF / 0 on failure respectively).
#cfg(platform="windows")
fn gs_set_attr(kind : Int32, hdc : UInt64, v : UInt32) -> UInt32 {
  match kind {
    0 => set_text_color(hdc, v)
    1 => set_bk_color(hdc, v)
    _ => set_bk_mode(hdc, v.reinterpret_as_int()).reinterpret_as_uint()
  }
}

///|
#cfg(not(platform="windows"))
fn gs_set_attr(kind : Int32, hdc : UInt64, v : UInt32) -> UInt32 {
  ignore(hdc)
  ignore(v)
  gs_unsupported()
  if kind == 2 {
    0U
  } else {
    0xFFFFFFFFU
  }
}

///|
#cfg(platform="windows")
fn gs_text_out(
  hdc : UInt64,
  x : Int32,
  y : Int32,
  p : UInt64,
  n : Int32,
) -> Bool {
  text_out_w(hdc, x, y, p, n) != 0
}

///|
#cfg(not(platform="windows"))
fn gs_text_out(
  hdc : UInt64,
  x : Int32,
  y : Int32,
  p : UInt64,
  n : Int32,
) -> Bool {
  ignore(hdc)
  ignore(x)
  ignore(y)
  ignore(p)
  ignore(n)
  gs_unsupported()
  false
}

///|
#cfg(platform="windows")
fn gs_text_extent(hdc : UInt64, p : UInt64, n : Int32, size : Bytes) -> Bool {
  get_text_extent_point32w(hdc, p, n, size) != 0
}

///|
#cfg(not(platform="windows"))
fn gs_text_extent(hdc : UInt64, p : UInt64, n : Int32, size : Bytes) -> Bool {
  ignore(hdc)
  ignore(p)
  ignore(n)
  ignore(size)
  gs_unsupported()
  false
}

///|
#cfg(platform="windows")
fn gs_bit_blt(
  dst : UInt64,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  src : UInt64,
  sx : Int32,
  sy : Int32,
  rop : UInt32,
) -> Bool {
  bit_blt_sys(dst, x, y, w, h, src, sx, sy, rop) != 0
}

///|
#cfg(not(platform="windows"))
fn gs_bit_blt(
  dst : UInt64,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  src : UInt64,
  sx : Int32,
  sy : Int32,
  rop : UInt32,
) -> Bool {
  ignore(dst)
  ignore(x)
  ignore(y)
  ignore(w)
  ignore(h)
  ignore(src)
  ignore(sx)
  ignore(sy)
  ignore(rop)
  gs_unsupported()
  false
}

///|
#cfg(platform="windows")
fn gs_flush() -> Unit {
  let _ = gdi_flush()
}

///|
#cfg(not(platform="windows"))
fn gs_flush() -> Unit {
  ()
}

///|
#cfg(not(platform="windows"))
fn gs_unsupported() -> Unit {
  @Win32Runtime.set_last_error(50U)
}

///|
/// Raise the current last error, or `ERROR_GEN_FAILURE` (31) when a GDI call
/// failed without setting one (most GDI drawing calls do not).
fn[T] gdi_raise_last() -> T raise @Win32Runtime.Win32Failure {
  let e = @Win32Runtime.get_last_error()
  @Win32Runtime.raise_win32_error(if e == 0U { 31U } else { e })
}

///|
fn gdi_check(ok : Bool) -> Unit raise @Win32Runtime.Win32Failure {
  if !ok {
    gdi_raise_last()
  }
}

///|
fn gdi_check_handle(h : UInt64) -> UInt64 raise @Win32Runtime.Win32Failure {
  if h == 0UL {
    gdi_raise_last()
  }
  h
}

///|
/// ERROR_INVALID_HANDLE (6): operation on a closed object.
fn[T] gdi_closed() -> T raise @Win32Runtime.Win32Failure {
  @Win32Runtime.raise_win32_error(6U)
}

///|
/// ERROR_INVALID_PARAMETER (87).
fn[T] gdi_invalid() -> T raise @Win32Runtime.Win32Failure {
  @Win32Runtime.raise_win32_error(87U)
}

///|
/// Live GDI handles created (and not yet deleted) through the Typed layer:
/// each `GdiObject` counts 1, each `MemoryDC` counts 2 (DC + DIB section).
let live_gdi_counter : Ref[Int32] = Ref(0)

///|
/// Number of GDI handles created by `GdiObject` / `MemoryDC` that are still
/// open. Pair with `@Winuser.gdi_object_count()` for process-wide checks.
pub fn live_gdi_objects() -> Int32 {
  live_gdi_counter.val
}

///|
/// `RGB(r, g, b)` -> `COLORREF` (`0x00BBGGRR`), as taken by
/// `CreatePen` / `CreateSolidBrush` / `SetTextColor`.
pub fn rgb(r : Int32, g : Int32, b : Int32) -> UInt32 {
  (r & 0xFF).reinterpret_as_uint() |
  ((g & 0xFF).reinterpret_as_uint() << 8) |
  ((b & 0xFF).reinterpret_as_uint() << 16)
}

///|
/// A 32bpp DIB pixel (`0xAARRGGBB`, i.e. bytes B,G,R,A in memory) from a
/// `COLORREF` with the given alpha.
pub fn colorref_to_pixel(c : UInt32, alpha~ : Int32 = 0) -> UInt32 {
  let r = c & 0xFFU
  let g = (c >> 8) & 0xFFU
  let b = (c >> 16) & 0xFFU
  ((alpha & 0xFF).reinterpret_as_uint() << 24) | (r << 16) | (g << 8) | b
}

///|
/// Kind of an owned GDI object (decides which DC slot `SelectObject` uses).
pub(all) enum GdiKind {
  Pen
  Brush
  Font
}

///|
/// An owned `HPEN` / `HBRUSH` / `HFONT`. `close()` calls `DeleteObject`
/// (idempotent). Do not close an object while it is still selected into a DC
/// (use `MemoryDC::with_object`, which restores the previous selection).
pub struct GdiObject {
  priv kind : GdiKind
  priv mut raw : UInt64
}

///|
fn GdiObject::wrap(
  kind : GdiKind,
  raw : UInt64,
) -> GdiObject raise @Win32Runtime.Win32Failure {
  let h = gdi_check_handle(raw)
  live_gdi_counter.val += 1
  { kind, raw: h, }
}

///|
/// `CreatePen(style, width, color)` (`PS_SOLID`, ...; `color` is a COLORREF).
pub fn GdiObject::pen(
  style : Int32,
  width : Int32,
  color : UInt32,
) -> GdiObject raise @Win32Runtime.Win32Failure {
  @Win32Runtime.set_last_error(0U)
  GdiObject::wrap(Pen, gs_create_pen(style, width, color))
}

///|
/// `CreateSolidBrush(color)` (`color` is a COLORREF).
pub fn GdiObject::solid_brush(
  color : UInt32,
) -> GdiObject raise @Win32Runtime.Win32Failure {
  @Win32Runtime.set_last_error(0U)
  GdiObject::wrap(Brush, gs_create_solid_brush(color))
}

///|
/// `CreateFontIndirectW` from a `LOGFONTW`: `height` is the character
/// height in pixels (stored as `-height`), `face` is truncated to 31 UTF-16
/// units. `weight`: 400 = normal, 700 = bold.
pub fn GdiObject::font(
  face : String,
  height : Int32,
  weight~ : Int32 = 400,
  italic~ : Bool = false,
  underline~ : Bool = false,
  quality~ : UInt32 = ANTIALIASED_QUALITY,
  charset~ : UInt32 = DEFAULT_CHARSET,
) -> GdiObject raise @Win32Runtime.Win32Failure {
  let lf = FixedArray::make(SIZEOF_LOGFONTW, b'\x00')
  @Win32Runtime.write_i32_le(lf, OFF_LOGFONTW_lfHeight, -height)
  @Win32Runtime.write_i32_le(lf, OFF_LOGFONTW_lfWeight, weight)
  lf[OFF_LOGFONTW_lfItalic] = if italic { b'\x01' } else { b'\x00' }
  lf[OFF_LOGFONTW_lfUnderline] = if underline { b'\x01' } else { b'\x00' }
  lf[OFF_LOGFONTW_lfCharSet] = charset.to_byte()
  lf[OFF_LOGFONTW_lfOutPrecision] = OUT_DEFAULT_PRECIS.to_byte()
  lf[OFF_LOGFONTW_lfClipPrecision] = CLIP_DEFAULT_PRECIS.to_byte()
  lf[OFF_LOGFONTW_lfQuality] = quality.to_byte()
  let n = if face.length() > 31 { 31 } else { face.length() }
  for i in 0..<n {
    @Win32Runtime.write_u16_le(
      lf,
      OFF_LOGFONTW_lfFaceName + i * 2,
      face.code_unit_at(i),
    )
  }
  let bytes = Bytes::from_array(lf)
  @Win32Runtime.set_last_error(0U)
  let h = gs_create_font_indirect(bytes)
  @Win32Runtime.keep_alive(bytes)
  GdiObject::wrap(Font, h)
}

///|
pub fn GdiObject::kind(self : GdiObject) -> GdiKind {
  self.kind
}

///|
/// Raw `HGDIOBJ` (`0` once closed).
pub fn GdiObject::raw(self : GdiObject) -> UInt64 {
  self.raw
}

///|
pub fn GdiObject::is_open(self : GdiObject) -> Bool {
  self.raw != 0UL
}

///|
/// `DeleteObject`. Idempotent; raises if GDI refuses (e.g. still selected).
pub fn GdiObject::close(
  self : GdiObject,
) -> Unit raise @Win32Runtime.Win32Failure {
  if self.raw == 0UL {
    return
  }
  @Win32Runtime.set_last_error(0U)
  gdi_check(gs_delete_object(self.raw))
  self.raw = 0UL
  live_gdi_counter.val -= 1
}

///|
/// An offscreen memory DC with a selected 32bpp top-down DIB section
/// (`CreateCompatibleDC(NULL)` + `CreateDIBSection`). Pixels are directly
/// addressable (`read_pixel` / `write_pixel`, `0xAARRGGBB`).
/// `close()` restores every original selection, deletes the DIB and the DC.
pub struct MemoryDC {
  priv width : Int32
  priv height : Int32
  priv mut hdc : UInt64
  priv mut bitmap : UInt64
  priv mut old_bitmap : UInt64
  priv mut bits : UInt64
  /// Original (stock) object displaced per kind by the first selection.
  priv originals : Map[Int32, UInt64]
}

///|
fn gdi_kind_slot(k : GdiKind) -> Int32 {
  match k {
    Pen => 0
    Brush => 1
    Font => 2
  }
}

///|
/// Create a `width` x `height` memory DC backed by a zero-initialised
/// 32bpp top-down DIB (BI_RGB).
pub fn MemoryDC::new(
  width : Int32,
  height : Int32,
) -> MemoryDC raise @Win32Runtime.Win32Failure {
  if width <= 0 || height <= 0 || width > 32768 || height > 32768 {
    gdi_invalid()
  }
  @Win32Runtime.set_last_error(0U)
  let hdc = gdi_check_handle(gs_create_compatible_dc(0UL))
  // BITMAPINFO = BITMAPINFOHEADER (40 bytes) + 1 RGBQUAD.
  let bmi = FixedArray::make(SIZEOF_BITMAPINFO, b'\x00')
  @Win32Runtime.write_u32_le(bmi, 0, 40U) // biSize
  @Win32Runtime.write_i32_le(bmi, 4, width) // biWidth
  @Win32Runtime.write_i32_le(bmi, 8, -height) // biHeight < 0 => top-down
  @Win32Runtime.write_u16_le(bmi, 12, 1) // biPlanes
  @Win32Runtime.write_u16_le(bmi, 14, 32) // biBitCount
  @Win32Runtime.write_u32_le(bmi, 16, BI_RGB) // biCompression
  let bmi_b = Bytes::from_array(bmi)
  let ppv = Bytes::make(8, b'\x00')
  @Win32Runtime.set_last_error(0U)
  let bitmap = gs_create_dib_section(hdc, bmi_b, ppv)
  @Win32Runtime.keep_alive(bmi_b)
  @Win32Runtime.keep_alive(ppv)
  let bits = @Win32Runtime.read_u64_le(ppv, 0)
  if bitmap == 0UL || bits == 0UL {
    let e = @Win32Runtime.get_last_error()
    if bitmap != 0UL {
      let _ = gs_delete_object(bitmap)
    }
    let _ = gs_delete_dc(hdc)
    @Win32Runtime.raise_win32_error(if e == 0U { 8U } else { e })
  }
  let old = gs_select(hdc, bitmap)
  if old == 0UL || old == 0xFFFFFFFFFFFFFFFFUL {
    let _ = gs_delete_object(bitmap)
    let _ = gs_delete_dc(hdc)
    gdi_raise_last()
  }
  live_gdi_counter.val += 2
  { width, height, hdc, bitmap, old_bitmap: old, bits, originals: {}, }
}

///|
pub fn MemoryDC::width(self : MemoryDC) -> Int32 {
  self.width
}

///|
pub fn MemoryDC::height(self : MemoryDC) -> Int32 {
  self.height
}

///|
/// Raw `HDC` (`0` once closed).
pub fn MemoryDC::hdc(self : MemoryDC) -> UInt64 {
  self.hdc
}

///|
/// Raw `HBITMAP` of the DIB section (`0` once closed).
pub fn MemoryDC::bitmap(self : MemoryDC) -> UInt64 {
  self.bitmap
}

///|
/// Address of the DIB pixel bits (`width * height * 4` bytes, top-down rows,
/// stride `width * 4`). Valid until `close()`; call `flush()` before
/// reading after GDI drawing.
pub fn MemoryDC::bits_ptr(self : MemoryDC) -> UInt64 {
  self.bits
}

///|
pub fn MemoryDC::is_open(self : MemoryDC) -> Bool {
  self.hdc != 0UL
}

///|
fn MemoryDC::live_hdc(
  self : MemoryDC,
) -> UInt64 raise @Win32Runtime.Win32Failure {
  if self.hdc == 0UL {
    gdi_closed()
  }
  self.hdc
}

///|
/// `GdiFlush`: make pending GDI drawing visible in the DIB bits.
pub fn MemoryDC::flush(self : MemoryDC) -> Unit {
  ignore(self)
  gs_flush()
}

///|
fn MemoryDC::pixel_addr(
  self : MemoryDC,
  x : Int32,
  y : Int32,
) -> UInt64 raise @Win32Runtime.Win32Failure {
  if self.hdc == 0UL || self.bits == 0UL {
    gdi_closed()
  }
  if x < 0 || y < 0 || x >= self.width || y >= self.height {
    gdi_invalid()
  }
  @Win32Runtime.ptr_offset(self.bits, (y * self.width + x) * 4)
}

///|
/// Read the 32bpp pixel at `(x, y)` as `0xAARRGGBB` (flushes GDI first).
/// GDI drawing leaves alpha at 0, so pure red reads `0x00FF0000`.
pub fn MemoryDC::read_pixel(
  self : MemoryDC,
  x : Int32,
  y : Int32,
) -> UInt32 raise @Win32Runtime.Win32Failure {
  let addr = self.pixel_addr(x, y)
  gs_flush()
  @Win32Runtime.ptr_read_u32(addr)
}

///|
/// Write the 32bpp pixel at `(x, y)` (`0xAARRGGBB`).
pub fn MemoryDC::write_pixel(
  self : MemoryDC,
  x : Int32,
  y : Int32,
  argb : UInt32,
) -> Unit raise @Win32Runtime.Win32Failure {
  let addr = self.pixel_addr(x, y)
  gs_flush()
  @Win32Runtime.ptr_write_u32(addr, argb)
}

///|
/// Copy out all pixels (`width * height`, row-major, `0xAARRGGBB`).
pub fn MemoryDC::pixels(
  self : MemoryDC,
) -> Array[UInt32] raise @Win32Runtime.Win32Failure {
  if self.hdc == 0UL || self.bits == 0UL {
    gdi_closed()
  }
  gs_flush()
  let n = self.width * self.height
  let out = Array::make(n, 0U)
  for i in 0..<n {
    out[i] = @Win32Runtime.ptr_read_u32(
      @Win32Runtime.ptr_offset(self.bits, i * 4),
    )
  }
  out
}

///|
/// `SelectObject(hdc, obj)`: returns the previously selected raw handle.
/// The first displaced object of each kind is remembered and re-selected by
/// `close()`, so objects may be closed after the DC.
pub fn MemoryDC::select(
  self : MemoryDC,
  obj : GdiObject,
) -> UInt64 raise @Win32Runtime.Win32Failure {
  let hdc = self.live_hdc()
  if obj.raw == 0UL {
    gdi_closed()
  }
  @Win32Runtime.set_last_error(0U)
  let prev = gs_select(hdc, obj.raw)
  if prev == 0UL || prev == 0xFFFFFFFFFFFFFFFFUL {
    gdi_raise_last()
  }
  let slot = gdi_kind_slot(obj.kind)
  if !self.originals.contains(slot) {
    self.originals[slot] = prev
  }
  prev
}

///|
/// Re-select a raw handle previously returned by `select`.
pub fn MemoryDC::restore(
  self : MemoryDC,
  prev : UInt64,
) -> Unit raise @Win32Runtime.Win32Failure {
  let hdc = self.live_hdc()
  @Win32Runtime.set_last_error(0U)
  let r = gs_select(hdc, prev)
  if r == 0UL || r == 0xFFFFFFFFFFFFFFFFUL {
    gdi_raise_last()
  }
}

///|
/// Select `obj` for the duration of `f`, then restore the previous object
/// (also when `f` raises).
pub fn[T] MemoryDC::with_object(
  self : MemoryDC,
  obj : GdiObject,
  f : () -> T raise @Win32Runtime.Win32Failure,
) -> T raise @Win32Runtime.Win32Failure {
  let prev = self.select(obj)
  errdefer (self.restore(prev) catch { _ => () })
  let result = f()
  self.restore(prev)
  result
}

///|
/// `FillRect` with `brush` over `[left, right) x [top, bottom)`.
pub fn MemoryDC::fill_rect(
  self : MemoryDC,
  left : Int32,
  top : Int32,
  right : Int32,
  bottom : Int32,
  brush : GdiObject,
) -> Unit raise @Win32Runtime.Win32Failure {
  let hdc = self.live_hdc()
  if brush.raw == 0UL {
    gdi_closed()
  }
  @Winuser.fill_rect_with(
    hdc,
    @Win32Runtime.Rect::new(left, top, right, bottom),
    brush.raw,
  )
}

///|
/// `FillRect` of the whole DIB with a temporary solid brush of `color`.
pub fn MemoryDC::clear(
  self : MemoryDC,
  color : UInt32,
) -> Unit raise @Win32Runtime.Win32Failure {
  let brush = GdiObject::solid_brush(color)
  errdefer (brush.close() catch { _ => () })
  self.fill_rect(0, 0, self.width, self.height, brush)
  brush.close()
}

///|
/// `Rectangle`: outlined with the current pen, filled with the current brush.
pub fn MemoryDC::rectangle(
  self : MemoryDC,
  left : Int32,
  top : Int32,
  right : Int32,
  bottom : Int32,
) -> Unit raise @Win32Runtime.Win32Failure {
  let hdc = self.live_hdc()
  @Win32Runtime.set_last_error(0U)
  gdi_check(gs_shape(0, hdc, left, top, right, bottom))
}

///|
/// `Ellipse` inscribed in the bounding rectangle (current pen + brush).
pub fn MemoryDC::ellipse(
  self : MemoryDC,
  left : Int32,
  top : Int32,
  right : Int32,
  bottom : Int32,
) -> Unit raise @Win32Runtime.Win32Failure {
  let hdc = self.live_hdc()
  @Win32Runtime.set_last_error(0U)
  gdi_check(gs_shape(1, hdc, left, top, right, bottom))
}

///|
/// `MoveToEx(hdc, x, y, NULL)`.
pub fn MemoryDC::move_to(
  self : MemoryDC,
  x : Int32,
  y : Int32,
) -> Unit raise @Win32Runtime.Win32Failure {
  let hdc = self.live_hdc()
  @Win32Runtime.set_last_error(0U)
  gdi_check(gs_shape(3, hdc, x, y, 0, 0))
}

///|
/// `LineTo` with the current pen (end point excluded).
pub fn MemoryDC::line_to(
  self : MemoryDC,
  x : Int32,
  y : Int32,
) -> Unit raise @Win32Runtime.Win32Failure {
  let hdc = self.live_hdc()
  @Win32Runtime.set_last_error(0U)
  gdi_check(gs_shape(2, hdc, x, y, 0, 0))
}

///|
/// `SetTextColor`; returns the previous COLORREF.
pub fn MemoryDC::set_text_color(
  self : MemoryDC,
  color : UInt32,
) -> UInt32 raise @Win32Runtime.Win32Failure {
  let hdc = self.live_hdc()
  @Win32Runtime.set_last_error(0U)
  let prev = gs_set_attr(0, hdc, color)
  if prev == 0xFFFFFFFFU {
    gdi_raise_last()
  }
  prev
}

///|
/// `SetBkColor`; returns the previous COLORREF.
pub fn MemoryDC::set_bk_color(
  self : MemoryDC,
  color : UInt32,
) -> UInt32 raise @Win32Runtime.Win32Failure {
  let hdc = self.live_hdc()
  @Win32Runtime.set_last_error(0U)
  let prev = gs_set_attr(1, hdc, color)
  if prev == 0xFFFFFFFFU {
    gdi_raise_last()
  }
  prev
}

///|
/// `SetBkMode` (`TRANSPARENT` / `OPAQUE`); returns the previous mode.
pub fn MemoryDC::set_bk_mode(
  self : MemoryDC,
  mode : UInt32,
) -> UInt32 raise @Win32Runtime.Win32Failure {
  let hdc = self.live_hdc()
  @Win32Runtime.set_last_error(0U)
  let prev = gs_set_attr(2, hdc, mode)
  if prev == 0U {
    gdi_raise_last()
  }
  prev
}

///|
/// `TextOutW` with a MoonBit `String` at `(x, y)` (current font / colors).
pub fn MemoryDC::text_out(
  self : MemoryDC,
  x : Int32,
  y : Int32,
  text : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  let hdc = self.live_hdc()
  let n = text.length()
  let ok = @Win32Runtime.with_wide_cstr(text, fn(p) {
    @Win32Runtime.set_last_error(0U)
    gs_text_out(hdc, x, y, p, n)
  })
  gdi_check(ok)
}

///|
/// `GetTextExtentPoint32W`: `(width, height)` of `text` in the current font.
pub fn MemoryDC::text_extent(
  self : MemoryDC,
  text : String,
) -> (Int32, Int32) raise @Win32Runtime.Win32Failure {
  let hdc = self.live_hdc()
  let n = text.length()
  let size = Bytes::make(SIZEOF_SIZE, b'\x00')
  let ok = @Win32Runtime.with_wide_cstr(text, fn(p) {
    @Win32Runtime.set_last_error(0U)
    gs_text_extent(hdc, p, n, size)
  })
  @Win32Runtime.keep_alive(size)
  gdi_check(ok)
  (
    @Win32Runtime.read_i32_le(size, OFF_SIZE_cx),
    @Win32Runtime.read_i32_le(size, OFF_SIZE_cy),
  )
}

///|
/// `DrawTextW` into `rect` with `DT_*` `format`; returns
/// `(height, rect)` (see `@Winuser.draw_text_in`).
pub fn MemoryDC::draw_text(
  self : MemoryDC,
  text : String,
  rect : @Win32Runtime.Rect,
  format : UInt32,
) -> (Int32, @Win32Runtime.Rect) raise @Win32Runtime.Win32Failure {
  let hdc = self.live_hdc()
  @Winuser.draw_text_in(hdc, text, rect, format)
}

///|
/// `BitBlt` a `w` x `h` block from `src` at `(src_x, src_y)` into this DC
/// at `(x, y)` with raster op `rop` (default `SRCCOPY`).
pub fn MemoryDC::blit_from(
  self : MemoryDC,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  src : MemoryDC,
  src_x : Int32,
  src_y : Int32,
  rop~ : UInt32 = SRCCOPY,
) -> Unit raise @Win32Runtime.Win32Failure {
  let dst = self.live_hdc()
  let s = src.live_hdc()
  @Win32Runtime.set_last_error(0U)
  gdi_check(gs_bit_blt(dst, x, y, w, h, s, src_x, src_y, rop))
}

///|
/// Restore original selections, `DeleteObject` the DIB section and
/// `DeleteDC`. Idempotent. Raises the first failure after attempting all
/// cleanup steps.
pub fn MemoryDC::close(
  self : MemoryDC,
) -> Unit raise @Win32Runtime.Win32Failure {
  if self.hdc == 0UL {
    return
  }
  let hdc = self.hdc
  let mut ok = true
  for _, orig in self.originals {
    let _ = gs_select(hdc, orig)
  }
  self.originals.clear()
  let _ = gs_select(hdc, self.old_bitmap)
  @Win32Runtime.set_last_error(0U)
  if !gs_delete_object(self.bitmap) {
    ok = false
  }
  if !gs_delete_dc(hdc) {
    ok = false
  }
  self.hdc = 0UL
  self.bitmap = 0UL
  self.old_bitmap = 0UL
  self.bits = 0UL
  live_gdi_counter.val -= 2
  gdi_check(ok)
}

///|
/// Run `f` with a fresh `MemoryDC`, closing it afterwards (also on raise).
pub fn[T] with_memory_dc(
  width : Int32,
  height : Int32,
  f : (MemoryDC) -> T raise @Win32Runtime.Win32Failure,
) -> T raise @Win32Runtime.Win32Failure {
  let dc = MemoryDC::new(width, height)
  errdefer (dc.close() catch { _ => () })
  let result = f(dc)
  dc.close()
  result
}

///|
/// `BitBlt` a `w` x `h` block of this memory DC at `(src_x, src_y)` into an
/// arbitrary destination DC `hdc` (e.g. the window DC from
/// `@Winuser.Window::paint`) at `(x, y)` — the present step of
/// double-buffered drawing.
pub fn MemoryDC::blit_to(
  self : MemoryDC,
  hdc : UInt64,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  src_x~ : Int32 = 0,
  src_y~ : Int32 = 0,
  rop~ : UInt32 = SRCCOPY,
) -> Unit raise @Win32Runtime.Win32Failure {
  let s = self.live_hdc()
  if hdc == 0UL {
    gdi_invalid()
  }
  @Win32Runtime.set_last_error(0U)
  gdi_check(gs_bit_blt(hdc, x, y, w, h, s, src_x, src_y, rop))
}
