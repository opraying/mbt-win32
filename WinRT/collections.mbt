///|
/// Typed WinRT collections (`Windows.Foundation.Collections`):
/// `IVector<HSTRING>` / `IVectorView<HSTRING>` / `IIterable<HSTRING>` /
/// `IIterator<HSTRING>`, `IMap<HSTRING, HSTRING>` (`StringMap`),
/// `IMap<HSTRING, IInspectable>` (`PropertySet`) and their `IMapView`s,
/// plus `Windows.Foundation.PropertyValue` boxing.
///
/// Thin ergonomic layer over the generated concrete instantiations in
/// `@Windows_Foundation_Collections` (`IMap_String_String`,
/// `IVector_String`, ...: vtable slots and IIDs from Windows.winmd) and
/// `@Windows_Foundation` (`IPropertyValue`, `IPropertyValueStatics`).
/// Each Typed struct keeps its owned `ComPtr` (`com`) and wraps it in the
/// generated interface on every call (no extra reference).
///
/// The generic-definition IIDs below (`IVector\`1`, ...) stay so callers can
/// derive arbitrary instances with `@Win32Runtime.winrt_parameterized_iid`;
/// `collections_wbtest` checks the instances against the generated
/// `iid()`s and the SDK headers.

// ---------------------------------------------------------------------------
// Generic IIDs + parameterized instances
// ---------------------------------------------------------------------------

///|
/// Generic `IIterable\`1` {faa585ea-6214-4217-afda-7f46de5869b3}.
pub fn iid_iiterable_generic() -> @Win32Runtime.Guid {
  guid("faa585ea-6214-4217-afda-7f46de5869b3")
}

///|
/// Generic `IIterator\`1` {6a79e863-4300-459a-9966-cbb660963ee1}.
pub fn iid_iiterator_generic() -> @Win32Runtime.Guid {
  guid("6a79e863-4300-459a-9966-cbb660963ee1")
}

///|
/// Generic `IVector\`1` {913337e9-11a1-4345-a3a2-4e7f956e222d}.
pub fn iid_ivector_generic() -> @Win32Runtime.Guid {
  guid("913337e9-11a1-4345-a3a2-4e7f956e222d")
}

///|
/// Generic `IVectorView\`1` {bbe1fa4c-b0e3-4583-baef-1f1b2e483e56}.
pub fn iid_ivector_view_generic() -> @Win32Runtime.Guid {
  guid("bbe1fa4c-b0e3-4583-baef-1f1b2e483e56")
}

///|
/// Generic `IMap\`2` {3c2925fe-8519-45c1-aa79-197b6718c1c1}.
pub fn iid_imap_generic() -> @Win32Runtime.Guid {
  guid("3c2925fe-8519-45c1-aa79-197b6718c1c1")
}

///|
/// Generic `IMapView\`2` {e480ce40-a338-4ada-adcf-272272e48cb9}.
pub fn iid_imap_view_generic() -> @Win32Runtime.Guid {
  guid("e480ce40-a338-4ada-adcf-272272e48cb9")
}

///|
/// Generic `IKeyValuePair\`2` {02b51929-c1c4-4a7e-8940-0312b5c18500}.
pub fn iid_ikey_value_pair_generic() -> @Win32Runtime.Guid {
  guid("02b51929-c1c4-4a7e-8940-0312b5c18500")
}

///|
/// Generic `IObservableMap\`2` {65df2bf5-bf39-41b5-aebc-5a9d865e472b}.
pub fn iid_iobservable_map_generic() -> @Win32Runtime.Guid {
  guid("65df2bf5-bf39-41b5-aebc-5a9d865e472b")
}

///|
/// Generic `MapChangedEventHandler\`2` {179517f3-94ee-41f8-bddc-768a895544f3}
/// (a delegate: no generated wrapper).
pub fn iid_map_changed_event_handler_generic() -> @Win32Runtime.Guid {
  guid("179517f3-94ee-41f8-bddc-768a895544f3")
}

///|
/// Generic `IMapChangedEventArgs\`1` {9939f4df-050a-4c0f-aa60-77075f9c4777}.
pub fn iid_imap_changed_event_args_generic() -> @Win32Runtime.Guid {
  guid("9939f4df-050a-4c0f-aa60-77075f9c4777")
}

///|
/// `IIterable<T>` for element signature `t`.
pub fn iid_iiterable(t : String) -> @Win32Runtime.Guid {
  @Win32Runtime.winrt_parameterized_iid(iid_iiterable_generic(), [t])
}

///|
/// `IIterator<T>` for element signature `t`.
pub fn iid_iiterator(t : String) -> @Win32Runtime.Guid {
  @Win32Runtime.winrt_parameterized_iid(iid_iiterator_generic(), [t])
}

///|
/// `IVector<T>` for element signature `t`.
pub fn iid_ivector(t : String) -> @Win32Runtime.Guid {
  @Win32Runtime.winrt_parameterized_iid(iid_ivector_generic(), [t])
}

///|
/// `IVectorView<T>` for element signature `t`.
pub fn iid_ivector_view(t : String) -> @Win32Runtime.Guid {
  @Win32Runtime.winrt_parameterized_iid(iid_ivector_view_generic(), [t])
}

///|
/// `IMap<K, V>`.
pub fn iid_imap(k : String, v : String) -> @Win32Runtime.Guid {
  @Win32Runtime.winrt_parameterized_iid(iid_imap_generic(), [k, v])
}

///|
/// `IMapView<K, V>`.
pub fn iid_imap_view(k : String, v : String) -> @Win32Runtime.Guid {
  @Win32Runtime.winrt_parameterized_iid(iid_imap_view_generic(), [k, v])
}

