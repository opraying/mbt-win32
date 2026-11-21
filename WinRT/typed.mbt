///|
/// Typed WinRT layer: async consumption (native completion handler +
/// polling fallback) and thin convenience wrappers over the generated
/// `Windows_Data_Json` / `Windows_Storage` / `Windows_Foundation`
/// projections.
///
/// Import direction: `WinRT` (Typed) imports the generated `Windows_*`
/// packages (Sys); generated packages import only `Win32Runtime` / `Roapi`
/// and never `WinRT`, so there is no cycle.
///
/// What stays hand-written here: the generic `IAsyncOperation\`1` /
/// `AsyncOperationCompletedHandler\`1` / `AsyncActionCompletedHandler`
/// IIDs (delegates and generic definitions have no generated wrapper; their
/// instances are derived with `@Win32Runtime.winrt_parameterized_iid`) and
/// the slots shared by *every* async interface (`put_Completed` = 6,
/// `GetResults` = 8), which `await_async` / `async_operation_get_*` use on
/// an arbitrary `IAsyncOperation<T>` / `IAsyncAction` `ComPtr`.

///|
#borrow(iid16)
extern "C" fn winrt_handler_new_ffi(iid16 : Bytes) -> UInt64 = "win32_winrt_handler_new"

///|
extern "C" fn winrt_handler_wait_ffi(
  raw : UInt64,
  timeout_ms : UInt32,
) -> Int32 = "win32_winrt_handler_wait"

///|
extern "C" fn winrt_handler_status_ffi(raw : UInt64) -> Int32 = "win32_winrt_handler_status"

///|
extern "C" fn winrt_live_handlers_ffi() -> Int64 = "win32_winrt_live_handlers"

///|
fn guid(s : String) -> @Win32Runtime.Guid {
  match @Win32Runtime.Guid::parse(s) {
    Some(g) => g
    None => abort("WinRT: malformed GUID literal " + s)
  }
}

// ---------------------------------------------------------------------------
// IIDs
// ---------------------------------------------------------------------------

///|
/// `IAsyncInfo` (generated: `@Windows_Foundation.IAsyncInfo::iid`).
pub fn iid_iasync_info() -> @Win32Runtime.Guid {
  @Windows_Foundation.IAsyncInfo::iid()
}

///|
/// `IAsyncAction` (generated: `@Windows_Foundation.IAsyncAction::iid`).
pub fn iid_iasync_action() -> @Win32Runtime.Guid {
  @Windows_Foundation.IAsyncAction::iid()
}

///|
/// `AsyncActionCompletedHandler` {a4ed5c81-76c9-40bd-8be6-b1d90fb20ae7}
/// (a delegate: no generated wrapper).
pub fn iid_async_action_completed_handler() -> @Win32Runtime.Guid {
  guid("a4ed5c81-76c9-40bd-8be6-b1d90fb20ae7")
}

///|
/// Generic `IAsyncOperation\`1` {9fc2b0bb-e446-44e2-aa61-9cab8f636af2}.
pub fn iid_iasync_operation_generic() -> @Win32Runtime.Guid {
  guid("9fc2b0bb-e446-44e2-aa61-9cab8f636af2")
}

///|
/// Generic `AsyncOperationCompletedHandler\`1`
/// {fcdcf02c-e5d8-4478-915a-4d90b74b83a5}.
pub fn iid_async_operation_completed_handler_generic() -> @Win32Runtime.Guid {
  guid("fcdcf02c-e5d8-4478-915a-4d90b74b83a5")
}

///|
/// IID of `IAsyncOperation<T>` for the WinRT signature `result_sig` of `T`
/// (e.g. `@Win32Runtime.WINRT_SIG_STRING`, `sig_storage_folder()`).
pub fn iid_iasync_operation(result_sig : String) -> @Win32Runtime.Guid {
  @Win32Runtime.winrt_parameterized_iid(iid_iasync_operation_generic(), [
    result_sig,
  ])
}

