///|
/// - **Overlay**: c-procedural
///
/// Window host helpers (dynamically resolved without adding static .lib deps).
#cfg(platform="windows")
extern "C" fn win32_winuser_set_immersive_dark_mode_ffi(
  hwnd : UInt64,
  enabled : Int32,
) -> Int32 = "win32_winuser_set_immersive_dark_mode"

///|
/// Enable or disable DWM immersive dark mode (`DWMWA_USE_IMMERSIVE_DARK_MODE`)
/// on this window's title bar via dynamically loaded `dwmapi.dll`
/// (`DwmSetWindowAttribute` attribute `20`, falling back to `19` on older
/// Windows 10 builds). Returns `false` if the window is closed, `dwmapi.dll`
/// is unavailable, the call fails, or on non-Windows hosts.
#cfg(platform="windows")
pub fn Window::set_immersive_dark_mode(self : Window, enabled : Bool) -> Bool {
  if !self.alive || self.hwnd == 0UL {
    return false
  }
  win32_winuser_set_immersive_dark_mode_ffi(
    self.hwnd,
    if enabled {
      1
    } else {
      0
    },
  ) !=
  0
}

///|
#cfg(not(platform="windows"))
pub fn Window::set_immersive_dark_mode(self : Window, enabled : Bool) -> Bool {
  ignore(self)
  ignore(enabled)
  false
}
