///|
/// - **Overlay**: builder-values
///
/// Zero-overhead batched 2D draw command-list execution + zero-copy RGBA8
/// bitmap upload helpers for Direct2D (`ID2D1RenderTarget` & `ID2D1DeviceContext`).

///|
/// `DXGI_FORMAT_R8G8B8A8_UNORM` (`28`).
pub const DXGI_FORMAT_R8G8B8A8_UNORM : UInt32 = 28U

///|
/// `DXGI_FORMAT_B8G8R8A8_UNORM` (`87`).
pub const DXGI_FORMAT_B8G8R8A8_UNORM : UInt32 = 87U

///|
/// `D2D1_BITMAP_INTERPOLATION_MODE_NEAREST_NEIGHBOR` (`0`).
pub const D2D1_BITMAP_INTERPOLATION_MODE_NEAREST_NEIGHBOR : Int32 = 0

///|
/// `D2D1_BITMAP_INTERPOLATION_MODE_LINEAR` (`1`).
pub const D2D1_BITMAP_INTERPOLATION_MODE_LINEAR : Int32 = 1

///|
/// `D2D1_ANTIALIAS_MODE_PER_PRIMITIVE` (`0`).
pub const D2D1_ANTIALIAS_MODE_PER_PRIMITIVE : Int32 = 0

///|
/// `D2D1_ANTIALIAS_MODE_ALIASED` (`1`).
pub const D2D1_ANTIALIAS_MODE_ALIASED : Int32 = 1

///|
pub const D2D1_BATCH_OP_CLEAR : Byte = b'\x01'

///|
pub const D2D1_BATCH_OP_SET_TRANSFORM : Byte = b'\x02'

///|
pub const D2D1_BATCH_OP_RESET_TRANSFORM : Byte = b'\x03'

///|
pub const D2D1_BATCH_OP_PUSH_CLIP : Byte = b'\x04'

///|
pub const D2D1_BATCH_OP_POP_CLIP : Byte = b'\x05'

///|
pub const D2D1_BATCH_OP_FILL_RECT : Byte = b'\x06'

///|
pub const D2D1_BATCH_OP_STROKE_RECT : Byte = b'\x07'

///|
pub const D2D1_BATCH_OP_FILL_ROUNDED_RECT : Byte = b'\x08'

///|
pub const D2D1_BATCH_OP_STROKE_ROUNDED_RECT : Byte = b'\x09'

///|
pub const D2D1_BATCH_OP_FILL_ELLIPSE : Byte = b'\x0A'

///|
pub const D2D1_BATCH_OP_STROKE_ELLIPSE : Byte = b'\x0B'

///|
pub const D2D1_BATCH_OP_DRAW_LINE : Byte = b'\x0C'

///|
pub const D2D1_BATCH_OP_DRAW_BITMAP : Byte = b'\x0D'

///|
pub const D2D1_BATCH_OP_DRAW_TEXT_LAYOUT : Byte = b'\x0E'

///|
pub const D2D1_BATCH_OP_PUSH_OPACITY_LAYER : Byte = b'\x0F'

///|
pub const D2D1_BATCH_OP_POP_LAYER : Byte = b'\x10'

///|
pub const D2D1_BATCH_OP_FILL_GEOMETRY : Byte = b'\x11'

///|
pub const D2D1_BATCH_OP_STROKE_GEOMETRY : Byte = b'\x12'

///|
#borrow(buf)
extern "C" fn win32_d2d1_batch_validate_ffi(buf : Bytes, len : Int32) -> Int32 = "win32_d2d1_batch_validate"

///|
#borrow(buf, out_hr_4b)
extern "C" fn win32_d2d1_batch_execute_ffi(
  target_raw : UInt64,
  buf : Bytes,
  len : Int32,
  shared_brush_raw : UInt64,
  out_hr_4b : FixedArray[Byte],
) -> Int32 = "win32_d2d1_batch_execute"

