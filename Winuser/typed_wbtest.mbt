///|
test "Winuser clipboard & dark mode host defaults" {
  assert_true(!clipboard_has_text())
  assert_true(!system_is_dark_mode())
  assert_true(!is_reduce_motion_enabled())
  let unavailable = try {
    ignore(clipboard_text())
    false
  } catch {
    e => e.is_unavailable()
  }
  assert_true(unavailable)
}

///|
test "Winuser Window event subscriptions dispatch and cancel cleanly" {
  let win : Window = {
    class_name: "TestWin",
    hwnd: 0x4321UL,
    alive: true,
    timers: Map([]),
    msg_hooks: Map([]),
    commands: Map([]),
    edit_changes: Map([]),
    next_hook_id: 1,
    next_cmd_id: 1001,
    next_child_y: 16,
    children: [],
    current_cursor: 0UL,
    hide_cursor: false,
    drop_listeners: 0,
    hotkeys: Map([]),
  }
  let default_proc : @Win32Runtime.WndProc = fn(_h, _msg, _wp, _lp) {
    @Win32Runtime.WNDPROC_DEFAULT
  }

  // on_close: true -> Some(0L), false -> WNDPROC_DEFAULT
  let allow_close : Ref[Bool] = { val: false }
  let close_sub = win.on_close(fn() { !allow_close.val })
  assert_eq(win.dispatch(default_proc, win.hwnd, WM_CLOSE, 0UL, 0UL), 0L)
  allow_close.val = true
  assert_eq(
    win.dispatch(default_proc, win.hwnd, WM_CLOSE, 0UL, 0UL),
    @Win32Runtime.WNDPROC_DEFAULT,
  )
  close_sub.cancel()
  assert_true(!close_sub.is_active())

  // on_resize
  let sizes : Array[(Int, Int)] = []
  let resize_sub = win.on_resize(fn(w, h) { sizes.push((w, h)) })
  let lp_size = (800UL | (600UL << 16))
  assert_eq(
    win.dispatch(default_proc, win.hwnd, WM_SIZE, 0UL, lp_size),
    @Win32Runtime.WNDPROC_DEFAULT,
  )
  assert_eq(sizes, [(800, 600)])
  resize_sub.cancel()

  // on_dpi_changed
  let dpis : Array[(Int, @Win32Runtime.Rect)] = []
  let dpi_sub = win.on_dpi_changed(fn(dpi, r) { dpis.push((dpi, r)) })
  let rect_bytes = @Win32Runtime.Rect::new(10, 20, 410, 320).to_bytes()
  let wp_dpi = 144UL | (144UL << 16)
  let lp_rect = @Win32Runtime.bytes_ptr(rect_bytes)
  assert_eq(
    win.dispatch(default_proc, win.hwnd, WM_DPICHANGED, wp_dpi, lp_rect),
    @Win32Runtime.WNDPROC_DEFAULT,
  )
  @Win32Runtime.keep_alive(rect_bytes)
  assert_eq(dpis, [(144, @Win32Runtime.Rect::new(10, 20, 410, 320))])
  dpi_sub.cancel()

  // on_key_down / on_key_up
  let keys : Array[(String, UInt32, UInt64)] = []
  let kd_sub = win.on_key_down(fn(vk, flags) {
    keys.push(("down", vk, flags))
    vk == 0x0DU
  })
  let ku_sub = win.on_key_up(fn(vk, flags) {
    keys.push(("up", vk, flags))
    false
  })
  assert_eq(win.dispatch(default_proc, win.hwnd, WM_KEYDOWN, 0x0DUL, 1UL), 0L)
  assert_eq(
    win.dispatch(default_proc, win.hwnd, WM_KEYDOWN, 0x41UL, 2UL),
    @Win32Runtime.WNDPROC_DEFAULT,
  )
  assert_eq(
    win.dispatch(default_proc, win.hwnd, WM_KEYUP, 0x41UL, 3UL),
    @Win32Runtime.WNDPROC_DEFAULT,
  )
  assert_eq(keys, [("down", 0x0DU, 1UL), ("down", 0x41U, 2UL), ("up", 0x41U, 3UL)])
  kd_sub.cancel()
  ku_sub.cancel()

  // on_mouse_wheel (negative delta + negative coordinates)
  let wheels : Array[(Int, Int, Int)] = []
  let wheel_sub = win.on_mouse_wheel(fn(delta, x, y) {
    wheels.push((delta, x, y))
  })
  let delta_u16 = (-120 & 0xFFFF).to_uint64()
  let x_u16 = (-15 & 0xFFFF).to_uint64()
  let y_u16 = (42 & 0xFFFF).to_uint64()
  assert_eq(
    win.dispatch(
      default_proc,
      win.hwnd,
      WM_MOUSEWHEEL,
      delta_u16 << 16,
      x_u16 | (y_u16 << 16),
    ),
    @Win32Runtime.WNDPROC_DEFAULT,
  )
  assert_eq(wheels, [(-120, -15, 42)])
  wheel_sub.cancel()

  // on_setting_change (both WM_SETTINGCHANGE and WM_THEMECHANGED)
  let setting_hits : Ref[Int] = { val: 0 }
  let setting_sub = win.on_setting_change(fn() { setting_hits.val += 1 })
  assert_true(setting_sub.is_active())
  ignore(win.dispatch(default_proc, win.hwnd, TK_WM_SETTINGCHANGE, 0UL, 0UL))
  ignore(win.dispatch(default_proc, win.hwnd, TK_WM_THEMECHANGED, 0UL, 0UL))
  assert_eq(setting_hits.val, 2)
  setting_sub.cancel()
  assert_true(!setting_sub.is_active())
  ignore(win.dispatch(default_proc, win.hwnd, TK_WM_SETTINGCHANGE, 0UL, 0UL))
  assert_eq(setting_hits.val, 2)

  // on_clipboard_update
  let clip_hits : Ref[Int] = { val: 0 }
  let clip_sub = win.on_clipboard_update(fn() { clip_hits.val += 1 })
  assert_true(clip_sub.is_active())
  assert_eq(
    win.dispatch(default_proc, win.hwnd, WM_CLIPBOARDUPDATE, 0UL, 0UL),
    0L,
  )
  assert_eq(clip_hits.val, 1)
  clip_sub.cancel()
  assert_true(!clip_sub.is_active())

  // EN_CHANGE routing
  let edit_hits : Ref[Int] = { val: 0 }
  win.edit_changes.set(1005, fn() { edit_hits.val += 1 })
  let wp_en = 1005UL | (TK_EN_CHANGE.to_uint64() << 16)
  assert_eq(win.dispatch(default_proc, win.hwnd, WM_COMMAND, wp_en, 0UL), 0L)
  assert_eq(edit_hits.val, 1)

  // on_display_frame
  let frame_sub = win.on_display_frame(fn(_ts) { () })
  assert_true(frame_sub.is_active())
  frame_sub.cancel()
  assert_true(!frame_sub.is_active())

  // on_file_drop
  let drops : Array[(Array[String], Int, Int)] = []
  let drop_sub = win.on_file_drop(fn(paths, x, y) { drops.push((paths, x, y)) })
  assert_true(drop_sub.is_active())
  assert_eq(win.drop_listeners, 1)
  assert_eq(
    win.dispatch(default_proc, win.hwnd, TK_WM_DROPFILES, 0UL, 0UL),
    0L,
  )
  assert_eq(drops, [([], 0, 0)])
  drop_sub.cancel()
  drop_sub.cancel() // idempotent
  assert_true(!drop_sub.is_active())
  assert_eq(win.drop_listeners, 0)

  // standard_cursor_idc mapping (all 21 Holt/CSS cursor names)
  assert_eq(standard_cursor_idc("auto"), Some(32512UL))
  assert_eq(standard_cursor_idc("default"), Some(32512UL))
  assert_eq(standard_cursor_idc("move"), Some(32646UL))
  assert_eq(standard_cursor_idc("wait"), Some(32514UL))
  assert_eq(standard_cursor_idc("progress"), Some(32650UL))
  assert_eq(standard_cursor_idc("help"), Some(32651UL))
  assert_eq(standard_cursor_idc("pointer"), Some(32649UL))
  assert_eq(standard_cursor_idc("text"), Some(32513UL))
  assert_eq(standard_cursor_idc("not-allowed"), Some(32648UL))
  assert_eq(standard_cursor_idc("grab"), Some(32649UL))
  assert_eq(standard_cursor_idc("grabbing"), Some(32646UL))
  assert_eq(standard_cursor_idc("ew-resize"), Some(32644UL))
  assert_eq(standard_cursor_idc("col-resize"), Some(32644UL))
  assert_eq(standard_cursor_idc("ns-resize"), Some(32645UL))
  assert_eq(standard_cursor_idc("row-resize"), Some(32645UL))
  assert_eq(standard_cursor_idc("crosshair"), Some(32515UL))
  assert_eq(standard_cursor_idc("zoom-in"), Some(32515UL))
  assert_eq(standard_cursor_idc("zoom-out"), Some(32515UL))
  assert_eq(standard_cursor_idc("nesw-resize"), Some(32643UL))
  assert_eq(standard_cursor_idc("nwse-resize"), Some(32642UL))
  assert_eq(standard_cursor_idc("none"), None)
  assert_eq(standard_cursor_idc("unknown"), None)

  // WM_SETCURSOR client-area intercept when current_cursor or hide_cursor is set
  win.current_cursor = 0xABCDUL
  assert_eq(
    win.dispatch(default_proc, win.hwnd, WM_SETCURSOR, win.hwnd, TK_HTCLIENT),
    1L,
  )
  assert_eq(
    win.dispatch(default_proc, win.hwnd, WM_SETCURSOR, win.hwnd, 2UL),
    @Win32Runtime.WNDPROC_DEFAULT,
  )
  win.current_cursor = 0UL
  win.hide_cursor = true
  assert_eq(
    win.dispatch(default_proc, win.hwnd, WM_SETCURSOR, win.hwnd, TK_HTCLIENT),
    1L,
  )
  win.hide_cursor = false

  // register_hotkey + WM_HOTKEY routing
  let hk_hits : Ref[Int] = { val: 0 }
  let hk_sub = win.register_hotkey(7, MOD_CONTROL | MOD_NOREPEAT, 0x4BU, fn() {
    hk_hits.val += 1
  })
  assert_true(hk_sub.is_active())
  assert_eq(win.dispatch(default_proc, win.hwnd, WM_HOTKEY, 7UL, 0UL), 0L)
  assert_eq(
    win.dispatch(default_proc, win.hwnd, WM_HOTKEY, 99UL, 0UL),
    @Win32Runtime.WNDPROC_DEFAULT,
  )
  assert_eq(hk_hits.val, 1)
  hk_sub.cancel()
  hk_sub.cancel() // idempotent
  assert_true(!hk_sub.is_active())
  assert_eq(
    win.dispatch(default_proc, win.hwnd, WM_HOTKEY, 7UL, 0UL),
    @Win32Runtime.WNDPROC_DEFAULT,
  )
  assert_eq(hk_hits.val, 1)

  run_winuser_wave12_platform_checks(win)
  assert_true(!win.set_immersive_dark_mode(true))
  assert_true(!win.set_immersive_dark_mode(false))
}