///|
/// `IKeyValuePair<K, V>`.
pub fn iid_ikey_value_pair(k : String, v : String) -> @Win32Runtime.Guid {
  @Win32Runtime.winrt_parameterized_iid(iid_ikey_value_pair_generic(), [k, v])
}

///|
/// Signature of `IKeyValuePair<K, V>` (element type of `IIterable` over a
/// map).
pub fn sig_ikey_value_pair(k : String, v : String) -> String {
  @Win32Runtime.winrt_sig_pinterface(iid_ikey_value_pair_generic(), [k, v])
}

///|
/// `IObservableMap<K, V>`.
pub fn iid_iobservable_map(k : String, v : String) -> @Win32Runtime.Guid {
  @Win32Runtime.winrt_parameterized_iid(iid_iobservable_map_generic(), [k, v])
}

///|
/// `MapChangedEventHandler<K, V>`.
pub fn iid_map_changed_event_handler(
  k : String,
  v : String,
) -> @Win32Runtime.Guid {
  @Win32Runtime.winrt_parameterized_iid(
    iid_map_changed_event_handler_generic(),
    [k, v],
  )
}

///|
/// `IMapChangedEventArgs<K>`.
pub fn iid_imap_changed_event_args(k : String) -> @Win32Runtime.Guid {
  @Win32Runtime.winrt_parameterized_iid(iid_imap_changed_event_args_generic(), [
    k,
  ])
}

///|
/// `Windows.Foundation.Collections.IPropertySet` (generated).
pub fn iid_iproperty_set() -> @Win32Runtime.Guid {
  @Windows_Foundation_Collections.IPropertySet::iid()
}

///|
/// `Windows.Foundation.IPropertyValue` (generated).
pub fn iid_iproperty_value() -> @Win32Runtime.Guid {
  @Windows_Foundation.IPropertyValue::iid()
}

///|
/// `Windows.Foundation.IPropertyValueStatics` (generated).
pub fn iid_iproperty_value_statics() -> @Win32Runtime.Guid {
  @Windows_Foundation.IPropertyValueStatics::iid()
}

///|
/// `Windows.Storage.Search.IQueryOptions` (generated; its `FileTypeFilter`
/// is a writable `IVector<HSTRING>`).
pub fn iid_iquery_options() -> @Win32Runtime.Guid {
  @Windows_Storage.IQueryOptions::iid()
}

///|
/// Runtime class name `Windows.Foundation.Collections.StringMap`.
pub const STRING_MAP_CLASS : String = "Windows.Foundation.Collections.StringMap"

///|
/// Runtime class name `Windows.Foundation.Collections.PropertySet`.
pub const PROPERTY_SET_CLASS : String = "Windows.Foundation.Collections.PropertySet"

///|
/// Runtime class name `Windows.Foundation.PropertyValue`.
pub const PROPERTY_VALUE_CLASS : String = "Windows.Foundation.PropertyValue"

///|
/// Runtime class name `Windows.Storage.Search.QueryOptions`.
pub const QUERY_OPTIONS_CLASS : String = "Windows.Storage.Search.QueryOptions"

///|
/// `E_BOUNDS`: `IMap::Lookup` / `Remove` of a missing key, out-of-range
/// vector index.
pub const E_BOUNDS : Int32 = 0x8000000B

///|
const E_INVALIDARG : Int32 = 0x80070057

// ---------------------------------------------------------------------------
// Small helpers
// ---------------------------------------------------------------------------

///|
/// Run `f`; `None` when it raises `HResultError(E_BOUNDS)` (missing key).
fn[T] or_bounds(
  f : () -> T raise @Win32Runtime.Win32Failure,
) -> T? raise @Win32Runtime.Win32Failure {
  Some(f()) catch {
    HResultError(hr) if hr == E_BOUNDS => None
    e => raise e
  }
}

///|
/// `Lookup` of an `IInspectable` value: `None` when the key is absent
/// (`E_BOUNDS`) or the stored value is null (generated wrappers raise
/// `E_POINTER` for a null method result).
fn lookup_object(
  f : () -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure,
) -> @Win32Runtime.ComPtr? raise @Win32Runtime.Win32Failure {
  Some(f()) catch {
    HResultError(hr) if hr == E_BOUNDS || hr == E_POINTER => None
    e => raise e
  }
}

///|
/// `Remove`-shaped call: `false` on `E_BOUNDS`.
fn remove_bounds(
  f : () -> Unit raise @Win32Runtime.Win32Failure,
) -> Bool raise @Win32Runtime.Win32Failure {
  or_bounds(f) is Some(_)
}

///|
/// `GetMany`-shaped bulk read into a buffer of `count` slots, truncated
/// to the `actual` element count returned.
fn get_many_with(
  count : UInt32,
  fill : (Array[String]) -> UInt32 raise @Win32Runtime.Win32Failure,
) -> Array[String] raise @Win32Runtime.Win32Failure {
  let n = count.reinterpret_as_int()
  if n == 0 {
    return []
  }
  let items = Array::make(n, "")
  let actual = fill(items).reinterpret_as_int()
  if actual < n {
    items.truncate(actual)
  }
  items
}

///|
/// Walk `IIterable<IKeyValuePair<HSTRING, HSTRING>>` of `obj`.
fn string_pairs(
  obj : @Win32Runtime.ComPtr,
) -> Array[(String, String)] raise @Win32Runtime.Win32Failure {
  let able = @Windows_Foundation_Collections.IIterable_IKeyValuePair_String_String::query(
    obj,
  )
  defer able.release()
  let it = able.first()
  defer it.release()
  let out : Array[(String, String)] = []
  while it.has_current() {
    match it.current() {
      Some(kv) => {
        defer kv.release()
        out.push((kv.key(), kv.value()))
      }
      None => @Win32Runtime.raise_hresult(E_POINTER)
    }
    ignore(it.move_next())
  }
  out
}

