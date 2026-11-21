///|
/// Windows 11 Direct2D + DirectWrite + DXGI + Win32 window smoke demo:
/// - Verifies generated Winuser / D2d1 / Dwrite / Dxgi / D3d11 / Wincodec metadata & IIDs
/// - On Windows 11 x64 MSVC:
///   - Initializes COM STA (`Combaseapi.co_init_sta`)
///   - Registers a Win32 window class with `@Win32Runtime.wndproc_addr()`, creates
///     an `HWND_MESSAGE` window, and verifies `WM_CREATE` delivery
///   - Creates `ID2D1Factory`, verifies `QueryInterface(IID_IUnknown)`, and releases
///   - Creates `IDWriteFactory`, verifies `QueryInterface(IID_IUnknown)`, and releases
///   - Creates `IDXGIFactory1`, calls auto-projected `enum_adapters1(0, ...)`,
///     wraps `IDXGIAdapter1`, verifies `QueryInterface(IID_IUnknown)`, and releases
///   - Destroys window, asserts `live_com_ptrs() == 0` and `registered_wndproc_count() == 0`,
///     calls `co_uninit()`, and prints a summary line.

///|
#cfg(platform="windows")
const HWND_MESSAGE : UInt64 = 0xFFFF_FFFF_FFFF_FFFDUL

///|
#cfg(platform="windows")
extern "C" fn register_class_ex_w(lpwcx : UInt64) -> UInt16 = "RegisterClassExW"

///|
#cfg(platform="windows")
extern "C" fn unregister_class_w(
  lp_class_name : UInt64,
  h_instance : UInt64,
) -> Int32 = "UnregisterClassW"

///|
#cfg(platform="windows")
extern "C" fn create_window_ex_w_raw(
  dw_ex_style : UInt32,
  lp_class_name : UInt64,
  lp_window_name : UInt64,
  dw_style : UInt32,
  x : Int32,
  y : Int32,
  n_width : Int32,
  n_height : Int32,
  h_wnd_parent : UInt64,
  h_menu : UInt64,
  h_instance : UInt64,
  lp_param : UInt64,
) -> UInt64 = "CreateWindowExW"

///|
fn check_guid_roundtrip(name : String, iid : @Win32Runtime.Guid) -> Unit {
  let bytes = iid.to_bytes()
  if bytes.length() != 16 {
    abort("Guid::to_bytes length mismatch for \{name}")
  }
  match @Win32Runtime.Guid::from_bytes(bytes) {
    Some(g) => if g != iid { abort("Guid round-trip mismatch for \{name}") }
    None => abort("Guid::from_bytes returned None for \{name}")
  }
}

///|
fn check_generated_metadata() -> Unit {
  let _ = @Foundation.TRUE
  let _ = @Libloaderapi.WIN32_PACKAGE
  let _ = @Combaseapi.WIN32_PACKAGE
  if @Winuser.WM_CREATE != 0x0001U || @Winuser.WM_DESTROY != 0x0002U {
    abort("Winuser WM_* constant mismatch")
  }
  if @Winuser.SIZEOF_WNDCLASSEXW != 80 ||
    @Winuser.OFF_WNDCLASSEXW_cbSize != 0 ||
    @Winuser.OFF_WNDCLASSEXW_lpfnWndProc != 8 ||
    @Winuser.OFF_WNDCLASSEXW_hInstance != 24 ||
    @Winuser.OFF_WNDCLASSEXW_lpszClassName != 64 {
    abort("Winuser WNDCLASSEXW layout mismatch")
  }
  if @D2d1.D2D1_FACTORY_TYPE_SINGLE_THREADED != 0 ||
    @D2d1.SIZEOF_D2D1_FACTORY_OPTIONS != 4 {
    abort("D2d1 metadata mismatch")
  }
  if @Dwrite.DWRITE_FACTORY_TYPE_SHARED != 0 {
    abort("Dwrite metadata mismatch")
  }
  check_guid_roundtrip("IID_IDXGIFactory1", @Dxgi.iid_idxgi_factory1())
  check_guid_roundtrip("IID_IDXGIAdapter1", @Dxgi.iid_idxgi_adapter1())
  check_guid_roundtrip("IID_ID2D1Factory", @D2d1.iid_id2d1_factory())
  check_guid_roundtrip("IID_IDWriteFactory", @Dwrite.iid_id_write_factory())
  if @Dwrite.iid_id_write_factory() != @Dwrite.iid_idwrite_factory() {
    abort("Dwrite IID alias mismatch")
  }
  check_guid_roundtrip("IID_ID3D11Device", @D3d11.iid_id3d11_device())
  check_guid_roundtrip(
    "IID_IWICImagingFactory",
    @Wincodec.iid_iwic_imaging_factory(),
  )
}

///|
#cfg(platform="windows")
fn verify_qi_iunknown(label : String, ptr : @Win32Runtime.ComPtr) -> Unit {
  let unk = try {
    ptr.query_interface(@Win32Runtime.iid_iunknown())
  } catch {
    e => abort("\{label} QueryInterface(IUnknown) failed: \{e}")
  }
  if unk.is_null() {
    let _ = unk.release()
    abort("\{label} QueryInterface(IUnknown) returned null")
  }
  let _ = unk.release()
}

