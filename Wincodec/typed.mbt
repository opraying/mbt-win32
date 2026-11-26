///|
/// Typed helpers over Wincodec sys bindings (`windowscodecs.lib`).
/// Note: `iid_iwic_imaging_factory`, `iid_iwic_bitmap_source`, `iid_iwic_bitmap`,
/// `iid_iwic_bitmap_lock`, `iid_iwic_stream`, `iid_iwic_bitmap_encoder`,
/// `iid_iwic_bitmap_frame_encode` and their COM structs are auto-projected in
/// `wincodec.generated.mbt`.

///|
/// `CLSID_WICImagingFactory` = `{cacaf262-9370-4615-a13b-9f5539da4c0a}`.
pub fn clsid_wic_imaging_factory() -> @Win32Runtime.Guid {
  @Win32Runtime.Guid::new(
    0xcacaf262U, 0x9370, 0x4615, b'\xa1', b'\x3b', b'\x9f', b'\x55', b'\x39', b'\xda',
    b'\x4c', b'\x0a',
  )
}

///|
/// `GUID_ContainerFormatPng` = `{1b7cfaf4-713f-473c-bbcd-6137425faeaf}`.
pub fn guid_container_format_png() -> @Win32Runtime.Guid {
  @Win32Runtime.Guid::new(
    0x1b7cfaf4U, 0x713f, 0x473c, b'\xbb', b'\xcd', b'\x61', b'\x37', b'\x42', b'\x5f',
    b'\xae', b'\xaf',
  )
}

///|
/// `GUID_WICPixelFormat32bppBGRA` = `{6fddc324-4e03-4bfe-b185-3d77768dc90f}`.
pub fn guid_wic_pixel_format_32bpp_bgra() -> @Win32Runtime.Guid {
  @Win32Runtime.Guid::new(
    0x6fddc324U, 0x4e03, 0x4bfe, b'\xb1', b'\x85', b'\x3d', b'\x77', b'\x76', b'\x8d',
    b'\xc9', b'\x0f',
  )
}

///|
/// `GUID_WICPixelFormat32bppPBGRA` = `{6fddc324-4e03-4bfe-b185-3d77768dc910}`.
pub fn guid_wic_pixel_format_32bpp_pbgra() -> @Win32Runtime.Guid {
  @Win32Runtime.Guid::new(
    0x6fddc324U, 0x4e03, 0x4bfe, b'\xb1', b'\x85', b'\x3d', b'\x77', b'\x76', b'\x8d',
    b'\xc9', b'\x10',
  )
}

///|
/// `WICRect` (16-byte layout: `x: Int32, y: Int32, width: Int32, height: Int32`).
pub struct WicRect {
  x : Int32
  y : Int32
  width : Int32
  height : Int32
}

///|
pub fn WicRect::new(
  x : Int32,
  y : Int32,
  width : Int32,
  height : Int32,
) -> WicRect {
  { x, y, width, height, }
}

///|
/// Encode as 16-byte native `WICRect` buffer.
pub fn WicRect::to_bytes(self : WicRect) -> Bytes {
  let buf = FixedArray::make(16, b'\x00')
  @Win32Runtime.write_i32_le(buf, 0, self.x)
  @Win32Runtime.write_i32_le(buf, 4, self.y)
  @Win32Runtime.write_i32_le(buf, 8, self.width)
  @Win32Runtime.write_i32_le(buf, 12, self.height)
  Bytes::from_array(buf)
}

///|
/// `E_POINTER`: returned by Typed wrappers when a COM out-param came back null.
fn wic_e_pointer() -> Int32 {
  0x80004003U.reinterpret_as_int()
}

///|
/// `GENERIC_WRITE` access right for `IWICStream::InitializeFromFilename`.
const WIC_GENERIC_WRITE : UInt32 = 0x40000000U

///|
fn wic_out_raw(out : Bytes) -> UInt64 raise @Win32Runtime.Win32Failure {
  let raw = @Win32Runtime.read_u64_le(out, 0)
  if raw == 0UL {
    @Win32Runtime.check_hresult(wic_e_pointer())
    abort("unreachable")
  }
  raw
}

///|
/// Wrap a raw owned (+1) interface pointer, raising `E_POINTER` when null.
fn wic_out_com(
  out : Bytes,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  match @Win32Runtime.ComPtr::from_raw(wic_out_raw(out)) {
    Some(p) => p
    None => {
      @Win32Runtime.check_hresult(wic_e_pointer())
      abort("unreachable")
    }
  }
}

