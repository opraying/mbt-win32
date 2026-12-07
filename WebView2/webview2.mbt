///|
/// - **Overlay**: higher-order
///
/// Lazy-loaded Microsoft Edge WebView2 (`EmbeddedBrowserWebView.dll` /
/// `WebView2Loader.dll`) bindings and typed COM wrappers.
/// Zero static `.lib` link flags required; discovers the Evergreen runtime
/// from the registry (`HKLM\SOFTWARE\WOW6432Node\Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}`
/// and `HKCU` fallback) or `WEBVIEW2_BROWSER_EXECUTABLE_FOLDER`.

// ---------------------------------------------------------------------------
// Constants & IIDs (verified against WebView2.idl / WebView2.h)
// ---------------------------------------------------------------------------

///|
/// Evergreen WebView2 Runtime EdgeUpdate client GUID.
pub const WEBVIEW2_CLIENT_GUID : String = "{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}"

///|
pub const COREWEBVIEW2_MOVE_FOCUS_REASON_PROGRAMMATIC : Int32 = 0

///|
pub const COREWEBVIEW2_MOVE_FOCUS_REASON_NEXT : Int32 = 1

///|
pub const COREWEBVIEW2_MOVE_FOCUS_REASON_PREVIOUS : Int32 = 2

///|
pub const SIZEOF_WEBVIEW2_RECT : Int32 = 16

///|
fn parse_iid(s : String) -> @Win32Runtime.Guid {
  match @Win32Runtime.Guid::parse(s) {
    Some(g) => g
    None => abort("invalid WebView2 GUID literal: \{s}")
  }
}

///|
pub fn iid_icorewebview2_environment() -> @Win32Runtime.Guid {
  parse_iid("b96d755e-0319-4e92-a296-23436f46a1fc")
}

///|
pub fn iid_icorewebview2_controller() -> @Win32Runtime.Guid {
  parse_iid("4d00c0d1-9434-4eb6-8078-8697a560334f")
}

///|
pub fn iid_icorewebview2() -> @Win32Runtime.Guid {
  parse_iid("76eceacb-0462-4d94-ac83-423a6793775e")
}

///|
pub fn iid_icorewebview2_settings() -> @Win32Runtime.Guid {
  parse_iid("e562e4f0-d7fa-43ac-8d71-c05150499f00")
}

///|
pub fn iid_icorewebview2_web_message_received_event_args() -> @Win32Runtime.Guid {
  parse_iid("0f99a40c-e962-4207-9e92-e3d542eff849")
}

///|
pub fn iid_icorewebview2_navigation_starting_event_args() -> @Win32Runtime.Guid {
  parse_iid("5b495469-e119-438a-9b18-7604f25f2e49")
}

///|
pub fn iid_icorewebview2_create_environment_completed_handler() -> @Win32Runtime.Guid {
  parse_iid("4e8a3389-c9d8-4bd2-b6b5-124fee6cc14d")
}

///|
pub fn iid_icorewebview2_create_controller_completed_handler() -> @Win32Runtime.Guid {
  parse_iid("6c4819f3-c9b7-4260-8127-c9f5bde7f68c")
}

///|
pub fn iid_icorewebview2_execute_script_completed_handler() -> @Win32Runtime.Guid {
  parse_iid("49511172-cc67-4bca-9923-137112f4c4cc")
}

///|
pub fn iid_icorewebview2_add_script_completed_handler() -> @Win32Runtime.Guid {
  parse_iid("b99369f3-9b11-47b5-bc6f-8e7895fcea17")
}

///|
pub fn iid_icorewebview2_web_message_received_event_handler() -> @Win32Runtime.Guid {
  parse_iid("57213f19-00e6-49fa-8e07-898ea01ecbd2")
}

///|
pub fn iid_icorewebview2_navigation_starting_event_handler() -> @Win32Runtime.Guid {
  parse_iid("9adbe429-f36d-432b-9ddc-f8881fbd76e3")
}

///|
pub fn iid_icorewebview2_navigation_completed_event_handler() -> @Win32Runtime.Guid {
  parse_iid("d33a35bf-1c49-4f98-93ab-006e0533fe1c")
}

// ---------------------------------------------------------------------------
// Structs
// ---------------------------------------------------------------------------

///|
/// Win32 `RECT` (`left`, `top`, `right`, `bottom` in pixels).
#derive(Eq, Debug)
pub(all) struct WebView2Rect {
  left : Int32
  top : Int32
  right : Int32
  bottom : Int32
}

///|
pub extend WebView2Rect with Eq::{equal, not_equal}

///|
pub extend WebView2Rect with @debug.Debug::{to_repr}

///|
pub fn WebView2Rect::new(
  left : Int32,
  top : Int32,
  right : Int32,
  bottom : Int32,
) -> WebView2Rect {
  { left, top, right, bottom, }
}

///|
pub fn WebView2Rect::to_bytes(self : WebView2Rect) -> Bytes {
  let b = FixedArray::make(SIZEOF_WEBVIEW2_RECT, b'\x00')
  @Win32Runtime.write_i32_le(b, 0, self.left)
  @Win32Runtime.write_i32_le(b, 4, self.top)
  @Win32Runtime.write_i32_le(b, 8, self.right)
  @Win32Runtime.write_i32_le(b, 12, self.bottom)
  Bytes::from_array(b)
}

///|
pub fn WebView2Rect::from_bytes(b : Bytes, off~ : Int32 = 0) -> WebView2Rect? {
  if off < 0 || b.length() - off < SIZEOF_WEBVIEW2_RECT {
    return None
  }
  Some({
    left: @Win32Runtime.read_i32_le(b, off),
    top: @Win32Runtime.read_i32_le(b, off + 4),
    right: @Win32Runtime.read_i32_le(b, off + 8),
    bottom: @Win32Runtime.read_i32_le(b, off + 12),
  })
}

// ---------------------------------------------------------------------------
// C stub FFI
// ---------------------------------------------------------------------------

///|
extern "C" fn win32_wv2_discover_runtime_folder_ffi() -> String = "win32_wv2_discover_runtime_folder"

///|
extern "C" fn win32_wv2_is_available_ffi() -> Int32 = "win32_wv2_is_available"

///|
#borrow(browser_folder, user_data_folder)
extern "C" fn win32_wv2_create_environment_ffi(
  browser_folder : String,
  user_data_folder : String,
  handler_raw : UInt64,
) -> Int32 = "win32_wv2_create_environment"