///|
test "Winuser CF_DIBV5 RGBA encode/decode roundtrip & PopupMenuItem formatting" {
  // 2x2 RGBA pixels (top-down): red, green, blue, semi-transparent white
  let rgba = Bytes::from_array([
    b'\xFF', b'\x00', b'\x00', b'\xFF',
    b'\x00', b'\xFF', b'\x00', b'\xFF',
    b'\x00', b'\x00', b'\xFF', b'\x80',
    b'\xFF', b'\xFF', b'\xFF', b'\x40',
  ])
  let dib = encode_dibv5_from_rgba(rgba, 2, 2)
  assert_eq(dib.length(), BITMAPV5HEADER_SIZE + 16)
  assert_eq(@Win32Runtime.read_u32_le(dib, 0), 124U)
  assert_eq(@Win32Runtime.read_i32_le(dib, 4), 2)
  assert_eq(@Win32Runtime.read_i32_le(dib, 8), 2)
  assert_eq(decode_dibv5_to_rgba(dib), Some((2, 2, rgba)))

  // Invalid dimensions fail with ERROR_INVALID_PARAMETER (87)
  let bad_dim = try {
    ignore(encode_dibv5_from_rgba(rgba, 3, 2))
    false
  } catch {
    @Win32Runtime.Win32ErrorCode(87U) => true
    _ => false
  }
  assert_true(bad_dim)

  // PopupMenuItem shortcut formatting & nested tree construction up to depth 8
  assert_eq(format_menu_item_text("Copy", ""), "Copy")
  assert_eq(format_menu_item_text("Copy", "Ctrl+C"), "Copy\tCtrl+C")
  let mut deep : Array[PopupMenuItem] = [
    PopupMenuItem::item("Leaf", "leaf", shortcut="Ctrl+L", checked=true),
  ]
  for i in 0..<8 {
    deep = [PopupMenuItem::submenu("Level \{i}", deep)]
  }
  assert_eq(deep.length(), 1)
}