///|
/// Entries of `IIterable<IKeyValuePair<HSTRING, IInspectable>>` of `obj`
/// (values adopted as owned `ComPtr`s; a null value is `None`).
fn object_entries(
  obj : @Win32Runtime.ComPtr,
) -> Array[(String, @Win32Runtime.ComPtr?)] raise @Win32Runtime.Win32Failure {
  let able = @Windows_Foundation_Collections.IIterable_IKeyValuePair_String_Object::query(
    obj,
  )
  defer able.release()
  let it = able.first()
  defer it.release()
  let out : Array[(String, @Win32Runtime.ComPtr?)] = []
  while it.has_current() {
    match it.current() {
      Some(kv) => {
        defer kv.release()
        out.push((kv.key(), kv.value()))
      }
      None => @Win32Runtime.raise_hresult(E_POINTER)
    }
    ignore(it.move_next())
  }
  out
}

///|
/// Keys of `IIterable<IKeyValuePair<HSTRING, IInspectable>>` of `obj`.
fn object_keys(
  obj : @Win32Runtime.ComPtr,
) -> Array[String] raise @Win32Runtime.Win32Failure {
  let able = @Windows_Foundation_Collections.IIterable_IKeyValuePair_String_Object::query(
    obj,
  )
  defer able.release()
  let it = able.first()
  defer it.release()
  let out : Array[String] = []
  while it.has_current() {
    match it.current() {
      Some(kv) => {
        defer kv.release()
        out.push(kv.key())
      }
      None => @Win32Runtime.raise_hresult(E_POINTER)
    }
    ignore(it.move_next())
  }
  out
}

// ---------------------------------------------------------------------------
// IIterable<HSTRING> / IIterator<HSTRING>
// ---------------------------------------------------------------------------

///|
/// Every element of an `IIterable<HSTRING>` (any object implementing it:
/// `IVector<HSTRING>`, `IVectorView<HSTRING>`, ...), in iteration order.
pub fn string_iterable_to_array(
  obj : @Win32Runtime.ComPtr,
) -> Array[String] raise @Win32Runtime.Win32Failure {
  let it = StringIterator::first(obj)
  defer it.release()
  let items : Array[String] = []
  while it.next() is Some(s) {
    items.push(s)
  }
  items
}

///|
/// A MoonBit-implemented `IIterable<HSTRING>` over a snapshot of `items`, to
/// pass where WinRT takes `IIterable<String>` (`languages`, file type
/// filters, ...): `obj.com()` is the borrowed argument. Each `First()` hands
/// out a new MoonBit iterator object that unregisters itself on its final
/// `Release`; `close()` the iterable when done (it lives on, refusing calls,
/// while WinRT still holds it). `GetMany` answers `E_NOTIMPL`.
pub fn string_iterable(
  items : ArrayView[String],
) -> @Win32Runtime.ComObject raise @Win32Runtime.Win32Failure {
  let snapshot = items.to_owned()
  @Windows_Foundation_Collections.IIterable_String::implement({
    first: () => {
      let pos : Ref[Int32] = { val: 0, }
      let it = @Windows_Foundation_Collections.IIterator_String::implement({
        current: () => {
          guard pos.val < snapshot.length() else {
            @Win32Runtime.raise_hresult(0x8000000B) // E_BOUNDS
          }
          snapshot[pos.val]
        },
        has_current: () => pos.val < snapshot.length(),
        move_next: () => {
          if pos.val < snapshot.length() {
            pos.val += 1
          }
          pos.val < snapshot.length()
        },
      })
      @Windows_Foundation_Collections.IIterator_String::from_com(it.into_com())
    },
  })
}

///|
/// An owned `IIterator<HSTRING>`
/// (`@Windows_Foundation_Collections.IIterator_String`).
pub struct StringIterator {
  priv com : @Win32Runtime.ComPtr
}

///|
fn StringIterator::gen(
  self : StringIterator,
) -> @Windows_Foundation_Collections.IIterator_String {
  @Windows_Foundation_Collections.IIterator_String::from_com(self.com)
}

///|
/// `IIterable<HSTRING>::First` on `obj` (QI'd to `IIterable<HSTRING>`).
pub fn StringIterator::first(
  obj : @Win32Runtime.ComPtr,
) -> StringIterator raise @Win32Runtime.Win32Failure {
  let able = @Windows_Foundation_Collections.IIterable_String::query(obj)
  defer able.release()
  { com: able.first().as_com(), }
}

///|
/// `HasCurrent`: whether `current()` is valid.
pub fn StringIterator::has_current(
  self : StringIterator,
) -> Bool raise @Win32Runtime.Win32Failure {
  self.gen().has_current()
}

///|
/// `get_Current` (raises `E_BOUNDS` past the end).
pub fn StringIterator::current(
  self : StringIterator,
) -> String raise @Win32Runtime.Win32Failure {
  self.gen().current()
}

///|
/// `MoveNext`: `true` if the iterator now has a current element.
pub fn StringIterator::move_next(
  self : StringIterator,
) -> Bool raise @Win32Runtime.Win32Failure {
  self.gen().move_next()
}

///|
/// Current element then advance, or `None` at the end.
pub fn StringIterator::next(
  self : StringIterator,
) -> String? raise @Win32Runtime.Win32Failure {
  if !self.has_current() {
    return None
  }
  let s = self.current()
  ignore(self.move_next())
  Some(s)
}

///|
/// `IIterator<HSTRING>::GetMany(capacity)`: up to `capacity` remaining
/// elements (advances the iterator).
pub fn StringIterator::get_many(
  self : StringIterator,
  capacity : UInt32,
) -> Array[String] raise @Win32Runtime.Win32Failure {
  get_many_with(capacity, items => self.gen().get_many(items))
}

///|
/// Release the interface pointer (idempotent).
pub fn StringIterator::release(self : StringIterator) -> Unit {
  ignore(self.com.release())
}