///|
/// IID of `AsyncOperationCompletedHandler<T>` for `result_sig`.
pub fn iid_async_operation_completed_handler(
  result_sig : String,
) -> @Win32Runtime.Guid {
  @Win32Runtime.winrt_parameterized_iid(
    iid_async_operation_completed_handler_generic(),
    [result_sig],
  )
}

///|
/// `Windows.Storage.IStorageFolderStatics` (generated).
pub fn iid_istorage_folder_statics() -> @Win32Runtime.Guid {
  @Windows_Storage.IStorageFolderStatics::iid()
}

///|
/// `Windows.Storage.IStorageFolder` (default interface of `StorageFolder`).
pub fn iid_istorage_folder() -> @Win32Runtime.Guid {
  @Windows_Storage.IStorageFolder::iid()
}

///|
/// `Windows.Storage.IStorageItem` (generated).
pub fn iid_istorage_item() -> @Win32Runtime.Guid {
  @Windows_Storage.IStorageItem::iid()
}

///|
/// `Windows.Storage.IPathIOStatics` (generated).
pub fn iid_ipath_io_statics() -> @Win32Runtime.Guid {
  @Windows_Storage.IPathIOStatics::iid()
}

///|
/// `Windows.Data.Json.IJsonObjectStatics` (generated).
pub fn iid_ijson_object_statics() -> @Win32Runtime.Guid {
  @Windows_Data_Json.IJsonObjectStatics::iid()
}

///|
/// `Windows.Data.Json.IJsonObject` (generated).
pub fn iid_ijson_object() -> @Win32Runtime.Guid {
  @Windows_Data_Json.IJsonObject::iid()
}

///|
/// `Windows.Data.Json.IJsonValue` (generated).
pub fn iid_ijson_value() -> @Win32Runtime.Guid {
  @Windows_Data_Json.IJsonValue::iid()
}

///|
/// Runtime class name `Windows.Storage.StorageFolder`.
pub const STORAGE_FOLDER_CLASS : String = "Windows.Storage.StorageFolder"

///|
/// Runtime class name `Windows.Storage.PathIO`.
pub const PATH_IO_CLASS : String = "Windows.Storage.PathIO"

///|
/// Runtime class name `Windows.Data.Json.JsonObject`.
pub const JSON_OBJECT_CLASS : String = "Windows.Data.Json.JsonObject"

///|
/// WinRT signature of the `StorageFolder` runtime class (for
/// `IAsyncOperation<StorageFolder>` IIDs); `@Windows_Storage.STORAGE_FOLDER_SIG`.
pub fn sig_storage_folder() -> String {
  @Windows_Storage.STORAGE_FOLDER_SIG
}

// ---------------------------------------------------------------------------
// Async
// ---------------------------------------------------------------------------

///|
/// `Windows.Foundation.AsyncStatus` (alias of `@Win32Runtime.AsyncStatus`, the
/// status type of `@Win32Runtime.AsyncOperation`).
pub type AsyncStatus = @Win32Runtime.AsyncStatus

///|
/// How `await_async` observed completion.
#derive(Eq, Debug)
pub(all) enum AsyncWaitMode {
  /// Native completion delegate signalled a kernel event.
  Handler
  /// `IAsyncInfo::get_Status` polling with GIL-releasing sleeps.
  Poll
}

///|
pub extend AsyncWaitMode with Eq::{equal, not_equal}

///|
pub extend AsyncWaitMode with @debug.Debug::{to_repr}

///|
/// The variant name (for diagnostics).
pub fn AsyncWaitMode::name(self : AsyncWaitMode) -> String {
  match self {
    Handler => "handler"
    Poll => "poll"
  }
}

