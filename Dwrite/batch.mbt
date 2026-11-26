///|
/// - **Overlay**: c-procedural
///
/// Fast batched DirectWrite text-layout & metrics measurement helpers returning
/// `(width, height, baseline)` and `TextMeasureMetrics` with minimal COM marshaling.

///|
/// Measured layout dimensions returned by `IDWriteFactory::measure_text*`.
#derive(Eq, Debug)
pub(all) struct TextMeasureMetrics {
  width : Float
  height : Float
  baseline : Float
  line_count : UInt32
}

///|
pub extend TextMeasureMetrics with Eq::{equal, not_equal}

///|
pub extend TextMeasureMetrics with @debug.Debug::{to_repr}

///|
pub fn TextMeasureMetrics::as_tuple(
  self : TextMeasureMetrics,
) -> (Float, Float, Float) {
  (self.width, self.height, self.baseline)
}

///|
pub impl Show for TextMeasureMetrics with fn output(self, logger) {
  logger.write_string(
    "TextMeasureMetrics(width=\{self.width}, height=\{self.height}, baseline=\{self.baseline}, lines=\{self.line_count})",
  )
}

///|
pub extend TextMeasureMetrics with Show::{output, to_string}

///|
#borrow(utf16_bytes, out_16b)
extern "C" fn win32_dwrite_measure_one_ffi(
  factory_raw : UInt64,
  format_raw : UInt64,
  utf16_bytes : Bytes,
  utf16_len : UInt32,
  max_w : Float,
  max_h : Float,
  out_16b : FixedArray[Byte],
) -> Int32 = "win32_dwrite_measure_one"

///|
#borrow(req_buf, out_buf)
extern "C" fn win32_dwrite_measure_batch_ffi(
  factory_raw : UInt64,
  req_buf : Bytes,
  req_len : Int32,
  out_buf : FixedArray[Byte],
  out_cap : Int32,
) -> Int32 = "win32_dwrite_measure_batch"

///|
#borrow(req_buf, out_buf)
extern "C" fn win32_dwrite_measure_batch_parallel_ffi(
  factory_raw : UInt64,
  req_buf : Bytes,
  req_len : Int32,
  out_buf : FixedArray[Byte],
  out_cap : Int32,
  max_threads : Int32,
) -> Int32 = "win32_dwrite_measure_batch_parallel"

///|
fn dw_push_u32_le(buf : Array[Byte], v : UInt32) -> Unit {
  buf.push((v & 0xFFU).reinterpret_as_int().to_byte())
  buf.push(((v >> 8) & 0xFFU).reinterpret_as_int().to_byte())
  buf.push(((v >> 16) & 0xFFU).reinterpret_as_int().to_byte())
  buf.push(((v >> 24) & 0xFFU).reinterpret_as_int().to_byte())
}

///|
fn dw_push_f32_le(buf : Array[Byte], v : Float) -> Unit {
  dw_push_u32_le(buf, v.reinterpret_as_uint())
}

///|
fn dw_push_u64_le(buf : Array[Byte], v : UInt64) -> Unit {
  dw_push_u32_le(buf, (v & 0xFFFF_FFFFUL).to_uint())
  dw_push_u32_le(buf, ((v >> 32) & 0xFFFF_FFFFUL).to_uint())
}

///|
fn dw_write_u32_le(buf : Array[Byte], off : Int32, v : UInt32) -> Unit {
  buf[off] = (v & 0xFFU).reinterpret_as_int().to_byte()
  buf[off + 1] = ((v >> 8) & 0xFFU).reinterpret_as_int().to_byte()
  buf[off + 2] = ((v >> 16) & 0xFFU).reinterpret_as_int().to_byte()
  buf[off + 3] = ((v >> 24) & 0xFFU).reinterpret_as_int().to_byte()
}

///|
/// Batch builder for measuring multiple strings with `IDWriteFactory::measure_text_batch_metrics`.
pub struct TextMeasureBatch {
  priv buf : Array[Byte]
  priv mut count : Int32
  priv kept_formats : Array[@Win32Runtime.ComPtr]
}

///|
pub fn TextMeasureBatch::new(capacity~ : Int32 = 256) -> TextMeasureBatch {
  let cap = if capacity < 4 { 4 } else { capacity }
  let buf : Array[Byte] = Array(capacity=cap)
  // Reserve 4-byte item count header.
  dw_push_u32_le(buf, 0U)
  { buf, count: 0, kept_formats: [], }
}

///|
pub fn TextMeasureBatch::length(self : TextMeasureBatch) -> Int32 {
  self.count
}

///|
pub fn TextMeasureBatch::clear(self : TextMeasureBatch) -> Unit {
  self.buf.clear()
  dw_push_u32_le(self.buf, 0U)
  self.count = 0
  self.kept_formats.clear()
}

