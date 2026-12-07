///|
/// Native WinRT delegates (`winrt_event.c`): a free-threaded COM object that
/// dispatches `Invoke(this, a, b)` into a MoonBit closure. Shared by WinRT event
/// registrations (`@WinRT.EventDelegate` is an alias of `WinRtDelegate`) and
/// `AsyncOperation::on_completed`.
///
/// GIL model (same as `@Threadpoolapiset.ThreadpoolWork`): a delegate is a GIL
/// source from `new` until `close()` (the creating thread adopts the GIL
/// meanwhile and gives it back when the last source closes); `Invoke` enters
/// the GIL before running the closure. Invocations raised synchronously by a
/// COM call made from MoonBit run immediately on the same thread (every
/// `ComPtr` call releases the GIL around the native call); invocations raised
/// on another thread run once MoonBit parks in a GIL-releasing call
/// (`@Synchapi.sleep_ms`, a message loop, `AsyncOperation::wait`, ...).
///
/// Every closure lives in a registration slot until `WinRtDelegate::close`;
/// `live_winrt_delegate_handlers()` counts slots and `live_winrt_delegates()`
/// counts native delegate objects (both drop to 0 once every registration is
/// closed and every source has released the delegate).

///|
#borrow(iid16)
extern "C" fn winrt_ev_new_ffi(iid16 : Bytes, slot : UInt64) -> UInt64 = "win32_winrt_ev_new"

///|
extern "C" fn winrt_ev_bind_dispatch_ffi(
  cb : FuncRef[(UInt64, UInt64, UInt64) -> Int32],
) -> Unit = "win32_winrt_ev_bind_dispatch"

///|
extern "C" fn winrt_ev_bind_cleanup_ffi(cb : FuncRef[(UInt64) -> Unit]) -> Unit = "win32_winrt_ev_bind_cleanup"

///|
extern "C" fn winrt_ev_detach_ffi(raw : UInt64) -> Unit = "win32_winrt_ev_detach"

///|
extern "C" fn winrt_ev_addref_ffi(raw : UInt64) -> UInt32 = "win32_winrt_ev_addref"

///|
extern "C" fn winrt_ev_refs_ffi(raw : UInt64) -> Int32 = "win32_winrt_ev_refs"

///|
extern "C" fn winrt_live_delegates_ffi() -> Int64 = "win32_winrt_live_delegates"

///|
/// Closure behind a native delegate: receives the two borrowed `Invoke`
/// arguments as raw values (typically `sender` and `args`; for completion
/// handlers the async object and the `AsyncStatus` in the low 32 bits) and
/// returns the `HRESULT` handed back to the caller. Use `borrow_com` to keep a
/// pointer argument beyond the call.
pub type DelegateHandler = (UInt64, UInt64) -> Int32

///|
let ev_slots : Ref[Map[UInt64, DelegateHandler]?] = { val: None, }

///|
let ev_next_id : Ref[UInt64] = { val: 1UL, }

///|
let ev_bound : Ref[Bool] = { val: false, }

///|
/// Runs with the GIL held (from the native `Invoke`).
fn ev_dispatch(slot : UInt64, a : UInt64, b : UInt64) -> Int32 {
  match ev_slots.val {
    Some(m) =>
      match m.get(slot) {
        Some(f) => f(a, b)
        None => 0
      }
    None => 0
  }
}

///|
fn ev_cleanup(slot : UInt64) -> Unit {
  match ev_slots.val {
    Some(m) => m.remove(slot)
    None => ()
  }
}

///|
fn ev_register(f : DelegateHandler) -> UInt64 {
  if !ev_bound.val {
    ev_bound.val = true
    winrt_ev_bind_dispatch_ffi(fn(slot, a, b) { ev_dispatch(slot, a, b) })
    winrt_ev_bind_cleanup_ffi(fn(slot) { ev_cleanup(slot) })
  }
  let id = ev_next_id.val
  ev_next_id.val = id + 1UL
  let m = match ev_slots.val {
    Some(existing) => existing
    None => {
      let created : Map[UInt64, DelegateHandler] = Map([])
      ev_slots.val = Some(created)
      created
    }
  }
  m[id] = f
  id
}