///|
/// Wait for a typed async operation with `mode` (`Handler` →
/// `AsyncOperation::wait`, `Poll` → `AsyncOperation::wait_poll`).
pub fn[T] async_wait_with(
  op : @Win32Runtime.AsyncOperation[T],
  mode : AsyncWaitMode,
  timeout_ms : UInt32,
) -> T raise @Win32Runtime.Win32Failure {
  match mode {
    Handler => op.wait(timeout_ms~)
    Poll => op.wait_poll(timeout_ms~)
  }
}

///|
/// `HRESULT_FROM_WIN32(ERROR_TIMEOUT)`, raised when an await times out.
pub const E_ASYNC_TIMEOUT : Int32 = 0x800705B4

///|
/// `HRESULT_FROM_WIN32(ERROR_CANCELLED)`, raised for a canceled operation.
pub const E_ASYNC_CANCELED : Int32 = 0x800704C7

///|
const E_POINTER : Int32 = 0x80004003

///|
const E_FAIL : Int32 = 0x80004005

///|
/// Slot shared by every `IAsyncOperation<T>` / `IAsyncAction` /
/// `*WithProgress` interface: `put_Completed`.
const SLOT_ASYNC_PUT_COMPLETED : Int32 = 6

///|
/// Slot shared by every `IAsyncOperation<T>` / `IAsyncAction`:
/// `GetResults`.
const SLOT_ASYNC_GET_RESULTS : Int32 = 8

///|
fn out_u64(out8 : FixedArray[Byte]) -> UInt64 {
  @Win32Runtime.read_u64_le(Bytes::from_array(out8), 0)
}

///|
fn adopt(raw : UInt64) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  match @Win32Runtime.ComPtr::from_raw(raw) {
    Some(p) => p
    None => @Win32Runtime.raise_hresult(E_POINTER)
  }
}

///|
/// QI `op` for the generated `IAsyncInfo` wrapper (caller releases).
fn async_info(
  op : @Win32Runtime.ComPtr,
) -> @Windows_Foundation.IAsyncInfo raise @Win32Runtime.Win32Failure {
  @Windows_Foundation.IAsyncInfo::query(op)
}

///|
/// `IAsyncInfo::get_Status` of any async object (`IAsyncOperation<T>`,
/// `IAsyncAction`, ...).
pub fn async_status(
  op : @Win32Runtime.ComPtr,
) -> AsyncStatus raise @Win32Runtime.Win32Failure {
  let info = async_info(op)
  defer info.release()
  info_status(info)
}

///|
fn info_status(
  info : @Windows_Foundation.IAsyncInfo,
) -> AsyncStatus raise @Win32Runtime.Win32Failure {
  match AsyncStatus::from_int(info.status().to_int()) {
    Some(s) => s
    None => @Win32Runtime.raise_hresult(E_FAIL)
  }
}

///|
/// `IAsyncInfo::Cancel` (best effort; the operation may still complete).
pub fn async_cancel(
  op : @Win32Runtime.ComPtr,
) -> Unit raise @Win32Runtime.Win32Failure {
  let info = async_info(op)
  defer info.release()
  info.cancel()
}

///|
/// Map a terminal status to Unit / a raised `HResultError`.
fn finish(
  info : @Windows_Foundation.IAsyncInfo,
  status : AsyncStatus,
) -> Unit raise @Win32Runtime.Win32Failure {
  match status {
    Completed => ()
    Canceled => @Win32Runtime.raise_hresult(E_ASYNC_CANCELED)
    Error => {
      let code = info.error_code()
      @Win32Runtime.raise_hresult(if code < 0 { code } else { E_FAIL })
    }
    Started => @Win32Runtime.raise_hresult(E_FAIL)
  }
}

///|
fn timed_out(
  info : @Windows_Foundation.IAsyncInfo,
) -> Unit raise @Win32Runtime.Win32Failure {
  info.cancel() catch {
    _ => () // best effort
  }
  @Win32Runtime.raise_hresult(E_ASYNC_TIMEOUT)
}