// ---------------------------------------------------------------------------
// IVectorView<HSTRING>
// ---------------------------------------------------------------------------

///|
/// An owned `IVectorView<HSTRING>`
/// (`@Windows_Foundation_Collections.IVectorView_String`).
pub struct StringVectorView {
  priv com : @Win32Runtime.ComPtr
}

///|
fn StringVectorView::gen(
  self : StringVectorView,
) -> @Windows_Foundation_Collections.IVectorView_String {
  @Windows_Foundation_Collections.IVectorView_String::from_com(self.com)
}

///|
/// QueryInterface `obj` for `IVectorView<HSTRING>`.
pub fn StringVectorView::from_com(
  obj : @Win32Runtime.ComPtr,
) -> StringVectorView raise @Win32Runtime.Win32Failure {
  {
    com: @Windows_Foundation_Collections.IVectorView_String::query(obj).as_com(),
  }
}

///|
/// The underlying `ComPtr` (still owned by `self`).
pub fn StringVectorView::com(self : StringVectorView) -> @Win32Runtime.ComPtr {
  self.com
}

///|
/// `Size`: the number of elements.
pub fn StringVectorView::size(
  self : StringVectorView,
) -> UInt32 raise @Win32Runtime.Win32Failure {
  self.gen().size()
}

///|
/// `GetAt(index)`; raises `E_BOUNDS` past the end.
pub fn StringVectorView::get_at(
  self : StringVectorView,
  index : UInt32,
) -> String raise @Win32Runtime.Win32Failure {
  self.gen().get_at(index)
}

///|
/// `IndexOf(value)`: `Some(index)` or `None`.
pub fn StringVectorView::index_of(
  self : StringVectorView,
  value : String,
) -> UInt32? raise @Win32Runtime.Win32Failure {
  self.gen().index_of(value)
}

///|
/// All elements via `GetMany(0, size)`.
pub fn StringVectorView::to_array(
  self : StringVectorView,
) -> Array[String] raise @Win32Runtime.Win32Failure {
  let v = self.gen()
  get_many_with(v.size(), items => v.get_many(0U, items))
}

///|
/// Iterate over a snapshot of the elements (`for s in v.iter() { ... }`).
pub fn StringVectorView::iter(
  self : StringVectorView,
) -> Iter[String] raise @Win32Runtime.Win32Failure {
  self.to_array().iter()
}

///|
/// Release the interface pointer (idempotent).
pub fn StringVectorView::release(self : StringVectorView) -> Unit {
  ignore(self.com.release())
}

// ---------------------------------------------------------------------------
// IVector<HSTRING>
// ---------------------------------------------------------------------------

///|
/// An owned `IVector<HSTRING>`
/// (`@Windows_Foundation_Collections.IVector_String`).
pub struct StringVector {
  priv com : @Win32Runtime.ComPtr
}

///|
fn StringVector::gen(
  self : StringVector,
) -> @Windows_Foundation_Collections.IVector_String {
  @Windows_Foundation_Collections.IVector_String::from_com(self.com)
}

///|
/// QueryInterface `obj` for `IVector<HSTRING>`.
pub fn StringVector::from_com(
  obj : @Win32Runtime.ComPtr,
) -> StringVector raise @Win32Runtime.Win32Failure {
  { com: @Windows_Foundation_Collections.IVector_String::query(obj).as_com(), }
}

///|
/// A fresh `Windows.Storage.Search.QueryOptions`' `FileTypeFilter` (an
/// empty, writable `IVector<HSTRING>` usable without package identity).
pub fn StringVector::new_file_type_filter() -> StringVector raise @Win32Runtime.Win32Failure {
  let opts = @Windows_Storage.query_options_new()
  defer opts.release()
  match opts.file_type_filter() {
    Some(v) => { com: v.as_com(), }
    None => @Win32Runtime.raise_hresult(E_POINTER)
  }
}

///|
/// The underlying `ComPtr` (still owned by `self`).
pub fn StringVector::com(self : StringVector) -> @Win32Runtime.ComPtr {
  self.com
}

///|
/// `Size`: the number of elements.
pub fn StringVector::size(
  self : StringVector,
) -> UInt32 raise @Win32Runtime.Win32Failure {
  self.gen().size()
}

///|
/// `GetAt(index)`; raises `E_BOUNDS` past the end.
pub fn StringVector::get_at(
  self : StringVector,
  index : UInt32,
) -> String raise @Win32Runtime.Win32Failure {
  self.gen().get_at(index)
}

///|
/// `GetView`: an owned read-only snapshot/view.
pub fn StringVector::view(
  self : StringVector,
) -> StringVectorView raise @Win32Runtime.Win32Failure {
  { com: self.gen().get_view().as_com(), }
}

///|
/// `IndexOf(value)`: the first index, or `None`.
pub fn StringVector::index_of(
  self : StringVector,
  value : String,
) -> UInt32? raise @Win32Runtime.Win32Failure {
  self.gen().index_of(value)
}

///|
/// `SetAt(index, value)`.
pub fn StringVector::set_at(
  self : StringVector,
  index : UInt32,
  value : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  self.gen().set_at(index, value)
}

///|
/// `InsertAt(index, value)`.
pub fn StringVector::insert_at(
  self : StringVector,
  index : UInt32,
  value : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  self.gen().insert_at(index, value)
}

///|
/// `RemoveAt(index)`.
pub fn StringVector::remove_at(
  self : StringVector,
  index : UInt32,
) -> Unit raise @Win32Runtime.Win32Failure {
  self.gen().remove_at(index)
}

///|
/// `Append(value)`.
pub fn StringVector::append(
  self : StringVector,
  value : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  self.gen().append(value)
}

