///|
/// System Tray (`Shell_NotifyIconW`) typed wrapper, icon loader helpers,
/// `WM_*` / `NOTIFYICON_VERSION_4` callback decoder, and `HMENU` popup helper.

///|
/// `NOTIFYICON_VERSION_4` (`4`).
pub const NOTIFYICON_VERSION_4 : UInt32 = 4U

///|
pub const NIN_SELECT : UInt32 = 0x0400U

///|
pub const NIN_KEYSELECT : UInt32 = 0x0401U

///|
pub const NIN_BALLOONSHOW : UInt32 = 0x0402U

///|
pub const NIN_BALLOONHIDE : UInt32 = 0x0403U

///|
pub const NIN_BALLOONTIMEOUT : UInt32 = 0x0404U

///|
pub const NIN_BALLOONUSERCLICK : UInt32 = 0x0405U

///|
pub const NIN_POPUPOPEN : UInt32 = 0x0406U

///|
pub const NIN_POPUPCLOSE : UInt32 = 0x0407U

///|
pub const TRAY_WM_MOUSEMOVE : UInt32 = 0x0200U

///|
pub const TRAY_WM_LBUTTONDOWN : UInt32 = 0x0201U

///|
pub const TRAY_WM_LBUTTONUP : UInt32 = 0x0202U

///|
pub const TRAY_WM_LBUTTONDBLCLK : UInt32 = 0x0203U

///|
pub const TRAY_WM_RBUTTONDOWN : UInt32 = 0x0204U

///|
pub const TRAY_WM_RBUTTONUP : UInt32 = 0x0205U

///|
pub const TRAY_WM_RBUTTONDBLCLK : UInt32 = 0x0206U

///|
pub const TRAY_WM_CONTEXTMENU : UInt32 = 0x007BU

///|
pub const IDI_APPLICATION : UInt32 = 32512U

///|
pub const IDI_HAND : UInt32 = 32513U

///|
pub const IDI_QUESTION : UInt32 = 32514U

///|
pub const IDI_EXCLAMATION : UInt32 = 32515U

///|
pub const IDI_ASTERISK : UInt32 = 32516U

///|
pub const IDI_WINLOGO : UInt32 = 32517U

///|
pub const IDI_SHIELD : UInt32 = 32518U

///|
pub const TPM_LEFTALIGN : UInt32 = 0x0000U

///|
pub const TPM_RIGHTBUTTON : UInt32 = 0x0002U

///|
pub const TPM_BOTTOMALIGN : UInt32 = 0x0020U

///|
pub const TPM_RETURNCMD : UInt32 = 0x0100U

///|
const TRAY_MF_STRING : UInt32 = 0x0000U

///|
const TRAY_MF_GRAYED : UInt32 = 0x0001U

///|
const TRAY_MF_DISABLED : UInt32 = 0x0002U

///|
const TRAY_MF_CHECKED : UInt32 = 0x0008U

///|
const TRAY_MF_SEPARATOR : UInt32 = 0x0800U

///|
#cfg(platform="windows")
extern "C" fn win32_shell_load_system_icon_ffi(res_id : UInt32) -> UInt64 = "win32_shell_load_system_icon"

///|
#cfg(platform="windows")
extern "C" fn win32_shell_load_resource_icon_ffi(
  hinst : UInt64,
  res_id : UInt32,
) -> UInt64 = "win32_shell_load_resource_icon"

///|
#cfg(platform="windows")
#borrow(wide_path)
extern "C" fn win32_shell_load_icon_file_ffi(
  wide_path : Bytes,
  cx : Int32,
  cy : Int32,
) -> UInt64 = "win32_shell_load_icon_file"

///|
#cfg(platform="windows")
extern "C" fn win32_shell_destroy_icon_ffi(hicon : UInt64) -> Int32 = "win32_shell_destroy_icon"

///|
#cfg(platform="windows")
extern "C" fn win32_shell_create_popup_menu_ffi() -> UInt64 = "win32_shell_create_popup_menu"

///|
#cfg(platform="windows")
extern "C" fn win32_shell_destroy_menu_ffi(hmenu : UInt64) -> Int32 = "win32_shell_destroy_menu"

///|
#cfg(platform="windows")
#borrow(wide_label)
extern "C" fn win32_shell_append_menu_w_ffi(
  hmenu : UInt64,
  flags : UInt32,
  id_or_sub : UInt64,
  wide_label : Bytes,
) -> Int32 = "win32_shell_append_menu_w"

