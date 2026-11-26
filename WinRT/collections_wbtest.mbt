///|
/// Parameterized collection IIDs vs the specialized `__declspec(uuid)`
/// values in the Windows SDK 10.0.26100.0 headers (`windows.foundation.h`,
/// `windows.storage.h`).
test "collection pinterface IIDs match SDK headers" {
  let s = @Win32Runtime.WINRT_SIG_STRING
  let o = @Win32Runtime.WINRT_SIG_OBJECT
  assert_eq(
    iid_iiterable(s).to_string(),
    "e2fcc7c1-3bfc-5a0b-b2b0-72e769d1cb7e",
  )
  assert_eq(
    iid_iiterator(s).to_string(),
    "8c304ebb-6615-50a4-8829-879ecd443236",
  )
  assert_eq(iid_ivector(s).to_string(), "98b9acc1-4b56-532e-ac73-03d5291cca90")
  assert_eq(
    iid_ivector_view(s).to_string(),
    "2f13c006-a03a-5f69-b090-75a43e33423e",
  )
  assert_eq(iid_imap(s, s).to_string(), "f6d1f700-49c2-52ae-8154-826f9908773c")
  assert_eq(iid_imap(s, o).to_string(), "1b0d3570-0877-5ec2-8a2c-3b9539506aca")
  assert_eq(
    iid_imap_view(s, s).to_string(),
    "ac7f26f2-feb7-5b2a-8ac4-345bc62caede",
  )
  assert_eq(
    iid_imap_view(s, o).to_string(),
    "bb78502a-f79d-54fa-92c9-90c5039fdf7e",
  )
  assert_eq(
    iid_ikey_value_pair(s, s).to_string(),
    "60310303-49c5-52e6-abc6-a9b36eccc716",
  )
  assert_eq(
    iid_ikey_value_pair(s, o).to_string(),
    "09335560-6c6b-5a26-9348-97b781132b20",
  )
  assert_eq(
    iid_iiterable(sig_ikey_value_pair(s, s)).to_string(),
    "e9bdaaf0-cbf6-5c72-be90-29cbf3a1319b",
  )
  assert_eq(
    iid_iiterable(sig_ikey_value_pair(s, o)).to_string(),
    "fe2f3d47-5d47-5499-8374-430c7cda0204",
  )
  assert_eq(
    iid_iiterator(sig_ikey_value_pair(s, s)).to_string(),
    "05eb86f1-7140-5517-b88d-cbaebe57e6b1",
  )
  assert_eq(
    iid_iiterator(sig_ikey_value_pair(s, o)).to_string(),
    "5db5fa32-707c-5849-a06b-91c8eb9d10e8",
  )
  assert_eq(
    iid_iobservable_map(s, o).to_string(),
    "236aac9d-fb12-5c4d-a41c-9e445fb4d7ec",
  )
  assert_eq(
    iid_iobservable_map(s, s).to_string(),
    "1e036276-2f60-55f6-b7f3-f86079e6900b",
  )
  assert_eq(
    iid_map_changed_event_handler(s, o).to_string(),
    "24f981e5-ddca-538d-aada-a59906084cf1",
  )
  assert_eq(
    iid_map_changed_event_handler(s, s).to_string(),
    "e2663f37-2e1b-500c-ad68-c3ed7a8f74c8",
  )
  assert_eq(
    iid_imap_changed_event_args(s).to_string(),
    "60141efb-f2f9-5377-96fd-f8c60d9558b5",
  )
}