///|
extern "C" fn win32_wv2_env_create_controller_ffi(
  env_raw : UInt64,
  parent_hwnd : UInt64,
  handler_raw : UInt64,
) -> Int32 = "win32_wv2_env_create_controller"

///|
extern "C" fn win32_wv2_controller_put_bounds_ffi(
  ctl_raw : UInt64,
  left : Int32,
  top : Int32,
  right : Int32,
  bottom : Int32,
) -> Int32 = "win32_wv2_controller_put_bounds"

///|
#borrow(out_rect16)
extern "C" fn win32_wv2_controller_get_bounds_ffi(
  ctl_raw : UInt64,
  out_rect16 : FixedArray[Byte],
) -> Int32 = "win32_wv2_controller_get_bounds"

///|
extern "C" fn win32_wv2_controller_put_zoom_factor_ffi(
  ctl_raw : UInt64,
  zoom : Double,
) -> Int32 = "win32_wv2_controller_put_zoom_factor"

///|
#borrow(out_f64_8)
extern "C" fn win32_wv2_controller_get_zoom_factor_ffi(
  ctl_raw : UInt64,
  out_f64_8 : FixedArray[Byte],
) -> Int32 = "win32_wv2_controller_get_zoom_factor"

///|
extern "C" fn win32_wv2_com_call0_ffi(obj_raw : UInt64, slot : Int32) -> Int32 = "win32_wv2_com_call0"

///|
extern "C" fn win32_wv2_com_put_i32_ffi(
  obj_raw : UInt64,
  slot : Int32,
  val : Int32,
) -> Int32 = "win32_wv2_com_put_i32"

///|
#borrow(out_i32_4)
extern "C" fn win32_wv2_com_get_i32_ffi(
  obj_raw : UInt64,
  slot : Int32,
  out_i32_4 : FixedArray[Byte],
) -> Int32 = "win32_wv2_com_get_i32"

///|
#borrow(out_u64_8)
extern "C" fn win32_wv2_com_get_u64_ffi(
  obj_raw : UInt64,
  slot : Int32,
  out_u64_8 : FixedArray[Byte],
) -> Int32 = "win32_wv2_com_get_u64"

///|
#borrow(out_ptr8)
extern "C" fn win32_wv2_com_get_ptr_ffi(
  obj_raw : UInt64,
  slot : Int32,
  out_ptr8 : FixedArray[Byte],
) -> Int32 = "win32_wv2_com_get_ptr"

///|
#borrow(s)
extern "C" fn win32_wv2_com_call_wstr_ffi(
  obj_raw : UInt64,
  slot : Int32,
  s : String,
) -> Int32 = "win32_wv2_com_call_wstr"

///|
#borrow(s)
extern "C" fn win32_wv2_com_call_wstr_handler_ffi(
  obj_raw : UInt64,
  slot : Int32,
  s : String,
  handler_raw : UInt64,
) -> Int32 = "win32_wv2_com_call_wstr_handler"

///|
#borrow(out_hr4)
extern "C" fn win32_wv2_com_get_wstr_ffi(
  obj_raw : UInt64,
  slot : Int32,
  out_hr4 : FixedArray[Byte],
) -> String = "win32_wv2_com_get_wstr"

///|
#borrow(out_tok8)
extern "C" fn win32_wv2_com_add_event_ffi(
  obj_raw : UInt64,
  slot : Int32,
  handler_raw : UInt64,
  out_tok8 : FixedArray[Byte],
) -> Int32 = "win32_wv2_com_add_event"

///|
extern "C" fn win32_wv2_com_remove_event_ffi(
  obj_raw : UInt64,
  slot : Int32,
  token : Int64,
) -> Int32 = "win32_wv2_com_remove_event"

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

///|
fn adopt_com_out(
  buf : FixedArray[Byte],
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  let raw = @Win32Runtime.read_u64_le_fixed(buf, 0)
  @Win32Runtime.keep_alive_fixed(buf)
  match @Win32Runtime.ComPtr::from_raw(raw) {
    Some(p) => p
    None => @Win32Runtime.raise_hresult(0x80004003U.reinterpret_as_int())
  }
}

///|
fn com_get_bool(
  com : @Win32Runtime.ComPtr,
  slot : Int32,
) -> Bool raise @Win32Runtime.Win32Failure {
  let buf = FixedArray::make(4, b'\x00')
  let hr = win32_wv2_com_get_i32_ffi(com.raw(), slot, buf)
  @Win32Runtime.keep_alive_com(com)
  let v = @Win32Runtime.read_i32_le_fixed(buf, 0)
  @Win32Runtime.keep_alive_fixed(buf)
  @Win32Runtime.check_hresult(hr)
  v != 0
}

///|
fn com_put_bool(
  com : @Win32Runtime.ComPtr,
  slot : Int32,
  val : Bool,
) -> Unit raise @Win32Runtime.Win32Failure {
  let hr = win32_wv2_com_put_i32_ffi(com.raw(), slot, if val { 1 } else { 0 })
  @Win32Runtime.keep_alive_com(com)
  @Win32Runtime.check_hresult(hr)
}

///|
fn com_get_wstr(
  com : @Win32Runtime.ComPtr,
  slot : Int32,
) -> String raise @Win32Runtime.Win32Failure {
  let hr_buf = FixedArray::make(4, b'\x00')
  let s = win32_wv2_com_get_wstr_ffi(com.raw(), slot, hr_buf)
  @Win32Runtime.keep_alive_com(com)
  let hr = @Win32Runtime.read_i32_le_fixed(hr_buf, 0)
  @Win32Runtime.keep_alive_fixed(hr_buf)
  @Win32Runtime.check_hresult(hr)
  s
}

///|
fn com_call0(
  com : @Win32Runtime.ComPtr,
  slot : Int32,
) -> Unit raise @Win32Runtime.Win32Failure {
  let hr = win32_wv2_com_call0_ffi(com.raw(), slot)
  @Win32Runtime.keep_alive_com(com)
  @Win32Runtime.check_hresult(hr)
}

///|
fn com_call_wstr(
  com : @Win32Runtime.ComPtr,
  slot : Int32,
  s : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  let hr = win32_wv2_com_call_wstr_ffi(com.raw(), slot, s)
  @Win32Runtime.keep_alive_com(com)
  @Win32Runtime.check_hresult(hr)
}

