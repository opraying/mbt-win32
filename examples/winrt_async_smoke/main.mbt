///|
/// WinRT async + parameterized-interface smoke test.
///
/// On Windows 11 x64 + MSVC:
/// - RoInitialize(MTA)
/// - Windows.Data.Json: JsonObject.Parse -> GetNamedString/Number/Boolean ->
///   Stringify -> Parse round-trip (sync WinRT sanity)
/// - StorageFolder.GetFolderFromPathAsync(%TEMP%) awaited through a native
///   AsyncOperationCompletedHandler<StorageFolder> whose IID is computed at
///   runtime (pinterface SHA-1), then IStorageItem get_Path / get_Name
/// - PathIO.WriteTextAsync (IAsyncAction, handler) + PathIO.ReadTextAsync
///   (IAsyncOperation<HSTRING>) awaited once via the handler and once by
///   IAsyncInfo polling; an error path (missing file) must raise
/// - live COM / HSTRING / completion handler / handle counters all 0
///
/// On other hosts: checks the computed pinterface IIDs and counters only.

///|
fn last_component(path : String) -> String {
  let chars : Array[Char] = []
  for ch in path {
    chars.push(ch)
  }
  let mut start = 0
  for i, ch in chars {
    if ch == '\\' {
      start = i + 1
    }
  }
  let sb = StringBuilder()
  for i in start..<chars.length() {
    sb.write_char(chars[i])
  }
  sb.to_string()
}

///|
fn strip_trailing_backslash(path : String) -> String {
  let chars : Array[Char] = []
  for ch in path {
    chars.push(ch)
  }
  while chars.length() > 3 && chars[chars.length() - 1] == '\\' {
    ignore(chars.pop())
  }
  let sb = StringBuilder()
  for ch in chars {
    sb.write_char(ch)
  }
  sb.to_string()
}

///|
fn check_iids() -> Unit {
  let folder_handler = @WinRT.iid_async_operation_completed_handler(
    @WinRT.sig_storage_folder(),
  ).to_string()
  if folder_handler != "c211026e-9e63-5452-ba54-3a07d6a96874" {
    abort(
      "AsyncOperationCompletedHandler<StorageFolder> IID mismatch: \{folder_handler}",
    )
  }
  let str_op = @WinRT.iid_iasync_operation(@Win32Runtime.WINRT_SIG_STRING).to_string()
  if str_op != "3e1fe603-f897-5263-b328-0806426b8a79" {
    abort("IAsyncOperation<HSTRING> IID mismatch: \{str_op}")
  }
}

///|
fn check_no_leaks(stage : String) -> Unit {
  let com = @Win32Runtime.live_com_ptrs()
  let hstr = @Win32Runtime.live_hstrings()
  let handlers = @WinRT.live_async_handlers()
  let handles = @Win32Runtime.live_handles()
  if com != 0L || hstr != 0 || handlers != 0L || handles != 0L {
    abort(
      "\{stage}: leak live_com=\{com} live_hstr=\{hstr} live_handlers=\{handlers} live_handles=\{handles}",
    )
  }
}

///|
#cfg(platform="windows")
fn json_roundtrip() -> String raise @Win32Runtime.Win32Failure {
  let text = "{\"name\":\"mbt-windows\",\"answer\":42,\"ok\":true,\"emoji\":\"日本🚀\"}"
  let obj = @WinRT.json_object_parse(text)
  defer ignore(obj.release())
  let name = @WinRT.json_get_named_string(obj, "name")
  let emoji = @WinRT.json_get_named_string(obj, "emoji")
  let answer = @WinRT.json_get_named_number(obj, "answer")
  let ok = @WinRT.json_get_named_boolean(obj, "ok")
  if name != "mbt-windows" || emoji != "日本🚀" || answer != 42.0 || !ok {
    abort(
      "JSON field mismatch: name=\{name} emoji=\{emoji} answer=\{answer} ok=\{ok}",
    )
  }
  let s = @WinRT.json_stringify(obj)
  let obj2 = @WinRT.json_object_parse(s)
  defer ignore(obj2.release())
  let name2 = @WinRT.json_get_named_string(obj2, "name")
  let emoji2 = @WinRT.json_get_named_string(obj2, "emoji")
  if name2 != name || emoji2 != emoji {
    abort("JSON Stringify/Parse round-trip mismatch: \{s}")
  }
  name
}