///|
#cfg(platform="windows")
extern "C" fn win32_shell_track_tray_popup_ffi(
  hwnd : UInt64,
  hmenu : UInt64,
  use_cursor : Int32,
  x : Int32,
  y : Int32,
  flags : UInt32,
) -> UInt32 = "win32_shell_track_tray_popup"

///|
fn write_wide_field(
  buf : FixedArray[Byte],
  off : Int32,
  max_units : Int32,
  text : String,
) -> Unit {
  if max_units <= 0 {
    return
  }
  let wide = @Win32Runtime.to_wide_cstr(text)
  let avail = wide.length() / 2 - 1
  let limit = max_units - 1
  let copy_units = if avail < limit { avail } else { limit }
  for i in 0..<copy_units {
    let si = i * 2
    let di = off + si
    buf[di] = wide[si]
    buf[di + 1] = wide[si + 1]
  }
  buf[off + copy_units * 2] = b'\x00'
  buf[off + copy_units * 2 + 1] = b'\x00'
}

///|
/// Encode a 976-byte `NOTIFYICONDATAW` buffer matching `SIZEOF_NOTIFYICONDATAW`
/// and `OFF_NOTIFYICONDATAW_*`.
pub fn encode_notify_icon_data_w(
  hwnd : UInt64,
  id : UInt32,
  flags : UInt32,
  callback_message~ : UInt32 = 0U,
  icon~ : UInt64 = 0UL,
  tooltip~ : String = "",
  info~ : String = "",
  info_title~ : String = "",
  info_flags~ : UInt32 = 0U,
  version~ : UInt32 = 0U,
) -> Bytes {
  let buf = FixedArray::make(SIZEOF_NOTIFYICONDATAW, b'\x00')
  @Win32Runtime.write_u32_le(
    buf,
    OFF_NOTIFYICONDATAW_cbSize,
    SIZEOF_NOTIFYICONDATAW.reinterpret_as_uint(),
  )
  @Win32Runtime.write_u64_le(buf, OFF_NOTIFYICONDATAW_hWnd, hwnd)
  @Win32Runtime.write_u32_le(buf, OFF_NOTIFYICONDATAW_uID, id)
  @Win32Runtime.write_u32_le(buf, OFF_NOTIFYICONDATAW_uFlags, flags)
  @Win32Runtime.write_u32_le(
    buf,
    OFF_NOTIFYICONDATAW_uCallbackMessage,
    callback_message,
  )
  @Win32Runtime.write_u64_le(buf, OFF_NOTIFYICONDATAW_hIcon, icon)
  if (flags & NIF_TIP) != 0U {
    write_wide_field(
      buf,
      OFF_NOTIFYICONDATAW_szTip,
      LEN_NOTIFYICONDATAW_szTip,
      tooltip,
    )
  }
  if (flags & NIF_INFO) != 0U {
    write_wide_field(
      buf,
      OFF_NOTIFYICONDATAW_szInfo,
      LEN_NOTIFYICONDATAW_szInfo,
      info,
    )
    write_wide_field(
      buf,
      OFF_NOTIFYICONDATAW_szInfoTitle,
      LEN_NOTIFYICONDATAW_szInfoTitle,
      info_title,
    )
    @Win32Runtime.write_u32_le(buf, OFF_NOTIFYICONDATAW_dwInfoFlags, info_flags)
  }
  if version != 0U {
    @Win32Runtime.write_u32_le(buf, OFF_NOTIFYICONDATAW_uVersion, version)
  }
  Bytes::from_array(buf)
}

///|
/// Decoded tray callback notification (`wParam` / `lParam`).
#derive(Eq, Debug)
pub(all) enum TrayEvent {
  LeftClick(id~ : UInt32, x~ : Int32, y~ : Int32)
  LeftDoubleClick(id~ : UInt32, x~ : Int32, y~ : Int32)
  RightClick(id~ : UInt32, x~ : Int32, y~ : Int32)
  ContextMenu(id~ : UInt32, x~ : Int32, y~ : Int32)
  Select(id~ : UInt32, x~ : Int32, y~ : Int32)
  BalloonClick(id~ : UInt32)
  Other(id~ : UInt32, code~ : UInt32, x~ : Int32, y~ : Int32)
}

///|
pub extend TrayEvent with Eq::{equal, not_equal}

///|
pub extend TrayEvent with @debug.Debug::{to_repr}