///|
/// `RemoveAtEnd()`.
pub fn StringVector::remove_at_end(
  self : StringVector,
) -> Unit raise @Win32Runtime.Win32Failure {
  self.gen().remove_at_end()
}

///|
/// `Clear()`: remove every element.
pub fn StringVector::clear(
  self : StringVector,
) -> Unit raise @Win32Runtime.Win32Failure {
  self.gen().clear()
}

///|
/// All elements via `GetMany(0, size)`.
pub fn StringVector::to_array(
  self : StringVector,
) -> Array[String] raise @Win32Runtime.Win32Failure {
  let v = self.gen()
  get_many_with(v.size(), items => v.get_many(0U, items))
}

///|
/// Iterate over a snapshot of the elements (`for s in v.iter() { ... }`).
pub fn StringVector::iter(
  self : StringVector,
) -> Iter[String] raise @Win32Runtime.Win32Failure {
  self.to_array().iter()
}

///|
/// `ReplaceAll(items)`: the vector becomes exactly `items`.
pub fn StringVector::replace_all(
  self : StringVector,
  items : ArrayView[String],
) -> Unit raise @Win32Runtime.Win32Failure {
  self.gen().replace_all(items)
}

///|
/// Append every element of `items`.
pub fn StringVector::append_all(
  self : StringVector,
  items : ArrayView[String],
) -> Unit raise @Win32Runtime.Win32Failure {
  let v = self.gen()
  for s in items {
    v.append(s)
  }
}

///|
/// Release the interface pointer (idempotent).
pub fn StringVector::release(self : StringVector) -> Unit {
  ignore(self.com.release())
}

// ---------------------------------------------------------------------------
// IMap<HSTRING, HSTRING> (StringMap) / IMapView<HSTRING, HSTRING>
// ---------------------------------------------------------------------------

///|
/// An owned `IMap<HSTRING, HSTRING>`
/// (`@Windows_Foundation_Collections.IMap_String_String`).
pub struct StringMap {
  priv com : @Win32Runtime.ComPtr
}

///|
fn StringMap::gen(
  self : StringMap,
) -> @Windows_Foundation_Collections.IMap_String_String {
  @Windows_Foundation_Collections.IMap_String_String::from_com(self.com)
}

///|
/// Activate a new, empty `Windows.Foundation.Collections.StringMap`.
pub fn StringMap::new() -> StringMap raise @Win32Runtime.Win32Failure {
  let inst = @Windows_Foundation_Collections.string_map_new()
  defer ignore(inst.release())
  StringMap::from_com(inst)
}

///|
/// QueryInterface `obj` for `IMap<HSTRING, HSTRING>`.
pub fn StringMap::from_com(
  obj : @Win32Runtime.ComPtr,
) -> StringMap raise @Win32Runtime.Win32Failure {
  {
    com: @Windows_Foundation_Collections.IMap_String_String::query(obj).as_com(),
  }
}

///|
/// The underlying `ComPtr` (still owned by `self`).
pub fn StringMap::com(self : StringMap) -> @Win32Runtime.ComPtr {
  self.com
}

///|
/// `Lookup(key)`: `None` when the key is absent (`E_BOUNDS`).
pub fn StringMap::lookup(
  self : StringMap,
  key : String,
) -> String? raise @Win32Runtime.Win32Failure {
  or_bounds(() => self.gen().lookup(key))
}

///|
/// `Size`: the number of elements.
pub fn StringMap::size(
  self : StringMap,
) -> UInt32 raise @Win32Runtime.Win32Failure {
  self.gen().size()
}

///|
/// `HasKey(key)`.
pub fn StringMap::has_key(
  self : StringMap,
  key : String,
) -> Bool raise @Win32Runtime.Win32Failure {
  self.gen().has_key(key)
}

///|
/// `Insert(key, value)`: `true` if an existing value was replaced.
pub fn StringMap::insert(
  self : StringMap,
  key : String,
  value : String,
) -> Bool raise @Win32Runtime.Win32Failure {
  self.gen().insert(key, value)
}

///|
/// `Remove(key)`: `false` when the key was absent (`E_BOUNDS`).
pub fn StringMap::remove(
  self : StringMap,
  key : String,
) -> Bool raise @Win32Runtime.Win32Failure {
  remove_bounds(() => self.gen().remove(key))
}

///|
/// `Clear()`: remove every element.
pub fn StringMap::clear(
  self : StringMap,
) -> Unit raise @Win32Runtime.Win32Failure {
  self.gen().clear()
}

///|
/// `(key, value)` pairs via `IIterable<IKeyValuePair<HSTRING, HSTRING>>`
/// (hash order for `StringMap`; sort if order matters).
pub fn StringMap::entries(
  self : StringMap,
) -> Array[(String, String)] raise @Win32Runtime.Win32Failure {
  string_pairs(self.com)
}

///|
/// Iterate over a snapshot of the `(key, value)` entries.
pub fn StringMap::iter(
  self : StringMap,
) -> Iter[(String, String)] raise @Win32Runtime.Win32Failure {
  self.entries().iter()
}

///|
/// Key-value `Iter2` over all entries (for `for k, v in map.iter2()`).
pub fn StringMap::iter2(
  self : StringMap,
) -> Iter2[String, String] raise @Win32Runtime.Win32Failure {
  Iter2(self.entries().iter())
}

///|
/// Every key, in iteration order.
pub fn StringMap::keys(
  self : StringMap,
) -> Array[String] raise @Win32Runtime.Win32Failure {
  self.entries().map(e => e.0)
}

///|
/// `GetView`: an owned read-only `IMapView<HSTRING, HSTRING>`.
pub fn StringMap::view(
  self : StringMap,
) -> StringMapView raise @Win32Runtime.Win32Failure {
  { com: self.gen().get_view().as_com(), }
}

