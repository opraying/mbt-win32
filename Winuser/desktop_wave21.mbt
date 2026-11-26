///|
/// - **Overlay**: raii-async
///
/// Wave 21 Desktop OS Primitives:
/// - Multi-monitor enumeration (`enum_display_monitors`, `monitor_info`, `monitor_for_window`)
/// - Per-monitor DPI scaling (`dpi_for_monitor`, `dpi_scale_for_monitor`, `dpi_scale_for_window`, `Window::dpi_scale`)
/// - Secondary top-level window creation & multi-window lifecycle (`Window::create_secondary`, `WindowManager`)
/// - Typed global hotkeys (`register_hot_key`, `unregister_hot_key`, `decode_wm_hotkey`, `GlobalHotkey`).

///|
pub const MONITOR_DEFAULTTONULL : UInt32 = 0U

///|
pub const MONITOR_DEFAULTTOPRIMARY : UInt32 = 1U

///|
pub const MONITOR_DEFAULTTONEAREST : UInt32 = 2U

///|
pub const MONITORINFOF_PRIMARY : UInt32 = 1U

///|
pub const MDT_EFFECTIVE_DPI : Int32 = 0

///|
pub const MDT_ANGULAR_DPI : Int32 = 1

///|
pub const MDT_RAW_DPI : Int32 = 2

///|
pub const DEFAULT_DPI : UInt32 = 96U

///|
/// `RegisterHotKey` no-modifier constant (`0`).
pub const MOD_NONE : UInt32 = 0U

///|
#cfg(platform="windows")
#borrow(out_handles)
extern "C" fn win32_winuser_enum_display_monitors_ffi(
  out_handles : FixedArray[Byte],
  max_count : Int32,
) -> Int32 = "win32_winuser_enum_display_monitors"

///|
#cfg(platform="windows")
#borrow(out_meta_36b, out_name_64b)
extern "C" fn win32_winuser_get_monitor_info_ex_ffi(
  hmonitor : UInt64,
  out_meta_36b : FixedArray[Byte],
  out_name_64b : FixedArray[Byte],
) -> Int32 = "win32_winuser_get_monitor_info_ex"

///|
#cfg(platform="windows")
#borrow(out_dpi_8b)
extern "C" fn win32_winuser_get_dpi_for_monitor_ffi(
  hmonitor : UInt64,
  dpi_type : Int32,
  out_dpi_8b : FixedArray[Byte],
) -> Int32 = "win32_winuser_get_dpi_for_monitor"

///|
#cfg(platform="windows")
extern "C" fn win32_winuser_monitor_from_point_ffi(
  x : Int32,
  y : Int32,
  flags : UInt32,
) -> UInt64 = "win32_winuser_monitor_from_point"

///|
#cfg(platform="windows")
extern "C" fn win32_winuser_monitor_from_rect_ffi(
  left : Int32,
  top : Int32,
  right : Int32,
  bottom : Int32,
  flags : UInt32,
) -> UInt64 = "win32_winuser_monitor_from_rect"

///|
/// Convert raw DPI (e.g. `96`, `144`, `192`) to a scale factor (`1.0`, `1.5`, `2.0`).
pub fn dpi_to_scale(dpi : UInt32) -> Double {
  if dpi == 0U {
    1.0
  } else {
    dpi.to_double() / 96.0
  }
}

///|
/// Metadata + DPI scale for a display monitor (`HMONITOR`).
pub(all) struct DisplayMonitorInfo {
  hmonitor : UInt64
  bounds : @Win32Runtime.Rect
  work_area : @Win32Runtime.Rect
  is_primary : Bool
  dpi_x : UInt32
  dpi_y : UInt32
  scale_factor : Double
  device_name : String
}

///|
pub fn DisplayMonitorInfo::scale_x(self : DisplayMonitorInfo) -> Double {
  dpi_to_scale(self.dpi_x)
}

///|
pub fn DisplayMonitorInfo::scale_y(self : DisplayMonitorInfo) -> Double {
  dpi_to_scale(self.dpi_y)
}

///|
pub fn DisplayMonitorInfo::width(self : DisplayMonitorInfo) -> Int32 {
  self.bounds.width()
}

///|
pub fn DisplayMonitorInfo::height(self : DisplayMonitorInfo) -> Int32 {
  self.bounds.height()
}

