///|
/// Direct2D + WIC offscreen rendering & pixel readback demo:
/// - Verifies generated Wincodec & D2d1 COM IIDs, CLSIDs, and struct codecs
/// - On Windows 11 x64 MSVC (runs headlessly over SSH):
///   - Initializes COM STA (`Combaseapi.co_init_sta`)
///   - Creates `IWICImagingFactory` via `Combaseapi.co_create_instance`
///   - Creates a 64x64 `GUID_WICPixelFormat32bppPBGRA` `IWICBitmap`
///   - Creates `ID2D1Factory` and a WIC-backed `ID2D1RenderTarget`
///   - Clears the render target to `(r=1.0, g=0.25, b=0.5, a=1.0)`
///   - Locks the `IWICBitmap` for read, reads pixel `(0, 0)` as `(B, G, R, A)`,
///     and verifies `A == 255`, `R == 255`, `G ~= 64`, `B ~= 128`
///   - Releases all COM objects, verifies `live_com_ptrs() == 0`, calls `co_uninit`.

///|
fn check_guid_roundtrip(name : String, guid : @Win32Runtime.Guid) -> Unit {
  let bytes = guid.to_bytes()
  if bytes.length() != 16 {
    abort("Guid::to_bytes length mismatch for \{name}")
  }
  match @Win32Runtime.Guid::from_bytes(bytes) {
    Some(g) => if g != guid { abort("Guid round-trip mismatch for \{name}") }
    None => abort("Guid::from_bytes returned None for \{name}")
  }
}

///|
fn check_metadata() -> Unit {
  let _ = @Combaseapi.WIN32_PACKAGE
  if @Combaseapi.CLSCTX_INPROC_SERVER != 1U {
    abort("CLSCTX_INPROC_SERVER mismatch")
  }
  if @Wincodec.WICBitmapCacheOnDemand != 1 || @Wincodec.WICBitmapLockRead != 1 {
    abort("Wincodec enum constant mismatch")
  }
  if @D2d1.D2D1_FACTORY_TYPE_SINGLE_THREADED != 0 ||
    @D2d1.SIZEOF_D2D1_FACTORY_OPTIONS != 4 ||
    @D2d1.SIZEOF_D2D1_RENDER_TARGET_PROPERTIES != 28 {
    abort("D2d1 metadata mismatch")
  }
  check_guid_roundtrip(
    "CLSID_WICImagingFactory",
    @Wincodec.clsid_wic_imaging_factory(),
  )
  check_guid_roundtrip(
    "GUID_WICPixelFormat32bppPBGRA",
    @Wincodec.guid_wic_pixel_format_32bpp_pbgra(),
  )
  check_guid_roundtrip(
    "IID_IWICImagingFactory",
    @Wincodec.iid_iwic_imaging_factory(),
  )
  check_guid_roundtrip(
    "IID_IWICBitmapSource",
    @Wincodec.iid_iwic_bitmap_source(),
  )
  check_guid_roundtrip("IID_IWICBitmap", @Wincodec.iid_iwic_bitmap())
  check_guid_roundtrip("IID_IWICBitmapLock", @Wincodec.iid_iwic_bitmap_lock())
  check_guid_roundtrip("IID_ID2D1Factory", @D2d1.iid_id2d1_factory())
  check_guid_roundtrip("IID_ID2D1Resource", @D2d1.iid_id2d1_resource())
  check_guid_roundtrip("IID_ID2D1RenderTarget", @D2d1.iid_id2d1_render_target())
  check_guid_roundtrip(
    "IID_ID2D1SolidColorBrush",
    @D2d1.iid_id2d1_solid_color_brush(),
  )
  let color_bytes = @D2d1.D2d1ColorF::new(1.0, 0.25, 0.5, 1.0).to_bytes()
  if color_bytes.length() != 16 ||
    @Win32Runtime.read_u32_le(color_bytes, 0) != 0x3F800000U ||
    @Win32Runtime.read_u32_le(color_bytes, 4) != 0x3E800000U ||
    @Win32Runtime.read_u32_le(color_bytes, 8) != 0x3F000000U ||
    @Win32Runtime.read_u32_le(color_bytes, 12) != 0x3F800000U {
    abort("D2d1ColorF::to_bytes encoding mismatch")
  }
  let rect_bytes = @Wincodec.WicRect::new(0, 0, 64, 64).to_bytes()
  if rect_bytes.length() != 16 ||
    @Win32Runtime.read_i32_le(rect_bytes, 0) != 0 ||
    @Win32Runtime.read_i32_le(rect_bytes, 4) != 0 ||
    @Win32Runtime.read_i32_le(rect_bytes, 8) != 64 ||
    @Win32Runtime.read_i32_le(rect_bytes, 12) != 64 {
    abort("WicRect::to_bytes encoding mismatch")
  }
  if @D2d1.render_target_properties_default().length() != 28 {
    abort("render_target_properties_default length mismatch")
  }
}