///|
fn batch_push_u32_le(buf : Array[Byte], v : UInt32) -> Unit {
  buf.push((v & 0xFFU).reinterpret_as_int().to_byte())
  buf.push(((v >> 8) & 0xFFU).reinterpret_as_int().to_byte())
  buf.push(((v >> 16) & 0xFFU).reinterpret_as_int().to_byte())
  buf.push(((v >> 24) & 0xFFU).reinterpret_as_int().to_byte())
}

///|
fn batch_push_i32_le(buf : Array[Byte], v : Int32) -> Unit {
  batch_push_u32_le(buf, v.reinterpret_as_uint())
}

///|
fn batch_push_f32_le(buf : Array[Byte], v : Float) -> Unit {
  batch_push_u32_le(buf, v.reinterpret_as_uint())
}

///|
fn batch_push_u64_le(buf : Array[Byte], v : UInt64) -> Unit {
  batch_push_u32_le(buf, (v & 0xFFFF_FFFFUL).to_uint())
  batch_push_u32_le(buf, ((v >> 32) & 0xFFFF_FFFFUL).to_uint())
}

///|
fn batch_push_rgba(
  buf : Array[Byte],
  r : Float,
  g : Float,
  b : Float,
  a : Float,
) -> Unit {
  batch_push_f32_le(buf, r)
  batch_push_f32_le(buf, g)
  batch_push_f32_le(buf, b)
  batch_push_f32_le(buf, a)
}

///|
fn batch_push_rect(
  buf : Array[Byte],
  left : Float,
  top : Float,
  right : Float,
  bottom : Float,
) -> Unit {
  batch_push_f32_le(buf, left)
  batch_push_f32_le(buf, top)
  batch_push_f32_le(buf, right)
  batch_push_f32_le(buf, bottom)
}

///|
/// Flat binary draw command buffer for replaying onto `ID2D1RenderTarget` or
/// `ID2D1DeviceContext` in a single C/COM FFI call.
pub struct DrawBatch {
  priv buf : Array[Byte]
  priv mut count : Int32
}

///|
pub fn DrawBatch::new(capacity~ : Int32 = 256) -> DrawBatch {
  let buf : Array[Byte] = Array(capacity~)
  { buf, count: 0, }
}

///|
pub fn DrawBatch::command_count(self : DrawBatch) -> Int32 {
  self.count
}

///|
pub fn DrawBatch::byte_length(self : DrawBatch) -> Int32 {
  self.buf.length()
}

///|
pub fn DrawBatch::clear(self : DrawBatch) -> Unit {
  self.buf.clear()
  self.count = 0
}

///|
pub fn DrawBatch::to_bytes(self : DrawBatch) -> Bytes {
  Bytes::from_array(self.buf)
}

///|
pub fn DrawBatch::clear_color(
  self : DrawBatch,
  r : Float,
  g : Float,
  b : Float,
  a~ : Float = 1.0,
) -> Unit {
  self.buf.push(D2D1_BATCH_OP_CLEAR)
  batch_push_rgba(self.buf, r, g, b, a)
  self.count += 1
}

///|
pub fn DrawBatch::set_transform(
  self : DrawBatch,
  m11 : Float,
  m12 : Float,
  m21 : Float,
  m22 : Float,
  dx : Float,
  dy : Float,
) -> Unit {
  self.buf.push(D2D1_BATCH_OP_SET_TRANSFORM)
  batch_push_f32_le(self.buf, m11)
  batch_push_f32_le(self.buf, m12)
  batch_push_f32_le(self.buf, m21)
  batch_push_f32_le(self.buf, m22)
  batch_push_f32_le(self.buf, dx)
  batch_push_f32_le(self.buf, dy)
  self.count += 1
}

///|
pub fn DrawBatch::reset_transform(self : DrawBatch) -> Unit {
  self.buf.push(D2D1_BATCH_OP_RESET_TRANSFORM)
  self.count += 1
}