///|
/// The generated concrete instantiations (Windows.winmd) agree with the
/// hand-derived parameterized IIDs above.
test "generated collection IIDs == computed" {
  let s = @Win32Runtime.WINRT_SIG_STRING
  let o = @Win32Runtime.WINRT_SIG_OBJECT
  let kss = sig_ikey_value_pair(s, s)
  let kso = sig_ikey_value_pair(s, o)
  assert_eq(
    @Windows_Foundation_Collections.IIterable_String::iid(),
    iid_iiterable(s),
  )
  assert_eq(
    @Windows_Foundation_Collections.IIterator_String::iid(),
    iid_iiterator(s),
  )
  assert_eq(
    @Windows_Foundation_Collections.IVector_String::iid(),
    iid_ivector(s),
  )
  assert_eq(@Windows_Storage.IVector_String::iid(), iid_ivector(s))
  assert_eq(
    @Windows_Foundation_Collections.IVectorView_String::iid(),
    iid_ivector_view(s),
  )
  assert_eq(
    @Windows_Foundation_Collections.IMap_String_String::iid(),
    iid_imap(s, s),
  )
  assert_eq(
    @Windows_Foundation_Collections.IMapView_String_String::iid(),
    iid_imap_view(s, s),
  )
  assert_eq(
    @Windows_Foundation_Collections.IKeyValuePair_String_String::iid(),
    iid_ikey_value_pair(s, s),
  )
  assert_eq(
    @Windows_Foundation_Collections.IIterable_IKeyValuePair_String_String::iid(),
    iid_iiterable(kss),
  )
  assert_eq(
    @Windows_Foundation_Collections.IIterator_IKeyValuePair_String_String::iid(),
    iid_iiterator(kss),
  )
  assert_eq(
    @Windows_Foundation_Collections.IMap_String_Object::iid(),
    iid_imap(s, o),
  )
  assert_eq(
    @Windows_Foundation_Collections.IMapView_String_Object::iid(),
    iid_imap_view(s, o),
  )
  assert_eq(
    @Windows_Foundation_Collections.IObservableMap_String_Object::iid(),
    iid_iobservable_map(s, o),
  )
  assert_eq(
    @Windows_Foundation_Collections.IKeyValuePair_String_Object::iid(),
    iid_ikey_value_pair(s, o),
  )
  assert_eq(
    @Windows_Foundation_Collections.IIterable_IKeyValuePair_String_Object::iid(),
    iid_iiterable(kso),
  )
  assert_eq(
    @Windows_Foundation_Collections.IIterator_IKeyValuePair_String_Object::iid(),
    iid_iiterator(kso),
  )
  assert_eq(
    @Windows_Foundation_Collections.IMapChangedEventArgs_String::iid(),
    iid_imap_changed_event_args(s),
  )
  // Non-generic interfaces: generated IIDs vs the SDK header uuids.
  assert_eq(
    iid_iproperty_set().to_string(),
    "8a43ed9f-f4e6-4421-acf9-1dab2986820c",
  )
  assert_eq(
    iid_iproperty_value().to_string(),
    "4bd682dd-7554-40e9-9a9b-82654ede7e62",
  )
  assert_eq(
    iid_iproperty_value_statics().to_string(),
    "629bdbc8-d932-4ff4-96b9-8d96c5c1e858",
  )
  assert_eq(
    iid_iquery_options().to_string(),
    "1e5e46ee-0f45-4838-a8e9-d0479d446c30",
  )
  assert_eq(STRING_MAP_CLASS, @Windows_Foundation_Collections.STRING_MAP_CLASS)
  assert_eq(
    PROPERTY_SET_CLASS,
    @Windows_Foundation_Collections.PROPERTY_SET_CLASS,
  )
  assert_eq(QUERY_OPTIONS_CLASS, @Windows_Storage.QUERY_OPTIONS_CLASS)
  assert_eq(PROPERTY_TYPE_STRING, @Windows_Foundation.PROPERTY_TYPE_STRING)
  assert_eq(PROPERTY_TYPE_DOUBLE, @Windows_Foundation.PROPERTY_TYPE_DOUBLE)
}

///|
test "CollectionChange / constants" {
  assert_eq(CollectionChange::from_int(1), Some(ItemInserted))
  assert_eq(CollectionChange::from_int(2), Some(ItemRemoved))
  assert_eq(CollectionChange::from_int(7), None)
  assert_eq(ItemChanged.name(), "ItemChanged")
  assert_eq(E_BOUNDS, 0x8000000BU.reinterpret_as_int())
  assert_eq(PROPERTY_TYPE_STRING, 12)
}

///|
test "native event delegate lifecycle + Invoke dispatch (host)" {
  let base = live_event_delegates()
  let base_slots = live_event_handlers()
  let base_com = @Win32Runtime.live_com_ptrs()
  let iid = iid_map_changed_event_handler(
    @Win32Runtime.WINRT_SIG_STRING,
    @Win32Runtime.WINRT_SIG_OBJECT,
  )
  let seen : Array[(UInt64, UInt64)] = []
  let d = EventDelegate::new(iid, fn(a, b) {
    seen.push((a, b))
    if b == 2UL {
      E_BOUNDS
    } else {
      0
    }
  })
  assert_eq(live_event_delegates(), base + 1L)
  assert_eq(live_event_handlers(), base_slots + 1)
  assert_eq(d.ref_count(), 1)
  // QueryInterface answers the delegate IID, IUnknown and IAgileObject only.
  let q1 = d.com().query_interface(iid)
  let q2 = d.com().query_interface(@Win32Runtime.iid_iunknown())
  let q3 = d.com().query_interface(guid("94ea2b94-e9cc-49e0-c0ff-ee64ca8f5b90"))
  assert_eq(d.ref_count(), 4)
  let bad = Some(d.com().query_interface(iid_iasync_info())) catch { _ => None }
  assert_true(bad is None)
  ignore(q2.release())
  ignore(q3.release())
  // Invoke (slot 3) runs the MoonBit closure (GIL entered) and returns its HRESULT.
  assert_eq(d.com().call2(3, 11UL, 1UL), 0)
  assert_eq(d.com().call2(3, 12UL, 2UL), E_BOUNDS)
  assert_eq(seen, [(11UL, 1UL), (12UL, 2UL)])
  // After close() the closure is gone; a source still holding a reference
  // (q1) gets a no-op S_OK.
  d.close()
  d.close()
  assert_eq(live_event_handlers(), base_slots)
  assert_eq(live_event_delegates(), base + 1L)
  assert_eq(q1.call2(3, 13UL, 3UL), 0)
  assert_eq(seen.length(), 2)
  ignore(q1.release())
  assert_eq(live_event_delegates(), base)
  assert_eq(@Win32Runtime.live_com_ptrs(), base_com)
}

///|
test "borrow_com AddRefs a borrowed pointer" {
  let base = live_event_delegates()
  let d = EventDelegate::new(iid_iasync_info(), fn(_a, _b) { 0 })
  let b = borrow_com(d.com().raw())
  assert_eq(d.ref_count(), 2)
  ignore(b.release())
  assert_eq(d.ref_count(), 1)
  let null_err = Some(borrow_com(0UL)) catch { _ => None }
  assert_true(null_err is None)
  d.close()
  assert_eq(live_event_delegates(), base)
}