///|
pub fn DisplayMonitorInfo::work_width(self : DisplayMonitorInfo) -> Int32 {
  self.work_area.width()
}

///|
pub fn DisplayMonitorInfo::work_height(self : DisplayMonitorInfo) -> Int32 {
  self.work_area.height()
}

///|
/// Query per-monitor `(dpi_x, dpi_y)` via `GetDpiForMonitor` (lazy `shcore.dll`).
/// Falls back to `(96, 96)` on invalid handles or off Windows.
#cfg(platform="windows")
pub fn dpi_for_monitor(
  hmonitor : UInt64,
  dpi_type~ : Int32 = MDT_EFFECTIVE_DPI,
) -> (UInt32, UInt32) {
  if hmonitor == 0UL {
    return (DEFAULT_DPI, DEFAULT_DPI)
  }
  let out = FixedArray::make(8, b'\x00')
  let ok = win32_winuser_get_dpi_for_monitor_ffi(hmonitor, dpi_type, out)
  let dx = @Win32Runtime.read_u32_le_fixed(out, 0)
  let dy = @Win32Runtime.read_u32_le_fixed(out, 4)
  @Win32Runtime.keep_alive_fixed(out)
  if ok == 0 || dx == 0U || dy == 0U {
    (DEFAULT_DPI, DEFAULT_DPI)
  } else {
    (dx, dy)
  }
}

///|
#cfg(not(platform="windows"))
pub fn dpi_for_monitor(
  hmonitor : UInt64,
  dpi_type~ : Int32 = MDT_EFFECTIVE_DPI,
) -> (UInt32, UInt32) {
  ignore(hmonitor)
  ignore(dpi_type)
  (DEFAULT_DPI, DEFAULT_DPI)
}

///|
/// Return the horizontal DPI scale factor for `hmonitor` (`dpi_x / 96.0`).
pub fn dpi_scale_for_monitor(
  hmonitor : UInt64,
  dpi_type~ : Int32 = MDT_EFFECTIVE_DPI,
) -> Double {
  let (dx, _) = dpi_for_monitor(hmonitor, dpi_type~)
  dpi_to_scale(dx)
}

///|
/// Return the DPI scale factor for `hwnd` (`GetDpiForWindow(hwnd) / 96.0`).
pub fn dpi_scale_for_window(hwnd : UInt64) -> Double {
  if hwnd == 0UL {
    1.0
  } else {
    dpi_to_scale(dpi_for_window(hwnd))
  }
}

///|
/// Query full `DisplayMonitorInfo` (`MONITORINFOEXW` + per-monitor DPI) for `hmonitor`.
#cfg(platform="windows")
pub fn monitor_info(
  hmonitor : UInt64,
  dpi_type~ : Int32 = MDT_EFFECTIVE_DPI,
) -> DisplayMonitorInfo raise @Win32Runtime.Win32Failure {
  if hmonitor == 0UL {
    @Win32Runtime.raise_win32_error(TK_ERROR_INVALID_WINDOW_HANDLE)
  }
  let meta = FixedArray::make(36, b'\x00')
  let name_buf = FixedArray::make(64, b'\x00')
  let ok = win32_winuser_get_monitor_info_ex_ffi(hmonitor, meta, name_buf)
  if ok == 0 {
    @Win32Runtime.keep_alive_fixed(meta)
    @Win32Runtime.keep_alive_fixed(name_buf)
    @Win32Runtime.raise_win32_error(@Win32Runtime.get_last_error())
  }
  let bounds = @Win32Runtime.Rect::new(
    @Win32Runtime.read_i32_le_fixed(meta, 0),
    @Win32Runtime.read_i32_le_fixed(meta, 4),
    @Win32Runtime.read_i32_le_fixed(meta, 8),
    @Win32Runtime.read_i32_le_fixed(meta, 12),
  )
  let work_area = @Win32Runtime.Rect::new(
    @Win32Runtime.read_i32_le_fixed(meta, 16),
    @Win32Runtime.read_i32_le_fixed(meta, 20),
    @Win32Runtime.read_i32_le_fixed(meta, 24),
    @Win32Runtime.read_i32_le_fixed(meta, 28),
  )
  let flags = @Win32Runtime.read_u32_le_fixed(meta, 32)
  let device_name = @Win32Runtime.from_wide_fixed(name_buf)
  @Win32Runtime.keep_alive_fixed(meta)
  @Win32Runtime.keep_alive_fixed(name_buf)
  let (dpi_x, dpi_y) = dpi_for_monitor(hmonitor, dpi_type~)
  {
    hmonitor,
    bounds,
    work_area,
    is_primary: (flags & MONITORINFOF_PRIMARY) != 0U,
    dpi_x,
    dpi_y,
    scale_factor: dpi_to_scale(dpi_x),
    device_name,
  }
}

