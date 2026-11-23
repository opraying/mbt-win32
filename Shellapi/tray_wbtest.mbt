///|
test "Shellapi Wave 21 NOTIFYICONDATAW encoder and TrayEvent decoder" {
  let hwnd = 0x1122334455667788UL
  let hicon = 0xAABBCCDDEEFF0011UL
  let long_tip = String::make(160, 'A')
  let data = encode_notify_icon_data_w(
    hwnd,
    7U,
    NIF_MESSAGE | NIF_ICON | NIF_TIP | NIF_INFO | NIF_SHOWTIP,
    callback_message=0x8001U,
    icon=hicon,
    tooltip=long_tip,
    info="Body 提示",
    info_title="Title",
    info_flags=NIIF_WARNING,
    version=NOTIFYICON_VERSION_4,
  )
  assert_eq(data.length(), SIZEOF_NOTIFYICONDATAW)
  assert_eq(
    @Win32Runtime.read_u32_le(data, OFF_NOTIFYICONDATAW_cbSize),
    SIZEOF_NOTIFYICONDATAW.reinterpret_as_uint(),
  )
  assert_eq(@Win32Runtime.read_u64_le(data, OFF_NOTIFYICONDATAW_hWnd), hwnd)
  assert_eq(@Win32Runtime.read_u32_le(data, OFF_NOTIFYICONDATAW_uID), 7U)
  assert_eq(
    @Win32Runtime.read_u32_le(data, OFF_NOTIFYICONDATAW_uFlags),
    NIF_MESSAGE | NIF_ICON | NIF_TIP | NIF_INFO | NIF_SHOWTIP,
  )
  assert_eq(
    @Win32Runtime.read_u32_le(data, OFF_NOTIFYICONDATAW_uCallbackMessage),
    0x8001U,
  )
  assert_eq(@Win32Runtime.read_u64_le(data, OFF_NOTIFYICONDATAW_hIcon), hicon)
  assert_eq(
    @Win32Runtime.read_u32_le(data, OFF_NOTIFYICONDATAW_dwInfoFlags),
    NIIF_WARNING,
  )
  assert_eq(
    @Win32Runtime.read_u32_le(data, OFF_NOTIFYICONDATAW_uVersion),
    NOTIFYICON_VERSION_4,
  )
  // szTip truncated cleanly to 127 UTF-16 code units + NUL at index 127
  assert_eq(
    @Win32Runtime.read_u16_le(data, OFF_NOTIFYICONDATAW_szTip + 126 * 2),
    (65).to_uint16(),
  )
  assert_eq(
    @Win32Runtime.read_u16_le(data, OFF_NOTIFYICONDATAW_szTip + 127 * 2),
    (0).to_uint16(),
  )

  // Legacy callback decoding
  assert_eq(
    decode_tray_callback(7UL, TRAY_WM_LBUTTONUP.to_uint64()),
    LeftClick(id=7U, x=0, y=0),
  )
  assert_eq(
    decode_tray_callback(7UL, TRAY_WM_LBUTTONDBLCLK.to_uint64()),
    LeftDoubleClick(id=7U, x=0, y=0),
  )
  assert_eq(
    decode_tray_callback(7UL, TRAY_WM_RBUTTONUP.to_uint64()),
    RightClick(id=7U, x=0, y=0),
  )
  assert_eq(
    decode_tray_callback(7UL, NIN_BALLOONUSERCLICK.to_uint64()),
    BalloonClick(id=7U),
  )

  // NOTIFYICON_VERSION_4 callback decoding with negative secondary-monitor coordinates
  let neg_x = (-120 & 0xFFFF).to_uint64()
  let pos_y = (340 & 0xFFFF).to_uint64()
  let wp_v4 = neg_x | (pos_y << 16)
  let lp_v4 = TRAY_WM_CONTEXTMENU.to_uint64() | (9UL << 16)
  assert_eq(
    decode_tray_callback(wp_v4, lp_v4, version4=true),
    ContextMenu(id=9U, x=-120, y=340),
  )
  let lp_sel = NIN_SELECT.to_uint64() | (3UL << 16)
  assert_eq(
    decode_tray_callback(100UL | (200UL << 16), lp_sel, version4=true),
    Select(id=3U, x=100, y=200),
  )

  let items : Array[TrayMenuItem] = [
    TrayMenuItem::action(1U, "Open", checked=true),
    Separator,
    TrayMenuItem::action(2U, "Quit", enabled=false),
  ]
  assert_eq(items.length(), 3)
  check_shell_tray_platform()
}

///|
#cfg(not(platform="windows"))
fn check_shell_tray_platform() -> Unit raise {
  let req_icon = try {
    ignore(load_system_icon())
    false
  } catch {
    @Win32Runtime.RequiresWindows(_, _, _) => true
    _ => false
  }
  assert_true(req_icon)
  let req_add = try {
    ignore(TrayIcon::add(0x10UL, 1U, tooltip="Demo"))
    false
  } catch {
    @Win32Runtime.RequiresWindows(_, _, _) => true
    _ => false
  }
  assert_true(req_add)
  let req_pop = try {
    ignore(show_tray_popup_menu(0x10UL, 0x20UL))
    false
  } catch {
    @Win32Runtime.RequiresWindows(_, _, _) => true
    _ => false
  }
  assert_true(req_pop)
  assert_true(!destroy_icon_handle(0UL))
}

///|
#cfg(platform="windows")
fn check_shell_tray_platform() -> Unit raise {
  let icon = load_system_icon(resource_id=IDI_APPLICATION)
  assert_true(icon != 0UL)
  let hmenu = win32_shell_create_popup_menu_ffi()
  assert_true(hmenu != 0UL)
  let label = @Win32Runtime.to_wide_cstr("Show Window")
  assert_eq(
    win32_shell_append_menu_w_ffi(hmenu, TRAY_MF_STRING, 101UL, label),
    1,
  )
  @Win32Runtime.keep_alive(label)
  assert_eq(
    win32_shell_append_menu_w_ffi(
      hmenu,
      TRAY_MF_SEPARATOR,
      0UL,
      Bytes::make(2, b'\x00'),
    ),
    1,
  )
  assert_eq(win32_shell_destroy_menu_ffi(hmenu), 1)
  assert_true(!destroy_icon_handle(0UL))
}
