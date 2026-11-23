///|
/// End-to-end Desktop Typed API smoke test:
/// - Per-Monitor V2 DPI awareness
/// - Hidden top-level window creation via `Winuser.create_message_window`
/// - Unicode/CJK window title roundtrip (`set_window_text` / `get_window_text`)
/// - DWM immersive dark mode (`Dwmapi.set_window_dark_mode`) & composition query
/// - Window DPI & client/window rect queries
/// - Unicode/CJK clipboard roundtrip (`clipboard_set_text` / `clipboard_get_text`)
/// - Clean teardown with 0 leaked WndProc registrations or handles.

///|
#cfg(platform="windows")
fn run_smoke() -> Unit {
  let _ = @Winuser.set_process_dpi_awareness_per_monitor_v2()
  let class_name = "MbtWin32DesktopSmokeClass"
  let expected_title = "MoonBit 窗口测试"
  let expected_clip = "MoonBit 剪贴板 OK"

  let (hwnd, atom) = try {
    @Winuser.create_message_window(class_name, "init", fn(
      _h,
      _msg,
      _wp,
      _lp,
    ) {
      @Win32Runtime.WNDPROC_DEFAULT
    })
  } catch {
    err => abort("create_message_window failed: \{err}")
  }
  if hwnd == 0UL || atom.to_int() == 0 {
    abort("invalid hwnd/atom: hwnd=\{hwnd} atom=\{atom.to_int()}")
  }

  try {
    @Winuser.set_window_text(hwnd, expected_title)
  } catch {
    err => {
      @Winuser.destroy_message_window(hwnd, class_name)
      abort("set_window_text failed: \{err}")
    }
  }
  let actual_title = @Winuser.window_text(hwnd)
  if actual_title != expected_title {
    @Winuser.destroy_message_window(hwnd, class_name)
    abort(
      "window title mismatch: expected=\{expected_title} actual=\{actual_title}",
    )
  }

  try {
    @Dwmapi.set_window_dark_mode(hwnd, true)
  } catch {
    err => {
      @Winuser.destroy_message_window(hwnd, class_name)
      abort("set_window_dark_mode failed: \{err}")
    }
  }
  if !@Dwmapi.set_immersive_dark_mode(hwnd, true) {
    @Winuser.destroy_message_window(hwnd, class_name)
    abort("set_immersive_dark_mode failed")
  }
  let _ = @Dwmapi.set_window_corner_preference(hwnd, @Dwmapi.DWMWCP_ROUND)
  let _ = @Dwmapi.set_system_backdrop(hwnd, @Dwmapi.DWMSBT_MAINWINDOW)
  let _ = @Dwmapi.extend_frame_into_client_area_margins(hwnd, 0, 0, 0, 0)
  let _ = @Dwmapi.is_composition_enabled()

  let dpi = @Winuser.dpi_for_window(hwnd)
  if dpi == 0U {
    @Winuser.destroy_message_window(hwnd, class_name)
    abort("dpi_for_window returned 0")
  }
  let monitors = try {
    @Winuser.enum_display_monitors()
  } catch {
    err => {
      @Winuser.destroy_message_window(hwnd, class_name)
      abort("enum_display_monitors failed: \{err}")
    }
  }
  if monitors.length() == 0 || monitors[0].dpi_x == 0U || monitors[0].scale_factor <= 0.0 {
    @Winuser.destroy_message_window(hwnd, class_name)
    abort("enum_display_monitors returned empty or invalid monitor")
  }
  let win_mon = try {
    @Winuser.monitor_for_window(hwnd)
  } catch {
    err => {
      @Winuser.destroy_message_window(hwnd, class_name)
      abort("monitor_for_window failed: \{err}")
    }
  }
  if win_mon.hmonitor == 0UL || @Winuser.dpi_scale_for_window(hwnd) <= 0.0 {
    @Winuser.destroy_message_window(hwnd, class_name)
    abort("invalid monitor_for_window / dpi_scale_for_window")
  }

  // Multi-window WindowManager + secondary window lifecycle
  try {
    let mgr = @Winuser.WindowManager::new(
      "MbtWin32Wave21MgrClass",
      quit_when_empty=false,
    )
    defer mgr.dispose()
    let w1 = mgr.create_window("Primary", monitor=monitors[0], centered=true)
    let w2 = mgr.create_window(
      "Secondary",
      owner=w1,
      rect=@Win32Runtime.Rect::new(0, 0, 320, 200),
      centered=true,
    )
    if mgr.live_count() != 2 || mgr.window_by_hwnd(w2.hwnd()) is None {
      abort("WindowManager expected 2 live windows")
    }
    w2.close()
    if mgr.live_count() != 1 {
      abort("WindowManager expected 1 live window after secondary close")
    }
  } catch {
    err => {
      @Winuser.destroy_message_window(hwnd, class_name)
      abort("WindowManager smoke failed: \{err}")
    }
  }

  // GlobalHotkey register/unregister + WM_HOTKEY decode
  let hk_ev = @Winuser.decode_wm_hotkey(
    77UL,
    (@Winuser.MOD_CONTROL | @Winuser.MOD_ALT).to_uint64() | (0x7BUL << 16),
  )
  if hk_ev.id != 77 || !hk_ev.has_control() || !hk_ev.has_alt() || hk_ev.virtual_key != 0x7BU {
    @Winuser.destroy_message_window(hwnd, class_name)
    abort("decode_wm_hotkey mismatch")
  }
  let interactive = @Winuser.desktop_is_interactive() catch { _ => false }
  try {
    @Winuser.register_hot_key(
      hwnd,
      77,
      @Winuser.MOD_CONTROL.to_uint64().to_uint() |
      @Winuser.MOD_ALT.to_uint64().to_uint() |
      @Winuser.MOD_SHIFT.to_uint64().to_uint() |
      @Winuser.MOD_NOREPEAT.to_uint64().to_uint(),
      0x7BU,
    )
    @Winuser.unregister_hot_key(hwnd, 77)
  } catch {
    @Win32Runtime.Win32ErrorCode(1409U) => () // ERROR_HOTKEY_ALREADY_REGISTERED
    @Win32Runtime.Win32ErrorCode(1459U) if !interactive => () // ERROR_REQUIRES_INTERACTIVE_WINDOWSTATION (SSH session)
    err => {
      @Winuser.destroy_message_window(hwnd, class_name)
      abort("register_hot_key failed: \{err}")
    }
  }

  // Shellapi system icon + NOTIFYICONDATAW + interactive TrayIcon check
  let hicon = try {
    @Shellapi.load_system_icon(resource_id=@Shellapi.IDI_APPLICATION)
  } catch {
    err => {
      @Winuser.destroy_message_window(hwnd, class_name)
      abort("load_system_icon failed: \{err}")
    }
  }
  if hicon == 0UL {
    @Winuser.destroy_message_window(hwnd, class_name)
    abort("load_system_icon returned 0")
  }
  let nid = @Shellapi.encode_notify_icon_data_w(
    hwnd,
    1U,
    @Shellapi.NIF_ICON | @Shellapi.NIF_TIP,
    icon=hicon,
    tooltip="Wave 21 Tray",
  )
  if nid.length() != @Shellapi.SIZEOF_NOTIFYICONDATAW {
    @Winuser.destroy_message_window(hwnd, class_name)
    abort("encode_notify_icon_data_w size mismatch")
  }
  if interactive {
    try {
      let tray = @Shellapi.TrayIcon::add(
        hwnd,
        1U,
        icon=hicon,
        tooltip="Wave 21 Tray",
      )
      tray.set_tooltip("Wave 21 Tray Updated")
      tray.remove()
    } catch {
      _ => () // Headless sessions without an Explorer shell taskbar ignore NIM_ADD
    }
  }
  let wr = try {
    @Winuser.window_rect(hwnd)
  } catch {
    err => {
      @Winuser.destroy_message_window(hwnd, class_name)
      abort("window_rect failed: \{err}")
    }
  }
  let cr = try {
    @Winuser.client_rect(hwnd)
  } catch {
    err => {
      @Winuser.destroy_message_window(hwnd, class_name)
      abort("client_rect failed: \{err}")
    }
  }
  if wr.width() <= 0 || wr.height() <= 0 || cr.width() < 0 || cr.height() < 0 {
    @Winuser.destroy_message_window(hwnd, class_name)
    abort(
      "unexpected rects: wr=(\{wr.width()}x\{wr.height()}) cr=(\{cr.width()}x\{cr.height()})",
    )
  }

  try {
    @Winuser.clipboard_set_text(expected_clip)
  } catch {
    err => {
      @Winuser.destroy_message_window(hwnd, class_name)
      abort("clipboard_set_text failed: \{err}")
    }
  }
  let actual_clip = try {
    @Winuser.clipboard_get_text()
  } catch {
    err => {
      @Winuser.destroy_message_window(hwnd, class_name)
      abort("clipboard_get_text failed: \{err}")
    }
  }
  if actual_clip != Some(expected_clip) {
    @Winuser.destroy_message_window(hwnd, class_name)
    abort("clipboard mismatch: expected=Some(\{expected_clip})")
  }

  @Winuser.destroy_message_window(hwnd, class_name)
  if @Winuser.is_window(hwnd) {
    abort("window still valid after destroy_message_window")
  }

  let leaked_handlers = @Win32Runtime.registered_wndproc_count()
  let leaked_handles = @Win32Runtime.live_handles()
  if leaked_handlers != 0 || leaked_handles != 0L {
    abort(
      "leak detected: handlers=\{leaked_handlers} handles=\{leaked_handles}",
    )
  }

  println(
    "desktop_smoke ok: dpi=\{dpi} dark=ok title=ok clipboard=ok leaks=0",
  )
}