///|
/// `IWICImagingFactory::CreateBitmap` returning an owned `IWICBitmap`
/// (release it with `.release()`).
pub fn IWICImagingFactory::new_bitmap(
  self : IWICImagingFactory,
  width : UInt32,
  height : UInt32,
  pixel_format : @Win32Runtime.Guid,
  cache_option~ : Int32 = WICBitmapCacheOnDemand,
) -> IWICBitmap raise @Win32Runtime.Win32Failure {
  let fmt = pixel_format.to_bytes()
  let out = Bytes::make(8, b'\x00')
  defer @Win32Runtime.keep_alive(fmt)
  defer @Win32Runtime.keep_alive(out)
  @Win32Runtime.check_hresult(
    self.create_bitmap(
      width,
      height,
      @Win32Runtime.bytes_ptr(fmt),
      cache_option,
      @Win32Runtime.bytes_ptr(out),
    ),
  )
  IWICBitmap::from_com_ptr(wic_out_com(out))
}

///|
/// `IWICImagingFactory::CreateStream` returning an owned (uninitialized) `IWICStream`.
pub fn IWICImagingFactory::new_stream(
  self : IWICImagingFactory,
) -> IWICStream raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(8, b'\x00')
  defer @Win32Runtime.keep_alive(out)
  @Win32Runtime.check_hresult(self.create_stream(@Win32Runtime.bytes_ptr(out)))
  IWICStream::from_com_ptr(wic_out_com(out))
}

///|
/// `IWICImagingFactory::CreateEncoder(container_format, NULL vendor)`.
pub fn IWICImagingFactory::new_encoder(
  self : IWICImagingFactory,
  container_format : @Win32Runtime.Guid,
) -> IWICBitmapEncoder raise @Win32Runtime.Win32Failure {
  let fmt = container_format.to_bytes()
  let out = Bytes::make(8, b'\x00')
  defer @Win32Runtime.keep_alive(fmt)
  defer @Win32Runtime.keep_alive(out)
  @Win32Runtime.check_hresult(
    self.create_encoder(
      @Win32Runtime.bytes_ptr(fmt),
      @Win32Runtime.null_ptr(),
      @Win32Runtime.bytes_ptr(out),
    ),
  )
  IWICBitmapEncoder::from_com_ptr(wic_out_com(out))
}

///|
/// `IWICStream::InitializeFromFilename(path, access)` (UTF-16 path pinned for the call).
pub fn IWICStream::init_from_path(
  self : IWICStream,
  path : String,
  access : UInt32,
) -> Unit raise @Win32Runtime.Win32Failure {
  let hr = @Win32Runtime.with_wide_cstr(path, fn(p) {
    self.initialize_from_filename(p, access)
  })
  @Win32Runtime.check_hresult(hr)
}

///|
/// `IWICBitmapEncoder::CreateNewFrame` with a NULL encoder-options property bag.
pub fn IWICBitmapEncoder::new_frame(
  self : IWICBitmapEncoder,
) -> IWICBitmapFrameEncode raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(8, b'\x00')
  defer @Win32Runtime.keep_alive(out)
  @Win32Runtime.check_hresult(
    self.create_new_frame(
      @Win32Runtime.bytes_ptr(out),
      @Win32Runtime.null_ptr(),
    ),
  )
  IWICBitmapFrameEncode::from_com_ptr(wic_out_com(out))
}

