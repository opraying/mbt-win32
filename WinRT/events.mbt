///|
/// Typed WinRT events: a generic native delegate (`winrt_event.c`) that
/// dispatches `Invoke(this, a, b)` into a MoonBit closure, plus the
/// `IObservableMap<HSTRING, IInspectable>.MapChanged` event of
/// `PropertySet` built on it.
///
/// GIL model (same as `@Threadpoolapiset.ThreadpoolWork`): a delegate is a
/// GIL source from `new` until `close()` (the creating thread adopts the GIL
/// meanwhile and gives it back when the last source closes); `Invoke` enters the GIL
/// before running the closure. Events raised synchronously by a COM call made
/// from MoonBit (e.g. `PropertySet::insert`) run immediately, on the same
/// thread, because every `ComPtr` call releases the GIL around the native
/// call. Events raised on another thread run once MoonBit parks in a
/// GIL-releasing call.
///
/// Every closure lives in a registration slot until `EventDelegate::close`
/// (or `MapChangedRegistration::remove`); `live_event_handlers()` counts
/// slots and `live_event_delegates()` counts native delegate objects (both
/// drop to 0 once every registration is removed and every event source is
/// released).

///|
#borrow(iid16)
extern "C" fn winrt_ev_new_ffi(iid16 : Bytes, slot : UInt64) -> UInt64 = "win32_winrt_ev_new"

///|
extern "C" fn winrt_ev_bind_dispatch_ffi(
  cb : FuncRef[(UInt64, UInt64, UInt64) -> Int32],
) -> Unit = "win32_winrt_ev_bind_dispatch"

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
/// arguments as raw pointers (typically `sender` and `args`) and returns the
/// `HRESULT` handed back to the event source. Use `borrow_com` to keep an
/// argument beyond the call.
pub type DelegateHandler = (UInt64, UInt64) -> Int32

///|
let ev_slots : Map[UInt64, DelegateHandler] = Map([])

///|
let ev_next_id : Ref[UInt64] = { val: 1UL, }

///|
let ev_bound : Ref[Bool] = { val: false, }

///|
/// Runs with the GIL held (from `ev_invoke`).
fn ev_dispatch(slot : UInt64, a : UInt64, b : UInt64) -> Int32 {
  match ev_slots.get(slot) {
    Some(f) => f(a, b)
    None => 0
  }
}

///|
fn ev_register(f : DelegateHandler) -> UInt64 {
  if !ev_bound.val {
    ev_bound.val = true
    winrt_ev_bind_dispatch_ffi(fn(slot, a, b) { ev_dispatch(slot, a, b) })
  }
  let id = ev_next_id.val
  ev_next_id.val = id + 1UL
  ev_slots[id] = f
  id
}

///|
/// Registered delegate closures not yet closed (0 = no leaks).
pub fn live_event_handlers() -> Int32 {
  ev_slots.length()
}

///|
/// Native delegate objects still referenced by MoonBit or an event source.
pub fn live_event_delegates() -> Int64 {
  winrt_live_delegates_ffi()
}

///|
/// Adopt a borrowed COM pointer (e.g. an `Invoke` argument): `AddRef` and
/// wrap it as an owned `ComPtr` the caller must `release()`. Raises
/// `E_POINTER` for `0`.
pub fn borrow_com(
  raw : UInt64,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  if raw == 0UL {
    @Win32Runtime.raise_hresult(E_POINTER)
  }
  ignore(winrt_ev_addref_ffi(raw))
  adopt(raw)
}

///|
/// A native WinRT delegate (`IUnknown` + `Invoke(this, a, b)`) answering
/// `QueryInterface` for `iid`, `IUnknown` and `IAgileObject`.
pub struct EventDelegate {
  com : @Win32Runtime.ComPtr
  slot : UInt64
  closed : Ref[Bool]
}

///|
/// Create a delegate implementing `iid` (e.g.
/// `iid_map_changed_event_handler(WINRT_SIG_STRING, WINRT_SIG_OBJECT)`)
/// that runs `handler`. Pass `com()` to an `add_*` event method; call
/// `close()` once the event registration has been removed.
pub fn EventDelegate::new(
  iid : @Win32Runtime.Guid,
  handler : DelegateHandler,
) -> EventDelegate raise @Win32Runtime.Win32Failure {
  let slot = ev_register(handler)
  let raw = winrt_ev_new_ffi(iid.to_bytes(), slot)
  if raw == 0UL {
    ev_slots.remove(slot)
    @Win32Runtime.raise_win32_error(@Win32Runtime.get_last_error())
  }
  { com: adopt(raw), slot, closed: { val: false, }, }
}

///|
/// The delegate's `IUnknown`/delegate-interface pointer (owned by this
/// `EventDelegate`; do not release).
pub fn EventDelegate::com(self : EventDelegate) -> @Win32Runtime.ComPtr {
  self.com
}

///|
/// Drop the MoonBit closure (later `Invoke`s become no-ops that never enter
/// MoonBit), release the delegate's GIL source and this side's reference. The
/// native object is freed once event sources release theirs. Idempotent.
pub fn EventDelegate::close(self : EventDelegate) -> Unit {
  if !self.closed.val {
    self.closed.val = true
    winrt_ev_detach_ffi(self.com.raw())
    ev_slots.remove(self.slot)
    ignore(self.com.release())
  }
}

