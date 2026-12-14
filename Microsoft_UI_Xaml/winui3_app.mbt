///|
/// Pure-code WinUI 3 desktop application bootstrap and ergonomics overlay.
///
/// Handles the unpackaged WinUI 3 lifecycle in one call:
/// `RoInitialize(STA)` -> `WinAppRuntime::ensure()` (packaged, self-contained or
/// installed runtime) ->
/// `Application::Start` with COM-aggregated `IApplicationOverrides::OnLaunched`
/// and `XamlControlsXamlMetaDataProvider` -> automatic `XamlControlsResources`
/// merge (Windows 11 Fluent 2 control templates) -> MoonBit `on_launched` callback.

///|
extern "C" fn c_winui3_ensure_island_app() -> Int32 = "win32_winui3_ensure_island_app"

///|
extern "C" fn c_winui3_merge_island_resources() -> Unit = "win32_winui3_merge_island_resources"

///|
extern "C" fn c_winui3_run_app(
  on_launched : FuncRef[(UInt64) -> Unit],
) -> Int32 = "win32_winui3_run_app"

///|
extern "C" fn c_winui3_window_hwnd(win_raw : UInt64) -> UInt64 = "win32_winui3_window_hwnd"

///|
extern "C" fn c_winui3_ivector_append(
  vec_raw : UInt64,
  item_raw : UInt64,
) -> Int32 = "win32_winui3_ivector_append"

///|
extern "C" fn c_winui3_ivector_insert_at(
  vec_raw : UInt64,
  index : UInt32,
  item_raw : UInt64,
) -> Int32 = "win32_winui3_ivector_insert_at"

///|
extern "C" fn c_winui3_ivector_remove_at(
  vec_raw : UInt64,
  index : UInt32,
) -> Int32 = "win32_winui3_ivector_remove_at"

///|
#borrow(out_idx, out_found)
extern "C" fn c_winui3_ivector_index_of(
  vec_raw : UInt64,
  item_raw : UInt64,
  out_idx : FixedArray[UInt32],
  out_found : FixedArray[Byte],
) -> Int32 = "win32_winui3_ivector_index_of"

///|
extern "C" fn c_winui3_ivector_clear(vec_raw : UInt64) -> Int32 = "win32_winui3_ivector_clear"

///|
let active_on_launched : Ref[((IApplication) -> Unit)?] = { val: None, }

///|
let active_runtime_mode : Ref[@Win32Runtime.WinAppRuntimeMode?] = { val: None, }

///|
/// Where the running application's Windows App Runtime comes from (set by
/// `run_application` before `on_launched`; `None` outside it).
pub fn runtime_mode() -> @Win32Runtime.WinAppRuntimeMode? {
  active_runtime_mode.val
}

///|
fn dispatch_on_launched(app_raw : UInt64) -> Unit {
  match active_on_launched.val {
    Some(cb) =>
      match @Win32Runtime.ComPtr::from_raw(app_raw) {
        Some(ptr) => cb(IApplication::from_com(ptr))
        None => ()
      }
    None => ()
  }
}

///|
/// Create the COM-aggregated WinUI 3 `Application` (with
/// `XamlControlsXamlMetaDataProvider`) required for WinUI 3 XAML Islands
/// (`DesktopWindowXamlSource`) to render Fluent 2 templates inside a Win32 `HWND`.
pub fn ensure_island_application() -> Unit raise @Win32Runtime.Win32Failure {
  let hr = c_winui3_ensure_island_app()
  if hr < 0 {
    @Win32Runtime.raise_hresult(hr)
  }
}

///|
/// Merge `XamlControlsResources` into the active XAML Island `Application`
/// resource dictionary so all Fluent 2 control templates resolve.
pub fn merge_island_resources() -> Unit {
  c_winui3_merge_island_resources()
}