///|
pub fn DrawBatch::push_clip(
  self : DrawBatch,
  left : Float,
  top : Float,
  right : Float,
  bottom : Float,
  antialias_mode~ : Int32 = D2D1_ANTIALIAS_MODE_PER_PRIMITIVE,
) -> Unit {
  self.buf.push(D2D1_BATCH_OP_PUSH_CLIP)
  batch_push_rect(self.buf, left, top, right, bottom)
  batch_push_i32_le(self.buf, antialias_mode)
  self.count += 1
}

///|
pub fn DrawBatch::pop_clip(self : DrawBatch) -> Unit {
  self.buf.push(D2D1_BATCH_OP_POP_CLIP)
  self.count += 1
}

///|
pub fn DrawBatch::fill_rect(
  self : DrawBatch,
  left : Float,
  top : Float,
  right : Float,
  bottom : Float,
  r : Float,
  g : Float,
  b : Float,
  a~ : Float = 1.0,
) -> Unit {
  self.buf.push(D2D1_BATCH_OP_FILL_RECT)
  batch_push_rect(self.buf, left, top, right, bottom)
  batch_push_rgba(self.buf, r, g, b, a)
  self.count += 1
}

///|
pub fn DrawBatch::stroke_rect(
  self : DrawBatch,
  left : Float,
  top : Float,
  right : Float,
  bottom : Float,
  r : Float,
  g : Float,
  b : Float,
  a~ : Float = 1.0,
  stroke_width~ : Float = 1.0,
) -> Unit {
  self.buf.push(D2D1_BATCH_OP_STROKE_RECT)
  batch_push_rect(self.buf, left, top, right, bottom)
  batch_push_rgba(self.buf, r, g, b, a)
  batch_push_f32_le(self.buf, stroke_width)
  self.count += 1
}

///|
pub fn DrawBatch::fill_rounded_rect(
  self : DrawBatch,
  left : Float,
  top : Float,
  right : Float,
  bottom : Float,
  radius_x : Float,
  radius_y : Float,
  r : Float,
  g : Float,
  b : Float,
  a~ : Float = 1.0,
) -> Unit {
  self.buf.push(D2D1_BATCH_OP_FILL_ROUNDED_RECT)
  batch_push_rect(self.buf, left, top, right, bottom)
  batch_push_f32_le(self.buf, radius_x)
  batch_push_f32_le(self.buf, radius_y)
  batch_push_rgba(self.buf, r, g, b, a)
  self.count += 1
}

///|
pub fn DrawBatch::stroke_rounded_rect(
  self : DrawBatch,
  left : Float,
  top : Float,
  right : Float,
  bottom : Float,
  radius_x : Float,
  radius_y : Float,
  r : Float,
  g : Float,
  b : Float,
  a~ : Float = 1.0,
  stroke_width~ : Float = 1.0,
) -> Unit {
  self.buf.push(D2D1_BATCH_OP_STROKE_ROUNDED_RECT)
  batch_push_rect(self.buf, left, top, right, bottom)
  batch_push_f32_le(self.buf, radius_x)
  batch_push_f32_le(self.buf, radius_y)
  batch_push_rgba(self.buf, r, g, b, a)
  batch_push_f32_le(self.buf, stroke_width)
  self.count += 1
}

///|
pub fn DrawBatch::fill_ellipse(
  self : DrawBatch,
  cx : Float,
  cy : Float,
  rx : Float,
  ry : Float,
  r : Float,
  g : Float,
  b : Float,
  a~ : Float = 1.0,
) -> Unit {
  self.buf.push(D2D1_BATCH_OP_FILL_ELLIPSE)
  batch_push_rect(self.buf, cx, cy, rx, ry)
  batch_push_rgba(self.buf, r, g, b, a)
  self.count += 1
}