///|
/// Encode a whole `IWICBitmapSource` (any WIC bitmap; pass its `raw_ptr()`)
/// of `width` x `height` to a PNG file at `path` (overwritten).
///
/// Runs `CreateStream -> InitializeFromFilename(GENERIC_WRITE) ->
/// CreateEncoder(GUID_ContainerFormatPng) -> Initialize(NoCache) ->
/// CreateNewFrame -> Initialize -> SetSize -> SetPixelFormat -> WriteSource ->
/// frame Commit -> encoder Commit` and releases every intermediate COM object
/// (also on failure). Returns the pixel format the encoder negotiated
/// (`SetPixelFormat` is in/out; WIC converts in `WriteSource`).
pub fn IWICImagingFactory::save_bitmap_png(
  self : IWICImagingFactory,
  source : UInt64,
  width : UInt32,
  height : UInt32,
  pixel_format : @Win32Runtime.Guid,
  path : String,
) -> @Win32Runtime.Guid raise @Win32Runtime.Win32Failure {
  let stream = self.new_stream()
  defer ignore(stream.release())
  stream.init_from_path(path, WIC_GENERIC_WRITE)
  let encoder = self.new_encoder(guid_container_format_png())
  defer ignore(encoder.release())
  @Win32Runtime.check_hresult(
    encoder.initialize(stream.raw_ptr(), WICBitmapEncoderNoCache),
  )
  let frame = encoder.new_frame()
  defer ignore(frame.release())
  @Win32Runtime.check_hresult(frame.initialize(@Win32Runtime.null_ptr()))
  @Win32Runtime.check_hresult(frame.set_size(width, height))
  // 96 DPI (two DOUBLE args: exercises the float-capable COM trampoline).
  @Win32Runtime.check_hresult(frame.set_resolution(96.0, 96.0))
  let fmt = pixel_format.to_bytes()
  defer @Win32Runtime.keep_alive(fmt)
  @Win32Runtime.check_hresult(
    frame.set_pixel_format(@Win32Runtime.bytes_ptr(fmt)),
  )
  @Win32Runtime.check_hresult(
    frame.write_source(source, @Win32Runtime.null_ptr()),
  )
  @Win32Runtime.check_hresult(frame.commit())
  @Win32Runtime.check_hresult(encoder.commit())
  match @Win32Runtime.Guid::from_bytes(fmt) {
    Some(g) => g
    None => pixel_format
  }
}

///|
/// Read one pixel of a 32bpp `IWICBitmap` as a little-endian `UInt32`
/// (`0xAARRGGBB` for BGRA / PBGRA) by locking the 1x1 rect `(x, y)` for read.
/// The lock is released before returning, also on failure.
pub fn IWICBitmap::read_pixel_u32(
  self : IWICBitmap,
  x : Int32,
  y : Int32,
) -> UInt32 raise @Win32Runtime.Win32Failure {
  let rect = WicRect::new(x, y, 1, 1).to_bytes()
  let out = Bytes::make(8, b'\x00')
  defer @Win32Runtime.keep_alive(rect)
  defer @Win32Runtime.keep_alive(out)
  @Win32Runtime.check_hresult(
    self.lock(
      @Win32Runtime.bytes_ptr(rect),
      WICBitmapLockRead.reinterpret_as_uint(),
      @Win32Runtime.bytes_ptr(out),
    ),
  )
  let lock = match IWICBitmapLock::from_raw(@Win32Runtime.read_u64_le(out, 0)) {
    Some(l) => l
    None => {
      @Win32Runtime.check_hresult(0x80004003U.reinterpret_as_int())
      abort("unreachable")
    }
  }
  defer ignore(lock.release())
  let cb = Bytes::make(4, b'\x00')
  let pv = Bytes::make(8, b'\x00')
  defer @Win32Runtime.keep_alive(cb)
  defer @Win32Runtime.keep_alive(pv)
  @Win32Runtime.check_hresult(
    lock.get_data_pointer(
      @Win32Runtime.bytes_ptr(cb),
      @Win32Runtime.bytes_ptr(pv),
    ),
  )
  let data = @Win32Runtime.read_u64_le(pv, 0)
  if data == 0UL || @Win32Runtime.read_u32_le(cb, 0) < 4U {
    @Win32Runtime.check_hresult(0x80004003U.reinterpret_as_int())
  }
  @Win32Runtime.ptr_read_u32(data)
}

///|
/// Create a typed WIC imaging factory interface `T` (e.g. `IWICImagingFactory`)
/// via `CoCreateInstance(CLSID_WICImagingFactory, CLSCTX_INPROC_SERVER)`.
pub fn[T : @Win32Runtime.IsComInterface] create_factory_as() -> T raise @Win32Runtime.Win32Failure {
  let ptr = @Win32Runtime.co_create_instance(
    clsid_wic_imaging_factory(),
    T::iid(),
    clsctx=@Win32Runtime.CLSCTX_INPROC_SERVER,
  )
  T::from_com_ptr(ptr)
}

///|
/// Create an `IWICImagingFactory` via `CoCreateInstance(CLSID_WICImagingFactory, CLSCTX_INPROC_SERVER)`.
pub fn create_imaging_factory() -> IWICImagingFactory raise @Win32Runtime.Win32Failure {
  create_factory_as()
}