///|
/// Start a pure-code unpackaged WinUI 3 `Application` on the current thread
/// with Fluent 2 (`XamlControlsResources`) pre-merged.
///
/// Raises `Win32Failure::RequiresWindows` on non-Windows hosts. Unless
/// `prompt_install` is false, a machine without a usable Windows App Runtime
/// asks the user to install it (see `WinAppRuntime::ensure`). Sets up the
/// console first (`Win32Runtime::prepare_gui_console`). The WinRT apartment
/// is not torn down on return: `RoUninitialize` would unload the XAML DLLs
/// out of order and crash the process on its way out.
pub fn run_application(
  on_launched : (IApplication) -> Unit,
  prompt_install~ : Bool = true,
) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.prepare_gui_console()
  @Roapi.ro_init_sta()
  let runtime = @Win32Runtime.WinAppRuntime::ensure(prompt_install~)
  active_runtime_mode.val = Some(runtime.mode())
  active_on_launched.val = Some(on_launched)
  let hr = c_winui3_run_app(fn(app_raw) { dispatch_on_launched(app_raw) })
  active_on_launched.val = None
  active_runtime_mode.val = None
  runtime.close()
  // No RoUninitialize: it frees Microsoft.UI.Xaml.dll before
  // Microsoft.UI.Xaml.Controls.dll, whose static type metadata then releases
  // objects whose code is gone (access violation at exit).
  if hr < 0 {
    @Win32Runtime.raise_hresult(hr)
  }
}

///|
/// Return the underlying Win32 `HWND` for a WinUI 3 `IWindow` via
/// `IWindowNative::get_WindowHandle` (`0UL` on non-Windows or if unavailable).
pub fn IWindow::hwnd(self : IWindow) -> UInt64 {
  c_winui3_window_hwnd(self.as_com().raw())
}

///|
/// Append an element (`IUIElement`, `IResourceDictionary`, etc.) to a WinRT
/// `IVector<T>` collection (`Panel.Children`, `MergedDictionaries`, ...).
pub fn ivector_append(
  vec : @Win32Runtime.ComPtr,
  item : @Win32Runtime.ComPtr,
) -> Unit raise @Win32Runtime.Win32Failure {
  defer @Win32Runtime.keep_alive_com(vec)
  defer @Win32Runtime.keep_alive_com(item)
  let hr = c_winui3_ivector_append(vec.raw(), item.raw())
  if hr < 0 {
    @Win32Runtime.raise_hresult(hr)
  }
}

///|
/// Insert an element at `index` in a WinRT `IVector<T>` collection.
pub fn ivector_insert_at(
  vec : @Win32Runtime.ComPtr,
  index : UInt32,
  item : @Win32Runtime.ComPtr,
) -> Unit raise @Win32Runtime.Win32Failure {
  defer @Win32Runtime.keep_alive_com(vec)
  defer @Win32Runtime.keep_alive_com(item)
  let hr = c_winui3_ivector_insert_at(vec.raw(), index, item.raw())
  if hr < 0 {
    @Win32Runtime.raise_hresult(hr)
  }
}

///|
/// Remove the element at `index` in a WinRT `IVector<T>` collection.
pub fn ivector_remove_at(
  vec : @Win32Runtime.ComPtr,
  index : UInt32,
) -> Unit raise @Win32Runtime.Win32Failure {
  defer @Win32Runtime.keep_alive_com(vec)
  let hr = c_winui3_ivector_remove_at(vec.raw(), index)
  if hr < 0 {
    @Win32Runtime.raise_hresult(hr)
  }
}

///|
/// Find the index of `item` in a WinRT `IVector<T>` collection (`None` if absent).
pub fn ivector_index_of(
  vec : @Win32Runtime.ComPtr,
  item : @Win32Runtime.ComPtr,
) -> UInt32? raise @Win32Runtime.Win32Failure {
  defer @Win32Runtime.keep_alive_com(vec)
  defer @Win32Runtime.keep_alive_com(item)
  let out_idx : FixedArray[UInt32] = [0U]
  let out_found : FixedArray[Byte] = [b'\x00']
  let hr = c_winui3_ivector_index_of(vec.raw(), item.raw(), out_idx, out_found)
  if hr < 0 {
    @Win32Runtime.raise_hresult(hr)
  }
  if out_found[0] != b'\x00' {
    Some(out_idx[0])
  } else {
    None
  }
}

///|
/// Clear all elements from a WinRT `IVector<T>` collection.
pub fn ivector_clear(
  vec : @Win32Runtime.ComPtr,
) -> Unit raise @Win32Runtime.Win32Failure {
  defer @Win32Runtime.keep_alive_com(vec)
  let hr = c_winui3_ivector_clear(vec.raw())
  if hr < 0 {
    @Win32Runtime.raise_hresult(hr)
  }
}