///|
pub fn DrawBatch::stroke_ellipse(
  self : DrawBatch,
  cx : Float,
  cy : Float,
  rx : Float,
  ry : Float,
  r : Float,
  g : Float,
  b : Float,
  a~ : Float = 1.0,
  stroke_width~ : Float = 1.0,
) -> Unit {
  self.buf.push(D2D1_BATCH_OP_STROKE_ELLIPSE)
  batch_push_rect(self.buf, cx, cy, rx, ry)
  batch_push_rgba(self.buf, r, g, b, a)
  batch_push_f32_le(self.buf, stroke_width)
  self.count += 1
}

///|
pub fn DrawBatch::draw_line(
  self : DrawBatch,
  x0 : Float,
  y0 : Float,
  x1 : Float,
  y1 : Float,
  r : Float,
  g : Float,
  b : Float,
  a~ : Float = 1.0,
  stroke_width~ : Float = 1.0,
) -> Unit {
  self.buf.push(D2D1_BATCH_OP_DRAW_LINE)
  batch_push_rect(self.buf, x0, y0, x1, y1)
  batch_push_rgba(self.buf, r, g, b, a)
  batch_push_f32_le(self.buf, stroke_width)
  self.count += 1
}

///|
/// Append a `DrawBitmap` command. Pass `src_rect` to sample a sub-rectangle;
/// omitting `src_rect` draws the full bitmap (`srcRect = NULL`).
pub fn DrawBatch::draw_bitmap(
  self : DrawBatch,
  bitmap_ptr : UInt64,
  dst_left : Float,
  dst_top : Float,
  dst_right : Float,
  dst_bottom : Float,
  opacity~ : Float = 1.0,
  interpolation_mode~ : Int32 = D2D1_BITMAP_INTERPOLATION_MODE_LINEAR,
  src_rect? : D2d1RectF,
) -> Unit {
  self.buf.push(D2D1_BATCH_OP_DRAW_BITMAP)
  batch_push_u64_le(self.buf, bitmap_ptr)
  batch_push_rect(self.buf, dst_left, dst_top, dst_right, dst_bottom)
  match src_rect {
    Some(sr) => batch_push_rect(self.buf, sr.left, sr.top, sr.right, sr.bottom)
    None => batch_push_rect(self.buf, 0.0, 0.0, 0.0, 0.0)
  }
  batch_push_f32_le(self.buf, opacity)
  batch_push_i32_le(self.buf, interpolation_mode)
  self.count += 1
}

///|
pub fn DrawBatch::draw_text_layout(
  self : DrawBatch,
  layout_ptr : UInt64,
  x : Float,
  y : Float,
  r : Float,
  g : Float,
  b : Float,
  a~ : Float = 1.0,
  options~ : Int32 = D2D1_DRAW_TEXT_OPTIONS_NONE,
) -> Unit {
  self.buf.push(D2D1_BATCH_OP_DRAW_TEXT_LAYOUT)
  batch_push_u64_le(self.buf, layout_ptr)
  batch_push_f32_le(self.buf, x)
  batch_push_f32_le(self.buf, y)
  batch_push_rgba(self.buf, r, g, b, a)
  batch_push_i32_le(self.buf, options)
  self.count += 1
}

///|
pub fn DrawBatch::push_opacity_layer(
  self : DrawBatch,
  left : Float,
  top : Float,
  right : Float,
  bottom : Float,
  opacity : Float,
) -> Unit {
  self.buf.push(D2D1_BATCH_OP_PUSH_OPACITY_LAYER)
  batch_push_rect(self.buf, left, top, right, bottom)
  batch_push_f32_le(self.buf, opacity)
  self.count += 1
}

///|
pub fn DrawBatch::pop_layer(self : DrawBatch) -> Unit {
  self.buf.push(D2D1_BATCH_OP_POP_LAYER)
  self.count += 1
}

///|
pub fn DrawBatch::fill_geometry(
  self : DrawBatch,
  geometry_ptr : UInt64,
  r : Float,
  g : Float,
  b : Float,
  a~ : Float = 1.0,
) -> Unit {
  self.buf.push(D2D1_BATCH_OP_FILL_GEOMETRY)
  batch_push_u64_le(self.buf, geometry_ptr)
  batch_push_rgba(self.buf, r, g, b, a)
  self.count += 1
}