///|
fn com_get_ptr(
  com : @Win32Runtime.ComPtr,
  slot : Int32,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  let buf = FixedArray::make(8, b'\x00')
  let hr = win32_wv2_com_get_ptr_ffi(com.raw(), slot, buf)
  @Win32Runtime.keep_alive_com(com)
  @Win32Runtime.check_hresult(hr)
  adopt_com_out(buf)
}

///|
fn make_completed_string_handler(
  iid : @Win32Runtime.Guid,
  on_completed : (Result[String, @Win32Runtime.Win32Failure]) -> Unit,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  let obj = @Win32Runtime.ComObject::new([iid], [
    fn(args) {
      let hr = args[0].to_uint().reinterpret_as_int()
      let raw_str = args[1]
      if hr < 0 {
        on_completed(Err(@Win32Runtime.HResultError(hr)))
      } else {
        on_completed(Ok(@Win32Runtime.ptr_read_wide_cstr(raw_str)))
      }
    },
  ])
  obj.into_com()
}

// ---------------------------------------------------------------------------
// Discovery & Top-Level Entry Points
// ---------------------------------------------------------------------------

///|
/// Discover the WebView2 Runtime folder from `WEBVIEW2_BROWSER_EXECUTABLE_FOLDER`
/// or the Evergreen registry keys (`HKLM\SOFTWARE\WOW6432Node\Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}`
/// and `HKCU` fallback). Returns `None` on non-Windows hosts or when absent.
pub fn discover_runtime_folder() -> String? {
  let s = win32_wv2_discover_runtime_folder_ffi()
  if s.is_empty() {
    None
  } else {
    Some(s)
  }
}

///|
/// Return `true` when an Evergreen/fixed WebView2 Runtime (`EmbeddedBrowserWebView.dll`)
/// or `WebView2Loader.dll` is available on the system. Always `false` off Windows.
pub fn is_available() -> Bool {
  win32_wv2_is_available_ffi() != 0
}

///|
/// Asynchronously create a `WebView2Environment` using `EmbeddedBrowserWebView.dll`
/// (`CreateWebViewEnvironmentWithOptionsInternal`) or `WebView2Loader.dll` fallback.
pub fn create_environment(
  on_completed : (Result[WebView2Environment, @Win32Runtime.Win32Failure]) -> Unit,
  browser_executable_folder~ : String = "",
  user_data_folder~ : String = "",
) -> Unit raise @Win32Runtime.Win32Failure {
  let obj = @Win32Runtime.ComObject::new(
    [iid_icorewebview2_create_environment_completed_handler()],
    [
      fn(args) {
        let hr = args[0].to_uint().reinterpret_as_int()
        let env_raw = args[1]
        if hr < 0 {
          on_completed(Err(@Win32Runtime.HResultError(hr)))
        } else {
          let com = @Win32Runtime.borrow_com(env_raw) catch {
            e => {
              on_completed(Err(e))
              return
            }
          }
          on_completed(Ok(WebView2Environment::from_com_ptr(com)))
        }
      },
    ],
  )
  let handler = obj.into_com()
  defer ignore(handler.release())
  let hr = win32_wv2_create_environment_ffi(
    browser_executable_folder,
    user_data_folder,
    handler.raw(),
  )
  @Win32Runtime.check_hresult(hr)
}

// ---------------------------------------------------------------------------
// COM Interface Wrappers
// ---------------------------------------------------------------------------

///|
pub struct WebView2Environment {
  com : @Win32Runtime.ComPtr
}

///|
pub fn WebView2Environment::from_com_ptr(
  com : @Win32Runtime.ComPtr,
) -> WebView2Environment {
  { com, }
}

///|
pub fn WebView2Environment::from_raw(raw : UInt64) -> WebView2Environment? {
  @Win32Runtime.ComPtr::from_raw(raw).map(c => { com: c, })
}

///|
pub fn WebView2Environment::raw_ptr(self : WebView2Environment) -> UInt64 {
  self.com.raw()
}

///|
pub fn WebView2Environment::add_ref(self : WebView2Environment) -> UInt32 {
  self.com.call0(1).reinterpret_as_uint()
}

///|
pub fn WebView2Environment::release(self : WebView2Environment) -> UInt32 {
  self.com.release()
}

///|
pub fn WebView2Environment::iid() -> @Win32Runtime.Guid {
  iid_icorewebview2_environment()
}

///|
pub fn WebView2Environment::query(
  ptr : @Win32Runtime.ComPtr,
) -> WebView2Environment raise @Win32Runtime.Win32Failure {
  { com: ptr.query_interface(iid_icorewebview2_environment()), }
}

///|
pub fn[T : @Win32Runtime.ComInterface] WebView2Environment::cast(
  self : WebView2Environment,
) -> T raise @Win32Runtime.Win32Failure {
  self.com.query_as()
}

///|
pub impl @Win32Runtime.AsComPtr for WebView2Environment with fn as_com_ptr(self) {
  self.com
}

///|
pub extend WebView2Environment with @Win32Runtime.AsComPtr::{as_com_ptr}

///|
pub impl @Win32Runtime.ComInterface for WebView2Environment with fn com_iid(_) {
  iid_icorewebview2_environment()
}

///|
pub impl @Win32Runtime.ComInterface for WebView2Environment with fn com_from_ptr(
  ptr,
) {
  { com: ptr, }
}

///|
pub extend WebView2Environment with @Win32Runtime.ComInterface::{
  com_iid,
  com_from_ptr,
}

///|
pub impl @Win32Runtime.IsComInterface for WebView2Environment with fn iid() {
  iid_icorewebview2_environment()
}

///|
pub impl @Win32Runtime.IsComInterface for WebView2Environment with fn from_com_ptr(
  ptr,
) {
  { com: ptr, }
}

///|
pub impl @Win32Runtime.IsComInterface for WebView2Environment with fn as_com_ptr(
  self,
) {
  self.com
}

///|
/// `ICoreWebView2Environment::get_BrowserVersionString` (slot 5).
pub fn WebView2Environment::browser_version_string(
  self : WebView2Environment,
) -> String raise @Win32Runtime.Win32Failure {
  com_get_wstr(self.com, 5)
}