///|
#cfg(not(platform="windows"))
pub fn monitor_info(
  hmonitor : UInt64,
  dpi_type~ : Int32 = MDT_EFFECTIVE_DPI,
) -> DisplayMonitorInfo raise @Win32Runtime.Win32Failure {
  ignore(hmonitor)
  ignore(dpi_type)
  raise @Win32Runtime.requires_windows("Winuser.monitor_info", 17763)
}

///|
/// Enumerate all active display monitors (`EnumDisplayMonitors` + `GetMonitorInfoW` + `GetDpiForMonitor`).
#cfg(platform="windows")
pub fn enum_display_monitors() -> Array[DisplayMonitorInfo] raise @Win32Runtime.Win32Failure {
  let mut cap = 16
  let mut handles = FixedArray::make(cap * 8, b'\x00')
  let total = win32_winuser_enum_display_monitors_ffi(handles, cap)
  if total < 0 {
    @Win32Runtime.keep_alive_fixed(handles)
    @Win32Runtime.raise_win32_error(@Win32Runtime.get_last_error())
  }
  let mut count = total
  if count > cap {
    cap = count
    handles = FixedArray::make(cap * 8, b'\x00')
    count = win32_winuser_enum_display_monitors_ffi(handles, cap)
    if count < 0 {
      @Win32Runtime.keep_alive_fixed(handles)
      @Win32Runtime.raise_win32_error(@Win32Runtime.get_last_error())
    }
    if count > cap {
      count = cap
    }
  }
  let res : Array[DisplayMonitorInfo] = Array(capacity=count)
  for i in 0..<count {
    let hmon = @Win32Runtime.read_u64_le_fixed(handles, i * 8)
    if hmon != 0UL {
      res.push(monitor_info(hmon))
    }
  }
  @Win32Runtime.keep_alive_fixed(handles)
  res
}

///|
#cfg(not(platform="windows"))
pub fn enum_display_monitors() -> Array[DisplayMonitorInfo] raise @Win32Runtime.Win32Failure {
  raise @Win32Runtime.requires_windows("Winuser.enum_display_monitors", 17763)
}

///|
/// Look up the `HMONITOR` containing screen point `(x, y)` (`MonitorFromPoint`).
#cfg(platform="windows")
pub fn monitor_from_point(
  x : Int32,
  y : Int32,
  flags~ : UInt32 = MONITOR_DEFAULTTONEAREST,
) -> UInt64 {
  win32_winuser_monitor_from_point_ffi(x, y, flags)
}

///|
#cfg(not(platform="windows"))
pub fn monitor_from_point(
  x : Int32,
  y : Int32,
  flags~ : UInt32 = MONITOR_DEFAULTTONEAREST,
) -> UInt64 {
  ignore(x)
  ignore(y)
  ignore(flags)
  0UL
}

///|
/// Look up the `HMONITOR` with the largest intersection with `rect` (`MonitorFromRect`).
#cfg(platform="windows")
pub fn monitor_from_rect(
  rect : @Win32Runtime.Rect,
  flags~ : UInt32 = MONITOR_DEFAULTTONEAREST,
) -> UInt64 {
  win32_winuser_monitor_from_rect_ffi(
    rect.left,
    rect.top,
    rect.right,
    rect.bottom,
    flags,
  )
}

///|
#cfg(not(platform="windows"))
pub fn monitor_from_rect(
  rect : @Win32Runtime.Rect,
  flags~ : UInt32 = MONITOR_DEFAULTTONEAREST,
) -> UInt64 {
  ignore(rect)
  ignore(flags)
  0UL
}