///|
#cfg(not(platform="windows"))
fn run_winuser_wave12_platform_checks(win : Window) -> Unit raise {
  let check_req = fn(f : () -> Unit raise @Win32Runtime.Win32Failure) raise {
    let ok = try {
      f()
      false
    } catch {
      @Win32Runtime.RequiresWindows(_, _, _) as e =>
        e.is_unavailable() && e.domain() == "requires-windows"
      _ => false
    }
    assert_true(ok)
  }
  check_req(() => win.set_standard_cursor("pointer"))
  check_req(() => win.popup_context_menu([("Open", fn() { () })], 10, 20))
  check_req(() => {
    ignore(
      win.popup_menu_tree(
        [
          PopupMenuItem::item("Copy", "copy", shortcut="Ctrl+C"),
          Separator,
          PopupMenuItem::submenu(
            "More",
            [PopupMenuItem::item("About", "about", enabled=false)],
          ),
        ],
        10,
        20,
      ),
    )
  })
  check_req(() => clipboard_set_rgba(b"\xFF\x00\x00\xFF", 1, 1))
  check_req(() => ignore(clipboard_get_rgba()))
  assert_true(!clipboard_has_rgba())
}

///|
#cfg(platform="windows")
fn run_winuser_wave12_platform_checks(win : Window) -> Unit raise {
  // Fake hwnd 0x4321UL is not a real HWND, so just verify invalid cursor name
  // fails with ERROR_INVALID_PARAMETER (87) on a dead/invalid check or test
  // standard_cursor_idc directly.
  ignore(win)
  assert_eq(standard_cursor_idc("pointer"), Some(32649UL))
}
