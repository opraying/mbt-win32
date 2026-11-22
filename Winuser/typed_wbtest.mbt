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
}
