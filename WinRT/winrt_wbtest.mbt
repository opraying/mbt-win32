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
  assert_eq(iid_iasync_info().to_string(), "00000036-0000-0000-c000-000000000046")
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
  assert_eq(iid_ijson_value().to_string(), "a3219ecb-f0b3-4dcd-beee-19d48cd3ed1e")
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
  assert_eq(AsyncStatus::from_int(@Windows_Foundation.ASYNC_STATUS_ERROR), Some(Error))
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