///|
/// `ICoreWebView2Environment::CreateCoreWebView2Controller` (slot 3).
pub fn WebView2Environment::create_controller(
  self : WebView2Environment,
  parent_hwnd : UInt64,
  on_completed : (Result[WebView2Controller, @Win32Runtime.Win32Failure]) -> Unit,
) -> Unit raise @Win32Runtime.Win32Failure {
  let obj = @Win32Runtime.ComObject::new(
    [iid_icorewebview2_create_controller_completed_handler()],
    [
      fn(args) {
        let hr = args[0].to_uint().reinterpret_as_int()
        let ctl_raw = args[1]
        if hr < 0 {
          on_completed(Err(@Win32Runtime.HResultError(hr)))
        } else {
          let com = @Win32Runtime.borrow_com(ctl_raw) catch {
            e => {
              on_completed(Err(e))
              return
            }
          }
          on_completed(Ok(WebView2Controller::from_com_ptr(com)))
        }
      },
    ],
  )
  let handler = obj.into_com()
  let hr = win32_wv2_env_create_controller_ffi(
    self.com.raw(),
    parent_hwnd,
    handler.raw(),
  )
  @Win32Runtime.keep_alive_com(self.com)
  ignore(handler.release())
  @Win32Runtime.check_hresult(hr)
}

// ---------------------------------------------------------------------------
// WebView2Controller (`ICoreWebView2Controller`)
// ---------------------------------------------------------------------------

///|
pub struct WebView2Controller {
  com : @Win32Runtime.ComPtr
}

///|
pub fn WebView2Controller::from_com_ptr(
  com : @Win32Runtime.ComPtr,
) -> WebView2Controller {
  { com, }
}

///|
pub fn WebView2Controller::from_raw(raw : UInt64) -> WebView2Controller? {
  @Win32Runtime.ComPtr::from_raw(raw).map(c => { com: c, })
}

///|
pub fn WebView2Controller::raw_ptr(self : WebView2Controller) -> UInt64 {
  self.com.raw()
}

///|
pub fn WebView2Controller::add_ref(self : WebView2Controller) -> UInt32 {
  self.com.call0(1).reinterpret_as_uint()
}

///|
pub fn WebView2Controller::release(self : WebView2Controller) -> UInt32 {
  self.com.release()
}

///|
pub fn WebView2Controller::iid() -> @Win32Runtime.Guid {
  iid_icorewebview2_controller()
}

///|
pub fn WebView2Controller::query(
  ptr : @Win32Runtime.ComPtr,
) -> WebView2Controller raise @Win32Runtime.Win32Failure {
  { com: ptr.query_interface(iid_icorewebview2_controller()), }
}

///|
pub fn[T : @Win32Runtime.ComInterface] WebView2Controller::cast(
  self : WebView2Controller,
) -> T raise @Win32Runtime.Win32Failure {
  self.com.query_as()
}

///|
pub impl @Win32Runtime.AsComPtr for WebView2Controller with fn as_com_ptr(self) {
  self.com
}

///|
pub extend WebView2Controller with @Win32Runtime.AsComPtr::{as_com_ptr}

///|
pub impl @Win32Runtime.ComInterface for WebView2Controller with fn com_iid(_) {
  iid_icorewebview2_controller()
}

///|
pub impl @Win32Runtime.ComInterface for WebView2Controller with fn com_from_ptr(
  ptr,
) {
  { com: ptr, }
}

///|
pub extend WebView2Controller with @Win32Runtime.ComInterface::{
  com_iid,
  com_from_ptr,
}

///|
pub impl @Win32Runtime.IsComInterface for WebView2Controller with fn iid() {
  iid_icorewebview2_controller()
}

///|
pub impl @Win32Runtime.IsComInterface for WebView2Controller with fn from_com_ptr(
  ptr,
) {
  { com: ptr, }
}

///|
pub impl @Win32Runtime.IsComInterface for WebView2Controller with fn as_com_ptr(
  self,
) {
  self.com
}

///|
pub fn WebView2Controller::is_visible(
  self : WebView2Controller,
) -> Bool raise @Win32Runtime.Win32Failure {
  com_get_bool(self.com, 3)
}

///|
pub fn WebView2Controller::put_is_visible(
  self : WebView2Controller,
  visible : Bool,
) -> Unit raise @Win32Runtime.Win32Failure {
  com_put_bool(self.com, 4, visible)
}

///|
pub fn WebView2Controller::bounds(
  self : WebView2Controller,
) -> WebView2Rect raise @Win32Runtime.Win32Failure {
  let buf = FixedArray::make(SIZEOF_WEBVIEW2_RECT, b'\x00')
  let hr = win32_wv2_controller_get_bounds_ffi(self.com.raw(), buf)
  @Win32Runtime.keep_alive_com(self.com)
  @Win32Runtime.check_hresult(hr)
  let r : WebView2Rect = {
    left: @Win32Runtime.read_i32_le_fixed(buf, 0),
    top: @Win32Runtime.read_i32_le_fixed(buf, 4),
    right: @Win32Runtime.read_i32_le_fixed(buf, 8),
    bottom: @Win32Runtime.read_i32_le_fixed(buf, 12),
  }
  @Win32Runtime.keep_alive_fixed(buf)
  r
}

///|
pub fn WebView2Controller::put_bounds(
  self : WebView2Controller,
  bounds : WebView2Rect,
) -> Unit raise @Win32Runtime.Win32Failure {
  let hr = win32_wv2_controller_put_bounds_ffi(
    self.com.raw(),
    bounds.left,
    bounds.top,
    bounds.right,
    bounds.bottom,
  )
  @Win32Runtime.keep_alive_com(self.com)
  @Win32Runtime.check_hresult(hr)
}

///|
pub fn WebView2Controller::zoom_factor(
  self : WebView2Controller,
) -> Double raise @Win32Runtime.Win32Failure {
  let buf = FixedArray::make(8, b'\x00')
  let hr = win32_wv2_controller_get_zoom_factor_ffi(self.com.raw(), buf)
  @Win32Runtime.keep_alive_com(self.com)
  let bits = @Win32Runtime.read_u64_le_fixed(buf, 0)
  @Win32Runtime.keep_alive_fixed(buf)
  @Win32Runtime.check_hresult(hr)
  bits.reinterpret_as_double()
}

///|
pub fn WebView2Controller::put_zoom_factor(
  self : WebView2Controller,
  zoom : Double,
) -> Unit raise @Win32Runtime.Win32Failure {
  let hr = win32_wv2_controller_put_zoom_factor_ffi(self.com.raw(), zoom)
  @Win32Runtime.keep_alive_com(self.com)
  @Win32Runtime.check_hresult(hr)
}