///|
fn decode_image_with_format(
  data : Bytes,
  dst_format : @Win32Runtime.Guid,
) -> (UInt32, UInt32, Bytes) raise @Win32Runtime.Win32Failure {
  if data.length() == 0 {
    @Win32Runtime.raise_hresult(0x80070057U.reinterpret_as_int()) // E_INVALIDARG
  }
  let factory = create_imaging_factory()
  defer ignore(factory.release())
  let stream = factory.new_stream()
  defer ignore(stream.release())
  defer @Win32Runtime.keep_alive(data)
  stream.initialize_from_memory_checked(
    @Win32Runtime.bytes_ptr(data),
    data.length().reinterpret_as_uint(),
  )
  let decoder = factory.create_decoder_from_stream_checked(
    stream.raw_ptr(),
    @Win32Runtime.null_ptr(),
    WICDecodeMetadataCacheOnLoad,
  )
  defer ignore(decoder.release())
  let frame = decoder.get_frame_checked(0U)
  defer ignore(frame.release())
  let (width, height) = frame.get_size_checked()
  let total_u64 = width.to_uint64() * height.to_uint64() * 4UL
  if total_u64 > 0x7FFF_FFFFUL {
    @Win32Runtime.raise_hresult(0x80070057U.reinterpret_as_int()) // E_INVALIDARG
  }
  let converter = factory.create_format_converter_checked()
  defer ignore(converter.release())
  let dst_fmt = dst_format.to_bytes()
  defer @Win32Runtime.keep_alive(dst_fmt)
  let source = frame.to_iwic_bitmap_source()
  defer ignore(source.release())
  converter.initialize_checked(
    source,
    @Win32Runtime.bytes_ptr(dst_fmt),
    WICBitmapDitherTypeNone,
    @Win32Runtime.null_ptr(),
    0.0,
    WICBitmapPaletteTypeCustom,
  )
  let stride = width * 4U
  let byte_len = total_u64.to_uint()
  let pixels = FixedArray::make(byte_len.reinterpret_as_int(), b'\x00')
  defer @Win32Runtime.keep_alive_fixed(pixels)
  converter.copy_pixels_checked(
    stride,
    byte_len,
    @Win32Runtime.fixed_bytes_ptr(pixels),
  )
  (width, height, Bytes::from_array(pixels))
}

///|
/// Decode an encoded image buffer (PNG, JPEG, GIF, WebP, BMP, TIFF, ICO) in
/// memory into `(width, height, rgba_pixels)` with 32bpp RGBA layout
/// (`GUID_WICPixelFormat32bppRGBA`, tightly packed `width * 4` stride).
/// Releases all intermediate WIC COM objects before returning (also on failure).
pub fn decode_image_rgba(
  data : Bytes,
) -> (UInt32, UInt32, Bytes) raise @Win32Runtime.Win32Failure {
  decode_image_with_format(data, guid_wic_pixel_format32bpp_rgba())
}

///|
/// Convert tightly-packed 32bpp straight RGBA bytes into 32bpp premultiplied
/// BGRA (`GUID_WICPixelFormat32bppPBGRA`) bytes (`(B', G', R', A)`).
pub fn rgba_to_pbgra(rgba : Bytes) -> Bytes {
  let pixel_count = rgba.length() / 4
  let out = FixedArray::make(pixel_count * 4, b'\x00')
  for i = 0; i < pixel_count; i = i + 1 {
    let base = i * 4
    let r = rgba[base].to_int()
    let g = rgba[base + 1].to_int()
    let b = rgba[base + 2].to_int()
    let a = rgba[base + 3].to_int()
    if a == 0 {
      ()
    } else if a == 255 {
      out[base] = b.to_byte()
      out[base + 1] = g.to_byte()
      out[base + 2] = r.to_byte()
      out[base + 3] = b'\xFF'
    } else {
      out[base] = ((b * a + 127) / 255).to_byte()
      out[base + 1] = ((g * a + 127) / 255).to_byte()
      out[base + 2] = ((r * a + 127) / 255).to_byte()
      out[base + 3] = a.to_byte()
    }
  }
  Bytes::from_array(out)
}

///|
/// Decode an encoded image buffer in memory into `(width, height, pbgra_pixels)`
/// with premultiplied 32bpp BGRA layout (`GUID_WICPixelFormat32bppPBGRA`).
/// Returns `None` on empty/invalid data, oversized dimensions, or failure.
pub fn decode_image_pbgra(data : Bytes) -> (Int32, Int32, Bytes)? {
  if data.length() == 0 {
    return None
  }
  try {
    let (w, h, px) = decode_image_with_format(
      data,
      guid_wic_pixel_format_32bpp_pbgra(),
    )
    if w > 0x7FFF_FFFFU || h > 0x7FFF_FFFFU {
      None
    } else {
      Some((w.reinterpret_as_int(), h.reinterpret_as_int(), px))
    }
  } catch {
    _ => None
  }
}
