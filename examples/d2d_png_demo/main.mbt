///|
/// Direct2D + DirectWrite + WIC PNG export demo:
/// - Verifies Wincodec / D2d1 / Dwrite metadata (IIDs, GUIDs, enum constants,
///   `D2d1RectF` / `D2d1ColorF` codecs) on every host
/// - On Windows 11 x64 MSVC (headless over SSH):
///   - `CoInitializeEx(STA)` + `CoCreateInstance(CLSID_WICImagingFactory)`
///   - 128x64 `GUID_WICPixelFormat32bppPBGRA` `IWICBitmap` + WIC-backed
///     `ID2D1RenderTarget`; BeginDraw, Clear, solid brush, FillRectangle,
///     DrawRectangle (FLOAT stroke width via `ComPtr::callf_*`), EndDraw, and
///     `IWICBitmap::read_pixel_u32` probes of the stroke
///   - `IDWriteFactory::GetSystemFontCollection` → font family count > 0
///   - `IWICImagingFactory::save_bitmap_png` (stream → PNG encoder → frame)
///     into `%TEMP%\\mbt_d2d_png_demo.png`
///   - Reads the file back with Fileapi (`CreateFileW` / `GetFileSizeEx` /
///     `ReadFile`), checks the 8-byte PNG signature, deletes it
///   - Asserts `live_com_ptrs() == 0` and `live_handles()` unchanged.

///|
const WIDTH : UInt = 128

///|
const HEIGHT : UInt = 64

///|
fn check_guid_roundtrip(name : String, guid : @Win32Runtime.Guid) -> Unit {
  match @Win32Runtime.Guid::from_bytes(guid.to_bytes()) {
    Some(g) => if g != guid { abort("Guid round-trip mismatch for \{name}") }
    None => abort("Guid::from_bytes returned None for \{name}")
  }
}