///|
#cfg(platform="windows")
fn storage_roundtrip() -> String raise @Win32Runtime.Win32Failure {
  let timeout = 15000U
  let tmp = strip_trailing_backslash(@Fileapi.temp_path_string())
  if tmp == "" {
    abort("GetTempPathW failed")
  }
  // 1. IAsyncOperation<StorageFolder> via the native completion handler.
  let folder = @WinRT.storage_folder_from_path(tmp, Handler, timeout)
  let fpath = @WinRT.storage_item_path(folder)
  let fname = @WinRT.storage_item_name(folder)
  ignore(folder.release())
  if fpath.to_lower() != tmp.to_lower() {
    abort("StorageFolder.Path mismatch: expected '\{tmp}', got '\{fpath}'")
  }
  if fname.to_lower() != last_component(tmp).to_lower() {
    abort("StorageFolder.Name mismatch: path='\{fpath}' name='\{fname}'")
  }
  // 2. PathIO write (IAsyncAction) + read (IAsyncOperation<HSTRING>).
  let file = tmp + "\\mbt_winrt_async_smoke.txt"
  @Fileapi.write_file_bytes(file, b"")
  let contents = "hello WinRT async ✓ 你好 🚀"
  @WinRT.path_io_write_text(file, contents, Handler, timeout)
  let via_handler = @WinRT.path_io_read_text(file, Handler, timeout)
  let via_poll = @WinRT.path_io_read_text(file, Poll, timeout)
  match @Fileapi.delete_file(file) {
    Ok(_) => ()
    Err(e) => abort("DeleteFileW failed: \{e}")
  }
  if via_handler != contents || via_poll != contents {
    abort("PathIO text mismatch: handler='\{via_handler}' poll='\{via_poll}'")
  }
  // 3. Error path: a missing file must raise (sync or via get_ErrorCode).
  let missing = tmp + "\\mbt_winrt_async_missing_9f3c.txt"
  let err = try {
    ignore(@WinRT.path_io_read_text(missing, Handler, timeout))
    abort("ReadTextAsync on a missing file did not raise")
  } catch {
    HResultError(hr) => hr
    e => abort("unexpected error kind: \{e}")
  }
  if err >= 0 {
    abort("expected failing HRESULT, got \{err}")
  }
  "folder=\{fname} path_ok=true text_len=\{via_handler.length()} missing_hr=0x\{err.reinterpret_as_uint().to_string(radix=16)}"
}

///|
#cfg(platform="windows")
fn run_smoke() -> Unit {
  check_iids()
  @Roapi.ro_init_mta() catch {
    e => abort("ro_init_mta failed: \{e}")
  }
  let json_name = json_roundtrip() catch {
    e => abort("JSON round-trip failed: \{e}")
  }
  let storage = storage_roundtrip() catch {
    e => abort("storage async failed: \{e}")
  }
  check_no_leaks("after WinRT calls")
  @Roapi.ro_uninit()
  println(
    "winrt_async_smoke ok: completion=handler+poll json=\{json_name} \{storage} live_com=0 live_hstr=0 live_handlers=0 live_handles=0",
  )
}

///|
#cfg(not(platform="windows"))
fn run_smoke() -> Unit {
  check_iids()
  if @WinRT.STORAGE_FOLDER_CLASS != "Windows.Storage.StorageFolder" ||
    @WinRT.PATH_IO_CLASS != "Windows.Storage.PathIO" ||
    @WinRT.JSON_OBJECT_CLASS != "Windows.Data.Json.JsonObject" {
    abort("WinRT class name mismatch")
  }
  if last_component(strip_trailing_backslash("C:\\Temp\\")) != "Temp" {
    abort("path helpers broken")
  }
  ignore(@Fileapi.temp_path_string())
  if @Roapi.RO_INIT_MULTITHREADED != 1 {
    abort("RO_INIT_MULTITHREADED mismatch")
  }
  ignore(@WinRT.AsyncWaitMode::Poll.name())
  check_no_leaks("host")
  println(
    "winrt_async_smoke: run on Windows (MSVC + vcvars64); pinterface IIDs ok (handler=\{@WinRT.AsyncWaitMode::Handler.name()})",
  )
}

///|
fn main {
  run_smoke()
}