///|
/// Query `DisplayMonitorInfo` for the monitor hosting `hwnd` (`MonitorFromWindow`).
#cfg(platform="windows")
pub fn monitor_for_window(
  hwnd : UInt64,
  flags~ : UInt32 = MONITOR_DEFAULTTONEAREST,
) -> DisplayMonitorInfo raise @Win32Runtime.Win32Failure {
  let hmon = monitor_from_window(hwnd, flags)
  if hmon == 0UL {
    @Win32Runtime.raise_win32_error(TK_ERROR_INVALID_WINDOW_HANDLE)
  }
  monitor_info(hmon)
}

///|
#cfg(not(platform="windows"))
pub fn monitor_for_window(
  hwnd : UInt64,
  flags~ : UInt32 = MONITOR_DEFAULTTONEAREST,
) -> DisplayMonitorInfo raise @Win32Runtime.Win32Failure {
  ignore(hwnd)
  ignore(flags)
  raise @Win32Runtime.requires_windows("Winuser.monitor_for_window", 17763)
}

///|
/// DPI scale factor for this window (`dpi() / 96.0`).
pub fn Window::dpi_scale(
  self : Window,
) -> Double raise @Win32Runtime.Win32Failure {
  dpi_to_scale(self.dpi())
}

///|
/// Display monitor hosting this window.
pub fn Window::monitor(
  self : Window,
  flags~ : UInt32 = MONITOR_DEFAULTTONEAREST,
) -> DisplayMonitorInfo raise @Win32Runtime.Win32Failure {
  monitor_for_window(self.live_hwnd(), flags~)
}

///|
/// Compute a rectangle of size `(width, height)` centered within `work_area`.
pub fn center_rect_in_work_area(
  work_area : @Win32Runtime.Rect,
  width : Int32,
  height : Int32,
) -> @Win32Runtime.Rect {
  let w = if width < 0 { 0 } else { width }
  let h = if height < 0 { 0 } else { height }
  let x = work_area.left + (work_area.width() - w) / 2
  let y = work_area.top + (work_area.height() - h) / 2
  @Win32Runtime.Rect::new(x, y, x + w, y + h)
}

///|
/// Center this window on `monitor` (defaults to the monitor currently hosting `self`).
pub fn Window::center_on_monitor(
  self : Window,
  monitor? : DisplayMonitorInfo,
) -> Unit raise @Win32Runtime.Win32Failure {
  let mon = match monitor {
    Some(m) => m
    None => self.monitor()
  }
  let cur = self.bounds()
  let centered = center_rect_in_work_area(
    mon.work_area,
    cur.width(),
    cur.height(),
  )
  self.set_bounds(centered)
}

///|
/// Create a secondary (owned or independent) top-level `Window` with optional
/// target `monitor` placement, `centered` positioning, and initial `visible` flag.
pub fn Window::create_secondary(
  cls : WindowClass,
  title : String,
  owner? : Window,
  rect? : @Win32Runtime.Rect,
  monitor? : DisplayMonitorInfo,
  centered~ : Bool = false,
  style~ : UInt32 = WS_OVERLAPPEDWINDOW,
  ex_style~ : UInt32 = 0U,
  visible~ : Bool = false,
  handler? : @Win32Runtime.WndProc,
) -> Window raise @Win32Runtime.Win32Failure {
  let owner_hwnd = match owner {
    Some(o) => if o.is_alive() { o.hwnd() } else { 0UL }
    None => 0UL
  }
  let eff_style = if visible { style | WS_VISIBLE } else { style }
  let base_rect = match rect {
    Some(r) =>
      if centered {
        match monitor {
          Some(m) =>
            center_rect_in_work_area(m.work_area, r.width(), r.height())
          None => r
        }
      } else {
        match monitor {
          Some(m) =>
            @Win32Runtime.Rect::new(
              m.work_area.left + r.left,
              m.work_area.top + r.top,
              m.work_area.left + r.left + r.width(),
              m.work_area.top + r.top + r.height(),
            )
          None => r
        }
      }
    None =>
      match monitor {
        Some(m) =>
          if centered {
            center_rect_in_work_area(m.work_area, 640, 480)
          } else {
            @Win32Runtime.Rect::new(
              m.work_area.left + 40,
              m.work_area.top + 40,
              m.work_area.left + 680,
              m.work_area.top + 520,
            )
          }
        None => @Win32Runtime.Rect::new(CW_USEDEFAULT, CW_USEDEFAULT, 640, 480)
      }
  }
  let win = Window::new(
    cls,
    title,
    style=eff_style,
    ex_style~,
    rect=base_rect,
    parent=owner_hwnd,
    handler?,
  )
  if centered && monitor is None {
    win.center_on_monitor()
  }
  win
}

