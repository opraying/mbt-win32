///|
test "Dwmapi window chrome constants and MARGINS layout" {
  assert_eq(DWMSBT_AUTO, 0)
  assert_eq(DWMSBT_NONE, 1)
  assert_eq(DWMSBT_MAINWINDOW, 2)
  assert_eq(DWMSBT_TRANSIENTWINDOW, 3)
  assert_eq(DWMSBT_TABBEDWINDOW, 4)

  assert_eq(DWMWCP_DEFAULT, 0)
  assert_eq(DWMWCP_DONOTROUND, 1)
  assert_eq(DWMWCP_ROUND, 2)
  assert_eq(DWMWCP_ROUNDSMALL, 3)

  assert_eq(DWMWA_USE_IMMERSIVE_DARK_MODE, 20)
  assert_eq(DWMWA_WINDOW_CORNER_PREFERENCE, 33)
  assert_eq(DWMWA_SYSTEMBACKDROP_TYPE, 38)

  let m : MARGINS = {
    cx_left_width: 4,
    cx_right_width: 8,
    cy_top_height: 12,
    cy_bottom_height: 16,
  }
  let raw = m.to_bytes()
  assert_eq(raw.length(), SIZEOF_MARGINS)
  assert_eq(raw.length(), 16)
  assert_eq(@Win32Runtime.read_i32_le(raw, OFF_MARGINS_cxLeftWidth), 4)
  assert_eq(@Win32Runtime.read_i32_le(raw, OFF_MARGINS_cxRightWidth), 8)
  assert_eq(@Win32Runtime.read_i32_le(raw, OFF_MARGINS_cyTopHeight), 12)
  assert_eq(@Win32Runtime.read_i32_le(raw, OFF_MARGINS_cyBottomHeight), 16)

  let glass : MARGINS = {
    cx_left_width: -1,
    cx_right_width: -1,
    cy_top_height: -1,
    cy_bottom_height: -1,
  }
  let graw = glass.to_bytes()
  assert_eq(@Win32Runtime.read_i32_le(graw, 0), -1)
  assert_eq(@Win32Runtime.read_i32_le(graw, 4), -1)
  assert_eq(@Win32Runtime.read_i32_le(graw, 8), -1)
  assert_eq(@Win32Runtime.read_i32_le(graw, 12), -1)
}

///|
test "Dwmapi window chrome helpers return false for null HWND" {
  assert_true(!set_immersive_dark_mode(0UL, true))
  assert_true(!set_immersive_dark_mode(0UL, false))
  assert_true(!set_system_backdrop(0UL, DWMSBT_MAINWINDOW))
  assert_true(!set_window_corner_preference(0UL, DWMWCP_ROUND))
  assert_true(!extend_frame_into_client_area_margins(0UL, -1, -1, -1, -1))
}