///|
/// Wait for an async object by polling `IAsyncInfo::get_Status`, sleeping with
/// the GIL released (1 ms doubling up to 16 ms). Raises `HResultError` with
/// `IAsyncInfo::get_ErrorCode` on `Error`, `E_ASYNC_CANCELED` on
/// `Canceled`, and cancels + raises `E_ASYNC_TIMEOUT` after ~`timeout_ms`.
/// Call the interface's `GetResults` afterwards (`async_operation_*`).
fn await_async_poll_impl(
  op : @Win32Runtime.ComPtr,
  timeout_ms : UInt32,
) -> Unit raise @Win32Runtime.Win32Failure {
  let info = async_info(op)
  defer info.release()
  let mut waited = 0U
  let mut step = 1U
  while true {
    let st = info_status(info)
    if st != Started {
      finish(info, st)
      return
    }
    if waited >= timeout_ms {
      timed_out(info)
      return
    }
    @Synchapi.sleep_ms(step)
    waited = waited + step
    if step < 16U {
      step = step * 2U
    }
  }
}

///|
/// Wait for an async object via a native completion delegate: registers a C
/// handler implementing `handler_iid` with `put_Completed` (slot 6 of
/// `IAsyncOperation<T>` / `IAsyncAction` only: `*WithProgress` interfaces have
/// `put_Completed` at slot 8) and blocks on
/// its event with the GIL released. `handler_iid` is
/// `iid_async_operation_completed_handler(sig)` for `IAsyncOperation<T>`,
/// `iid_async_action_completed_handler()` for `IAsyncAction`, or a
/// generated `*_completed_handler_iid()`.
/// Errors/cancel/timeout raise exactly like `await_async_poll`. The handler
/// stays referenced by the operation until the operation is released.
fn await_async_impl(
  op : @Win32Runtime.ComPtr,
  handler_iid : @Win32Runtime.Guid,
  timeout_ms : UInt32,
) -> Unit raise @Win32Runtime.Win32Failure {
  let info = async_info(op)
  defer info.release()
  let iid_bytes = handler_iid.to_bytes()
  let raw = winrt_handler_new_ffi(iid_bytes)
  if raw == 0UL {
    @Win32Runtime.raise_win32_error(@Win32Runtime.get_last_error())
  }
  let handler = adopt(raw)
  defer ignore(handler.release())
  @Win32Runtime.check_hresult(op.call1(SLOT_ASYNC_PUT_COMPLETED, handler.raw()))
  let r = winrt_handler_wait_ffi(handler.raw(), timeout_ms)
  if r == -2 {
    @Win32Runtime.raise_win32_error(@Win32Runtime.get_last_error())
  }
  if r == -1 {
    timed_out(info)
    return
  }
  ignore(winrt_handler_status_ffi(handler.raw()))
  // get_Status is authoritative once the delegate has fired.
  finish(info, info_status(info))
}

///|
/// Wait for a raw async `op` by polling `IAsyncInfo::get_Status` (see
/// `AsyncOperation::wait_poll` for the typed form).
#deprecated("use the `@Win32Runtime.AsyncOperation` returned by the generated method (`wait` / `on_completed`)")
pub fn await_async_poll(
  op : @Win32Runtime.ComPtr,
  timeout_ms : UInt32,
) -> Unit raise @Win32Runtime.Win32Failure {
  await_async_poll_impl(op, timeout_ms)
}

///|
/// Wait for a raw `IAsyncOperation<T>` / `IAsyncAction` `op` via a native
/// completion handler implementing `handler_iid` (see `AsyncOperation::wait`).
#deprecated("use the `@Win32Runtime.AsyncOperation` returned by the generated method (`wait` / `on_completed`)")
pub fn await_async(
  op : @Win32Runtime.ComPtr,
  handler_iid : @Win32Runtime.Guid,
  timeout_ms : UInt32,
) -> Unit raise @Win32Runtime.Win32Failure {
  await_async_impl(op, handler_iid, timeout_ms)
}