///|
#cfg(not(platform="windows"))
fn run_smoke() -> Unit {
  let _ = @Winuser.WIN32_PACKAGE
  let _ = @Dwmapi.WIN32_PACKAGE
  let _ = @Shellapi.WIN32_PACKAGE
  if @Winuser.CF_UNICODETEXT != 13U ||
    @Dwmapi.DWMWA_USE_IMMERSIVE_DARK_MODE != 20 {
    abort("unexpected Winuser/Dwmapi constants")
  }
  let _ = @Winuser.set_process_dpi_awareness_per_monitor_v2()
  let _ = @Winuser.dpi_for_window(0UL)
  let _ = @Dwmapi.is_composition_enabled()
  let _ = @Dwmapi.set_immersive_dark_mode(0UL, true)
  let _ = @Dwmapi.set_window_corner_preference(0UL, @Dwmapi.DWMWCP_ROUND)
  let _ = @Dwmapi.set_system_backdrop(0UL, @Dwmapi.DWMSBT_MAINWINDOW)
  let _ = @Dwmapi.extend_frame_into_client_area_margins(0UL, 0, 0, 0, 0)
  let _ = @Win32Runtime.registered_wndproc_count()
  println("desktop_smoke: run on Windows 11 x64 (MSVC + vcvars64)")
}

///|
fn main {
  run_smoke()
}
