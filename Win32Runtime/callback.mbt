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
let wndproc_handlers : Ref[Map[UInt64, WndProc]?] = { val: None, }

///|
let default_wndproc : Ref[WndProc?] = { val: None, }

///|
let wndproc_bound : Ref[Bool] = { val: false, }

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
  match wndproc_handlers.val {
    Some(m) =>
      match m.get(hwnd) {
        Some(handler) => return handler(hwnd, msg, wparam, lparam)
        None => ()
      }
    None => ()
  }
  match default_wndproc.val {
    Some(handler) => handler(hwnd, msg, wparam, lparam)
    None => WNDPROC_DEFAULT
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
/// `SUBCLASSPROC` callback type: `(hwnd, msg, wparam, lparam, u_id_subclass, dw_ref_data) -> LRESULT`.
/// Return `SUBCLASSPROC_DEFAULT` (`WNDPROC_DEFAULT`) to delegate to `DefSubclassProc`.
pub type SubclassProc = (UInt64, UInt32, UInt64, UInt64, UInt64, UInt64) -> Int64

///|
pub const SUBCLASSPROC_DEFAULT : Int64 = -9223372036854775808L

///|
let subclassproc_handlers : Ref[Map[(UInt64, UInt64), SubclassProc]?] = {
  val: None,
}

///|
let default_subclassproc : Ref[SubclassProc?] = { val: None, }

///|
let subclassproc_bound : Ref[Bool] = { val: false, }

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
  match subclassproc_handlers.val {
    Some(m) =>
      match m.get((hwnd, u_id_subclass)) {
        Some(handler) =>
          return handler(hwnd, msg, wparam, lparam, u_id_subclass, dw_ref_data)
        None => ()
      }
    None => ()
  }
  match default_subclassproc.val {
    Some(handler) =>
      handler(hwnd, msg, wparam, lparam, u_id_subclass, dw_ref_data)
    None => SUBCLASSPROC_DEFAULT
  }
}

