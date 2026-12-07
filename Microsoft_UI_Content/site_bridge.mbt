///|
extern "C" fn c_site_bridge_move_and_resize(
  bridge_raw : UInt64,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
) -> Int32 = "win32_winui3_site_bridge_move_and_resize"

///|
/// Position and resize the `IDesktopSiteBridge` in parent client coordinates
/// (physical pixels).
pub fn IDesktopSiteBridge::move_and_resize(
  self : IDesktopSiteBridge,
  x : Int32,
  y : Int32,
  width : Int32,
  height : Int32,
) -> Unit raise @Win32Runtime.Win32Failure {
  defer @Win32Runtime.keep_alive_com(self.as_com())
  let hr = c_site_bridge_move_and_resize(
    self.as_com().raw(),
    x,
    y,
    width,
    height,
  )
  @Win32Runtime.check_hresult(hr)
}