///|
fn sign_ext16(v : UInt64) -> Int32 {
  let u = (v & 0xFFFFUL).to_int()
  if u >= 0x8000 {
    u - 0x10000
  } else {
    u
  }
}

///|
/// Decode a tray notification message (`callback_message`) into a `TrayEvent`.
/// Supports both legacy (`version4=false`, `wParam=uID`, `lParam=WM_*`) and
/// `NOTIFYICON_VERSION_4` (`version4=true`, `lParam=LOWORD(msg)|HIWORD(uID)`,
/// `wParam=(GET_X_LPARAM | GET_Y_LPARAM)`).
pub fn decode_tray_callback(
  wparam : UInt64,
  lparam : UInt64,
  version4~ : Bool = false,
) -> TrayEvent {
  let (id, code, x, y) = if version4 {
    let code = (lparam & 0xFFFFUL).to_uint()
    let id = ((lparam >> 16) & 0xFFFFUL).to_uint()
    let x = sign_ext16(wparam & 0xFFFFUL)
    let y = sign_ext16((wparam >> 16) & 0xFFFFUL)
    (id, code, x, y)
  } else {
    let id = (wparam & 0xFFFF_FFFFUL).to_uint()
    let code = (lparam & 0xFFFF_FFFFUL).to_uint()
    (id, code, 0, 0)
  }
  if code == TRAY_WM_LBUTTONUP {
    LeftClick(id~, x~, y~)
  } else if code == TRAY_WM_LBUTTONDBLCLK {
    LeftDoubleClick(id~, x~, y~)
  } else if code == TRAY_WM_RBUTTONUP {
    RightClick(id~, x~, y~)
  } else if code == TRAY_WM_CONTEXTMENU {
    ContextMenu(id~, x~, y~)
  } else if code == NIN_SELECT || code == NIN_KEYSELECT {
    Select(id~, x~, y~)
  } else if code == NIN_BALLOONUSERCLICK {
    BalloonClick(id~)
  } else {
    Other(id~, code~, x~, y~)
  }
}

///|
/// Context menu item for `TrayIcon::show_context_menu`.
pub(all) enum TrayMenuItem {
  Action(id~ : UInt32, label~ : String, enabled~ : Bool, checked~ : Bool)
  Separator
}

///|
pub fn TrayMenuItem::action(
  id : UInt32,
  label : String,
  enabled~ : Bool = true,
  checked~ : Bool = false,
) -> TrayMenuItem {
  Action(id~, label~, enabled~, checked~)
}

///|
/// Load a shared system icon (`IDI_APPLICATION`, `IDI_SHIELD`, …). Shared
/// system icons must not be destroyed with `destroy_icon_handle`.
#cfg(platform="windows")
pub fn load_system_icon(
  resource_id~ : UInt32 = IDI_APPLICATION,
) -> UInt64 raise @Win32Runtime.Win32Failure {
  let h = win32_shell_load_system_icon_ffi(resource_id)
  if h == 0UL {
    @Win32Runtime.raise_win32_error(@Win32Runtime.get_last_error())
  }
  h
}

///|
#cfg(not(platform="windows"))
pub fn load_system_icon(
  resource_id~ : UInt32 = IDI_APPLICATION,
) -> UInt64 raise @Win32Runtime.Win32Failure {
  ignore(resource_id)
  raise @Win32Runtime.requires_windows("Shellapi.load_system_icon", 17763)
}

///|
/// Load an embedded resource icon from `hinstance` (`0UL` = current executable).
#cfg(platform="windows")
pub fn load_resource_icon(
  resource_id : UInt32,
  hinstance~ : UInt64 = 0UL,
) -> UInt64 raise @Win32Runtime.Win32Failure {
  let h = win32_shell_load_resource_icon_ffi(hinstance, resource_id)
  if h == 0UL {
    @Win32Runtime.raise_win32_error(@Win32Runtime.get_last_error())
  }
  h
}

///|
#cfg(not(platform="windows"))
pub fn load_resource_icon(
  resource_id : UInt32,
  hinstance~ : UInt64 = 0UL,
) -> UInt64 raise @Win32Runtime.Win32Failure {
  ignore(resource_id)
  ignore(hinstance)
  raise @Win32Runtime.requires_windows("Shellapi.load_resource_icon", 17763)
}

