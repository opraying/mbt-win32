///|
/// Windows WNDPROC callback trampoline smoke:
/// - Registers a Win32 window class (`WNDCLASSEXW`) with `Win32Runtime.wndproc_addr()`
/// - Creates a message-only window (`HWND_MESSAGE`) via `CreateWindowExW`
/// - Verifies MoonBit WNDPROC receives `WM_CREATE` (via default/create handler),
///   custom `WM_APP + 1` (via per-HWND handler + `SendMessageW`), and `WM_DESTROY`
/// - Cleans up window, class, and handler registrations with 0 leaks.

///|
#cfg(platform="windows")
const WM_CREATE : UInt32 = 0x0001U

///|
#cfg(platform="windows")
const WM_DESTROY : UInt32 = 0x0002U

///|
#cfg(platform="windows")
const WM_APP_PING : UInt32 = 0x8001U // WM_APP (0x8000) + 1

///|
#cfg(platform="windows")
const HWND_MESSAGE : UInt64 = 0xFFFF_FFFF_FFFF_FFFDUL

///|
#cfg(platform="windows")
fn run_smoke() -> Unit {
  let _ = @Foundation.TRUE
  let h_instance = @Libloaderapi.get_module_handle_w(@Win32Runtime.null_ptr())
  let class_name = @Win32Runtime.to_wide_cstr("MbtWin32WindowSmokeClass")
  let window_name = @Win32Runtime.to_wide_cstr("MbtWin32WindowSmoke")
  let trampoline = @Win32Runtime.wndproc_addr()
  if trampoline == 0UL {
    abort("wndproc_addr() returned 0")
  }

  // Build x64 WNDCLASSEXW (80 bytes):
  //   0: cbSize (UINT)
  //   8: lpfnWndProc (WNDPROC)
  //  24: hInstance (HINSTANCE)
  //  64: lpszClassName (LPCWSTR)
  let wc_arr = FixedArray::make(80, b'\x00')
  @Win32Runtime.write_u32_le(wc_arr, 0, 80U)
  @Win32Runtime.write_u64_le(wc_arr, 8, trampoline)
  @Win32Runtime.write_u64_le(wc_arr, 24, h_instance)
  @Win32Runtime.write_u64_le(wc_arr, 64, @Win32Runtime.bytes_ptr(class_name))
  let wc = Bytes::from_array(wc_arr)

  let atom = @Winuser.register_class_ex_w(wc)
  @Win32Runtime.keep_alive(wc)
  @Win32Runtime.keep_alive(class_name)
  if atom.to_int() == 0 {
    let err = @Win32Runtime.get_last_error()
    abort("RegisterClassExW failed: GetLastError=\{err}")
  }

  let got_create : Ref[Bool] = { val: false, }
  let got_ping : Ref[Bool] = { val: false, }
  let got_destroy : Ref[Bool] = { val: false, }
  let created_hwnd : Ref[UInt64] = { val: 0UL, }

  // Install default/create handler to catch WM_CREATE during CreateWindowExW.
  @Win32Runtime.set_default_wndproc(
    Some(fn(h, msg, _wp, _lp) {
      if msg == WM_CREATE {
        got_create.val = true
        created_hwnd.val = h
        0L
      } else {
        @Win32Runtime.WNDPROC_DEFAULT
      }
    }),
  )

  let hwnd = @Winuser.create_window_ex_w(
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
    let _ = @Winuser.unregister_class_w(
      @Win32Runtime.bytes_ptr(class_name),
      h_instance,
    )
    @Win32Runtime.keep_alive(class_name)
    abort("CreateWindowExW failed: GetLastError=\{err}")
  }

  if !got_create.val || created_hwnd.val != hwnd {
    abort(
      "WM_CREATE not observed: got_create=\{got_create.val} created_hwnd=\{created_hwnd.val} hwnd=\{hwnd}",
    )
  }

  // Register per-HWND handler and send custom WM_APP + 1 message.
  @Win32Runtime.register_wndproc(hwnd, fn(h, msg, wp, lp) {
    if h == hwnd && msg == WM_APP_PING {
      got_ping.val = true
      (wp + lp).reinterpret_as_int64()
    } else if h == hwnd && msg == WM_DESTROY {
      got_destroy.val = true
      0L
    } else {
      @Win32Runtime.WNDPROC_DEFAULT
    }
  })

  let ping_res = @Winuser.send_message_w(hwnd, WM_APP_PING, 19UL, 23L)
  if !got_ping.val || ping_res != 42L {
    abort("WM_APP+1 failed: got_ping=\{got_ping.val} res=\{ping_res}")
  }

  // Destroy window and clean up registrations.
  let destroyed = @Winuser.destroy_window(hwnd)
  if destroyed == 0 {
    let err = @Win32Runtime.get_last_error()
    abort("DestroyWindow failed: GetLastError=\{err}")
  }
  if !got_destroy.val {
    abort("WM_DESTROY not observed")
  }
  if @Winuser.is_window(hwnd) {
    abort("IsWindow still non-zero after DestroyWindow")
  }

  @Win32Runtime.unregister_wndproc(hwnd)
  @Win32Runtime.set_default_wndproc(None)
  let _ = @Winuser.unregister_class_w(
    @Win32Runtime.bytes_ptr(class_name),
    h_instance,
  )
  @Win32Runtime.keep_alive(class_name)

  let leaked_handlers = @Win32Runtime.registered_wndproc_count()
  let leaked_handles = @Win32Runtime.live_handles()
  if leaked_handlers != 0 || leaked_handles != 0L {
    abort(
      "Leak detected: handlers=\{leaked_handlers} handles=\{leaked_handles}",
    )
  }

  println(
    "window_smoke ok: atom=\{atom.to_int()} hwnd=\{hwnd} create=\{got_create.val} ping_res=\{ping_res} destroy=\{got_destroy.val} leaks=0",
  )
}

///|
#cfg(not(platform="windows"))
fn run_smoke() -> Unit {
  let _ = @Foundation.TRUE
  let _ = @Libloaderapi.WIN32_PACKAGE
  let _ = @Winuser.WIN32_PACKAGE
  let addr = @Win32Runtime.wndproc_addr()
  if addr == 0UL {
    abort("wndproc_addr() returned 0")
  }
  println("window_smoke: run on Windows (MSVC + vcvars64), trampoline=\{addr}")
}

///|
fn main {
  run_smoke()
}