///|
pub fn WebView2Controller::move_focus(
  self : WebView2Controller,
  reason~ : Int32 = COREWEBVIEW2_MOVE_FOCUS_REASON_PROGRAMMATIC,
) -> Unit raise @Win32Runtime.Win32Failure {
  let hr = win32_wv2_com_put_i32_ffi(self.com.raw(), 12, reason)
  @Win32Runtime.keep_alive_com(self.com)
  @Win32Runtime.check_hresult(hr)
}

///|
pub fn WebView2Controller::notify_parent_window_position_changed(
  self : WebView2Controller,
) -> Unit raise @Win32Runtime.Win32Failure {
  com_call0(self.com, 23)
}

///|
pub fn WebView2Controller::close(
  self : WebView2Controller,
) -> Unit raise @Win32Runtime.Win32Failure {
  com_call0(self.com, 24)
}

///|
pub fn WebView2Controller::core_webview2(
  self : WebView2Controller,
) -> WebView2 raise @Win32Runtime.Win32Failure {
  WebView2::from_com_ptr(com_get_ptr(self.com, 25))
}

// ---------------------------------------------------------------------------
// WebView2 (`ICoreWebView2`)
// ---------------------------------------------------------------------------

///|
pub struct WebView2 {
  com : @Win32Runtime.ComPtr
}

///|
pub fn WebView2::from_com_ptr(com : @Win32Runtime.ComPtr) -> WebView2 {
  { com, }
}

///|
pub fn WebView2::from_raw(raw : UInt64) -> WebView2? {
  @Win32Runtime.ComPtr::from_raw(raw).map(c => { com: c, })
}

///|
pub fn WebView2::raw_ptr(self : WebView2) -> UInt64 {
  self.com.raw()
}

///|
pub fn WebView2::add_ref(self : WebView2) -> UInt32 {
  self.com.call0(1).reinterpret_as_uint()
}

///|
pub fn WebView2::release(self : WebView2) -> UInt32 {
  self.com.release()
}

///|
pub fn WebView2::iid() -> @Win32Runtime.Guid {
  iid_icorewebview2()
}

///|
pub fn WebView2::query(
  ptr : @Win32Runtime.ComPtr,
) -> WebView2 raise @Win32Runtime.Win32Failure {
  { com: ptr.query_interface(iid_icorewebview2()), }
}

///|
pub fn[T : @Win32Runtime.ComInterface] WebView2::cast(
  self : WebView2,
) -> T raise @Win32Runtime.Win32Failure {
  self.com.query_as()
}

///|
pub impl @Win32Runtime.AsComPtr for WebView2 with fn as_com_ptr(self) {
  self.com
}

///|
pub extend WebView2 with @Win32Runtime.AsComPtr::{as_com_ptr}

///|
pub impl @Win32Runtime.ComInterface for WebView2 with fn com_iid(_) {
  iid_icorewebview2()
}

///|
pub impl @Win32Runtime.ComInterface for WebView2 with fn com_from_ptr(ptr) {
  { com: ptr, }
}

///|
pub extend WebView2 with @Win32Runtime.ComInterface::{com_iid, com_from_ptr}

///|
pub impl @Win32Runtime.IsComInterface for WebView2 with fn iid() {
  iid_icorewebview2()
}

///|
pub impl @Win32Runtime.IsComInterface for WebView2 with fn from_com_ptr(ptr) {
  { com: ptr, }
}

///|
pub impl @Win32Runtime.IsComInterface for WebView2 with fn as_com_ptr(self) {
  self.com
}

///|
pub fn WebView2::settings(
  self : WebView2,
) -> WebView2Settings raise @Win32Runtime.Win32Failure {
  WebView2Settings::from_com_ptr(com_get_ptr(self.com, 3))
}

///|
pub fn WebView2::source(
  self : WebView2,
) -> String raise @Win32Runtime.Win32Failure {
  com_get_wstr(self.com, 4)
}

///|
pub fn WebView2::navigate(
  self : WebView2,
  uri : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  com_call_wstr(self.com, 5, uri)
}

///|
pub fn WebView2::navigate_to_string(
  self : WebView2,
  html : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  com_call_wstr(self.com, 6, html)
}

///|
pub fn WebView2::add_script_to_execute_on_document_created(
  self : WebView2,
  script : String,
  on_completed~ : ((Result[String, @Win32Runtime.Win32Failure]) -> Unit)? = None,
) -> Unit raise @Win32Runtime.Win32Failure {
  let handler_opt : @Win32Runtime.ComPtr? = match on_completed {
    Some(cb) =>
      Some(
        make_completed_string_handler(
          iid_icorewebview2_add_script_completed_handler(),
          cb,
        ),
      )
    None => None
  }
  let h_raw = match handler_opt {
    Some(h) => h.raw()
    None => 0UL
  }
  let hr = win32_wv2_com_call_wstr_handler_ffi(
    self.com.raw(),
    27,
    script,
    h_raw,
  )
  @Win32Runtime.keep_alive_com(self.com)
  match handler_opt {
    Some(h) => ignore(h.release())
    None => ()
  }
  @Win32Runtime.check_hresult(hr)
}

///|
pub fn WebView2::remove_script_to_execute_on_document_created(
  self : WebView2,
  id : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  com_call_wstr(self.com, 28, id)
}

///|
pub fn WebView2::execute_script(
  self : WebView2,
  script : String,
  on_completed~ : ((Result[String, @Win32Runtime.Win32Failure]) -> Unit)? = None,
) -> Unit raise @Win32Runtime.Win32Failure {
  let handler_opt : @Win32Runtime.ComPtr? = match on_completed {
    Some(cb) =>
      Some(
        make_completed_string_handler(
          iid_icorewebview2_execute_script_completed_handler(),
          cb,
        ),
      )
    None => None
  }
  let h_raw = match handler_opt {
    Some(h) => h.raw()
    None => 0UL
  }
  let hr = win32_wv2_com_call_wstr_handler_ffi(
    self.com.raw(),
    29,
    script,
    h_raw,
  )
  @Win32Runtime.keep_alive_com(self.com)
  match handler_opt {
    Some(h) => ignore(h.release())
    None => ()
  }
  @Win32Runtime.check_hresult(hr)
}

///|
pub fn WebView2::reload(
  self : WebView2,
) -> Unit raise @Win32Runtime.Win32Failure {
  com_call0(self.com, 31)
}

///|
pub fn WebView2::post_web_message_as_json(
  self : WebView2,
  json : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  com_call_wstr(self.com, 32, json)
}