///|
/// Multi-window coordinator sharing a registered `WindowClass`, tracking active
/// top-level windows by `HWND`, and optionally posting `WM_QUIT` when the last
/// managed window closes.
pub struct WindowManager {
  priv cls : WindowClass
  priv windows : Map[UInt64, Window]
  priv quit_when_empty : Bool
  priv mut disposed : Bool
}

///|
pub fn WindowManager::new(
  class_name : String,
  quit_when_empty~ : Bool = true,
  style~ : UInt32 = 0U,
  default_handler? : @Win32Runtime.WndProc,
) -> WindowManager raise @Win32Runtime.Win32Failure {
  let proc : @Win32Runtime.WndProc = match default_handler {
    Some(h) => h
    None => fn(_h, _msg, _wp, _lp) { @Win32Runtime.WNDPROC_DEFAULT }
  }
  let cls = WindowClass::register(class_name, proc, style~)
  { cls, windows: Map([]), quit_when_empty, disposed: false, }
}

///|
pub fn WindowManager::create_window(
  self : WindowManager,
  title : String,
  owner? : Window,
  rect? : @Win32Runtime.Rect,
  monitor? : DisplayMonitorInfo,
  centered~ : Bool = false,
  style~ : UInt32 = WS_OVERLAPPEDWINDOW,
  ex_style~ : UInt32 = 0U,
  visible~ : Bool = false,
  handler? : @Win32Runtime.WndProc,
) -> Window raise @Win32Runtime.Win32Failure {
  if self.disposed {
    @Win32Runtime.raise_win32_error(TK_ERROR_CLASS_DOES_NOT_EXIST)
  }
  let win = Window::create_secondary(
    self.cls,
    title,
    owner?,
    rect?,
    monitor?,
    centered~,
    style~,
    ex_style~,
    visible~,
    handler?,
  )
  let hwnd = win.hwnd()
  self.windows.set(hwnd, win)
  ignore(
    win.on_message(TK_WM_NCDESTROY, fn(_wp, _lp) {
      self.windows.remove(hwnd)
      if self.quit_when_empty && self.windows.length() == 0 {
        post_quit(0)
      }
      None
    }),
  )
  win
}

///|
pub fn WindowManager::live_count(self : WindowManager) -> Int32 {
  let mut count = 0
  for _, w in self.windows {
    if w.is_alive() {
      count += 1
    }
  }
  count
}

///|
pub fn WindowManager::windows(self : WindowManager) -> Array[Window] {
  let out : Array[Window] = []
  for _, w in self.windows {
    if w.is_alive() {
      out.push(w)
    }
  }
  out
}

///|
pub fn WindowManager::window_by_hwnd(
  self : WindowManager,
  hwnd : UInt64,
) -> Window? {
  match self.windows.get(hwnd) {
    Some(w) if w.is_alive() => Some(w)
    _ => None
  }
}

///|
pub fn WindowManager::close_all(self : WindowManager) -> Unit {
  let list = self.windows()
  for w in list {
    w.close() catch {
      _ => ()
    }
  }
  self.windows.clear()
}

///|
pub fn WindowManager::run_loop(
  self : WindowManager,
) -> Int32 raise @Win32Runtime.Win32Failure {
  if self.disposed {
    return 0
  }
  run_message_loop()
}

///|
/// Close all managed windows and unregister the shared `WindowClass` (idempotent).
pub fn WindowManager::dispose(self : WindowManager) -> Unit {
  if self.disposed {
    return
  }
  self.disposed = true
  self.close_all()
  self.cls.unregister() catch {
    _ => ()
  }
}

