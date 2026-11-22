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
/// Closure behind a native delegate (alias of `@Win32Runtime.DelegateHandler`):
/// receives the two borrowed `Invoke` arguments as raw pointers (typically
/// `sender` and `args`) and returns the `HRESULT` handed back to the event
/// source. Use `borrow_com` to keep an argument beyond the call.
pub type DelegateHandler = @Win32Runtime.DelegateHandler

///|
/// A native WinRT delegate (alias of `@Win32Runtime.WinRtDelegate`, which also
/// backs `AsyncOperation::on_completed`): `EventDelegate::new(iid, handler)`,
/// `com()`, `close()`, `ref_count()`.
pub type EventDelegate = @Win32Runtime.WinRtDelegate

///|
/// Registered delegate closures not yet closed (0 = no leaks).
pub fn live_event_handlers() -> Int {
  @Win32Runtime.live_winrt_delegate_handlers()
}

///|
/// Native delegate objects still referenced by MoonBit or an event source.
pub fn live_event_delegates() -> Int64 {
  @Win32Runtime.live_winrt_delegates()
}

///|
/// Adopt a borrowed COM pointer (e.g. an `Invoke` argument): `AddRef` and
/// wrap it as an owned `ComPtr` the caller must `release()`. Raises
/// `E_POINTER` for `0`.
pub fn borrow_com(
  raw : UInt64,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  @Win32Runtime.borrow_com(raw)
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
  let change = match CollectionChange::from_int(args.collection_change().to_int()) {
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
  if self.delegate.is_closed() {
    return
  }
  // Runs after remove_MapChanged, whether or not it raised.
  defer ignore(self.map.release())
  defer self.delegate.close()
  observable_map(self.map).remove_map_changed(self.token)
}

///|
/// Wrap this WinRT event registration as a `@Win32Runtime.Subscription` (`W7`).
pub fn MapChangedRegistration::to_subscription(
  self : MapChangedRegistration,
) -> @Win32Runtime.Subscription {
  @Win32Runtime.Subscription::new(fn() {
    self.remove() catch {
      _ => ()
    }
  })
}