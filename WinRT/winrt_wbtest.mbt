///|
test "native completion handler COM lifecycle (host)" {
  let base = live_async_handlers()
  let base_com = @Win32Runtime.live_com_ptrs()
  let iid = iid_async_operation_completed_handler(sig_storage_folder())
  assert_eq(iid.to_string(), "c211026e-9e63-5452-ba54-3a07d6a96874")
  let raw = winrt_handler_new_ffi(iid.to_bytes())
  assert_true(raw != 0UL)
  assert_eq(live_async_handlers(), base + 1L)
  let h = @Win32Runtime.ComPtr::from_raw(raw).unwrap()
  assert_eq(winrt_handler_status_ffi(raw), -1)
  // QueryInterface answers the delegate IID, IUnknown and IAgileObject only.
  let q1 = h.query_interface(iid)
  let q2 = h.query_interface(@Win32Runtime.iid_iunknown())
  let q3 = h.query_interface(guid("94ea2b94-e9cc-49e0-c0ff-ee64ca8f5b90"))
  let bad = Some(h.query_interface(iid_iasync_info())) catch { _ => None }
  assert_true(bad is None)
  ignore(q1.release())
  ignore(q2.release())
  ignore(q3.release())
  // Invoke(asyncInfo = NULL, status = Completed) records the status.
  assert_eq(h.call2(3, 0UL, 1UL), 0)
  assert_eq(winrt_handler_wait_ffi(raw, 0U), 1)
  assert_eq(
    AsyncStatus::from_int(winrt_handler_status_ffi(raw)),
    Some(Completed),
  )
  ignore(h.release())
  assert_eq(live_async_handlers(), base)
  assert_eq(@Win32Runtime.live_com_ptrs(), base_com)
}

///|
/// Generated IIDs / class constants vs the SDK header uuids and the
/// hand-derived parameterized instances.
test "generated async / storage / json IIDs == computed" {
  assert_eq(
    iid_iasync_info().to_string(),
    "00000036-0000-0000-c000-000000000046",
  )
  assert_eq(
    iid_iasync_action().to_string(),
    "5a648006-843a-4da9-865b-9d26e5dfad7b",
  )
  assert_eq(
    iid_istorage_folder_statics().to_string(),
    "08f327ff-85d5-48b9-aee9-28511e339f9f",
  )
  assert_eq(
    iid_istorage_folder().to_string(),
    "72d1cb78-b3ef-4f75-a80b-6fd9dae2944b",
  )
  assert_eq(
    iid_istorage_item().to_string(),
    "4207a996-ca2f-42f7-bde8-8b10457a7f30",
  )
  assert_eq(
    iid_ipath_io_statics().to_string(),
    "0f2f3758-8ec7-4381-922b-8f6c07d288f3",
  )
  assert_eq(
    iid_ijson_object_statics().to_string(),
    "2289f159-54de-45d8-abcc-22603fa066a0",
  )
  assert_eq(
    iid_ijson_object().to_string(),
    "064e24dd-29c2-4f83-9ac1-9ee11578beb3",
  )
  assert_eq(
    iid_ijson_value().to_string(),
    "a3219ecb-f0b3-4dcd-beee-19d48cd3ed1e",
  )
  assert_eq(
    @Windows_Storage.IAsyncOperation_StorageFolder::iid(),
    iid_iasync_operation(sig_storage_folder()),
  )
  assert_eq(
    @Windows_Storage.IAsyncOperation_StorageFolder::completed_handler_iid(),
    iid_async_operation_completed_handler(sig_storage_folder()),
  )
  assert_eq(
    @Windows_Storage.IPathIOStatics::read_text_async_completed_handler_iid(),
    iid_async_operation_completed_handler(@Win32Runtime.WINRT_SIG_STRING),
  )
  assert_eq(
    @Windows_Storage.IPathIOStatics::write_text_async_completed_handler_iid(),
    iid_async_action_completed_handler(),
  )
  assert_eq(
    sig_storage_folder(),
    @Win32Runtime.winrt_sig_rc(STORAGE_FOLDER_CLASS, iid_istorage_folder()),
  )
  assert_eq(STORAGE_FOLDER_CLASS, @Windows_Storage.STORAGE_FOLDER_CLASS)
  assert_eq(PATH_IO_CLASS, @Windows_Storage.PATH_IO_CLASS)
  assert_eq(JSON_OBJECT_CLASS, @Windows_Data_Json.JSON_OBJECT_CLASS)
  assert_eq(
    AsyncStatus::from_int(@Windows_Foundation.ASYNC_STATUS_ERROR),
    Some(Error),
  )
}

///|
test "AsyncStatus / constants" {
  assert_eq(AsyncStatus::from_int(3), Some(Error))
  assert_eq(AsyncStatus::from_int(9), None)
  assert_eq(E_ASYNC_TIMEOUT, @Win32Runtime.hresult_from_win32(1460U))
  assert_eq(E_ASYNC_CANCELED, @Win32Runtime.hresult_from_win32(1223U))
  assert_eq(Handler.name(), "handler")
  assert_eq(
    iid_iasync_operation(@Win32Runtime.WINRT_SIG_STRING).to_string(),
    "3e1fe603-f897-5263-b328-0806426b8a79",
  )
  assert_eq(
    iid_iasync_operation(sig_storage_folder()).to_string(),
    "6be9e7d7-e83a-5cbc-802c-1768960b52c3",
  )
}