///|
/// Register a system-wide global hotkey (`RegisterHotKey`), raising `Win32Failure`
/// on failure (or `RequiresWindows` off Windows).
#cfg(platform="windows")
pub fn register_hot_key(
  hwnd : UInt64,
  id : Int32,
  modifiers : UInt32,
  vk : UInt32,
) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_win32_bool(register_hot_key_sys(hwnd, id, modifiers, vk))
}

///|
#cfg(not(platform="windows"))
pub fn register_hot_key(
  hwnd : UInt64,
  id : Int32,
  modifiers : UInt32,
  vk : UInt32,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(hwnd)
  ignore(id)
  ignore(modifiers)
  ignore(vk)
  raise @Win32Runtime.requires_windows("Winuser.register_hot_key", 17763)
}

///|
/// Unregister a system-wide global hotkey (`UnregisterHotKey`), raising
/// `Win32Failure` on failure (or `RequiresWindows` off Windows).
#cfg(platform="windows")
pub fn unregister_hot_key(
  hwnd : UInt64,
  id : Int32,
) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_win32_bool(unregister_hot_key_sys(hwnd, id))
}

///|
#cfg(not(platform="windows"))
pub fn unregister_hot_key(
  hwnd : UInt64,
  id : Int32,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(hwnd)
  ignore(id)
  raise @Win32Runtime.requires_windows("Winuser.unregister_hot_key", 17763)
}

///|
/// Decoded `WM_HOTKEY` payload (`wParam = id`, `lParam = LOWORD(modifiers) | HIWORD(vk)`).
#derive(Eq, Debug)
pub(all) struct HotkeyEvent {
  id : Int32
  modifiers : UInt32
  virtual_key : UInt32
}

///|
pub extend HotkeyEvent with Eq::{equal, not_equal}

///|
pub extend HotkeyEvent with @debug.Debug::{to_repr}

///|
pub fn HotkeyEvent::has_alt(self : HotkeyEvent) -> Bool {
  (self.modifiers & MOD_ALT) != 0U
}

///|
pub fn HotkeyEvent::has_control(self : HotkeyEvent) -> Bool {
  (self.modifiers & MOD_CONTROL) != 0U
}

///|
pub fn HotkeyEvent::has_shift(self : HotkeyEvent) -> Bool {
  (self.modifiers & MOD_SHIFT) != 0U
}

///|
pub fn HotkeyEvent::has_win(self : HotkeyEvent) -> Bool {
  (self.modifiers & MOD_WIN) != 0U
}

///|
/// Decode `WM_HOTKEY` `(wparam, lparam)` into a typed `HotkeyEvent`.
pub fn decode_wm_hotkey(wparam : UInt64, lparam : UInt64) -> HotkeyEvent {
  let id = (wparam & 0xFFFF_FFFFUL).to_uint().reinterpret_as_int()
  let modifiers = (lparam & 0xFFFFUL).to_uint()
  let virtual_key = ((lparam >> 16) & 0xFFFFUL).to_uint()
  { id, modifiers, virtual_key, }
}

///|
/// Owned global hotkey registration (`register_hot_key` / `unregister_hot_key`).
pub struct GlobalHotkey {
  priv hwnd : UInt64
  priv id : Int32
  priv modifiers : UInt32
  priv virtual_key : UInt32
  priv mut registered : Bool
}

///|
pub fn GlobalHotkey::register(
  hwnd : UInt64,
  id : Int32,
  modifiers : UInt32,
  vk : UInt32,
) -> GlobalHotkey raise @Win32Runtime.Win32Failure {
  register_hot_key(hwnd, id, modifiers, vk)
  { hwnd, id, modifiers, virtual_key: vk, registered: true, }
}

///|
pub fn GlobalHotkey::unregister(self : GlobalHotkey) -> Unit {
  if !self.registered {
    return
  }
  self.registered = false
  unregister_hot_key(self.hwnd, self.id) catch {
    _ => ()
  }
}

///|
pub fn GlobalHotkey::is_registered(self : GlobalHotkey) -> Bool {
  self.registered
}

///|
pub fn GlobalHotkey::id(self : GlobalHotkey) -> Int32 {
  self.id
}

///|
pub fn GlobalHotkey::modifiers(self : GlobalHotkey) -> UInt32 {
  self.modifiers
}

///|
pub fn GlobalHotkey::virtual_key(self : GlobalHotkey) -> UInt32 {
  self.virtual_key
}