///|
fn check_metadata() -> Unit {
  if @Wincodec.WICBitmapEncoderNoCache != 2 ||
    @Wincodec.WICBitmapEncoderCacheInMemory != 0 ||
    @Wincodec.WICBitmapCacheOnDemand != 1 {
    abort("Wincodec enum constant mismatch")
  }
  if @Dwrite.DWRITE_FACTORY_TYPE_SHARED != 0 ||
    @D2d1.D2D1_FACTORY_TYPE_SINGLE_THREADED != 0 {
    abort("factory type constant mismatch")
  }
  check_guid_roundtrip(
    "GUID_ContainerFormatPng",
    @Wincodec.guid_container_format_png(),
  )
  check_guid_roundtrip("IID_IWICStream", @Wincodec.iid_iwic_stream())
  check_guid_roundtrip(
    "IID_IWICBitmapEncoder",
    @Wincodec.iid_iwic_bitmap_encoder(),
  )
  check_guid_roundtrip(
    "IID_IWICBitmapFrameEncode",
    @Wincodec.iid_iwic_bitmap_frame_encode(),
  )
  check_guid_roundtrip(
    "IID_IDWriteFontCollection",
    @Dwrite.iid_id_write_font_collection(),
  )
  let rect = @D2d1.D2d1RectF::new(16.0, 8.0, 112.0, 56.0).to_bytes()
  if rect.length() != 16 ||
    @Win32Runtime.read_u32_le(rect, 0) != 0x41800000U ||
    @Win32Runtime.read_u32_le(rect, 4) != 0x41000000U ||
    @Win32Runtime.read_u32_le(rect, 8) != 0x42E00000U ||
    @Win32Runtime.read_u32_le(rect, 12) != 0x42600000U {
    abort("D2d1RectF::to_bytes encoding mismatch")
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
  match @Wincodec.IWICImagingFactory::from_raw(@Win32Runtime.read_u64_le(out, 0)) {
    Some(f) => f
    None => {
      @Win32Runtime.check_hresult(0x80004003U.reinterpret_as_int())
      abort("unreachable")
    }
  }
}

///|
/// Render into a WIC bitmap with D2D and save it as PNG. Every COM object is
/// released by `defer`, also when a step raises.
#cfg(platform="windows")
fn render_and_save(path : String) -> (UInt, String) raise @Win32Runtime.Win32Failure {
  let wic = create_wic_factory()
  defer ignore(wic.release())
  let pbgra = @Wincodec.guid_wic_pixel_format_32bpp_pbgra()
  let bitmap = wic.new_bitmap(WIDTH, HEIGHT, pbgra)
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
  let brush = rt.solid_brush(@D2d1.D2d1ColorF::new(0.1, 0.6, 0.9, 1.0))
  defer ignore(brush.release())
  rt.begin_draw()
  rt.clear_color(@D2d1.D2d1ColorF::new(1.0, 1.0, 1.0, 1.0))
  rt.fill_rect(@D2d1.D2d1RectF::new(16.0, 8.0, 112.0, 56.0), brush)
  // DrawRectangle(rect, brush, stroke_width : FLOAT, NULL): the FLOAT goes in
  // XMM3 under the x64 ABI, so a wrong trampoline shows up as a missing or
  // giant stroke in the pixel probes below.
  let red = rt.solid_brush(@D2d1.D2d1ColorF::new(1.0, 0.0, 0.0, 1.0))
  defer ignore(red.release())
  rt.stroke_rect(@D2d1.D2d1RectF::new(40.0, 20.0, 88.0, 44.0), red, 4.0)
  rt.end_draw_checked()
  check_stroke_pixels(bitmap)

  // DirectWrite: system font collection must not be empty.
  let dw = @Dwrite.IDWriteFactory::from_com_ptr(
    @Dwrite.create_factory(
      @Dwrite.DWRITE_FACTORY_TYPE_SHARED,
      @Dwrite.iid_idwrite_factory(),
    ),
  )
  defer ignore(dw.release())
  let fonts = dw.system_font_collection()
  defer ignore(fonts.release())
  let families = fonts.get_font_family_count()
  let fmt = wic.save_bitmap_png(bitmap.raw_ptr(), WIDTH, HEIGHT, pbgra, path)
  let fmt_name = if fmt == pbgra {
    "PBGRA"
  } else if fmt == @Wincodec.guid_wic_pixel_format_32bpp_bgra() {
    "BGRA"
  } else {
    "other"
  }
  (families, fmt_name)
}

///|
/// Probe the 4-DIP red outline drawn at x=40 (covers x=38..42) over the blue fill.
#cfg(platform="windows")
fn check_stroke_pixels(
  bitmap : @Wincodec.IWICBitmap,
) -> Unit raise @Win32Runtime.Win32Failure {
  let is_red = fn(px : UInt32) {
    (px & 0x00FFFFFFU) == 0x00FF0000U
  }
  let is_fill = fn(px : UInt32) {
    // PBGRA of (0.1, 0.6, 0.9): B high, R low.
    (px & 0xFFU) > 200U && ((px >> 16) & 0xFFU) < 60U
  }
  let edge = bitmap.read_pixel_u32(40, 32)
  let inner = bitmap.read_pixel_u32(64, 32)
  let outer = bitmap.read_pixel_u32(33, 32)
  if !is_red(edge) || !is_fill(inner) || !is_fill(outer) {
    abort(
      "DrawRectangle stroke mismatch: edge=\{edge} inner=\{inner} outer=\{outer}",
    )
  }
}

///|
/// Read the first `n` bytes and the total size of `path` via Fileapi.
#cfg(platform="windows")
fn read_prefix(path : String, n : Int) -> (Bytes, Int, Int64) raise @Win32Runtime.Win32Failure {
  let h = @Fileapi.create_file_owned(
    path,
    @Foundation.GENERIC_READ,
    @Foundation.FILE_SHARE_READ,
    @Foundation.OPEN_EXISTING,
    0,
  )
  defer ignore(h.close())
  let size_buf = Bytes::make(8, b'\x00')
  @Win32Runtime.check_win32_bool(@Fileapi.get_file_size_ex(h.raw(), size_buf))
  let size = @Win32Runtime.read_i64_le(size_buf, 0)
  let buf = Bytes::make(n, b'\x00')
  let read = Bytes::make(4, b'\x00')
  defer @Win32Runtime.keep_alive(read)
  defer @Win32Runtime.keep_alive(buf)
  @Win32Runtime.check_win32_bool(
    @Fileapi.read_file(
      h.raw(),
      @Win32Runtime.bytes_ptr(buf),
      n.reinterpret_as_uint(),
      @Win32Runtime.bytes_ptr(read),
      @Win32Runtime.null_ptr(), // lpOverlapped: [Optional] → NULL = synchronous
    ),
  )
  let got = @Win32Runtime.read_u32_le(read, 0).reinterpret_as_int()
  (buf, got, size)
}

///|
#cfg(platform="windows")
fn run() -> Unit {
  check_metadata()
  let handles_before = @Win32Runtime.live_handles()
  @Combaseapi.co_init_sta() catch {
    e => abort("co_init_sta failed: \{e}")
  }
  let path = @Fileapi.temp_path_string() + "mbt_d2d_png_demo.png"
  let (families, fmt_name) = render_and_save(path) catch {
    e => {
      @Combaseapi.co_uninit()
      abort("render_and_save failed: \{e}")
    }
  }
  let live_com = @Win32Runtime.live_com_ptrs()
  @Combaseapi.co_uninit()
  let (head, got, size) = read_prefix(path, 8) catch {
    e => abort("read back \{path} failed: \{e}")
  }
  match @Fileapi.delete_file(path) {
    Ok(_) => ()
    Err(e) => abort("DeleteFileW(\{path}) failed: \{e}")
  }
  let png_magic = b"\x89PNG\r\n\x1a\n"
  if got != 8 || head != png_magic {
    abort("PNG signature mismatch: \{head}")
  }
  if size <= 8L {
    abort("PNG too small: \{size}")
  }
  if families == 0U {
    abort("DirectWrite system font collection is empty")
  }
  if live_com != 0L {
    abort("ComPtr leak detected: live_com_ptrs=\{live_com}")
  }
  let leaked = @Win32Runtime.live_handles() - handles_before
  if leaked != 0L {
    abort("handle leak detected: \{leaked}")
  }
  println(
    "d2d_png_demo ok: \{WIDTH}x\{HEIGHT} stroke=ok png=\{size}B encoder_fmt=\{fmt_name} font_families=\{families} live_com=\{live_com} live_handles=+\{leaked}",
  )
}

///|
#cfg(not(platform="windows"))
fn run() -> Unit {
  check_metadata()
  let _ = @Combaseapi.WIN32_PACKAGE
  let _ = @Fileapi.temp_path_string()
  let _ = @Foundation.GENERIC_READ
  let live = @Win32Runtime.live_com_ptrs()
  println(
    "d2d_png_demo: run on Windows (MSVC + vcvars64); \{WIDTH}x\{HEIGHT} metadata & codecs ok (live_com=\{live})",
  )
}

///|
fn main {
  run()
}