///|
/// Wait using `mode`: `Handler` -> `await_async(op, handler_iid, ...)`,
/// `Poll` -> `await_async_poll`.
#deprecated("use the `@Win32Runtime.AsyncOperation` returned by the generated method (`wait` / `on_completed`)")
pub fn await_async_with(
  op : @Win32Runtime.ComPtr,
  mode : AsyncWaitMode,
  handler_iid : @Win32Runtime.Guid,
  timeout_ms : UInt32,
) -> Unit raise @Win32Runtime.Win32Failure {
  match mode {
    Handler => await_async_impl(op, handler_iid, timeout_ms)
    Poll => await_async_poll_impl(op, timeout_ms)
  }
}

///|
/// `IAsyncOperation<T>::GetResults` (slot 8) for an interface-typed `T`.
#deprecated("use the `@Win32Runtime.AsyncOperation` returned by the generated method (`wait` / `on_completed`)")
pub fn async_operation_get_object(
  op : @Win32Runtime.ComPtr,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  let out8 = FixedArray::make(8, b'\x00')
  @Win32Runtime.check_hresult(
    op.call1(SLOT_ASYNC_GET_RESULTS, @Win32Runtime.fixed_bytes_ptr(out8)),
  )
  adopt(out_u64(out8))
}

///|
/// `IAsyncOperation<HSTRING>::GetResults` (slot 8).
#deprecated("use the `@Win32Runtime.AsyncOperation` returned by the generated method (`wait` / `on_completed`)")
pub fn async_operation_get_string(
  op : @Win32Runtime.ComPtr,
) -> String raise @Win32Runtime.Win32Failure {
  let out8 = FixedArray::make(8, b'\x00')
  @Win32Runtime.check_hresult(
    op.call1(SLOT_ASYNC_GET_RESULTS, @Win32Runtime.fixed_bytes_ptr(out8)),
  )
  let h = @Win32Runtime.HString::from_raw(out_u64(out8))
  defer h.delete()
  h.to_string()
}

///|
/// `IAsyncAction::GetResults` (generated `@Windows_Foundation.IAsyncAction`).
#deprecated("use the `@Win32Runtime.AsyncOperation` returned by the generated method (`wait` / `on_completed`)")
pub fn async_action_get_results(
  op : @Win32Runtime.ComPtr,
) -> Unit raise @Win32Runtime.Win32Failure {
  let action = @Windows_Foundation.IAsyncAction::query(op)
  defer action.release()
  action.get_results()
}

///|
/// Number of live native completion handlers (leak checks; drops to 0 once
/// every awaited operation has been released).
pub fn live_async_handlers() -> Int64 {
  winrt_live_handlers_ffi()
}

// ---------------------------------------------------------------------------
// Windows.Data.Json (generated: @Windows_Data_Json)
// ---------------------------------------------------------------------------

///|
/// `JsonObject.Parse(text)` -> owned `IJsonObject`.
pub fn json_object_parse(
  text : String,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  let statics = @Windows_Data_Json.json_object_statics()
  defer statics.release()
  statics.parse(text).as_com()
}

///|
/// `IJsonObject::GetNamedString(name)`; `obj` is any pointer to a
/// `JsonObject` (borrowed).
pub fn json_get_named_string(
  obj : @Win32Runtime.ComPtr,
  name : String,
) -> String raise @Win32Runtime.Win32Failure {
  let o = @Windows_Data_Json.IJsonObject::query(obj)
  defer o.release()
  o.get_named_string(name)
}

///|
/// `IJsonObject::GetNamedNumber(name)`.
pub fn json_get_named_number(
  obj : @Win32Runtime.ComPtr,
  name : String,
) -> Double raise @Win32Runtime.Win32Failure {
  let o = @Windows_Data_Json.IJsonObject::query(obj)
  defer o.release()
  o.get_named_number(name)
}