///|
/// Load an `.ico` file from disk (`LoadImageW(..., LR_LOADFROMFILE)`).
/// Destroy the returned `HICON` via `destroy_icon_handle` when no longer used.
#cfg(platform="windows")
pub fn load_icon_from_file(
  path : String,
  width~ : Int32 = 0,
  height~ : Int32 = 0,
) -> UInt64 raise @Win32Runtime.Win32Failure {
  let wide = @Win32Runtime.to_wide_cstr(path)
  let h = win32_shell_load_icon_file_ffi(wide, width, height)
  @Win32Runtime.keep_alive(wide)
  if h == 0UL {
    @Win32Runtime.raise_win32_error(@Win32Runtime.get_last_error())
  }
  h
}

///|
#cfg(not(platform="windows"))
pub fn load_icon_from_file(
  path : String,
  width~ : Int32 = 0,
  height~ : Int32 = 0,
) -> UInt64 raise @Win32Runtime.Win32Failure {
  ignore(path)
  ignore(width)
  ignore(height)
  raise @Win32Runtime.requires_windows("Shellapi.load_icon_from_file", 17763)
}

///|
/// Destroy an owned `HICON` handle (`DestroyIcon`).
#cfg(platform="windows")
pub fn destroy_icon_handle(hicon : UInt64) -> Bool {
  if hicon == 0UL {
    false
  } else {
    win32_shell_destroy_icon_ffi(hicon) != 0
  }
}

///|
#cfg(not(platform="windows"))
pub fn destroy_icon_handle(hicon : UInt64) -> Bool {
  ignore(hicon)
  false
}

///|
/// Display a caller-supplied `HMENU` popup menu for a tray icon (`SetForegroundWindow`
/// + `TrackPopupMenuEx(..., TPM_RETURNCMD)` + `PostMessageW(WM_NULL)`).
/// When `x`/`y` are omitted, the current cursor position (`GetCursorPos`) is used.
/// Returns the selected menu command ID, or `0U` if dismissed.
#cfg(platform="windows")
pub fn show_tray_popup_menu(
  hwnd : UInt64,
  hmenu : UInt64,
  x? : Int32,
  y? : Int32,
  flags~ : UInt32 = TPM_LEFTALIGN | TPM_RIGHTBUTTON,
) -> UInt32 raise @Win32Runtime.Win32Failure {
  if hwnd == 0UL || hmenu == 0UL {
    @Win32Runtime.raise_win32_error(87U) // ERROR_INVALID_PARAMETER
  }
  let (use_cursor, px, py) = match (x, y) {
    (Some(xv), Some(yv)) => (0, xv, yv)
    _ => (1, 0, 0)
  }
  win32_shell_track_tray_popup_ffi(hwnd, hmenu, use_cursor, px, py, flags)
}

///|
#cfg(not(platform="windows"))
pub fn show_tray_popup_menu(
  hwnd : UInt64,
  hmenu : UInt64,
  x? : Int32,
  y? : Int32,
  flags~ : UInt32 = TPM_LEFTALIGN | TPM_RIGHTBUTTON,
) -> UInt32 raise @Win32Runtime.Win32Failure {
  ignore(hwnd)
  ignore(hmenu)
  ignore(x)
  ignore(y)
  ignore(flags)
  raise @Win32Runtime.requires_windows("Shellapi.show_tray_popup_menu", 17763)
}

///|
/// Typed system tray icon managed via `Shell_NotifyIconW`.
pub struct TrayIcon {
  priv hwnd : UInt64
  priv id : UInt32
  priv mut callback_message : UInt32
  priv mut icon : UInt64
  priv mut owns_icon : Bool
  priv mut tooltip : String
  priv version4 : Bool
  priv mut added : Bool
}

///|
#cfg(platform="windows")
fn notify_icon_call(
  msg : UInt32,
  data : Bytes,
) -> Unit raise @Win32Runtime.Win32Failure {
  let ok = shell_notify_icon_w(msg, data)
  @Win32Runtime.keep_alive(data)
  if ok == 0 {
    let err = @Win32Runtime.get_last_error()
    @Win32Runtime.raise_win32_error(if err == 0U { 1460U } else { err })
  }
}

///|
#cfg(not(platform="windows"))
fn notify_icon_call(
  msg : UInt32,
  data : Bytes,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(msg)
  ignore(data)
  raise @Win32Runtime.requires_windows("Shellapi.TrayIcon", 17763)
}