///|
pub fn DrawBatch::stroke_geometry(
  self : DrawBatch,
  geometry_ptr : UInt64,
  r : Float,
  g : Float,
  b : Float,
  a~ : Float = 1.0,
  stroke_width~ : Float = 1.0,
) -> Unit {
  self.buf.push(D2D1_BATCH_OP_STROKE_GEOMETRY)
  batch_push_u64_le(self.buf, geometry_ptr)
  batch_push_rgba(self.buf, r, g, b, a)
  batch_push_f32_le(self.buf, stroke_width)
  self.count += 1
}

///|
/// Validate a flat draw command buffer without executing it.
/// Returns the command count (`>= 0`) or a negative error code (`-1` unknown
/// opcode, `-2` truncated payload).
pub fn validate_draw_batch(commands : Bytes) -> Int32 {
  let n = win32_d2d1_batch_validate_ffi(commands, commands.length())
  @Win32Runtime.keep_alive(commands)
  n
}

///|
fn execute_batch_raw(
  target : @Win32Runtime.ComPtr,
  commands : Bytes,
  brush : ID2D1SolidColorBrush?,
) -> Int32 raise @Win32Runtime.Win32Failure {
  let out_hr = FixedArray::make(4, b'\x00')
  let brush_raw = match brush {
    Some(b) => b.raw_ptr()
    None => 0UL
  }
  let rc = win32_d2d1_batch_execute_ffi(
    target.raw(),
    commands,
    commands.length(),
    brush_raw,
    out_hr,
  )
  @Win32Runtime.keep_alive(commands)
  @Win32Runtime.keep_alive_com(target)
  match brush {
    Some(b) => @Win32Runtime.keep_alive_com(b.as_com_ptr())
    None => ()
  }
  let hr = @Win32Runtime.read_i32_le_fixed(out_hr, 0)
  @Win32Runtime.keep_alive_fixed(out_hr)
  @Win32Runtime.check_hresult(hr)
  if rc < 0 {
    @Win32Runtime.raise_hresult(0x80070057U.reinterpret_as_int())
  }
  rc
}

///|
/// Replay a flat `Bytes` draw command list onto `ID2D1RenderTarget` in one
/// GIL-released C loop. Returns the number of commands executed.
pub fn ID2D1RenderTarget::execute_batch(
  self : ID2D1RenderTarget,
  commands : Bytes,
  brush? : ID2D1SolidColorBrush,
) -> Int32 raise @Win32Runtime.Win32Failure {
  execute_batch_raw(self.as_com_ptr(), commands, brush)
}

///|
/// Replay a flat `Bytes` draw command list onto `ID2D1DeviceContext` in one
/// GIL-released C loop. Returns the number of commands executed.
pub fn ID2D1DeviceContext::execute_batch(
  self : ID2D1DeviceContext,
  commands : Bytes,
  brush? : ID2D1SolidColorBrush,
) -> Int32 raise @Win32Runtime.Win32Failure {
  execute_batch_raw(self.as_com_ptr(), commands, brush)
}

///|
pub fn DrawBatch::execute_on_render_target(
  self : DrawBatch,
  target : ID2D1RenderTarget,
  brush? : ID2D1SolidColorBrush,
) -> Int32 raise @Win32Runtime.Win32Failure {
  target.execute_batch(self.to_bytes(), brush?)
}

///|
pub fn DrawBatch::execute_on_device_context(
  self : DrawBatch,
  dc : ID2D1DeviceContext,
  brush? : ID2D1SolidColorBrush,
) -> Int32 raise @Win32Runtime.Win32Failure {
  dc.execute_batch(self.to_bytes(), brush?)
}

///|
fn d2d1_e_invalidarg() -> Int32 {
  0x80070057U.reinterpret_as_int()
}

