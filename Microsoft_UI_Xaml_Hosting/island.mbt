///|
extern "C" fn c_xaml_source_initialize(
  src_raw : UInt64,
  parent_hwnd : UInt64,
) -> Int32 = "win32_winui3_xaml_source_initialize"

///|
#borrow(out_buf)
extern "C" fn c_xaml_source_site_bridge(
  src_raw : UInt64,
  out_buf : FixedArray[Byte],
) -> Int32 = "win32_winui3_xaml_source_site_bridge"

///|
/// Activate a new `Microsoft.UI.Xaml.Hosting.DesktopWindowXamlSource`.
pub fn desktop_window_xaml_source_new() -> IDesktopWindowXamlSource raise @Win32Runtime.Win32Failure {
  let raw = @Roapi.ro_activate_instance(DESKTOP_WINDOW_XAML_SOURCE_CLASS)
  IDesktopWindowXamlSource::query(raw)
}

///|
/// Attach this `DesktopWindowXamlSource` island to an existing Win32 parent `HWND`.
pub fn IDesktopWindowXamlSource::initialize(
  self : IDesktopWindowXamlSource,
  parent_hwnd : UInt64,
) -> Unit raise @Win32Runtime.Win32Failure {
  defer @Win32Runtime.keep_alive_com(self.as_com())
  let hr = c_xaml_source_initialize(self.as_com().raw(), parent_hwnd)
  @Win32Runtime.check_hresult(hr)
}

///|
/// Return the `IDesktopSiteBridge` controlling the island's bounds and visibility
/// inside its parent Win32 `HWND`.
pub fn IDesktopWindowXamlSource::site_bridge(
  self : IDesktopWindowXamlSource,
) -> @Microsoft_UI_Content.IDesktopSiteBridge raise @Win32Runtime.Win32Failure {
  defer @Win32Runtime.keep_alive_com(self.as_com())
  let out = FixedArray::make(8, b'\x00')
  let hr = c_xaml_source_site_bridge(self.as_com().raw(), out)
  @Win32Runtime.check_hresult(hr)
  let raw = @Win32Runtime.read_u64_le_fixed(out, 0)
  match @Win32Runtime.ComPtr::from_raw(raw) {
    Some(ptr) => @Microsoft_UI_Content.IDesktopSiteBridge::query(ptr)
    None => @Win32Runtime.raise_hresult(-2147467261)
  }
}

///|
/// Initialize the Windows App Runtime dynamic dependency, current-thread
/// `DispatcherQueueController`, and `WindowsXamlManager` so Win32 `HWND`s can
/// host `DesktopWindowXamlSource` islands alongside Direct2D 1.1 rendering.
pub fn init_xaml_islands() -> (
  @Win32Runtime.WinAppRuntimeDep,
  @Microsoft_UI_Dispatching.IDispatcherQueueController,
  IWindowsXamlManager,
) raise @Win32Runtime.Win32Failure {
  @Roapi.ro_init_sta()
  let dep = @Win32Runtime.WinAppRuntimeDep::attach_default()
  let dqc = @Microsoft_UI_Dispatching.dispatcher_queue_controller_statics().create_on_current_thread()
  @Microsoft_UI_Xaml.ensure_island_application() catch {
    _ => ()
  }
  let mgr = windows_xaml_manager_statics().initialize_for_current_thread()
  @Microsoft_UI_Xaml.merge_island_resources()
  (dep, dqc, mgr)
}