///|
/// Release the interface pointer (idempotent).
pub fn StringMap::release(self : StringMap) -> Unit {
  ignore(self.com.release())
}

///|
/// An owned `IMapView<HSTRING, HSTRING>`
/// (`@Windows_Foundation_Collections.IMapView_String_String`).
pub struct StringMapView {
  priv com : @Win32Runtime.ComPtr
}

///|
fn StringMapView::gen(
  self : StringMapView,
) -> @Windows_Foundation_Collections.IMapView_String_String {
  @Windows_Foundation_Collections.IMapView_String_String::from_com(self.com)
}

///|
/// The underlying `ComPtr` (still owned by `self`).
pub fn StringMapView::com(self : StringMapView) -> @Win32Runtime.ComPtr {
  self.com
}

///|
/// `Lookup(key)`; `None` when the key is absent.
pub fn StringMapView::lookup(
  self : StringMapView,
  key : String,
) -> String? raise @Win32Runtime.Win32Failure {
  or_bounds(() => self.gen().lookup(key))
}

///|
/// `Size`: the number of elements.
pub fn StringMapView::size(
  self : StringMapView,
) -> UInt32 raise @Win32Runtime.Win32Failure {
  self.gen().size()
}

///|
/// `HasKey(key)`.
pub fn StringMapView::has_key(
  self : StringMapView,
  key : String,
) -> Bool raise @Win32Runtime.Win32Failure {
  self.gen().has_key(key)
}

///|
/// Every `(key, value)` entry, in iteration order.
pub fn StringMapView::entries(
  self : StringMapView,
) -> Array[(String, String)] raise @Win32Runtime.Win32Failure {
  string_pairs(self.com)
}

///|
/// Iterate over a snapshot of the `(key, value)` entries.
pub fn StringMapView::iter(
  self : StringMapView,
) -> Iter[(String, String)] raise @Win32Runtime.Win32Failure {
  self.entries().iter()
}

///|
/// Key-value `Iter2` over all entries (for `for k, v in view.iter2()`).
pub fn StringMapView::iter2(
  self : StringMapView,
) -> Iter2[String, String] raise @Win32Runtime.Win32Failure {
  Iter2(self.entries().iter())
}

///|
/// Release the interface pointer (idempotent).
pub fn StringMapView::release(self : StringMapView) -> Unit {
  ignore(self.com.release())
}

// ---------------------------------------------------------------------------
// Windows.Foundation.PropertyValue (boxing; generated: @Windows_Foundation)
// ---------------------------------------------------------------------------

///|
/// `Windows.Foundation.PropertyType` values used by the typed getters
/// (same as `@Windows_Foundation.PROPERTY_TYPE_*`).
pub const PROPERTY_TYPE_EMPTY : Int32 = 0

///|
/// `Windows.Foundation.PropertyType` value for Int32 (`4`).
pub const PROPERTY_TYPE_INT32 : Int32 = 4

///|
/// `Windows.Foundation.PropertyType` value for Int64 (`6`).
pub const PROPERTY_TYPE_INT64 : Int32 = 6

///|
/// `Windows.Foundation.PropertyType` value for Double (`9`).
pub const PROPERTY_TYPE_DOUBLE : Int32 = 9

///|
/// `Windows.Foundation.PropertyType` value for Boolean (`11`).
pub const PROPERTY_TYPE_BOOLEAN : Int32 = 11

///|
/// `Windows.Foundation.PropertyType` value for String (`12`).
pub const PROPERTY_TYPE_STRING : Int32 = 12

///|
fn[T] with_statics(
  f : (@Windows_Foundation.IPropertyValueStatics) -> T raise @Win32Runtime.Win32Failure,
) -> T raise @Win32Runtime.Win32Failure {
  let s = @Windows_Foundation.property_value_statics()
  defer s.release()
  f(s)
}

///|
/// `PropertyValue.CreateInt32(v)` -> owned boxed `IInspectable`.
pub fn property_value_create_int32(
  v : Int32,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  with_statics(s => s.create_int32(v))
}

///|
/// `PropertyValue.CreateInt64(v)`.
pub fn property_value_create_int64(
  v : Int64,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  with_statics(s => s.create_int64(v))
}

///|
/// `PropertyValue.CreateDouble(v)`.
pub fn property_value_create_double(
  v : Double,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  with_statics(s => s.create_double(v))
}

///|
/// `PropertyValue.CreateBoolean(v)`.
pub fn property_value_create_bool(
  v : Bool,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  with_statics(s => s.create_boolean(v))
}

///|
/// `PropertyValue.CreateString(v)`.
pub fn property_value_create_string(
  v : String,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  with_statics(s => s.create_string(v))
}

///|
fn[T] with_property_value(
  boxed : @Win32Runtime.ComPtr,
  f : (@Windows_Foundation.IPropertyValue) -> T raise @Win32Runtime.Win32Failure,
) -> T raise @Win32Runtime.Win32Failure {
  let pv = @Windows_Foundation.IPropertyValue::query(boxed)
  defer pv.release()
  f(pv)
}

///|
/// `IPropertyValue::get_Type` of a boxed value (`PROPERTY_TYPE_*`).
/// Raises `E_NOINTERFACE` if `boxed` is not an `IPropertyValue`.
pub fn property_value_type(
  boxed : @Win32Runtime.ComPtr,
) -> Int32 raise @Win32Runtime.Win32Failure {
  with_property_value(boxed, pv => pv.type_().to_int())
}

///|
/// `IPropertyValue::GetInt32`; raises on a type mismatch.
pub fn property_value_get_int32(
  boxed : @Win32Runtime.ComPtr,
) -> Int32 raise @Win32Runtime.Win32Failure {
  with_property_value(boxed, pv => pv.get_int32())
}