///|
fn validate_rgba8_span(
  buf_len : Int32,
  width : UInt32,
  height : UInt32,
  stride : UInt32?,
) -> UInt32 raise @Win32Runtime.Win32Failure {
  if width == 0U || height == 0U {
    @Win32Runtime.raise_hresult(d2d1_e_invalidarg())
  }
  let w64 = width.to_uint64()
  let h64 = height.to_uint64()
  let min_pitch = w64 * 4UL
  let pitch = match stride {
    Some(s) => s
    None =>
      if min_pitch > 0xFFFF_FFFFUL {
        @Win32Runtime.raise_hresult(d2d1_e_invalidarg())
        abort("unreachable")
      } else {
        min_pitch.to_uint()
      }
  }
  let p64 = pitch.to_uint64()
  if p64 < min_pitch {
    @Win32Runtime.raise_hresult(d2d1_e_invalidarg())
  }
  let needed = (h64 - 1UL) * p64 + min_pitch
  if buf_len < 0 || buf_len.to_uint64() < needed {
    @Win32Runtime.raise_hresult(d2d1_e_invalidarg())
  }
  pitch
}

///|
fn encode_rect_u_bytes(
  left : UInt32,
  top : UInt32,
  width : UInt32,
  height : UInt32,
) -> Bytes {
  let b = FixedArray::make(SIZEOF_D2D_RECT_U, b'\x00')
  @Win32Runtime.write_u32_le(b, OFF_D2D_RECT_U_left, left)
  @Win32Runtime.write_u32_le(b, OFF_D2D_RECT_U_top, top)
  @Win32Runtime.write_u32_le(b, OFF_D2D_RECT_U_right, left + width)
  @Win32Runtime.write_u32_le(b, OFF_D2D_RECT_U_bottom, top + height)
  Bytes::from_array(b)
}

///|
/// Zero-copy RGBA8/BGRA8 upload into an existing `ID2D1Bitmap` (`CopyFromMemory`).
pub fn ID2D1Bitmap::upload_rgba8(
  self : ID2D1Bitmap,
  pixels : Bytes,
  width : UInt32,
  height : UInt32,
  stride? : UInt32,
  dst_left~ : UInt32 = 0U,
  dst_top~ : UInt32 = 0U,
) -> Unit raise @Win32Runtime.Win32Failure {
  let pitch = validate_rgba8_span(pixels.length(), width, height, stride)
  let dst = encode_rect_u_bytes(dst_left, dst_top, width, height)
  defer @Win32Runtime.keep_alive(pixels)
  defer @Win32Runtime.keep_alive(dst)
  defer @Win32Runtime.keep_alive_com(self.as_com_ptr())
  self.copy_from_memory_checked(
    @Win32Runtime.bytes_ptr(dst),
    @Win32Runtime.bytes_ptr(pixels),
    pitch,
  )
}

///|
/// Zero-copy RGBA8/BGRA8 upload from a mutable `FixedArray[Byte]` (`CopyFromMemory`).
pub fn ID2D1Bitmap::upload_rgba8_fixed(
  self : ID2D1Bitmap,
  pixels : FixedArray[Byte],
  width : UInt32,
  height : UInt32,
  stride? : UInt32,
  dst_left~ : UInt32 = 0U,
  dst_top~ : UInt32 = 0U,
) -> Unit raise @Win32Runtime.Win32Failure {
  let pitch = validate_rgba8_span(pixels.length(), width, height, stride)
  let dst = encode_rect_u_bytes(dst_left, dst_top, width, height)
  defer @Win32Runtime.keep_alive_fixed(pixels)
  defer @Win32Runtime.keep_alive(dst)
  defer @Win32Runtime.keep_alive_com(self.as_com_ptr())
  self.copy_from_memory_checked(
    @Win32Runtime.bytes_ptr(dst),
    @Win32Runtime.fixed_bytes_ptr(pixels),
    pitch,
  )
}