///|
/// Registered delegate closures not yet closed (0 = no leaks).
pub fn live_winrt_delegate_handlers() -> Int32 {
  drain_deferred_releases()
  match ev_slots.val {
    Some(m) => m.length()
    None => 0
  }
}

///|
/// Native delegate objects still referenced by MoonBit or a source.
pub fn live_winrt_delegates() -> Int64 {
  winrt_live_delegates_ffi()
}

///|
/// Adopt a borrowed COM pointer (e.g. an `Invoke` argument): `AddRef` and
/// wrap it as an owned `ComPtr` the caller must `release()`. Raises
/// `E_POINTER` for `0`.
pub fn borrow_com(raw : UInt64) -> ComPtr raise Win32Failure {
  if raw == 0UL {
    raise_hresult(0x80004003U.reinterpret_as_int())
  }
  ignore(winrt_ev_addref_ffi(raw))
  match ComPtr::from_raw(raw) {
    Some(p) => p
    None => raise_hresult(0x80004003U.reinterpret_as_int())
  }
}

///|
/// A native WinRT delegate (`IUnknown` + `Invoke(this, a, b)`) answering
/// `QueryInterface` for its IID, `IUnknown` and `IAgileObject`.
pub struct WinRtDelegate {
  priv com : ComPtr
  priv slot : UInt64
  priv closed : Ref[Bool]
}

///|
/// Create a delegate implementing `iid` (e.g. a parameterized
/// `MapChangedEventHandler` IID) that runs `handler`. Pass `com()` to an
/// `add_*` event method (or `put_Completed`); call `close()` once the
/// registration has been removed.
pub fn WinRtDelegate::new(
  iid : Guid,
  handler : DelegateHandler,
) -> WinRtDelegate raise Win32Failure {
  let slot = ev_register(handler)
  let raw = winrt_ev_new_ffi(iid.to_bytes(), slot)
  guard ComPtr::from_raw(raw) is Some(com) else {
    match ev_slots.val {
      Some(m) => m.remove(slot)
      None => ()
    }
    raise_win32_error(get_last_error())
  }
  { com, slot, closed: { val: false, }, }
}

///|
/// The delegate's interface pointer (owned by this `WinRtDelegate`; do not
/// release).
pub fn WinRtDelegate::com(self : WinRtDelegate) -> ComPtr {
  self.com
}

///|
/// Drop the MoonBit closure (later `Invoke`s become no-ops that never enter
/// MoonBit), release the delegate's GIL source and this side's reference. The
/// native object is freed once sources release theirs. Idempotent; safe to call
/// from inside the delegate's own closure.
pub fn WinRtDelegate::close(self : WinRtDelegate) -> Unit {
  if !self.closed.val {
    defer keep_alive_com(self.com)
    self.closed.val = true
    winrt_ev_detach_ffi(self.com.raw())
    match ev_slots.val {
      Some(m) => m.remove(self.slot)
      None => ()
    }
    ignore(self.com.release())
  }
}

///|
/// `true` once `close()` ran.
pub fn WinRtDelegate::is_closed(self : WinRtDelegate) -> Bool {
  self.closed.val
}

///|
/// Native reference count of the delegate (diagnostics / tests).
pub fn WinRtDelegate::ref_count(self : WinRtDelegate) -> Int32 {
  if self.closed.val {
    0
  } else {
    defer keep_alive_com(self.com)
    winrt_ev_refs_ffi(self.com.raw())
  }
}

///|
/// Subscribe a typed-IID WinRT/COM event handler (`add_*(delegate)` -> `Int64`
/// token, `remove_*(token)`), returning an idempotent `EventSubscription` that
/// always revokes the token and closes the delegate on `unsubscribe()` (or
/// closes the delegate cleanly if `attach` raises).
pub fn WinRtDelegate::subscribe_token(
  iid : Guid,
  handler : DelegateHandler,
  attach : (ComPtr) -> Int64 raise Win32Failure,
  revoke : (Int64) -> Unit,
) -> EventSubscription raise Win32Failure {
  let delegate = WinRtDelegate::new(iid, handler)
  errdefer delegate.close()
  let token = attach(delegate.com())
  EventSubscription::new(token, fn(tok) {
    defer delegate.close()
    revoke(tok)
  })
}