///|
pub fn WebView2::post_web_message_as_string(
  self : WebView2,
  message : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  com_call_wstr(self.com, 33, message)
}

///|
pub fn WebView2::can_go_back(
  self : WebView2,
) -> Bool raise @Win32Runtime.Win32Failure {
  com_get_bool(self.com, 38)
}

///|
pub fn WebView2::can_go_forward(
  self : WebView2,
) -> Bool raise @Win32Runtime.Win32Failure {
  com_get_bool(self.com, 39)
}

///|
pub fn WebView2::go_back(
  self : WebView2,
) -> Unit raise @Win32Runtime.Win32Failure {
  com_call0(self.com, 40)
}

///|
pub fn WebView2::go_forward(
  self : WebView2,
) -> Unit raise @Win32Runtime.Win32Failure {
  com_call0(self.com, 41)
}

///|
pub fn WebView2::stop(self : WebView2) -> Unit raise @Win32Runtime.Win32Failure {
  com_call0(self.com, 43)
}

///|
pub fn WebView2::document_title(
  self : WebView2,
) -> String raise @Win32Runtime.Win32Failure {
  com_get_wstr(self.com, 48)
}

///|
pub fn WebView2::open_dev_tools_window(
  self : WebView2,
) -> Unit raise @Win32Runtime.Win32Failure {
  com_call0(self.com, 51)
}

///|
fn subscribe_wv2_event(
  owner : @Win32Runtime.ComPtr,
  add_slot : Int32,
  remove_slot : Int32,
  handler_iid : @Win32Runtime.Guid,
  on_invoke : (UInt64, UInt64) -> Unit,
) -> @Win32Runtime.EventSubscription raise @Win32Runtime.Win32Failure {
  let obj = @Win32Runtime.ComObject::new([handler_iid], [
    fn(args) { on_invoke(args[0], args[1]) },
  ])
  errdefer obj.close()
  let tok_buf = FixedArray::make(8, b'\x00')
  let hr = win32_wv2_com_add_event_ffi(
    owner.raw(),
    add_slot,
    obj.com().raw(),
    tok_buf,
  )
  @Win32Runtime.keep_alive_com(owner)
  let tok = @Win32Runtime.read_i64_le_fixed(tok_buf, 0)
  @Win32Runtime.keep_alive_fixed(tok_buf)
  @Win32Runtime.check_hresult(hr)
  let owner_ref = owner.clone()
  @Win32Runtime.EventSubscription::new(tok, fn(t) {
    defer obj.close()
    defer ignore(owner_ref.release())
    ignore(win32_wv2_com_remove_event_ffi(owner_ref.raw(), remove_slot, t))
  })
}

///|
pub fn WebView2::add_navigation_starting(
  self : WebView2,
  handler : (WebView2, WebView2NavigationStartingEventArgs) -> Unit,
) -> @Win32Runtime.EventSubscription raise @Win32Runtime.Win32Failure {
  subscribe_wv2_event(
    self.com,
    7,
    8,
    iid_icorewebview2_navigation_starting_event_handler(),
    fn(sender_raw, args_raw) {
      let sender = @Win32Runtime.borrow_com(sender_raw) catch { _ => return }
      defer ignore(sender.release())
      let args = @Win32Runtime.borrow_com(args_raw) catch { _ => return }
      defer ignore(args.release())
      handler(
        WebView2::from_com_ptr(sender),
        WebView2NavigationStartingEventArgs::from_com_ptr(args),
      )
    },
  )
}

///|
pub fn WebView2::add_navigation_completed(
  self : WebView2,
  handler : (WebView2, Bool) -> Unit,
) -> @Win32Runtime.EventSubscription raise @Win32Runtime.Win32Failure {
  subscribe_wv2_event(
    self.com,
    15,
    16,
    iid_icorewebview2_navigation_completed_event_handler(),
    fn(sender_raw, args_raw) {
      let sender = @Win32Runtime.borrow_com(sender_raw) catch { _ => return }
      defer ignore(sender.release())
      let args = @Win32Runtime.borrow_com(args_raw) catch { _ => return }
      defer ignore(args.release())
      let ok = com_get_bool(args, 3) catch { _ => false }
      handler(WebView2::from_com_ptr(sender), ok)
    },
  )
}

///|
pub fn WebView2::add_web_message_received(
  self : WebView2,
  handler : (WebView2, WebView2WebMessageReceivedEventArgs) -> Unit,
) -> @Win32Runtime.EventSubscription raise @Win32Runtime.Win32Failure {
  subscribe_wv2_event(
    self.com,
    34,
    35,
    iid_icorewebview2_web_message_received_event_handler(),
    fn(sender_raw, args_raw) {
      let sender = @Win32Runtime.borrow_com(sender_raw) catch { _ => return }
      defer ignore(sender.release())
      let args = @Win32Runtime.borrow_com(args_raw) catch { _ => return }
      defer ignore(args.release())
      handler(
        WebView2::from_com_ptr(sender),
        WebView2WebMessageReceivedEventArgs::from_com_ptr(args),
      )
    },
  )
}

// ---------------------------------------------------------------------------
// Top-level convenience wrappers
// ---------------------------------------------------------------------------

///|
pub fn navigate(
  webview : WebView2,
  uri : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  webview.navigate(uri)
}

///|
pub fn navigate_to_string(
  webview : WebView2,
  html : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  webview.navigate_to_string(html)
}

///|
pub fn execute_script(
  webview : WebView2,
  script : String,
  on_completed~ : ((Result[String, @Win32Runtime.Win32Failure]) -> Unit)? = None,
) -> Unit raise @Win32Runtime.Win32Failure {
  webview.execute_script(script, on_completed~)
}

///|
pub fn post_web_message_as_string(
  webview : WebView2,
  message : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  webview.post_web_message_as_string(message)
}

///|
pub fn post_web_message_as_json(
  webview : WebView2,
  json : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  webview.post_web_message_as_json(json)
}

///|
pub fn add_script_to_execute_on_document_created(
  webview : WebView2,
  script : String,
  on_completed~ : ((Result[String, @Win32Runtime.Win32Failure]) -> Unit)? = None,
) -> Unit raise @Win32Runtime.Win32Failure {
  webview.add_script_to_execute_on_document_created(script, on_completed~)
}

///|
pub fn put_bounds(
  controller : WebView2Controller,
  bounds : WebView2Rect,
) -> Unit raise @Win32Runtime.Win32Failure {
  controller.put_bounds(bounds)
}