///|
/// Zero-copy RGBA8/BGRA8 upload into an existing `ID2D1Bitmap1` (`CopyFromMemory`).
pub fn ID2D1Bitmap1::upload_rgba8(
  self : ID2D1Bitmap1,
  pixels : Bytes,
  width : UInt32,
  height : UInt32,
  stride? : UInt32,
  dst_left~ : UInt32 = 0U,
  dst_top~ : UInt32 = 0U,
) -> Unit raise @Win32Runtime.Win32Failure {
  let pitch = validate_rgba8_span(pixels.length(), width, height, stride)
  let dst = encode_rect_u_bytes(dst_left, dst_top, width, height)
  defer @Win32Runtime.keep_alive(pixels)
  defer @Win32Runtime.keep_alive(dst)
  defer @Win32Runtime.keep_alive_com(self.as_com_ptr())
  self.copy_from_memory_checked(
    @Win32Runtime.bytes_ptr(dst),
    @Win32Runtime.bytes_ptr(pixels),
    pitch,
  )
}

///|
/// Zero-copy RGBA8/BGRA8 upload from `FixedArray[Byte]` into `ID2D1Bitmap1`.
pub fn ID2D1Bitmap1::upload_rgba8_fixed(
  self : ID2D1Bitmap1,
  pixels : FixedArray[Byte],
  width : UInt32,
  height : UInt32,
  stride? : UInt32,
  dst_left~ : UInt32 = 0U,
  dst_top~ : UInt32 = 0U,
) -> Unit raise @Win32Runtime.Win32Failure {
  let pitch = validate_rgba8_span(pixels.length(), width, height, stride)
  let dst = encode_rect_u_bytes(dst_left, dst_top, width, height)
  defer @Win32Runtime.keep_alive_fixed(pixels)
  defer @Win32Runtime.keep_alive(dst)
  defer @Win32Runtime.keep_alive_com(self.as_com_ptr())
  self.copy_from_memory_checked(
    @Win32Runtime.bytes_ptr(dst),
    @Win32Runtime.fixed_bytes_ptr(pixels),
    pitch,
  )
}

///|
fn encode_bitmap_props(
  dxgi_format : UInt32,
  alpha_mode : Int32,
  dpi_x : Float,
  dpi_y : Float,
) -> Bytes {
  let b = FixedArray::make(SIZEOF_D2D1_BITMAP_PROPERTIES, b'\x00')
  @Win32Runtime.write_u32_le(
    b,
    OFF_D2D1_BITMAP_PROPERTIES_pixelFormat + OFF_D2D1_PIXEL_FORMAT_format,
    dxgi_format,
  )
  @Win32Runtime.write_i32_le(
    b,
    OFF_D2D1_BITMAP_PROPERTIES_pixelFormat + OFF_D2D1_PIXEL_FORMAT_alphaMode,
    alpha_mode,
  )
  @Win32Runtime.write_f32_le(b, OFF_D2D1_BITMAP_PROPERTIES_dpiX, dpi_x)
  @Win32Runtime.write_f32_le(b, OFF_D2D1_BITMAP_PROPERTIES_dpiY, dpi_y)
  Bytes::from_array(b)
}

///|
fn encode_bitmap_props1(
  dxgi_format : UInt32,
  alpha_mode : Int32,
  dpi_x : Float,
  dpi_y : Float,
  options : Int32,
) -> Bytes {
  let b = FixedArray::make(SIZEOF_D2D1_BITMAP_PROPERTIES1, b'\x00')
  @Win32Runtime.write_u32_le(
    b,
    OFF_D2D1_BITMAP_PROPERTIES1_pixelFormat + OFF_D2D1_PIXEL_FORMAT_format,
    dxgi_format,
  )
  @Win32Runtime.write_i32_le(
    b,
    OFF_D2D1_BITMAP_PROPERTIES1_pixelFormat + OFF_D2D1_PIXEL_FORMAT_alphaMode,
    alpha_mode,
  )
  @Win32Runtime.write_f32_le(b, OFF_D2D1_BITMAP_PROPERTIES1_dpiX, dpi_x)
  @Win32Runtime.write_f32_le(b, OFF_D2D1_BITMAP_PROPERTIES1_dpiY, dpi_y)
  @Win32Runtime.write_i32_le(
    b,
    OFF_D2D1_BITMAP_PROPERTIES1_bitmapOptions,
    options,
  )
  Bytes::from_array(b)
}