///|
/// `IPropertyValue::GetInt64`.
pub fn property_value_get_int64(
  boxed : @Win32Runtime.ComPtr,
) -> Int64 raise @Win32Runtime.Win32Failure {
  with_property_value(boxed, pv => pv.get_int64())
}

///|
/// `IPropertyValue::GetDouble`.
pub fn property_value_get_double(
  boxed : @Win32Runtime.ComPtr,
) -> Double raise @Win32Runtime.Win32Failure {
  with_property_value(boxed, pv => pv.get_double())
}

///|
/// `IPropertyValue::GetBoolean`.
pub fn property_value_get_bool(
  boxed : @Win32Runtime.ComPtr,
) -> Bool raise @Win32Runtime.Win32Failure {
  with_property_value(boxed, pv => pv.get_boolean())
}

///|
/// `IPropertyValue::GetString`.
pub fn property_value_get_string(
  boxed : @Win32Runtime.ComPtr,
) -> String raise @Win32Runtime.Win32Failure {
  with_property_value(boxed, pv => pv.get_string())
}

// ---------------------------------------------------------------------------
// IMap<HSTRING, IInspectable> (PropertySet) / IMapView<HSTRING, IInspectable>
// ---------------------------------------------------------------------------

///|
/// An owned `IMap<HSTRING, IInspectable>` — the map face of
/// `Windows.Foundation.Collections.PropertySet` (also `ValueSet`, ...;
/// `@Windows_Foundation_Collections.IMap_String_Object`). Values are owned
/// `ComPtr`s (box scalars with `property_value_create_*` or the
/// `insert_*` / `lookup_*` helpers).
pub struct PropertySet {
  priv com : @Win32Runtime.ComPtr
}

///|
fn PropertySet::gen(
  self : PropertySet,
) -> @Windows_Foundation_Collections.IMap_String_Object {
  @Windows_Foundation_Collections.IMap_String_Object::from_com(self.com)
}

///|
/// Activate a new, empty `Windows.Foundation.Collections.PropertySet`.
pub fn PropertySet::new() -> PropertySet raise @Win32Runtime.Win32Failure {
  let inst = @Windows_Foundation_Collections.property_set_new()
  defer inst.release()
  PropertySet::from_com(inst.as_com())
}

///|
/// QueryInterface `obj` for `IMap<HSTRING, IInspectable>`.
pub fn PropertySet::from_com(
  obj : @Win32Runtime.ComPtr,
) -> PropertySet raise @Win32Runtime.Win32Failure {
  {
    com: @Windows_Foundation_Collections.IMap_String_Object::query(obj).as_com(),
  }
}

///|
/// The underlying `ComPtr` (still owned by `self`).
pub fn PropertySet::com(self : PropertySet) -> @Win32Runtime.ComPtr {
  self.com
}

///|
/// `Lookup(key)`: owned boxed value, or `None` when absent (or null).
pub fn PropertySet::lookup(
  self : PropertySet,
  key : String,
) -> @Win32Runtime.ComPtr? raise @Win32Runtime.Win32Failure {
  lookup_object(() => self.gen().lookup(key))
}

///|
/// `Lookup` + `IPropertyValue::GetInt32`.
pub fn PropertySet::lookup_int32(
  self : PropertySet,
  key : String,
) -> Int32? raise @Win32Runtime.Win32Failure {
  match self.lookup(key) {
    Some(v) => {
      defer ignore(v.release())
      Some(property_value_get_int32(v))
    }
    None => None
  }
}

///|
/// `Lookup` + `IPropertyValue::GetString`.
pub fn PropertySet::lookup_string(
  self : PropertySet,
  key : String,
) -> String? raise @Win32Runtime.Win32Failure {
  match self.lookup(key) {
    Some(v) => {
      defer ignore(v.release())
      Some(property_value_get_string(v))
    }
    None => None
  }
}

///|
/// `Lookup` + `IPropertyValue::GetDouble`.
pub fn PropertySet::lookup_double(
  self : PropertySet,
  key : String,
) -> Double? raise @Win32Runtime.Win32Failure {
  match self.lookup(key) {
    Some(v) => {
      defer ignore(v.release())
      Some(property_value_get_double(v))
    }
    None => None
  }
}

///|
/// `Size`: the number of elements.
pub fn PropertySet::size(
  self : PropertySet,
) -> UInt32 raise @Win32Runtime.Win32Failure {
  self.gen().size()
}

///|
/// `HasKey(key)`.
pub fn PropertySet::has_key(
  self : PropertySet,
  key : String,
) -> Bool raise @Win32Runtime.Win32Failure {
  self.gen().has_key(key)
}

///|
/// `Insert(key, value)` (`value` borrowed; the map takes its own
/// reference): `true` if an existing value was replaced.
pub fn PropertySet::insert(
  self : PropertySet,
  key : String,
  value : @Win32Runtime.ComPtr,
) -> Bool raise @Win32Runtime.Win32Failure {
  self.gen().insert(key, value)
}

///|
/// Box `v` with `PropertyValue.CreateInt32` and insert it.
pub fn PropertySet::insert_int32(
  self : PropertySet,
  key : String,
  v : Int32,
) -> Bool raise @Win32Runtime.Win32Failure {
  let boxed = property_value_create_int32(v)
  defer ignore(boxed.release())
  self.insert(key, boxed)
}

///|
/// Box `v` with `PropertyValue.CreateString` and insert it.
pub fn PropertySet::insert_string(
  self : PropertySet,
  key : String,
  v : String,
) -> Bool raise @Win32Runtime.Win32Failure {
  let boxed = property_value_create_string(v)
  defer ignore(boxed.release())
  self.insert(key, boxed)
}

///|
/// Box `v` with `PropertyValue.CreateDouble` and insert it.
pub fn PropertySet::insert_double(
  self : PropertySet,
  key : String,
  v : Double,
) -> Bool raise @Win32Runtime.Win32Failure {
  let boxed = property_value_create_double(v)
  defer ignore(boxed.release())
  self.insert(key, boxed)
}