///|
test "WIN-09 typed delegate IIDs and EventRegistration lifecycle" {
  // Exact SDK UUID match from windows.foundation.h for TypedEventHandler<IMemoryBufferReference, Object>.
  let mem_ref_closed = iid_typed_event_handler(
    "{fbc4dd29-245b-11e4-af98-689423260cf8}",
    @Win32Runtime.WINRT_SIG_OBJECT,
  )
  assert_eq(mem_ref_closed.to_string(), "f4637d4a-0760-5431-bfc0-24eb1d4f6c4f")
  assert_eq(
    iid_event_handler(@Win32Runtime.WINRT_SIG_OBJECT).to_string(),
    "c50898f6-c536-5f47-8583-8b2c2438a13b",
  )
  assert_eq(
    iid_vector_changed_event_handler(@Win32Runtime.WINRT_SIG_STRING).to_string(),
    "cb6c396f-4861-5296-b14b-bd90b941a3e0",
  )

  let base_h = live_event_handlers()
  let base_d = live_event_delegates()
  let base_com = @Win32Runtime.live_com_ptrs()

  let calls : Array[(UInt64, UInt64)] = []
  let removed_tokens : Array[Int64] = []
  let mut captured_com : @Win32Runtime.ComPtr? = None
  let reg = EventRegistration::subscribe_typed(
    @Win32Runtime.WINRT_SIG_OBJECT,
    @Win32Runtime.WINRT_SIG_STRING,
    (sender, args) => {
      if args == 0xBADUL {
        @Win32Runtime.raise_hresult(E_BOUNDS)
      }
      calls.push((sender, args))
    },
    fn(com) {
      captured_com = Some(com.clone())
      4242L
    },
    fn(tok) { removed_tokens.push(tok) },
  )
  assert_true(reg.is_active())
  assert_eq(reg.token(), EventRegistrationToken::from_int64(4242L))
  assert_true(reg.token().is_valid())
  assert_eq(live_event_handlers(), base_h + 1)
  assert_eq(live_event_delegates(), base_d + 1L)

  let evt_ptr = captured_com.unwrap()
  // Invoke slot 3 succeeds and delivers (sender, args).
  assert_eq(evt_ptr.call2(3, 0x10UL, 0x20UL), 0)
  // Raised Win32Failure maps to its HRESULT.
  assert_eq(evt_ptr.call2(3, 0x10UL, 0xBADUL), E_BOUNDS)
  assert_eq(calls, [(0x10UL, 0x20UL)])

  let sub = reg.to_subscription()
  sub.cancel()
  assert_true(!reg.is_active())
  assert_eq(removed_tokens, [4242L])
  // Idempotent remove after dispose.
  reg.remove()
  assert_eq(removed_tokens, [4242L])

  ignore(evt_ptr.release())
  assert_eq(live_event_handlers(), base_h)
  assert_eq(live_event_delegates(), base_d)
  assert_eq(@Win32Runtime.live_com_ptrs(), base_com)
}

///|
#cfg(not(platform="windows"))
fn run_winrt_stage3_platform() -> Unit {
  if false {
    let f = fn(
      v : @Windows_Foundation_Collections.IVector_String,
    ) -> Unit raise @Win32Runtime.Win32Failure {
      let _ = v[0U]
      v[0U] = "x"
      let q : @Windows_Foundation_Collections.IVector_String = v.query_as()
      q.release()
      let c : @Windows_Foundation_Collections.IVector_String? = v.cast_as()
      ignore(c)
    }
    ignore(f)
  }
}

///|
#cfg(platform="windows")
fn run_winrt_stage3_platform() -> Unit raise {
  let did_init = try {
    @Win32Runtime.co_initialize_apartment(multithreaded=true)
    true
  } catch {
    @Win32Runtime.HResultError(hr) if hr.reinterpret_as_uint() == 0x80010106U =>
      false
    e => raise e
  }
  defer (if did_init { @Win32Runtime.co_uninitialize() })
  let sv = StringVector::new_file_type_filter()
  defer sv.release()
  sv.append(".txt")
  let iv = @Windows_Foundation_Collections.IVector_String::from_com(sv.com())
  defer iv.release()
  assert_eq(iv[0U], ".txt")
  iv[0U] = ".md"
  assert_eq(iv[0U], ".md")
  let q : @Windows_Foundation_Collections.IVector_String = iv.query_as()
  q.release()
  let c : @Windows_Foundation_Collections.IVector_String? = iv.cast_as()
  assert_true(c is Some(_))
  match c {
    Some(x) => x.release()
    None => ()
  }
}

///|
test "WinRT Stage 3 FileAttributes BitXOr/without and IVector_String query_as/_[_]" {
  let empty = @Windows_Storage.FileAttributes::from_bits(0U)
  assert_true(empty.is_empty())
  let attrs = @Windows_Storage.FileAttributes::read_only() |
    @Windows_Storage.FileAttributes::archive()
  assert_true(!attrs.is_empty())
  assert_true(attrs.contains(@Windows_Storage.FileAttributes::read_only()))
  assert_eq(
    attrs ^ @Windows_Storage.FileAttributes::archive(),
    @Windows_Storage.FileAttributes::read_only(),
  )
  assert_eq(
    attrs.without(@Windows_Storage.FileAttributes::read_only()),
    @Windows_Storage.FileAttributes::archive(),
  )
  let _ : (MapChangedRegistration) -> @Win32Runtime.EventSubscription = MapChangedRegistration::to_event_subscription
  let _ : (EventRegistration) -> @Win32Runtime.EventSubscription = EventRegistration::to_event_subscription
  run_winrt_stage3_platform()
}
