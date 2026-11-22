///|
/// Win32 WNDPROC callback trampoline dispatch table.
///
/// C (`runtime.c`) exports a real `LRESULT CALLBACK win32_wndproc_trampoline`
/// whose address is obtained via `wndproc_addr()` for `WNDCLASSEXW.lpfnWndProc`.
/// On each window message, the C trampoline acquires the MoonBit GIL, invokes
/// `win32_mbt_wndproc_dispatch`, releases the GIL, and falls back to
/// `DefWindowProcW` whenever the handler returns `WNDPROC_DEFAULT` (or no
/// handler is registered).

///|
/// Window procedure callback type: `(hwnd, msg, wparam, lparam) -> LRESULT`.
/// Return `WNDPROC_DEFAULT` to delegate the message to `DefWindowProcW`.
pub type WndProc = (UInt64, UInt32, UInt64, UInt64) -> Int64

///|
/// Sentinel `LRESULT` (`INT64_MIN`) telling `win32_wndproc_trampoline` to fall
/// back to `DefWindowProcW` (on Windows) or `0` (on non-Windows host tests).
pub const WNDPROC_DEFAULT : Int64 = -9223372036854775808L

///|
let wndproc_handlers : Map[UInt64, WndProc] = Map([])

///|
let default_wndproc : Ref[WndProc?] = { val: None }

///|
let wndproc_bound : Ref[Bool] = { val: false }

///|
extern "C" fn win32_wndproc_bind_dispatch(
  cb : FuncRef[(UInt64, UInt32, UInt64, UInt64) -> Int64],
) -> Unit = "win32_wndproc_bind_dispatch"

///|
extern "C" fn win32_wndproc_trampoline_addr() -> UInt64 = "win32_wndproc_trampoline_addr"

///|
/// Exported MoonBit WNDPROC dispatcher invoked by `win32_wndproc_trampoline`
/// while holding the MoonBit GIL.
pub fn win32_mbt_wndproc_dispatch(
  hwnd : UInt64,
  msg : UInt32,
  wparam : UInt64,
  lparam : UInt64,
) -> Int64 {
  match wndproc_handlers.get(hwnd) {
    Some(handler) => handler(hwnd, msg, wparam, lparam)
    None =>
      match default_wndproc.val {
        Some(handler) => handler(hwnd, msg, wparam, lparam)
        None => WNDPROC_DEFAULT
      }
  }
}

///|
fn ensure_wndproc_bound() -> Unit {
  if !wndproc_bound.val {
    wndproc_bound.val = true
    win32_wndproc_bind_dispatch(fn(hwnd, msg, wparam, lparam) {
      win32_mbt_wndproc_dispatch(hwnd, msg, wparam, lparam)
    })
  }
}

///|
fn init {
  ensure_wndproc_bound()
  ensure_subclassproc_bound()
}

///|
/// `SUBCLASSPROC` callback type: `(hwnd, msg, wparam, lparam, u_id_subclass, dw_ref_data) -> LRESULT`.
/// Return `SUBCLASSPROC_DEFAULT` (`WNDPROC_DEFAULT`) to delegate to `DefSubclassProc`.
pub type SubclassProc = (UInt64, UInt32, UInt64, UInt64, UInt64, UInt64) -> Int64

///|
pub const SUBCLASSPROC_DEFAULT : Int64 = -9223372036854775808L

///|
let subclassproc_handlers : Map[(UInt64, UInt64), SubclassProc] = Map([])

///|
let default_subclassproc : Ref[SubclassProc?] = { val: None }

///|
let subclassproc_bound : Ref[Bool] = { val: false }

///|
extern "C" fn win32_subclassproc_bind_dispatch(
  cb : FuncRef[(UInt64, UInt32, UInt64, UInt64, UInt64, UInt64) -> Int64],
) -> Unit = "win32_subclassproc_bind_dispatch"

///|
extern "C" fn win32_subclassproc_trampoline_addr() -> UInt64 = "win32_subclassproc_trampoline_addr"

///|
pub fn win32_mbt_subclassproc_dispatch(
  hwnd : UInt64,
  msg : UInt32,
  wparam : UInt64,
  lparam : UInt64,
  u_id_subclass : UInt64,
  dw_ref_data : UInt64,
) -> Int64 {
  match subclassproc_handlers.get((hwnd, u_id_subclass)) {
    Some(handler) => handler(hwnd, msg, wparam, lparam, u_id_subclass, dw_ref_data)
    None =>
      match default_subclassproc.val {
        Some(handler) => handler(hwnd, msg, wparam, lparam, u_id_subclass, dw_ref_data)
        None => SUBCLASSPROC_DEFAULT
      }
  }
}