///|
#cfg(platform="windows")
fn run_smoke() -> Unit {
  check_generated_metadata()

  // 1. Initialize COM STA.
  try {
    @Combaseapi.co_init_sta()
  } catch {
    e => abort("co_init_sta failed: \{e}")
  }

  // 2. Register Win32 window class and create an HWND_MESSAGE window.
  let h_instance = @Libloaderapi.get_module_handle_w(@Win32Runtime.null_ptr())
  let class_name = @Win32Runtime.to_wide_cstr("MbtWin32GfxSmokeClass")
  let window_name = @Win32Runtime.to_wide_cstr("MbtWin32GfxSmoke")
  let trampoline = @Win32Runtime.wndproc_addr()
  if trampoline == 0UL {
    @Combaseapi.co_uninit()
    abort("wndproc_addr() returned 0")
  }

  let wc_arr = FixedArray::make(@Winuser.SIZEOF_WNDCLASSEXW, b'\x00')
  @Win32Runtime.write_u32_le(
    wc_arr,
    @Winuser.OFF_WNDCLASSEXW_cbSize,
    @Winuser.SIZEOF_WNDCLASSEXW.reinterpret_as_uint(),
  )
  @Win32Runtime.write_u64_le(
    wc_arr,
    @Winuser.OFF_WNDCLASSEXW_lpfnWndProc,
    trampoline,
  )
  @Win32Runtime.write_u64_le(
    wc_arr,
    @Winuser.OFF_WNDCLASSEXW_hInstance,
    h_instance,
  )
  @Win32Runtime.write_u64_le(
    wc_arr,
    @Winuser.OFF_WNDCLASSEXW_lpszClassName,
    @Win32Runtime.bytes_ptr(class_name),
  )
  let wc = Bytes::from_array(wc_arr)

  let atom = register_class_ex_w(@Win32Runtime.bytes_ptr(wc))
  @Win32Runtime.keep_alive(wc)
  @Win32Runtime.keep_alive(class_name)
  if atom.to_int() == 0 {
    let err = @Win32Runtime.get_last_error()
    @Combaseapi.co_uninit()
    abort("RegisterClassExW failed: GetLastError=\{err}")
  }

  let got_create : Ref[Bool] = { val: false }
  let created_hwnd : Ref[UInt64] = { val: 0UL }
  @Win32Runtime.set_default_wndproc(
    Some(fn(h, msg, _wp, _lp) {
      if msg == @Winuser.WM_CREATE {
        got_create.val = true
        created_hwnd.val = h
        0L
      } else {
        @Win32Runtime.WNDPROC_DEFAULT
      }
    }),
  )

  let hwnd = create_window_ex_w_raw(
    0U,
    @Win32Runtime.bytes_ptr(class_name),
    @Win32Runtime.bytes_ptr(window_name),
    0U,
    0,
    0,
    0,
    0,
    HWND_MESSAGE,
    0UL,
    h_instance,
    0UL,
  )
  @Win32Runtime.keep_alive(class_name)
  @Win32Runtime.keep_alive(window_name)
  if hwnd == 0UL {
    let err = @Win32Runtime.get_last_error()
    @Win32Runtime.set_default_wndproc(None)
    let _ = unregister_class_w(@Win32Runtime.bytes_ptr(class_name), h_instance)
    @Win32Runtime.keep_alive(class_name)
    @Combaseapi.co_uninit()
    abort("CreateWindowExW failed: GetLastError=\{err}")
  }
  if !got_create.val || created_hwnd.val != hwnd {
    let _ = @Winuser.destroy_window(hwnd)
    @Win32Runtime.set_default_wndproc(None)
    let _ = unregister_class_w(@Win32Runtime.bytes_ptr(class_name), h_instance)
    @Win32Runtime.keep_alive(class_name)
    @Combaseapi.co_uninit()
    abort(
      "WM_CREATE not observed: got_create=\{got_create.val} created_hwnd=\{created_hwnd.val} hwnd=\{hwnd}",
    )
  }

  // 3. Direct2D: create ID2D1Factory, verify QI(IUnknown), release.
  let d2d1_opts = Bytes::make(@D2d1.SIZEOF_D2D1_FACTORY_OPTIONS, b'\x00')
  defer @Win32Runtime.keep_alive(d2d1_opts)
  let d2d1_out = Bytes::make(8, b'\x00')
  let hr_d2d1 = @D2d1.d2d1_create_factory(
    @D2d1.D2D1_FACTORY_TYPE_SINGLE_THREADED,
    @D2d1.iid_id2d1_factory().to_bytes(),
    @Win32Runtime.bytes_ptr(d2d1_opts),
    d2d1_out,
  )
  if @Win32Runtime.hresult_failed(hr_d2d1) {
    abort("D2D1CreateFactory failed: hr=\{hr_d2d1}")
  }
  let d2d1_raw = @Win32Runtime.read_u64_le(d2d1_out, 0)
  let d2d1_factory = match @D2d1.ID2D1Factory::from_raw(d2d1_raw) {
    Some(p) => p
    None => abort("D2D1CreateFactory returned null pointer")
  }
  verify_qi_iunknown("ID2D1Factory", d2d1_factory.as_com_ptr())
  let _ = d2d1_factory.release()

  // 4. DirectWrite: create IDWriteFactory, verify QI(IUnknown), release.
  let dwrite_out = Bytes::make(8, b'\x00')
  let hr_dwrite = @Dwrite.d_write_create_factory(
    @Dwrite.DWRITE_FACTORY_TYPE_SHARED,
    @Dwrite.iid_id_write_factory().to_bytes(),
    dwrite_out,
  )
  if @Win32Runtime.hresult_failed(hr_dwrite) {
    abort("DWriteCreateFactory failed: hr=\{hr_dwrite}")
  }
  let dwrite_raw = @Win32Runtime.read_u64_le(dwrite_out, 0)
  let dwrite_factory = match @Dwrite.IDWriteFactory::from_raw(dwrite_raw) {
    Some(p) => p
    None => abort("DWriteCreateFactory returned null pointer")
  }
  verify_qi_iunknown("IDWriteFactory", dwrite_factory.as_com_ptr())
  let _ = dwrite_factory.release()

  // 5. DXGI: create IDXGIFactory1, call auto-projected enum_adapters1(0, ...),
  //    wrap IDXGIAdapter1, verify QI(IUnknown), release both.
  let dxgi_out = Bytes::make(8, b'\x00')
  let hr_dxgi = @Dxgi.create_dxgi_factory1(
    @Dxgi.iid_idxgi_factory1().to_bytes(),
    dxgi_out,
  )
  if @Win32Runtime.hresult_failed(hr_dxgi) {
    abort("CreateDXGIFactory1 failed: hr=\{hr_dxgi}")
  }
  let dxgi_raw = @Win32Runtime.read_u64_le(dxgi_out, 0)
  let dxgi_factory = match @Dxgi.IDXGIFactory1::from_raw(dxgi_raw) {
    Some(p) => p
    None => abort("CreateDXGIFactory1 returned null pointer")
  }
  let adapter_out = Bytes::make(8, b'\x00')
  let hr_enum = dxgi_factory.enum_adapters1(
    0U,
    @Win32Runtime.bytes_ptr(adapter_out),
  )
  @Win32Runtime.keep_alive(adapter_out)
  if @Win32Runtime.hresult_failed(hr_enum) {
    let _ = dxgi_factory.release()
    abort("IDXGIFactory1::EnumAdapters1(0) failed: hr=\{hr_enum}")
  }
  let adapter_raw = @Win32Runtime.read_u64_le(adapter_out, 0)
  let adapter = match @Dxgi.IDXGIAdapter1::from_raw(adapter_raw) {
    Some(p) => p
    None => {
      let _ = dxgi_factory.release()
      abort("IDXGIFactory1::EnumAdapters1(0) returned null adapter")
    }
  }
  verify_qi_iunknown("IDXGIAdapter1", adapter.as_com_ptr())
  let _ = adapter.release()
  let _ = dxgi_factory.release()

  // 6. Destroy window, unregister class, verify 0 leaks, uninit COM.
  let destroyed = @Winuser.destroy_window(hwnd)
  if destroyed == 0 {
    let err = @Win32Runtime.get_last_error()
    abort("DestroyWindow failed: GetLastError=\{err}")
  }
  if @Winuser.is_window(hwnd) != 0 {
    abort("IsWindow still non-zero after DestroyWindow")
  }
  @Win32Runtime.set_default_wndproc(None)
  let _ = unregister_class_w(@Win32Runtime.bytes_ptr(class_name), h_instance)
  @Win32Runtime.keep_alive(class_name)

  let leaked_com = @Win32Runtime.live_com_ptrs()
  let leaked_handlers = @Win32Runtime.registered_wndproc_count()
  @Combaseapi.co_uninit()
  if leaked_com != 0L || leaked_handlers != 0 {
    abort(
      "Leak detected: live_com_ptrs=\{leaked_com} registered_wndproc_count=\{leaked_handlers}",
    )
  }

  println(
    "gfx_smoke ok: hwnd=\{hwnd} d2d1=ok dwrite=ok dxgi_adapter0=\{adapter_raw} leaks=0",
  )
}

///|
#cfg(not(platform="windows"))
fn run_smoke() -> Unit {
  check_generated_metadata()
  let addr = @Win32Runtime.wndproc_addr()
  if addr == 0UL {
    abort("wndproc_addr() returned 0")
  }
  let live = @Win32Runtime.live_com_ptrs()
  let handlers = @Win32Runtime.registered_wndproc_count()
  if live != 0L || handlers != 0 {
    abort(
      "Unexpected state: live_com_ptrs=\{live} registered_wndproc_count=\{handlers}",
    )
  }
  println(
    "gfx_smoke: run on Windows (MSVC + vcvars64); metadata & IID checks ok (live_com_ptrs=\{live})",
  )
}

///|
fn main {
  run_smoke()
}