///|
pub fn TextMeasureBatch::push_raw(
  self : TextMeasureBatch,
  format_ptr : UInt64,
  text : String,
  max_width~ : Float = 1.0e9,
  max_height~ : Float = 1.0e9,
) -> Unit {
  let wide = @Win32Runtime.to_wide_cstr(text)
  let u16_len = text.length().reinterpret_as_uint()
  let byte_len = text.length() * 2
  dw_push_u64_le(self.buf, format_ptr)
  dw_push_f32_le(self.buf, max_width)
  dw_push_f32_le(self.buf, max_height)
  dw_push_u32_le(self.buf, u16_len)
  for i in 0..<byte_len {
    self.buf.push(wide[i])
  }
  self.count += 1
  dw_write_u32_le(self.buf, 0, self.count.reinterpret_as_uint())
}

///|
pub fn TextMeasureBatch::push(
  self : TextMeasureBatch,
  format : IDWriteTextFormat,
  text : String,
  max_width~ : Float = 1.0e9,
  max_height~ : Float = 1.0e9,
) -> Unit {
  self.kept_formats.push(format.as_com_ptr())
  self.push_raw(format.raw_ptr(), text, max_width~, max_height~)
}

///|
pub fn TextMeasureBatch::to_bytes(self : TextMeasureBatch) -> Bytes {
  Bytes::from_array(self.buf)
}

///|
fn decode_measure_metrics(
  buf : FixedArray[Byte],
  off : Int32,
) -> TextMeasureMetrics {
  {
    width: @Win32Runtime.read_f32_le_fixed(buf, off),
    height: @Win32Runtime.read_f32_le_fixed(buf, off + 4),
    baseline: @Win32Runtime.read_f32_le_fixed(buf, off + 8),
    line_count: @Win32Runtime.read_u32_le_fixed(buf, off + 12),
  }
}

///|
/// Measure a single string in one C/COM FFI round-trip (`CreateTextLayout` +
/// `GetMetrics` + `GetLineMetrics[0].baseline` + `Release`).
pub fn IDWriteFactory::measure_text_metrics(
  self : IDWriteFactory,
  format : IDWriteTextFormat,
  text : String,
  max_width~ : Float = 1.0e9,
  max_height~ : Float = 1.0e9,
) -> TextMeasureMetrics raise @Win32Runtime.Win32Failure {
  let wide = @Win32Runtime.to_wide_cstr(text)
  let out = FixedArray::make(16, b'\x00')
  let hr = win32_dwrite_measure_one_ffi(
    self.raw_ptr(),
    format.raw_ptr(),
    wide,
    text.length().reinterpret_as_uint(),
    max_width,
    max_height,
    out,
  )
  @Win32Runtime.keep_alive(wide)
  @Win32Runtime.keep_alive_com(self.as_com_ptr())
  @Win32Runtime.keep_alive_com(format.as_com_ptr())
  @Win32Runtime.check_hresult(hr)
  let metrics = decode_measure_metrics(out, 0)
  @Win32Runtime.keep_alive_fixed(out)
  metrics
}

///|
/// Convenience wrapper returning `(width, height, baseline)` for `text`.
pub fn IDWriteFactory::measure_text(
  self : IDWriteFactory,
  format : IDWriteTextFormat,
  text : String,
  max_width~ : Float = 1.0e9,
  max_height~ : Float = 1.0e9,
) -> (Float, Float, Float) raise @Win32Runtime.Win32Failure {
  self.measure_text_metrics(format, text, max_width~, max_height~).as_tuple()
}

///|
/// Measure every item in `batch` inside a single GIL-released C/COM loop.
pub fn IDWriteFactory::measure_text_batch_metrics(
  self : IDWriteFactory,
  batch : TextMeasureBatch,
) -> Array[TextMeasureMetrics] raise @Win32Runtime.Win32Failure {
  let n = batch.length()
  if n == 0 {
    return []
  }
  let req = batch.to_bytes()
  let out = FixedArray::make(n * 16, b'\x00')
  let hr = win32_dwrite_measure_batch_ffi(
    self.raw_ptr(),
    req,
    req.length(),
    out,
    out.length(),
  )
  @Win32Runtime.keep_alive(req)
  @Win32Runtime.keep_alive_com(self.as_com_ptr())
  for fmt in batch.kept_formats {
    @Win32Runtime.keep_alive_com(fmt)
  }
  @Win32Runtime.check_hresult(hr)
  let res : Array[TextMeasureMetrics] = Array(capacity=n)
  for i in 0..<n {
    res.push(decode_measure_metrics(out, i * 16))
  }
  @Win32Runtime.keep_alive_fixed(out)
  res
}

///|
/// Convenience wrapper measuring `ArrayView[(text, max_width, max_height)]` using
/// one shared `IDWriteTextFormat` and returning `Array[(width, height, baseline)]`.
pub fn IDWriteFactory::measure_text_batch(
  self : IDWriteFactory,
  format : IDWriteTextFormat,
  items : ArrayView[(String, Float, Float)],
) -> Array[(Float, Float, Float)] raise @Win32Runtime.Win32Failure {
  if items.length() == 0 {
    return []
  }
  let batch = TextMeasureBatch::new(capacity=items.length() * 48)
  for item in items {
    batch.push(format, item.0, max_width=item.1, max_height=item.2)
  }
  let metrics = self.measure_text_batch_metrics(batch)
  metrics.map(m => m.as_tuple())
}