///|
pub fn put_is_visible(
  controller : WebView2Controller,
  visible : Bool,
) -> Unit raise @Win32Runtime.Win32Failure {
  controller.put_is_visible(visible)
}

///|
pub fn close(
  controller : WebView2Controller,
) -> Unit raise @Win32Runtime.Win32Failure {
  controller.close()
}

// ---------------------------------------------------------------------------
// WebView2Settings (`ICoreWebView2Settings`)
// ---------------------------------------------------------------------------

///|
pub struct WebView2Settings {
  com : @Win32Runtime.ComPtr
}

///|
pub fn WebView2Settings::from_com_ptr(
  com : @Win32Runtime.ComPtr,
) -> WebView2Settings {
  { com, }
}

///|
pub fn WebView2Settings::from_raw(raw : UInt64) -> WebView2Settings? {
  @Win32Runtime.ComPtr::from_raw(raw).map(c => { com: c, })
}

///|
pub fn WebView2Settings::raw_ptr(self : WebView2Settings) -> UInt64 {
  self.com.raw()
}

///|
pub fn WebView2Settings::release(self : WebView2Settings) -> UInt32 {
  self.com.release()
}

///|
pub fn WebView2Settings::iid() -> @Win32Runtime.Guid {
  iid_icorewebview2_settings()
}

///|
pub impl @Win32Runtime.AsComPtr for WebView2Settings with fn as_com_ptr(self) {
  self.com
}

///|
pub extend WebView2Settings with @Win32Runtime.AsComPtr::{as_com_ptr}

///|
pub impl @Win32Runtime.ComInterface for WebView2Settings with fn com_iid(_) {
  iid_icorewebview2_settings()
}

///|
pub impl @Win32Runtime.ComInterface for WebView2Settings with fn com_from_ptr(
  ptr,
) {
  { com: ptr, }
}

///|
pub extend WebView2Settings with @Win32Runtime.ComInterface::{
  com_iid,
  com_from_ptr,
}

///|
pub impl @Win32Runtime.IsComInterface for WebView2Settings with fn iid() {
  iid_icorewebview2_settings()
}

///|
pub impl @Win32Runtime.IsComInterface for WebView2Settings with fn from_com_ptr(
  ptr,
) {
  { com: ptr, }
}

///|
pub impl @Win32Runtime.IsComInterface for WebView2Settings with fn as_com_ptr(
  self,
) {
  self.com
}

///|
pub fn WebView2Settings::is_script_enabled(
  self : WebView2Settings,
) -> Bool raise @Win32Runtime.Win32Failure {
  com_get_bool(self.com, 3)
}

///|
pub fn WebView2Settings::put_is_script_enabled(
  self : WebView2Settings,
  v : Bool,
) -> Unit raise @Win32Runtime.Win32Failure {
  com_put_bool(self.com, 4, v)
}

///|
pub fn WebView2Settings::is_web_message_enabled(
  self : WebView2Settings,
) -> Bool raise @Win32Runtime.Win32Failure {
  com_get_bool(self.com, 5)
}

///|
pub fn WebView2Settings::put_is_web_message_enabled(
  self : WebView2Settings,
  v : Bool,
) -> Unit raise @Win32Runtime.Win32Failure {
  com_put_bool(self.com, 6, v)
}

///|
pub fn WebView2Settings::are_default_script_dialogs_enabled(
  self : WebView2Settings,
) -> Bool raise @Win32Runtime.Win32Failure {
  com_get_bool(self.com, 7)
}

///|
pub fn WebView2Settings::put_are_default_script_dialogs_enabled(
  self : WebView2Settings,
  v : Bool,
) -> Unit raise @Win32Runtime.Win32Failure {
  com_put_bool(self.com, 8, v)
}

///|
pub fn WebView2Settings::is_status_bar_enabled(
  self : WebView2Settings,
) -> Bool raise @Win32Runtime.Win32Failure {
  com_get_bool(self.com, 9)
}

///|
pub fn WebView2Settings::put_is_status_bar_enabled(
  self : WebView2Settings,
  v : Bool,
) -> Unit raise @Win32Runtime.Win32Failure {
  com_put_bool(self.com, 10, v)
}

///|
pub fn WebView2Settings::are_dev_tools_enabled(
  self : WebView2Settings,
) -> Bool raise @Win32Runtime.Win32Failure {
  com_get_bool(self.com, 11)
}

///|
pub fn WebView2Settings::put_are_dev_tools_enabled(
  self : WebView2Settings,
  v : Bool,
) -> Unit raise @Win32Runtime.Win32Failure {
  com_put_bool(self.com, 12, v)
}

///|
pub fn WebView2Settings::are_default_context_menus_enabled(
  self : WebView2Settings,
) -> Bool raise @Win32Runtime.Win32Failure {
  com_get_bool(self.com, 13)
}

///|
pub fn WebView2Settings::put_are_default_context_menus_enabled(
  self : WebView2Settings,
  v : Bool,
) -> Unit raise @Win32Runtime.Win32Failure {
  com_put_bool(self.com, 14, v)
}

///|
pub fn WebView2Settings::are_host_objects_allowed(
  self : WebView2Settings,
) -> Bool raise @Win32Runtime.Win32Failure {
  com_get_bool(self.com, 15)
}

///|
pub fn WebView2Settings::put_are_host_objects_allowed(
  self : WebView2Settings,
  v : Bool,
) -> Unit raise @Win32Runtime.Win32Failure {
  com_put_bool(self.com, 16, v)
}

///|
pub fn WebView2Settings::is_zoom_control_enabled(
  self : WebView2Settings,
) -> Bool raise @Win32Runtime.Win32Failure {
  com_get_bool(self.com, 17)
}

///|
pub fn WebView2Settings::put_is_zoom_control_enabled(
  self : WebView2Settings,
  v : Bool,
) -> Unit raise @Win32Runtime.Win32Failure {
  com_put_bool(self.com, 18, v)
}

///|
pub fn WebView2Settings::is_built_in_error_page_enabled(
  self : WebView2Settings,
) -> Bool raise @Win32Runtime.Win32Failure {
  com_get_bool(self.com, 19)
}

///|
pub fn WebView2Settings::put_is_built_in_error_page_enabled(
  self : WebView2Settings,
  v : Bool,
) -> Unit raise @Win32Runtime.Win32Failure {
  com_put_bool(self.com, 20, v)
}