///|
/// Create an RGBA8/BGRA8 `ID2D1Bitmap` on `ID2D1RenderTarget` (optionally
/// uploading `pixels` zero-copy on creation).
pub fn ID2D1RenderTarget::create_rgba8_bitmap(
  self : ID2D1RenderTarget,
  width : UInt32,
  height : UInt32,
  pixels? : Bytes,
  stride? : UInt32,
  premultiplied~ : Bool = true,
  bgra~ : Bool = false,
  dpi_x~ : Float = 96.0,
  dpi_y~ : Float = 96.0,
) -> ID2D1Bitmap raise @Win32Runtime.Win32Failure {
  if width == 0U || height == 0U {
    @Win32Runtime.raise_hresult(d2d1_e_invalidarg())
  }
  let (src_ptr, pitch) = match pixels {
    Some(p) => {
      let pitch = validate_rgba8_span(p.length(), width, height, stride)
      (@Win32Runtime.bytes_ptr(p), pitch)
    }
    None => (0UL, 0U)
  }
  defer @Win32Runtime.keep_alive_opt(pixels)
  let fmt = if bgra {
    DXGI_FORMAT_B8G8R8A8_UNORM
  } else {
    DXGI_FORMAT_R8G8B8A8_UNORM
  }
  let alpha = if premultiplied {
    D2D1_ALPHA_MODE_PREMULTIPLIED
  } else {
    D2D1_ALPHA_MODE_STRAIGHT
  }
  let props = encode_bitmap_props(fmt, alpha, dpi_x, dpi_y)
  defer @Win32Runtime.keep_alive(props)
  self.create_bitmap_checked(
    { width, height, },
    src_ptr,
    pitch,
    @Win32Runtime.bytes_ptr(props),
  )
}

///|
/// Create an RGBA8/BGRA8 `ID2D1Bitmap1` on `ID2D1DeviceContext` (optionally
/// uploading `pixels` zero-copy on creation).
pub fn ID2D1DeviceContext::create_rgba8_bitmap(
  self : ID2D1DeviceContext,
  width : UInt32,
  height : UInt32,
  pixels? : Bytes,
  stride? : UInt32,
  premultiplied~ : Bool = true,
  bgra~ : Bool = false,
  options~ : Int32 = D2D1_BITMAP_OPTIONS_NONE,
  dpi_x~ : Float = 96.0,
  dpi_y~ : Float = 96.0,
) -> ID2D1Bitmap1 raise @Win32Runtime.Win32Failure {
  if width == 0U || height == 0U {
    @Win32Runtime.raise_hresult(d2d1_e_invalidarg())
  }
  let (src_ptr, pitch) = match pixels {
    Some(p) => {
      let pitch = validate_rgba8_span(p.length(), width, height, stride)
      (@Win32Runtime.bytes_ptr(p), pitch)
    }
    None => (0UL, 0U)
  }
  defer @Win32Runtime.keep_alive_opt(pixels)
  let fmt = if bgra {
    DXGI_FORMAT_B8G8R8A8_UNORM
  } else {
    DXGI_FORMAT_R8G8B8A8_UNORM
  }
  let alpha = if premultiplied {
    D2D1_ALPHA_MODE_PREMULTIPLIED
  } else {
    D2D1_ALPHA_MODE_STRAIGHT
  }
  let props = encode_bitmap_props1(fmt, alpha, dpi_x, dpi_y, options)
  defer @Win32Runtime.keep_alive(props)
  self.create_bitmap_v57_checked(
    { width, height, },
    src_ptr,
    pitch,
    @Win32Runtime.bytes_ptr(props),
  )
}