///|
fn ensure_subclassproc_bound() -> Unit {
  if !subclassproc_bound.val {
    subclassproc_bound.val = true
    win32_subclassproc_bind_dispatch(fn(hwnd, msg, wparam, lparam, uid, ref_data) {
      win32_mbt_subclassproc_dispatch(hwnd, msg, wparam, lparam, uid, ref_data)
    })
  }
}

///|
/// Register a `SUBCLASSPROC` handler keyed by `(hwnd, u_id_subclass)`.
pub fn register_subclassproc(
  hwnd : UInt64,
  u_id_subclass : UInt64,
  handler : SubclassProc,
) -> Unit {
  ensure_subclassproc_bound()
  subclassproc_handlers[(hwnd, u_id_subclass)] = handler
}

///|
/// Unregister a `SUBCLASSPROC` handler keyed by `(hwnd, u_id_subclass)`.
pub fn unregister_subclassproc(hwnd : UInt64, u_id_subclass : UInt64) -> Unit {
  subclassproc_handlers.remove((hwnd, u_id_subclass))
}

///|
/// Set or clear the fallback `SUBCLASSPROC` handler.
pub fn set_default_subclassproc(handler : SubclassProc?) -> Unit {
  ensure_subclassproc_bound()
  default_subclassproc.val = handler
}

///|
/// Address of `win32_subclassproc_trampoline` for `SetWindowSubclass`.
pub fn subclassproc_addr() -> UInt64 {
  ensure_subclassproc_bound()
  win32_subclassproc_trampoline_addr()
}

///|
/// Number of currently registered `SUBCLASSPROC` handlers (leak checks).
pub fn registered_subclassproc_count() -> Int {
  subclassproc_handlers.length()
}

///|
/// Register a per-HWND window procedure handler.
pub fn register_wndproc(hwnd : UInt64, handler : WndProc) -> Unit {
  ensure_wndproc_bound()
  wndproc_handlers[hwnd] = handler
}

///|
/// Unregister a per-HWND window procedure handler.
pub fn unregister_wndproc(hwnd : UInt64) -> Unit {
  wndproc_handlers.remove(hwnd)
}

///|
/// Set (or clear with `None`) the fallback/default window procedure used for
/// HWNDs not present in the per-HWND table — notably during `CreateWindowExW`
/// when `WM_NCCREATE` / `WM_CREATE` fire before the `HWND` is returned.
pub fn set_default_wndproc(handler : WndProc?) -> Unit {
  ensure_wndproc_bound()
  default_wndproc.val = handler
}

///|
/// Address of the C `win32_wndproc_trampoline` function, suitable for storing
/// in `WNDCLASSEXW.lpfnWndProc`.
pub fn wndproc_addr() -> UInt64 {
  ensure_wndproc_bound()
  win32_wndproc_trampoline_addr()
}

///|
/// Number of currently registered per-HWND handlers (useful for leak checks).
pub fn registered_wndproc_count() -> Int {
  wndproc_handlers.length()
}

///|
#borrow(msg)
extern "C" fn win32_get_message_w_nogil(
  msg : Bytes,
  hwnd : UInt64,
  filter_min : UInt32,
  filter_max : UInt32,
) -> Int32 = "win32_get_message_w_nogil"

///|
/// `GetMessageW` that releases the MoonBit GIL while blocked, so worker
/// threads (`spawn_thread`) and cross-thread `SendMessage` callbacks can run
/// while a message loop waits. `msg` must be a writable `MSG` buffer
/// (48 bytes on x64). Returns `GetMessageW`'s `BOOL`: `> 0` message,
/// `0` `WM_QUIT`, `-1` error (see `get_last_error`). On non-Windows hosts
/// it returns `0` immediately.
pub fn get_message_nogil(
  msg : Bytes,
  hwnd : UInt64,
  filter_min : UInt32,
  filter_max : UInt32,
) -> Int32 {
  win32_get_message_w_nogil(msg, hwnd, filter_min, filter_max)
}

///|
/// Handle to an active listener or message hook; `cancel()` detaches it
/// (idempotent).
pub struct Subscription {
  priv mut cancel_fn : (() -> Unit)?
}

///|
/// Create a `Subscription` backed by `on_cancel`.
pub fn Subscription::new(on_cancel : () -> Unit) -> Subscription {
  { cancel_fn: Some(on_cancel) }
}

///|
/// Detach the underlying listener. Safe to call more than once.
pub fn Subscription::cancel(self : Subscription) -> Unit {
  match self.cancel_fn {
    Some(f) => {
      self.cancel_fn = None
      f()
    }
    None => ()
  }
}

///|
/// True until `cancel()` has run.
pub fn Subscription::is_active(self : Subscription) -> Bool {
  self.cancel_fn is Some(_)
}