// ---------------------------------------------------------------------------
// Event Args (`ICoreWebView2WebMessageReceivedEventArgs`,
// `ICoreWebView2NavigationStartingEventArgs`)
// ---------------------------------------------------------------------------

///|
pub struct WebView2WebMessageReceivedEventArgs {
  com : @Win32Runtime.ComPtr
}

///|
pub fn WebView2WebMessageReceivedEventArgs::from_com_ptr(
  com : @Win32Runtime.ComPtr,
) -> WebView2WebMessageReceivedEventArgs {
  { com, }
}

///|
pub fn WebView2WebMessageReceivedEventArgs::release(
  self : WebView2WebMessageReceivedEventArgs,
) -> UInt32 {
  self.com.release()
}

///|
pub impl @Win32Runtime.AsComPtr for WebView2WebMessageReceivedEventArgs with fn as_com_ptr(
  self,
) {
  self.com
}

///|
pub extend WebView2WebMessageReceivedEventArgs with @Win32Runtime.AsComPtr::{
  as_com_ptr,
}

///|
pub impl @Win32Runtime.ComInterface for WebView2WebMessageReceivedEventArgs with fn com_iid(
  _,
) {
  iid_icorewebview2_web_message_received_event_args()
}

///|
pub impl @Win32Runtime.ComInterface for WebView2WebMessageReceivedEventArgs with fn com_from_ptr(
  ptr,
) {
  { com: ptr, }
}

///|
pub extend WebView2WebMessageReceivedEventArgs with @Win32Runtime.ComInterface::{
  com_iid,
  com_from_ptr,
}

///|
pub impl @Win32Runtime.IsComInterface for WebView2WebMessageReceivedEventArgs with fn iid() {
  iid_icorewebview2_web_message_received_event_args()
}

///|
pub impl @Win32Runtime.IsComInterface for WebView2WebMessageReceivedEventArgs with fn from_com_ptr(
  ptr,
) {
  { com: ptr, }
}

///|
pub impl @Win32Runtime.IsComInterface for WebView2WebMessageReceivedEventArgs with fn as_com_ptr(
  self,
) {
  self.com
}

///|
pub fn WebView2WebMessageReceivedEventArgs::source(
  self : WebView2WebMessageReceivedEventArgs,
) -> String raise @Win32Runtime.Win32Failure {
  com_get_wstr(self.com, 3)
}

///|
pub fn WebView2WebMessageReceivedEventArgs::web_message_as_json(
  self : WebView2WebMessageReceivedEventArgs,
) -> String raise @Win32Runtime.Win32Failure {
  com_get_wstr(self.com, 4)
}

///|
pub fn WebView2WebMessageReceivedEventArgs::try_get_web_message_as_string(
  self : WebView2WebMessageReceivedEventArgs,
) -> String raise @Win32Runtime.Win32Failure {
  com_get_wstr(self.com, 5)
}

///|
pub struct WebView2NavigationStartingEventArgs {
  com : @Win32Runtime.ComPtr
}

///|
pub fn WebView2NavigationStartingEventArgs::from_com_ptr(
  com : @Win32Runtime.ComPtr,
) -> WebView2NavigationStartingEventArgs {
  { com, }
}

///|
pub fn WebView2NavigationStartingEventArgs::release(
  self : WebView2NavigationStartingEventArgs,
) -> UInt32 {
  self.com.release()
}

///|
pub impl @Win32Runtime.AsComPtr for WebView2NavigationStartingEventArgs with fn as_com_ptr(
  self,
) {
  self.com
}

///|
pub extend WebView2NavigationStartingEventArgs with @Win32Runtime.AsComPtr::{
  as_com_ptr,
}

///|
pub impl @Win32Runtime.ComInterface for WebView2NavigationStartingEventArgs with fn com_iid(
  _,
) {
  iid_icorewebview2_navigation_starting_event_args()
}

///|
pub impl @Win32Runtime.ComInterface for WebView2NavigationStartingEventArgs with fn com_from_ptr(
  ptr,
) {
  { com: ptr, }
}

///|
pub extend WebView2NavigationStartingEventArgs with @Win32Runtime.ComInterface::{
  com_iid,
  com_from_ptr,
}

///|
pub impl @Win32Runtime.IsComInterface for WebView2NavigationStartingEventArgs with fn iid() {
  iid_icorewebview2_navigation_starting_event_args()
}

///|
pub impl @Win32Runtime.IsComInterface for WebView2NavigationStartingEventArgs with fn from_com_ptr(
  ptr,
) {
  { com: ptr, }
}

///|
pub impl @Win32Runtime.IsComInterface for WebView2NavigationStartingEventArgs with fn as_com_ptr(
  self,
) {
  self.com
}

///|
pub fn WebView2NavigationStartingEventArgs::uri(
  self : WebView2NavigationStartingEventArgs,
) -> String raise @Win32Runtime.Win32Failure {
  com_get_wstr(self.com, 3)
}

///|
pub fn WebView2NavigationStartingEventArgs::is_user_initiated(
  self : WebView2NavigationStartingEventArgs,
) -> Bool raise @Win32Runtime.Win32Failure {
  com_get_bool(self.com, 4)
}

///|
pub fn WebView2NavigationStartingEventArgs::is_redirected(
  self : WebView2NavigationStartingEventArgs,
) -> Bool raise @Win32Runtime.Win32Failure {
  com_get_bool(self.com, 5)
}

///|
pub fn WebView2NavigationStartingEventArgs::cancel(
  self : WebView2NavigationStartingEventArgs,
) -> Bool raise @Win32Runtime.Win32Failure {
  com_get_bool(self.com, 7)
}

///|
pub fn WebView2NavigationStartingEventArgs::put_cancel(
  self : WebView2NavigationStartingEventArgs,
  cancel : Bool,
) -> Unit raise @Win32Runtime.Win32Failure {
  com_put_bool(self.com, 8, cancel)
}

///|
pub fn WebView2NavigationStartingEventArgs::navigation_id(
  self : WebView2NavigationStartingEventArgs,
) -> UInt64 raise @Win32Runtime.Win32Failure {
  let buf = FixedArray::make(8, b'\x00')
  let hr = win32_wv2_com_get_u64_ffi(self.com.raw(), 9, buf)
  @Win32Runtime.keep_alive_com(self.com)
  let id = @Win32Runtime.read_u64_le_fixed(buf, 0)
  @Win32Runtime.keep_alive_fixed(buf)
  @Win32Runtime.check_hresult(hr)
  id
}