///|
/// `Remove(key)`: `false` when the key was absent.
pub fn PropertySet::remove(
  self : PropertySet,
  key : String,
) -> Bool raise @Win32Runtime.Win32Failure {
  remove_bounds(() => self.gen().remove(key))
}

///|
/// `Clear()`: remove every element.
pub fn PropertySet::clear(
  self : PropertySet,
) -> Unit raise @Win32Runtime.Win32Failure {
  self.gen().clear()
}

///|
/// Keys via `IIterable<IKeyValuePair<HSTRING, IInspectable>>`.
pub fn PropertySet::keys(
  self : PropertySet,
) -> Array[String] raise @Win32Runtime.Win32Failure {
  object_keys(self.com)
}

///|
/// Every `(key, value)` entry; values are owned `ComPtr`s (`None` for a
/// null value). Unbox scalars with `property_value_get_*`.
pub fn PropertySet::entries(
  self : PropertySet,
) -> Array[(String, @Win32Runtime.ComPtr?)] raise @Win32Runtime.Win32Failure {
  object_entries(self.com)
}

///|
/// Iterate over a snapshot of the `(key, value)` entries.
pub fn PropertySet::iter(
  self : PropertySet,
) -> Iter[(String, @Win32Runtime.ComPtr?)] raise @Win32Runtime.Win32Failure {
  self.entries().iter()
}

///|
/// Key-value `Iter2` over a snapshot of the entries
/// (`for k, v in set.iter2() { ... }`).
pub fn PropertySet::iter2(
  self : PropertySet,
) -> Iter2[String, @Win32Runtime.ComPtr?] raise @Win32Runtime.Win32Failure {
  Iter2(self.entries().iter())
}

///|
/// `GetView`: an owned `IMapView<HSTRING, IInspectable>`.
pub fn PropertySet::view(
  self : PropertySet,
) -> InspectableMapView raise @Win32Runtime.Win32Failure {
  { com: self.gen().get_view().as_com(), }
}

///|
/// Subscribe to `IObservableMap<HSTRING, IInspectable>.MapChanged`.
/// `handler` runs synchronously during `insert` / `remove` / `clear`
/// made from MoonBit. Call `remove()` on the registration before releasing.
pub fn PropertySet::add_map_changed(
  self : PropertySet,
  handler : (MapChangedEvent) -> Unit,
) -> MapChangedRegistration raise @Win32Runtime.Win32Failure {
  let obs = @Windows_Foundation_Collections.IObservableMap_String_Object::query(
    self.com,
  )
  defer obs.release()
  observable_map_add_map_changed(
    obs.as_com(),
    @Win32Runtime.WINRT_SIG_STRING,
    @Win32Runtime.WINRT_SIG_OBJECT,
    handler,
  )
}

///|
/// Release the interface pointer (idempotent).
pub fn PropertySet::release(self : PropertySet) -> Unit {
  ignore(self.com.release())
}

///|
/// An owned `IMapView<HSTRING, IInspectable>`
/// (`@Windows_Foundation_Collections.IMapView_String_Object`).
pub struct InspectableMapView {
  priv com : @Win32Runtime.ComPtr
}

///|
fn InspectableMapView::gen(
  self : InspectableMapView,
) -> @Windows_Foundation_Collections.IMapView_String_Object {
  @Windows_Foundation_Collections.IMapView_String_Object::from_com(self.com)
}

///|
/// The underlying `ComPtr` (still owned by `self`).
pub fn InspectableMapView::com(
  self : InspectableMapView,
) -> @Win32Runtime.ComPtr {
  self.com
}

///|
/// `Lookup(key)`; `None` when the key is absent.
pub fn InspectableMapView::lookup(
  self : InspectableMapView,
  key : String,
) -> @Win32Runtime.ComPtr? raise @Win32Runtime.Win32Failure {
  lookup_object(() => self.gen().lookup(key))
}

///|
/// `Size`: the number of elements.
pub fn InspectableMapView::size(
  self : InspectableMapView,
) -> UInt32 raise @Win32Runtime.Win32Failure {
  self.gen().size()
}

///|
/// `HasKey(key)`.
pub fn InspectableMapView::has_key(
  self : InspectableMapView,
  key : String,
) -> Bool raise @Win32Runtime.Win32Failure {
  self.gen().has_key(key)
}

///|
/// Every key, in iteration order.
pub fn InspectableMapView::keys(
  self : InspectableMapView,
) -> Array[String] raise @Win32Runtime.Win32Failure {
  object_keys(self.com)
}

///|
/// Every `(key, value)` entry; values are owned `ComPtr`s (`None` for a
/// null value). Unbox scalars with `property_value_get_*`.
pub fn InspectableMapView::entries(
  self : InspectableMapView,
) -> Array[(String, @Win32Runtime.ComPtr?)] raise @Win32Runtime.Win32Failure {
  object_entries(self.com)
}

///|
/// Iterate over a snapshot of the `(key, value)` entries.
pub fn InspectableMapView::iter(
  self : InspectableMapView,
) -> Iter[(String, @Win32Runtime.ComPtr?)] raise @Win32Runtime.Win32Failure {
  self.entries().iter()
}

///|
/// Key-value `Iter2` over a snapshot of the entries
/// (`for k, v in set.iter2() { ... }`).
pub fn InspectableMapView::iter2(
  self : InspectableMapView,
) -> Iter2[String, @Win32Runtime.ComPtr?] raise @Win32Runtime.Win32Failure {
  Iter2(self.entries().iter())
}

///|
/// Release the interface pointer (idempotent).
pub fn InspectableMapView::release(self : InspectableMapView) -> Unit {
  ignore(self.com.release())
}