///|
/// Native reference count of the delegate (diagnostics / tests).
pub fn EventDelegate::ref_count(self : EventDelegate) -> Int32 {
  if self.closed.val {
    0
  } else {
    winrt_ev_refs_ffi(self.com.raw())
  }
}

// ---------------------------------------------------------------------------
// IObservableMap<HSTRING, IInspectable>.MapChanged
// ---------------------------------------------------------------------------

///|
/// `Windows.Foundation.Collections.CollectionChange`.
#derive(Eq, Debug)
pub(all) enum CollectionChange {
  Reset
  ItemInserted
  ItemRemoved
  ItemChanged
}

///|
pub extend CollectionChange with Eq::{equal, not_equal}

///|
pub extend CollectionChange with @debug.Debug::{to_repr}

///|
/// Decode a `CollectionChange` ABI value (`None` if unknown).
pub fn CollectionChange::from_int(v : Int32) -> CollectionChange? {
  match v {
    @Windows_Foundation_Collections.COLLECTION_CHANGE_RESET => Some(Reset)
    @Windows_Foundation_Collections.COLLECTION_CHANGE_ITEM_INSERTED =>
      Some(ItemInserted)
    @Windows_Foundation_Collections.COLLECTION_CHANGE_ITEM_REMOVED =>
      Some(ItemRemoved)
    @Windows_Foundation_Collections.COLLECTION_CHANGE_ITEM_CHANGED =>
      Some(ItemChanged)
    _ => None
  }
}

///|
/// The WinRT enum member name (`"ItemInserted"`, ...).
pub fn CollectionChange::name(self : CollectionChange) -> String {
  match self {
    Reset => "Reset"
    ItemInserted => "ItemInserted"
    ItemRemoved => "ItemRemoved"
    ItemChanged => "ItemChanged"
  }
}

///|
/// Decoded `IMapChangedEventArgs<HSTRING>`.
#derive(Eq, Debug)
pub struct MapChangedEvent {
  change : CollectionChange
  key : String
}

///|
pub extend MapChangedEvent with Eq::{equal, not_equal}

///|
pub extend MapChangedEvent with @debug.Debug::{to_repr}

///|
/// Decode a borrowed `IMapChangedEventArgs<HSTRING>*` (generated
/// `@Windows_Foundation_Collections.IMapChangedEventArgs_String`).
pub fn map_changed_event_args_decode(
  raw_args : UInt64,
) -> MapChangedEvent raise @Win32Runtime.Win32Failure {
  let args = @Windows_Foundation_Collections.IMapChangedEventArgs_String::from_com(
    borrow_com(raw_args),
  )
  defer args.release()
  let change = match CollectionChange::from_int(args.collection_change()) {
    Some(c) => c
    None => @Win32Runtime.raise_hresult(E_FAIL)
  }
  let key = args.key()
  { change, key }
}

///|
/// `IObservableMap<HSTRING, V>` view of `observable` for any `V`: the
/// `add_MapChanged` / `remove_MapChanged` slots and parameter shapes do not
/// depend on `V` (the delegate travels as a pointer), so the generated
/// `IObservableMap_String_Object` wrapper is ABI-correct for every value type.
fn observable_map(
  observable : @Win32Runtime.ComPtr,
) -> @Windows_Foundation_Collections.IObservableMap_String_Object {
  @Windows_Foundation_Collections.IObservableMap_String_Object::from_com(
    observable,
  )
}

///|
/// An active `MapChanged` subscription; `remove()` unsubscribes.
pub struct MapChangedRegistration {
  map : @Win32Runtime.ComPtr
  token : Int64
  delegate : EventDelegate
}

///|
/// `EventRegistrationToken.value` returned by `add_MapChanged`.
pub fn MapChangedRegistration::token(self : MapChangedRegistration) -> Int64 {
  self.token
}

///|
/// `IObservableMap<K,V>::add_MapChanged` on `observable` (an
/// `IObservableMap<key_sig, value_sig>` pointer, borrowed). `handler`
/// receives each decoded event; if decoding fails the event source gets the
/// failing `HRESULT` and `handler` is not called.
pub fn observable_map_add_map_changed(
  observable : @Win32Runtime.ComPtr,
  key_sig : String,
  value_sig : String,
  handler : (MapChangedEvent) -> Unit,
) -> MapChangedRegistration raise @Win32Runtime.Win32Failure {
  if key_sig != @Win32Runtime.WINRT_SIG_STRING {
    // Only HSTRING keys are decoded by MapChangedEvent.
    @Win32Runtime.raise_hresult(E_INVALIDARG)
  }
  let delegate = EventDelegate::new(
    iid_map_changed_event_handler(key_sig, value_sig),
    fn(_sender, args) {
      let ev = map_changed_event_args_decode(args) catch {
        HResultError(hr) => return hr
        _ => return E_FAIL
      }
      handler(ev)
      0
    },
  )
  errdefer delegate.close()
  let token = observable_map(observable).add_map_changed(delegate.com())
  { map: observable.clone(), token, delegate }
}

///|
/// `remove_MapChanged(token)`, then close the delegate and release
/// the map reference held by the registration. Idempotent.
pub fn MapChangedRegistration::remove(
  self : MapChangedRegistration,
) -> Unit raise @Win32Runtime.Win32Failure {
  if self.delegate.closed.val {
    return
  }
  // Runs after remove_MapChanged, whether or not it raised.
  defer ignore(self.map.release())
  defer self.delegate.close()
  observable_map(self.map).remove_map_changed(self.token)
}