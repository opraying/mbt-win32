///|
/// - **Overlay**: builder-values
///
/// Ergonomic DWM window chrome helpers (dark title bar, system backdrop,
/// rounded corners, and client-area frame extension).

///|
/// System backdrop type (`DWM_SYSTEMBACKDROP_TYPE`): automatic default.
pub const DWMSBT_AUTO : Int32 = 0

///|
/// System backdrop type (`DWM_SYSTEMBACKDROP_TYPE`): no backdrop.
pub const DWMSBT_NONE : Int32 = 1

///|
/// System backdrop type (`DWM_SYSTEMBACKDROP_TYPE`): Mica (`MainWindow`).
pub const DWMSBT_MAINWINDOW : Int32 = 2

///|
/// System backdrop type (`DWM_SYSTEMBACKDROP_TYPE`): Desktop Acrylic (`TransientWindow`).
pub const DWMSBT_TRANSIENTWINDOW : Int32 = 3

///|
/// System backdrop type (`DWM_SYSTEMBACKDROP_TYPE`): Mica Alt (`TabbedWindow`).
pub const DWMSBT_TABBEDWINDOW : Int32 = 4

///|
/// Window corner preference (`DWM_WINDOW_CORNER_PREFERENCE`): system default.
pub const DWMWCP_DEFAULT : Int32 = 0

///|
/// Window corner preference (`DWM_WINDOW_CORNER_PREFERENCE`): never round corners.
pub const DWMWCP_DONOTROUND : Int32 = 1

///|
/// Window corner preference (`DWM_WINDOW_CORNER_PREFERENCE`): standard rounded corners.
pub const DWMWCP_ROUND : Int32 = 2

///|
/// Window corner preference (`DWM_WINDOW_CORNER_PREFERENCE`): small-radius rounded corners.
pub const DWMWCP_ROUNDSMALL : Int32 = 3

///|
#cfg(platform="windows")
fn set_dword_window_attribute(
  hwnd : UInt64,
  attr : Int32,
  value : Int32,
) -> Bool {
  if hwnd == 0UL {
    return false
  }
  let arr = FixedArray::make(4, b'\x00')
  @Win32Runtime.write_i32_le(arr, 0, value)
  let hr = dwm_set_window_attribute(
    hwnd,
    attr.reinterpret_as_uint(),
    @Win32Runtime.fixed_bytes_ptr(arr),
    4U,
  )
  @Win32Runtime.keep_alive_fixed(arr)
  @Win32Runtime.hresult_ok(hr)
}

///|
/// Enable or disable DWM immersive dark mode (`DWMWA_USE_IMMERSIVE_DARK_MODE`)
/// on the given `HWND`. Tries attribute `20` (Win10 20H1+/Win11) and falls back
/// to `19` (Win10 1809..1909). Returns `false` if `hwnd` is null, the call
/// fails, or off Windows.
#cfg(platform="windows")
pub fn set_immersive_dark_mode(hwnd : UInt64, enabled : Bool) -> Bool {
  let v = if enabled { 1 } else { 0 }
  if set_dword_window_attribute(hwnd, DWMWA_USE_IMMERSIVE_DARK_MODE, v) {
    return true
  }
  set_dword_window_attribute(hwnd, 19, v)
}

///|
/// Enable or disable DWM immersive dark mode (`DWMWA_USE_IMMERSIVE_DARK_MODE`).
#cfg(not(platform="windows"))
pub fn set_immersive_dark_mode(hwnd : UInt64, enabled : Bool) -> Bool {
  ignore(hwnd)
  ignore(enabled)
  false
}

///|
/// Set the DWM system backdrop (`DWMWA_SYSTEMBACKDROP_TYPE`) on `hwnd`
/// using one of `DWMSBT_*` (`DWMSBT_AUTO`, `DWMSBT_NONE`, `DWMSBT_MAINWINDOW`,
/// `DWMSBT_TRANSIENTWINDOW`, `DWMSBT_TABBEDWINDOW`). Returns `false` on older
/// Windows builds, null `hwnd`, error, or off Windows.
#cfg(platform="windows")
pub fn set_system_backdrop(hwnd : UInt64, backdrop_type : Int32) -> Bool {
  set_dword_window_attribute(hwnd, DWMWA_SYSTEMBACKDROP_TYPE, backdrop_type)
}

///|
/// Set the DWM system backdrop (`DWMWA_SYSTEMBACKDROP_TYPE`).
#cfg(not(platform="windows"))
pub fn set_system_backdrop(hwnd : UInt64, backdrop_type : Int32) -> Bool {
  ignore(hwnd)
  ignore(backdrop_type)
  false
}

///|
/// Set the DWM window corner preference (`DWMWA_WINDOW_CORNER_PREFERENCE`) on
/// `hwnd` using one of `DWMWCP_*` (`DWMWCP_DEFAULT`, `DWMWCP_DONOTROUND`,
/// `DWMWCP_ROUND`, `DWMWCP_ROUNDSMALL`). Returns `false` on older Windows builds,
/// null `hwnd`, error, or off Windows.
#cfg(platform="windows")
pub fn set_window_corner_preference(hwnd : UInt64, preference : Int32) -> Bool {
  set_dword_window_attribute(hwnd, DWMWA_WINDOW_CORNER_PREFERENCE, preference)
}

///|
/// Set the DWM window corner preference (`DWMWA_WINDOW_CORNER_PREFERENCE`).
#cfg(not(platform="windows"))
pub fn set_window_corner_preference(hwnd : UInt64, preference : Int32) -> Bool {
  ignore(hwnd)
  ignore(preference)
  false
}

///|
/// Extend the DWM window frame into the client area using explicit margin
/// insets (`DwmExtendFrameIntoClientArea` with a 16-byte `MARGINS` struct).
/// Pass `-1` for all four edges for a full-window sheet-of-glass effect.
/// Returns `false` if `hwnd` is null, the call fails, or off Windows.
#cfg(platform="windows")
pub fn extend_frame_into_client_area_margins(
  hwnd : UInt64,
  left : Int32,
  top : Int32,
  right : Int32,
  bottom : Int32,
) -> Bool {
  if hwnd == 0UL {
    return false
  }
  let margins : MARGINS = {
    cx_left_width: left,
    cx_right_width: right,
    cy_top_height: top,
    cy_bottom_height: bottom,
  }
  let hr = dwm_extend_frame_into_client_area(hwnd, margins.to_bytes())
  @Win32Runtime.hresult_ok(hr)
}

///|
/// Extend the DWM window frame into the client area using explicit margin insets.
#cfg(not(platform="windows"))
pub fn extend_frame_into_client_area_margins(
  hwnd : UInt64,
  left : Int32,
  top : Int32,
  right : Int32,
  bottom : Int32,
) -> Bool {
  ignore(hwnd)
  ignore(left)
  ignore(top)
  ignore(right)
  ignore(bottom)
  false
}
