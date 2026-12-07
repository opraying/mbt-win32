///|
test "WinUI 3 core IIDs and ivector_append null guard" {
  // Verify generated WinUI 3 IIDs are non-zero and distinct.
  let app_iid = IApplication::iid()
  let win_iid = IWindow::iid()
  let ovr_iid = IApplicationOverrides::iid()
  assert_true(app_iid != win_iid)
  assert_true(app_iid != ovr_iid)
  assert_true(win_iid != ovr_iid)

  // Verify c_winui3_window_hwnd safely returns 0 on null handle.
  assert_eq(c_winui3_window_hwnd(0UL), 0UL)

  // Verify c_winui3_ivector_append safely rejects null pointers with error HRESULT.
  assert_true(c_winui3_ivector_append(0UL, 0UL) < 0)
}
