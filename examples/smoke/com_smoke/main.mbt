///|
/// COM + DXGI + Winuser WIR3 constants/offsets smoke:
/// - Verifies generated `Winuser` `WM_*`/`SM_*` constants and `OFF_WNDCLASSEXW_*` offsets
/// - Initializes COM STA via `Combaseapi.co_init_sta` / `co_uninit`
/// - Verifies `Combaseapi.parse_iid` / `guid_to_string` against `IID_IDXGIFactory1`
/// - Calls `Dxgi.create_dxgi_factory1`, wraps the returned pointer in `@Win32Runtime.ComPtr`,
///   verifies `query_interface(iid_iunknown())` succeeds, and releases with `live_com_ptrs() == 0`.

///|
fn check_generated_metadata() -> Unit {
  if @Winuser.WM_CREATE != 0x0001U ||
    @Winuser.WM_DESTROY != 0x0002U ||
    @Winuser.WM_PAINT != 0x000FU ||
    @Winuser.WM_CLOSE != 0x0010U ||
    @Winuser.WM_APP != 0x8000U {
    abort("Winuser WM_* constant mismatch")
  }
  if @Winuser.SM_CXSCREEN != 0 || @Winuser.SM_CYSCREEN != 1 {
    abort("Winuser SM_* constant mismatch")
  }
  if @Winuser.SIZEOF_WNDCLASSEXW != 80 ||
    @Winuser.OFF_WNDCLASSEXW_cbSize != 0 ||
    @Winuser.OFF_WNDCLASSEXW_lpfnWndProc != 8 ||
    @Winuser.OFF_WNDCLASSEXW_hInstance != 24 ||
    @Winuser.OFF_WNDCLASSEXW_lpszClassName != 64 {
    abort("Winuser WNDCLASSEXW layout mismatch")
  }
  if @Combaseapi.COINIT_APARTMENTTHREADED != 2 ||
    @Combaseapi.CLSCTX_INPROC_SERVER != 1U {
    abort("Combaseapi enum constant mismatch")
  }
}

///|
#cfg(platform="windows")
fn run_smoke() -> Unit {
  check_generated_metadata()

  let screen_w = @Winuser.system_metrics(@Winuser.SM_CXSCREEN)
  let screen_h = @Winuser.system_metrics(@Winuser.SM_CYSCREEN)

  try {
    @Combaseapi.co_init_sta()
  } catch {
    e => abort("co_init_sta failed: \{e}")
  }

  let iid_str = "{770aae78-f26f-4dba-a829-253c83d1b387}"
  let parsed_iid = try {
    @Combaseapi.parse_iid(iid_str)
  } catch {
    e => {
      @Combaseapi.co_uninit()
      abort("parse_iid failed: \{e}")
    }
  }
  let expected_iid = @Dxgi.iid_idxgi_factory1()
  if parsed_iid != expected_iid {
    @Combaseapi.co_uninit()
    abort("parse_iid mismatch for IID_IDXGIFactory1")
  }
  let roundtrip = @Combaseapi.guid_to_string(parsed_iid)
  if roundtrip != "{770AAE78-F26F-4DBA-A829-253C83D1B387}" {
    @Combaseapi.co_uninit()
    abort("guid_to_string mismatch: got \{roundtrip}")
  }

  let out = Bytes::make(8, b'\x00')
  let hr = @Dxgi.create_dxgi_factory1(parsed_iid.to_bytes(), out)
  if @Win32Runtime.hresult_failed(hr) {
    @Combaseapi.co_uninit()
    abort("CreateDXGIFactory1 failed: hr=\{hr}")
  }
  let raw = @Win32Runtime.read_u64_le(out, 0)
  let factory = match @Dxgi.IDXGIFactory1::from_raw(raw) {
    Some(p) => p
    None => {
      @Combaseapi.co_uninit()
      abort("CreateDXGIFactory1 returned null pointer")
    }
  }

  // Call auto-projected COM vtable method `IDXGIFactory1::is_current()` (vtable[13]).
  let is_cur = factory.is_current()
  if is_cur == 0 {
    let _ = factory.release()
    @Combaseapi.co_uninit()
    abort("IDXGIFactory1::is_current() returned 0 on fresh factory")
  }

  let unk = try {
    factory.as_com_ptr().query_interface(@Win32Runtime.iid_iunknown())
  } catch {
    e => {
      let _ = factory.release()
      @Combaseapi.co_uninit()
      abort("QueryInterface(IUnknown) failed: \{e}")
    }
  }
  if unk.is_null() {
    let _ = unk.release()
    let _ = factory.release()
    @Combaseapi.co_uninit()
    abort("QueryInterface(IUnknown) returned null")
  }
  let live_during = @Win32Runtime.live_com_ptrs()
  if live_during != 2L {
    let _ = unk.release()
    let _ = factory.release()
    @Combaseapi.co_uninit()
    abort("Expected 2 live ComPtrs, got \{live_during}")
  }

  let _ = unk.release()
  let _ = factory.release()
  let live_after = @Win32Runtime.live_com_ptrs()
  @Combaseapi.co_uninit()
  if live_after != 0L {
    abort("ComPtr leak detected: live_com_ptrs=\{live_after}")
  }

  println(
    "com_smoke ok: screen=\{screen_w}x\{screen_h} iid=\{roundtrip} factory=\{raw} is_current=\{is_cur} qi_iunknown=ok live_com_ptrs=\{live_after}",
  )
}

///|
#cfg(not(platform="windows"))
fn run_smoke() -> Unit {
  check_generated_metadata()
  let iid = @Dxgi.iid_idxgi_factory1()
  let bytes = iid.to_bytes()
  if bytes.length() != 16 {
    abort("Guid::to_bytes length mismatch")
  }
  match @Win32Runtime.Guid::from_bytes(bytes) {
    Some(g) => if g != iid { abort("Guid round-trip mismatch") }
    None => abort("Guid::from_bytes returned None")
  }
  let live = @Win32Runtime.live_com_ptrs()
  if live != 0L {
    abort("Expected live_com_ptrs == 0, got \{live}")
  }
  println(
    "com_smoke: run on Windows (MSVC + vcvars64); metadata & Guid checks ok (live_com_ptrs=\{live})",
  )
}

///|
fn main {
  run_smoke()
}