///|
fn keep_batch_alive(
  factory : IDWriteFactory,
  batch : TextMeasureBatch,
  req : Bytes,
) -> Unit {
  @Win32Runtime.keep_alive(req)
  @Win32Runtime.keep_alive_com(factory.as_com_ptr())
  for fmt in batch.kept_formats {
    @Win32Runtime.keep_alive_com(fmt)
  }
}

///|
fn decode_flat_floats(
  buf : FixedArray[Byte],
  count : Int32,
) -> FixedArray[Float] {
  let floats = FixedArray::make(count * 3, (0.0 : Float))
  for i in 0..<count {
    let off = i * 16
    floats[i * 3] = @Win32Runtime.read_f32_le_fixed(buf, off)
    floats[i * 3 + 1] = @Win32Runtime.read_f32_le_fixed(buf, off + 4)
    floats[i * 3 + 2] = @Win32Runtime.read_f32_le_fixed(buf, off + 8)
  }
  @Win32Runtime.keep_alive_fixed(buf)
  floats
}

///|
/// Measure every item in `batch` in parallel across the OS thread pool
/// (Win32 `CreateThreadpoolWork` / `WaitForThreadpoolWorkCallbacks`, under one
/// GIL-released window). `max_threads <= 0` chooses up to 16 workers based on
/// active CPU count; worker results keep exact batch order.
pub fn IDWriteFactory::measure_text_batch_parallel_metrics(
  self : IDWriteFactory,
  batch : TextMeasureBatch,
  max_threads~ : Int32 = 0,
) -> Array[TextMeasureMetrics] raise @Win32Runtime.Win32Failure {
  let n = batch.length()
  if n == 0 {
    return []
  }
  let req = batch.to_bytes()
  let out = FixedArray::make(n * 16, b'\x00')
  let hr = win32_dwrite_measure_batch_parallel_ffi(
    self.raw_ptr(),
    req,
    req.length(),
    out,
    out.length(),
    max_threads,
  )
  keep_batch_alive(self, batch, req)
  @Win32Runtime.check_hresult(hr)
  let res : Array[TextMeasureMetrics] = Array(capacity=n)
  for i in 0..<n {
    res.push(decode_measure_metrics(out, i * 16))
  }
  @Win32Runtime.keep_alive_fixed(out)
  res
}

///|
/// Parallel `measure_text_batch` convenience wrapper returning
/// `Array[(width, height, baseline)]` in exact input order.
pub fn IDWriteFactory::measure_text_batch_parallel(
  self : IDWriteFactory,
  format : IDWriteTextFormat,
  items : ArrayView[(String, Float, Float)],
  max_threads~ : Int32 = 0,
) -> Array[(Float, Float, Float)] raise @Win32Runtime.Win32Failure {
  if items.length() == 0 {
    return []
  }
  let batch = TextMeasureBatch::new(capacity=items.length() * 48)
  for item in items {
    batch.push(format, item.0, max_width=item.1, max_height=item.2)
  }
  let metrics = self.measure_text_batch_parallel_metrics(batch, max_threads~)
  metrics.map(m => m.as_tuple())
}

///|
/// Serial batch measurement returning flat `[width, height, baseline, ...]`
/// `FixedArray[Float]` of length `3 * batch.length()` with minimal allocation.
pub fn IDWriteFactory::measure_text_batch_flat(
  self : IDWriteFactory,
  batch : TextMeasureBatch,
) -> FixedArray[Float] raise @Win32Runtime.Win32Failure {
  let n = batch.length()
  if n == 0 {
    return []
  }
  let req = batch.to_bytes()
  let out = FixedArray::make(n * 16, b'\x00')
  let hr = win32_dwrite_measure_batch_ffi(
    self.raw_ptr(),
    req,
    req.length(),
    out,
    out.length(),
  )
  keep_batch_alive(self, batch, req)
  @Win32Runtime.check_hresult(hr)
  decode_flat_floats(out, n)
}

///|
/// Parallel batch measurement returning flat `[width, height, baseline, ...]`
/// `FixedArray[Float]` of length `3 * batch.length()`.
pub fn IDWriteFactory::measure_text_batch_parallel_flat(
  self : IDWriteFactory,
  batch : TextMeasureBatch,
  max_threads~ : Int32 = 0,
) -> FixedArray[Float] raise @Win32Runtime.Win32Failure {
  let n = batch.length()
  if n == 0 {
    return []
  }
  let req = batch.to_bytes()
  let out = FixedArray::make(n * 16, b'\x00')
  let hr = win32_dwrite_measure_batch_parallel_ffi(
    self.raw_ptr(),
    req,
    req.length(),
    out,
    out.length(),
    max_threads,
  )
  keep_batch_alive(self, batch, req)
  @Win32Runtime.check_hresult(hr)
  decode_flat_floats(out, n)
}