///|
/// `IJsonObject::GetNamedBoolean(name)`.
pub fn json_get_named_boolean(
  obj : @Win32Runtime.ComPtr,
  name : String,
) -> Bool raise @Win32Runtime.Win32Failure {
  let o = @Windows_Data_Json.IJsonObject::query(obj)
  defer o.release()
  o.get_named_boolean(name)
}

///|
/// `IJsonValue::Stringify` of any Json value (`JsonObject`, ...).
pub fn json_stringify(
  value : @Win32Runtime.ComPtr,
) -> String raise @Win32Runtime.Win32Failure {
  let v = @Windows_Data_Json.IJsonValue::query(value)
  defer v.release()
  v.stringify()
}

// ---------------------------------------------------------------------------
// Windows.Storage (generated: @Windows_Storage)
// ---------------------------------------------------------------------------

///|
/// `StorageFolder.GetFolderFromPathAsync(path)` (not yet awaited).
pub fn storage_folder_get_from_path_async(
  path : String,
) -> @Win32Runtime.AsyncOperation[@Windows_Storage.IStorageFolder] raise @Win32Runtime.Win32Failure {
  let statics = @Windows_Storage.storage_folder_statics()
  defer statics.release()
  statics.get_folder_from_path_async(path)
}

///|
/// Await `GetFolderFromPathAsync(path)` and return its `IStorageFolder`.
pub fn storage_folder_from_path(
  path : String,
  mode : AsyncWaitMode,
  timeout_ms : UInt32,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  let op = storage_folder_get_from_path_async(path)
  defer op.release()
  async_wait_with(op, mode, timeout_ms).as_com()
}

///|
/// `IStorageItem::get_Name` of a storage file/folder.
pub fn storage_item_name(
  item : @Win32Runtime.ComPtr,
) -> String raise @Win32Runtime.Win32Failure {
  let si = @Windows_Storage.IStorageItem::query(item)
  defer si.release()
  si.name()
}

///|
/// `IStorageItem::get_Path` of a storage file/folder.
pub fn storage_item_path(
  item : @Win32Runtime.ComPtr,
) -> String raise @Win32Runtime.Win32Failure {
  let si = @Windows_Storage.IStorageItem::query(item)
  defer si.release()
  si.path()
}

///|
/// `PathIO.ReadTextAsync(path)` (not yet awaited).
pub fn path_io_read_text_async(
  path : String,
) -> @Win32Runtime.AsyncOperation[String] raise @Win32Runtime.Win32Failure {
  let statics = @Windows_Storage.path_io_statics()
  defer statics.release()
  statics.read_text_async(path)
}

///|
/// `PathIO.WriteTextAsync(path, contents)` (not yet awaited).
pub fn path_io_write_text_async(
  path : String,
  contents : String,
) -> @Win32Runtime.AsyncOperation[Unit] raise @Win32Runtime.Win32Failure {
  let statics = @Windows_Storage.path_io_statics()
  defer statics.release()
  statics.write_text_async(path, contents)
}

///|
/// Await `PathIO.ReadTextAsync(path)` (UTF-8 file) and return its text.
pub fn path_io_read_text(
  path : String,
  mode : AsyncWaitMode,
  timeout_ms : UInt32,
) -> String raise @Win32Runtime.Win32Failure {
  let op = path_io_read_text_async(path)
  defer op.release()
  async_wait_with(op, mode, timeout_ms)
}

///|
/// Await `PathIO.WriteTextAsync(path, contents)` (file must already exist).
pub fn path_io_write_text(
  path : String,
  contents : String,
  mode : AsyncWaitMode,
  timeout_ms : UInt32,
) -> Unit raise @Win32Runtime.Win32Failure {
  let op = path_io_write_text_async(path, contents)
  defer op.release()
  async_wait_with(op, mode, timeout_ms)
}