///|
fn ensure_subclassproc_bound() -> Unit {
  if !subclassproc_bound.val {
    subclassproc_bound.val = true
    win32_subclassproc_bind_dispatch(fn(
      hwnd,
      msg,
      wparam,
      lparam,
      uid,
      ref_data,
    ) {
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
  let m = match subclassproc_handlers.val {
    Some(existing) => existing
    None => {
      let created : Map[(UInt64, UInt64), SubclassProc] = Map([])
      subclassproc_handlers.val = Some(created)
      created
    }
  }
  m[(hwnd, u_id_subclass)] = handler
}

///|
/// Unregister a `SUBCLASSPROC` handler keyed by `(hwnd, u_id_subclass)`.
pub fn unregister_subclassproc(hwnd : UInt64, u_id_subclass : UInt64) -> Unit {
  match subclassproc_handlers.val {
    Some(m) => m.remove((hwnd, u_id_subclass))
    None => ()
  }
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
pub fn registered_subclassproc_count() -> Int32 {
  match subclassproc_handlers.val {
    Some(m) => m.length()
    None => 0
  }
}

///|
/// Register a per-HWND window procedure handler.
pub fn register_wndproc(hwnd : UInt64, handler : WndProc) -> Unit {
  ensure_wndproc_bound()
  let m = match wndproc_handlers.val {
    Some(existing) => existing
    None => {
      let created : Map[UInt64, WndProc] = Map([])
      wndproc_handlers.val = Some(created)
      created
    }
  }
  m[hwnd] = handler
}

///|
/// Unregister a per-HWND window procedure handler.
pub fn unregister_wndproc(hwnd : UInt64) -> Unit {
  match wndproc_handlers.val {
    Some(m) => m.remove(hwnd)
    None => ()
  }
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
pub fn registered_wndproc_count() -> Int32 {
  match wndproc_handlers.val {
    Some(m) => m.length()
    None => 0
  }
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
#borrow(msg)
extern "C" fn win32_get_message_w_nogil_fixed(
  msg : FixedArray[Byte],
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
/// it returns `0` immediately (or `-1` if `msg.length() < 48`).
pub fn get_message_nogil(
  msg : Bytes,
  hwnd : UInt64,
  filter_min : UInt32,
  filter_max : UInt32,
) -> Int32 {
  win32_get_message_w_nogil(msg, hwnd, filter_min, filter_max)
}

///|
/// Mutable `FixedArray[Byte]` variant of `get_message_nogil` (avoids mutating
/// an immutable `Bytes` buffer). Requires `msg.length() >= 48`.
pub fn get_message_nogil_fixed(
  msg : FixedArray[Byte],
  hwnd : UInt64,
  filter_min : UInt32,
  filter_max : UInt32,
) -> Int32 {
  win32_get_message_w_nogil_fixed(msg, hwnd, filter_min, filter_max)
}

///|
/// Handle to an active listener or message hook; `cancel()` detaches it
/// (idempotent).
pub struct Subscription {
  priv mut cancel_fn : (() -> Unit)?
  priv active_fn : () -> Bool
}

///|
/// Create a `Subscription` backed by `on_cancel`.
pub fn Subscription::new(on_cancel : () -> Unit) -> Subscription {
  { cancel_fn: Some(on_cancel), active_fn: fn() { true }, }
}

///|
/// Create a `Subscription` with an explicit `is_active` probe (e.g. a timer or
/// window listener that can also deactivate externally).
pub fn Subscription::with_active(
  cancel : () -> Unit,
  is_active : () -> Bool,
) -> Subscription {
  { cancel_fn: Some(cancel), active_fn: is_active, }
}

///|
/// Inert `Subscription` that is already inactive (`is_active() == false`).
pub fn Subscription::empty() -> Subscription {
  { cancel_fn: None, active_fn: fn() { false }, }
}

///|
/// Combine multiple `Subscription`s into one; `cancel()` cancels every child
/// and `is_active()` is `true` while any child remains active.
pub fn Subscription::combine(subs : ArrayView[Subscription]) -> Subscription {
  let items = subs.to_owned()
  Subscription::with_active(
    fn() {
      for s in items {
        s.cancel()
      }
    },
    fn() { items.iter().any(fn(s) { s.is_active() }) },
  )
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
/// True until `cancel()` has run (and the underlying registration is active).
pub fn Subscription::is_active(self : Subscription) -> Bool {
  self.cancel_fn is Some(_) && (self.active_fn)()
}

///|
priv struct TimerEntry {
  f : () -> Unit
  once : Bool
  mut active : Bool
}

///|
let timer_entries : Ref[Map[UInt64, TimerEntry]?] = { val: None, }

///|
let timer_bound : Ref[Bool] = { val: false, }

///|
extern "C" fn win32_timer_bind_dispatch(cb : FuncRef[(UInt64) -> Unit]) -> Unit = "win32_timer_bind_dispatch"

///|
extern "C" fn win32_timer_set_ffi(elapse_ms : UInt32) -> UInt64 = "win32_timer_set"

///|
extern "C" fn win32_timer_kill_ffi(timer_id : UInt64) -> Int32 = "win32_timer_kill"

///|
fn timer_dispatch(timer_id : UInt64) -> Unit {
  match timer_entries.val {
    None => ()
    Some(m) =>
      match m.get(timer_id) {
        None => ()
        Some(entry) => {
          if !entry.active {
            return
          }
          if entry.once {
            entry.active = false
            m.remove(timer_id)
            ignore(win32_timer_kill_ffi(timer_id))
          }
          (entry.f)()
        }
      }
  }
}

///|
fn ensure_timer_bound() -> Unit {
  if !timer_bound.val {
    timer_bound.val = true
    win32_timer_bind_dispatch(fn(timer_id) { timer_dispatch(timer_id) })
  }
}

///|
/// Number of currently active `on_timeout` timers (useful for leak checks).
pub fn registered_timer_count() -> Int32 {
  match timer_entries.val {
    Some(m) => m.length()
    None => 0
  }
}

///|
/// Schedule `f` to run after `ms` milliseconds (`once=true` fires once and kills
/// the timer; `once=false` repeats until `cancel()`). On Windows uses
/// `SetTimer(NULL, 0, ms, win32_timer_proc_trampoline)` (dispatched by the
/// calling thread's message loop under the GIL); on non-Windows hosts creates
/// a cancellable host timer registration.
pub fn on_timeout(
  ms : Int32,
  f : () -> Unit,
  once~ : Bool = true,
) -> Subscription {
  ensure_timer_bound()
  let elapse = if ms < 0 { 0U } else { ms.reinterpret_as_uint() }
  let timer_id = win32_timer_set_ffi(elapse)
  if timer_id == 0UL {
    return Subscription::empty()
  }
  let entry : TimerEntry = { f, once, active: true, }
  let m = match timer_entries.val {
    Some(existing) => existing
    None => {
      let created : Map[UInt64, TimerEntry] = Map([])
      timer_entries.val = Some(created)
      created
    }
  }
  m[timer_id] = entry
  Subscription::with_active(
    fn() {
      if entry.active {
        entry.active = false
        m.remove(timer_id)
        ignore(win32_timer_kill_ffi(timer_id))
      }
    },
    fn() { entry.active },
  )
}

///|
/// Handle to a token-keyed COM/WinRT event registration; `unsubscribe()`
/// invokes `revoke(token)` at most once (idempotent).
pub struct EventSubscription {
  priv token_val : Int64
  priv mut revoke_fn : ((Int64) -> Unit)?
}

///|
/// Create an `EventSubscription` wrapping `token` and `revoke(token)`.
pub fn EventSubscription::new(
  token : Int64,
  revoke : (Int64) -> Unit,
) -> EventSubscription {
  { token_val: token, revoke_fn: Some(revoke), }
}

///|
/// Raw registration token passed to `EventSubscription::new`.
pub fn EventSubscription::token(self : EventSubscription) -> Int64 {
  self.token_val
}

///|
/// `true` until `unsubscribe()` has run.
pub fn EventSubscription::is_active(self : EventSubscription) -> Bool {
  self.revoke_fn is Some(_)
}

///|
/// Invoke `revoke(token)` once to detach the registration (idempotent).
pub fn EventSubscription::unsubscribe(self : EventSubscription) -> Unit {
  match self.revoke_fn {
    Some(f) => {
      self.revoke_fn = None
      f(self.token_val)
    }
    None => ()
  }
}

///|
/// Convert this `EventSubscription` into a generic `Subscription`.
pub fn EventSubscription::to_subscription(
  self : EventSubscription,
) -> Subscription {
  Subscription::with_active(fn() { self.unsubscribe() }, fn() {
    self.is_active()
  })
}