///|
/// Add a tray icon (`NIM_ADD`) and optionally switch to `NOTIFYICON_VERSION_4`.
pub fn TrayIcon::add(
  hwnd : UInt64,
  id : UInt32,
  callback_message~ : UInt32 = 0x8001U,
  icon~ : UInt64 = 0UL,
  owns_icon~ : Bool = false,
  tooltip~ : String = "",
  use_version4~ : Bool = false,
) -> TrayIcon raise @Win32Runtime.Win32Failure {
  let mut flags = 0U
  if callback_message != 0U {
    flags = flags | NIF_MESSAGE
  }
  if icon != 0UL {
    flags = flags | NIF_ICON
  }
  if tooltip != "" {
    flags = flags | NIF_TIP
  }
  if use_version4 {
    flags = flags | NIF_SHOWTIP
  }
  let data = encode_notify_icon_data_w(
    hwnd,
    id,
    flags,
    callback_message~,
    icon~,
    tooltip~,
  )
  notify_icon_call(NIM_ADD, data)
  if use_version4 {
    errdefer {
      let del_data = encode_notify_icon_data_w(hwnd, id, 0U)
      notify_icon_call(NIM_DELETE, del_data) catch {
        _ => ()
      }
    }
    let ver_data = encode_notify_icon_data_w(
      hwnd,
      id,
      0U,
      version=NOTIFYICON_VERSION_4,
    )
    notify_icon_call(NIM_SETVERSION, ver_data)
  }
  {
    hwnd,
    id,
    callback_message,
    icon,
    owns_icon,
    tooltip,
    version4: use_version4,
    added: true,
  }
}

///|
pub fn TrayIcon::is_added(self : TrayIcon) -> Bool {
  self.added
}

///|
pub fn TrayIcon::hwnd(self : TrayIcon) -> UInt64 {
  self.hwnd
}

///|
pub fn TrayIcon::id(self : TrayIcon) -> UInt32 {
  self.id
}

///|
pub fn TrayIcon::callback_message(self : TrayIcon) -> UInt32 {
  self.callback_message
}

///|
pub fn TrayIcon::tooltip(self : TrayIcon) -> String {
  self.tooltip
}

///|
pub fn TrayIcon::decode_event(
  self : TrayIcon,
  wparam : UInt64,
  lparam : UInt64,
) -> TrayEvent {
  decode_tray_callback(wparam, lparam, version4=self.version4)
}

///|
pub fn TrayIcon::modify(
  self : TrayIcon,
  callback_message? : UInt32,
  icon? : UInt64,
  owns_icon~ : Bool = false,
  tooltip? : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  if !self.added {
    @Win32Runtime.raise_win32_error(6U) // ERROR_INVALID_HANDLE
  }
  let mut flags = 0U
  let cb = match callback_message {
    Some(m) => {
      flags = flags | NIF_MESSAGE
      m
    }
    None => self.callback_message
  }
  let hicon = match icon {
    Some(h) => {
      flags = flags | NIF_ICON
      h
    }
    None => self.icon
  }
  let tip = match tooltip {
    Some(t) => {
      flags = flags | NIF_TIP
      t
    }
    None => self.tooltip
  }
  if self.version4 {
    flags = flags | NIF_SHOWTIP
  }
  let data = encode_notify_icon_data_w(
    self.hwnd,
    self.id,
    flags,
    callback_message=cb,
    icon=hicon,
    tooltip=tip,
  )
  notify_icon_call(NIM_MODIFY, data)
  if icon is Some(new_icon) {
    if self.owns_icon && self.icon != 0UL && self.icon != new_icon {
      ignore(destroy_icon_handle(self.icon))
    }
    self.icon = new_icon
    self.owns_icon = owns_icon
  }
  self.callback_message = cb
  self.tooltip = tip
}

///|
pub fn TrayIcon::set_tooltip(
  self : TrayIcon,
  tooltip : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  self.modify(tooltip~)
}

///|
pub fn TrayIcon::set_icon(
  self : TrayIcon,
  icon : UInt64,
  owns_icon~ : Bool = false,
) -> Unit raise @Win32Runtime.Win32Failure {
  self.modify(icon~, owns_icon~)
}

///|
pub fn TrayIcon::set_callback_message(
  self : TrayIcon,
  callback_message : UInt32,
) -> Unit raise @Win32Runtime.Win32Failure {
  self.modify(callback_message~)
}