///|
#cfg(platform="windows")
fn run_offscreen() -> Unit {
  check_metadata()

  // 1. Initialize COM STA.
  @Combaseapi.co_init_sta() catch {
    e => abort("co_init_sta failed: \{e}")
  }

  // 2. Create IWICImagingFactory via CoCreateInstance.
  let wic_factory_out = Bytes::make(8, b'\x00')
  let hr_wic = @Combaseapi.co_create_instance(
    @Wincodec.clsid_wic_imaging_factory().to_bytes(),
    0UL,
    @Combaseapi.CLSCTX_INPROC_SERVER,
    @Wincodec.iid_iwic_imaging_factory().to_bytes(),
    wic_factory_out,
  )
  if @Win32Runtime.hresult_failed(hr_wic) {
    @Combaseapi.co_uninit()
    abort("CoCreateInstance(CLSID_WICImagingFactory) failed: hr=\{hr_wic}")
  }
  let wic_factory = match
    @Wincodec.IWICImagingFactory::from_raw(
      @Win32Runtime.read_u64_le(wic_factory_out, 0),
    ) {
    Some(p) => p
    None => {
      @Combaseapi.co_uninit()
      abort("CoCreateInstance(CLSID_WICImagingFactory) returned null")
    }
  }

  // 3. Create 64x64 GUID_WICPixelFormat32bppPBGRA IWICBitmap.
  let pfmt_bytes = @Wincodec.guid_wic_pixel_format_32bpp_pbgra().to_bytes()
  let bitmap_out = Bytes::make(8, b'\x00')
  let hr_bmp = wic_factory.create_bitmap(
    64U,
    64U,
    @Win32Runtime.bytes_ptr(pfmt_bytes),
    @Wincodec.WICBitmapCacheOnDemand,
    @Win32Runtime.bytes_ptr(bitmap_out),
  )
  @Win32Runtime.keep_alive(pfmt_bytes)
  @Win32Runtime.keep_alive(bitmap_out)
  if @Win32Runtime.hresult_failed(hr_bmp) {
    let _ = wic_factory.release()
    @Combaseapi.co_uninit()
    abort("IWICImagingFactory::CreateBitmap failed: hr=\{hr_bmp}")
  }
  let wic_bitmap = match
    @Wincodec.IWICBitmap::from_raw(@Win32Runtime.read_u64_le(bitmap_out, 0)) {
    Some(p) => p
    None => {
      let _ = wic_factory.release()
      @Combaseapi.co_uninit()
      abort("IWICImagingFactory::CreateBitmap returned null")
    }
  }

  // 4. Create ID2D1Factory.
  let d2d_opts = Bytes::make(@D2d1.SIZEOF_D2D1_FACTORY_OPTIONS, b'\x00')
  defer @Win32Runtime.keep_alive(d2d_opts)
  let d2d_out = Bytes::make(8, b'\x00')
  let hr_d2d = @D2d1.d2d1_create_factory(
    @D2d1.D2D1_FACTORY_TYPE_SINGLE_THREADED,
    @D2d1.iid_id2d1_factory().to_bytes(),
    @Win32Runtime.bytes_ptr(d2d_opts),
    d2d_out,
  )
  if @Win32Runtime.hresult_failed(hr_d2d) {
    let _ = wic_bitmap.release()
    let _ = wic_factory.release()
    @Combaseapi.co_uninit()
    abort("D2D1CreateFactory failed: hr=\{hr_d2d}")
  }
  let d2d_factory = match
    @D2d1.ID2D1Factory::from_raw(@Win32Runtime.read_u64_le(d2d_out, 0)) {
    Some(p) => p
    None => {
      let _ = wic_bitmap.release()
      let _ = wic_factory.release()
      @Combaseapi.co_uninit()
      abort("D2D1CreateFactory returned null")
    }
  }

  // 5. Create ID2D1RenderTarget backed by the WIC bitmap.
  let rt_props = @D2d1.render_target_properties_default()
  let rt_out = Bytes::make(8, b'\x00')
  let hr_rt = d2d_factory.create_wic_bitmap_render_target(
    wic_bitmap.raw_ptr(),
    @Win32Runtime.bytes_ptr(rt_props),
    @Win32Runtime.bytes_ptr(rt_out),
  )
  @Win32Runtime.keep_alive(rt_props)
  @Win32Runtime.keep_alive(rt_out)
  if @Win32Runtime.hresult_failed(hr_rt) {
    let _ = d2d_factory.release()
    let _ = wic_bitmap.release()
    let _ = wic_factory.release()
    @Combaseapi.co_uninit()
    abort("ID2D1Factory::CreateWicBitmapRenderTarget failed: hr=\{hr_rt}")
  }
  let rt = match
    @D2d1.ID2D1RenderTarget::from_raw(@Win32Runtime.read_u64_le(rt_out, 0)) {
    Some(p) => p
    None => {
      let _ = d2d_factory.release()
      let _ = wic_bitmap.release()
      let _ = wic_factory.release()
      @Combaseapi.co_uninit()
      abort("CreateWicBitmapRenderTarget returned null")
    }
  }

  // 6. BeginDraw -> Clear(r=1.0, g=0.25, b=0.5, a=1.0) -> EndDraw(0, 0).
  let clear_color = @D2d1.D2d1ColorF::new(1.0, 0.25, 0.5, 1.0).to_bytes()
  rt.begin_draw()
  rt.clear(@Win32Runtime.bytes_ptr(clear_color))
  @Win32Runtime.keep_alive(clear_color)
  let hr_end = rt.end_draw(0UL, 0UL)
  if @Win32Runtime.hresult_failed(hr_end) {
    let _ = rt.release()
    let _ = d2d_factory.release()
    let _ = wic_bitmap.release()
    let _ = wic_factory.release()
    @Combaseapi.co_uninit()
    abort("ID2D1RenderTarget::EndDraw failed: hr=\{hr_end}")
  }

  // 7. Lock IWICBitmap for read and inspect pixel (0, 0) as BGRA.
  let lock_rect = @Wincodec.WicRect::new(0, 0, 64, 64).to_bytes()
  let lock_out = Bytes::make(8, b'\x00')
  let hr_lock = wic_bitmap.lock(
    @Win32Runtime.bytes_ptr(lock_rect),
    @Wincodec.WICBitmapLockRead.reinterpret_as_uint(),
    @Win32Runtime.bytes_ptr(lock_out),
  )
  @Win32Runtime.keep_alive(lock_rect)
  @Win32Runtime.keep_alive(lock_out)
  if @Win32Runtime.hresult_failed(hr_lock) {
    let _ = rt.release()
    let _ = d2d_factory.release()
    let _ = wic_bitmap.release()
    let _ = wic_factory.release()
    @Combaseapi.co_uninit()
    abort("IWICBitmap::Lock failed: hr=\{hr_lock}")
  }
  let bitmap_lock = match
    @Wincodec.IWICBitmapLock::from_raw(@Win32Runtime.read_u64_le(lock_out, 0)) {
    Some(p) => p
    None => {
      let _ = rt.release()
      let _ = d2d_factory.release()
      let _ = wic_bitmap.release()
      let _ = wic_factory.release()
      @Combaseapi.co_uninit()
      abort("IWICBitmap::Lock returned null")
    }
  }

  let cb_buf = Bytes::make(4, b'\x00')
  let pv_buf = Bytes::make(8, b'\x00')
  let hr_dp = bitmap_lock.get_data_pointer(
    @Win32Runtime.bytes_ptr(cb_buf),
    @Win32Runtime.bytes_ptr(pv_buf),
  )
  @Win32Runtime.keep_alive(cb_buf)
  @Win32Runtime.keep_alive(pv_buf)
  if @Win32Runtime.hresult_failed(hr_dp) {
    let _ = bitmap_lock.release()
    let _ = rt.release()
    let _ = d2d_factory.release()
    let _ = wic_bitmap.release()
    let _ = wic_factory.release()
    @Combaseapi.co_uninit()
    abort("IWICBitmapLock::GetDataPointer failed: hr=\{hr_dp}")
  }
  let cb_size = @Win32Runtime.read_u32_le(cb_buf, 0)
  let pv = @Win32Runtime.read_u64_le(pv_buf, 0)
  if cb_size < 64U * 64U * 4U || pv == 0UL {
    let _ = bitmap_lock.release()
    let _ = rt.release()
    let _ = d2d_factory.release()
    let _ = wic_bitmap.release()
    let _ = wic_factory.release()
    @Combaseapi.co_uninit()
    abort("Unexpected bitmap lock buffer: cb_size=\{cb_size} pv=\{pv}")
  }

  let b = @Win32Runtime.ptr_read_u8(pv).to_int()
  let g = @Win32Runtime.ptr_read_u8(@Win32Runtime.ptr_offset(pv, 1)).to_int()
  let r = @Win32Runtime.ptr_read_u8(@Win32Runtime.ptr_offset(pv, 2)).to_int()
  let a = @Win32Runtime.ptr_read_u8(@Win32Runtime.ptr_offset(pv, 3)).to_int()

  // 8. Release lock, render target, factory, bitmap, WIC factory cleanly.
  let _ = bitmap_lock.release()
  let _ = rt.release()
  let _ = d2d_factory.release()
  let _ = wic_bitmap.release()
  let _ = wic_factory.release()

  let live = @Win32Runtime.live_com_ptrs()
  @Combaseapi.co_uninit()

  if a != 255 || r != 255 || g < 62 || g > 66 || b < 126 || b > 130 {
    abort(
      "Pixel (0,0) mismatch: expected bgra=(~128,~64,255,255), got (\{b},\{g},\{r},\{a})",
    )
  }
  if live != 0L {
    abort("ComPtr leak detected: live_com_ptrs=\{live}")
  }

  println("d2d_offscreen ok: 64x64 bgra=(\{b},\{g},\{r},\{a}) live_com=\{live}")
}

///|
#cfg(not(platform="windows"))
fn run_offscreen() -> Unit {
  check_metadata()
  let live = @Win32Runtime.live_com_ptrs()
  if live != 0L {
    abort("Unexpected live_com_ptrs=\{live}")
  }
  println(
    "d2d_offscreen: run on Windows (MSVC + vcvars64); metadata, IIDs/CLSIDs & codecs ok (live_com=\{live})",
  )
}

///|
fn main {
  run_offscreen()
}