///|
pub fn TrayIcon::show_balloon(
  self : TrayIcon,
  title : String,
  message : String,
  info_flags~ : UInt32 = NIIF_INFO,
) -> Unit raise @Win32Runtime.Win32Failure {
  if !self.added {
    @Win32Runtime.raise_win32_error(6U)
  }
  let flags = NIF_INFO | (if self.version4 { NIF_SHOWTIP } else { 0U })
  let data = encode_notify_icon_data_w(
    self.hwnd,
    self.id,
    flags,
    info=message,
    info_title=title,
    info_flags~,
  )
  notify_icon_call(NIM_MODIFY, data)
}

///|
/// Show an existing caller-owned `HMENU` anchored to this tray icon's window.
pub fn TrayIcon::show_hmenu(
  self : TrayIcon,
  hmenu : UInt64,
  x? : Int32,
  y? : Int32,
  flags~ : UInt32 = TPM_LEFTALIGN | TPM_RIGHTBUTTON,
) -> UInt32 raise @Win32Runtime.Win32Failure {
  show_tray_popup_menu(self.hwnd, hmenu, x?, y?, flags~)
}

///|
/// Build a temporary popup `HMENU` from `items`, show it at `(x, y)` (or cursor),
/// and destroy the `HMENU` before returning the chosen item ID (`None` if dismissed).
#cfg(platform="windows")
pub fn TrayIcon::show_context_menu(
  self : TrayIcon,
  items : ArrayView[TrayMenuItem],
  x? : Int32,
  y? : Int32,
  flags~ : UInt32 = TPM_LEFTALIGN | TPM_RIGHTBUTTON,
) -> UInt32? raise @Win32Runtime.Win32Failure {
  let hmenu = win32_shell_create_popup_menu_ffi()
  if hmenu == 0UL {
    @Win32Runtime.raise_win32_error(@Win32Runtime.get_last_error())
  }
  defer ignore(win32_shell_destroy_menu_ffi(hmenu))
  for item in items {
    match item {
      Separator =>
        if win32_shell_append_menu_w_ffi(
            hmenu,
            TRAY_MF_SEPARATOR,
            0UL,
            Bytes::make(2, b'\x00'),
          ) ==
          0 {
          @Win32Runtime.raise_win32_error(@Win32Runtime.get_last_error())
        }
      Action(id~, label~, enabled~, checked~) => {
        let mut mflags = TRAY_MF_STRING
        if !enabled {
          mflags = mflags | TRAY_MF_GRAYED | TRAY_MF_DISABLED
        }
        if checked {
          mflags = mflags | TRAY_MF_CHECKED
        }
        let wide = @Win32Runtime.to_wide_cstr(label)
        let ok = win32_shell_append_menu_w_ffi(
          hmenu,
          mflags,
          id.to_uint64(),
          wide,
        )
        @Win32Runtime.keep_alive(wide)
        if ok == 0 {
          @Win32Runtime.raise_win32_error(@Win32Runtime.get_last_error())
        }
      }
    }
  }
  let chosen = show_tray_popup_menu(self.hwnd, hmenu, x?, y?, flags~)
  if chosen == 0U {
    None
  } else {
    Some(chosen)
  }
}

///|
#cfg(not(platform="windows"))
pub fn TrayIcon::show_context_menu(
  self : TrayIcon,
  items : ArrayView[TrayMenuItem],
  x? : Int32,
  y? : Int32,
  flags~ : UInt32 = TPM_LEFTALIGN | TPM_RIGHTBUTTON,
) -> UInt32? raise @Win32Runtime.Win32Failure {
  ignore(self)
  ignore(items)
  ignore(x)
  ignore(y)
  ignore(flags)
  let _ = TRAY_MF_STRING
  let _ = TRAY_MF_GRAYED
  let _ = TRAY_MF_DISABLED
  let _ = TRAY_MF_CHECKED
  let _ = TRAY_MF_SEPARATOR
  raise @Win32Runtime.requires_windows(
    "Shellapi.TrayIcon::show_context_menu", 17763,
  )
}

///|
/// Remove the tray icon (`NIM_DELETE`) and destroy any owned icon handle. Idempotent.
pub fn TrayIcon::remove(self : TrayIcon) -> Unit {
  if self.added {
    self.added = false
    let data = encode_notify_icon_data_w(self.hwnd, self.id, 0U)
    notify_icon_call(NIM_DELETE, data) catch {
      _ => ()
    }
  }
  if self.owns_icon && self.icon != 0UL {
    ignore(destroy_icon_handle(self.icon))
    self.icon = 0UL
    self.owns_icon = false
  }
}
