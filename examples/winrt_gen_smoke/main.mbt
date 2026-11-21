///|
/// WinRT projection smoke test: only generated bindings
/// (`Windows_Foundation`, `Windows_Data_Json`, `Windows_Storage`, produced by
/// Win32Tools from Windows.winmd) plus `@WinRT.await_async` for completion.
///
/// On Windows 11 x64 + MSVC:
/// - Uri factory: CreateUri -> host / port / scheme / path / query, IStringable
/// - JSON: JsonObject.Parse -> typed getters, nested IJsonArray, IJsonValue
///   Stringify round-trip, JsonValue statics (Double arg via callf), new
///   JsonObject + SetNamedValue
/// - PropertyValue statics -> IPropertyValue (Int32 / Double / String), Guid
///   by value (pointer to copy) + 16-byte retval, Point (8-byte struct in a
///   register) / Rect (16-byte struct by pointer), Int32 / String / UInt8
///   pass- and receive-arrays (CoTaskMemFree), Point array
/// - generated generic wrappers: IVector<IJsonValue> (JsonArray, GetMany
///   fill-array), IVector<String> (QueryOptions.FileTypeFilter: Append / GetAt /
///   IndexOf / GetMany / ReplaceAll), IAsyncOperation<StorageFolder>
///   (GetFolderFromPathAsync -> GetResults)
/// - StorageFolder.GetFolderFromPathAsync(%TEMP%) awaited through the generated
///   completion-handler IID; IAsyncInfo status; IStorageItem name / path
/// - PathIO WriteTextAsync / ReadTextAsync round-trip
/// - live COM / HSTRING / completion-handler / handle counters all 0
///
/// On other hosts: checks the generated (pinterface) IIDs and constants.

///|
fn check_iids() -> Unit {
  let folder_handler = @Windows_Storage.IStorageFolderStatics::get_folder_from_path_async_completed_handler_iid().to_string()
  if folder_handler != "c211026e-9e63-5452-ba54-3a07d6a96874" {
    abort(
      "AsyncOperationCompletedHandler<StorageFolder> IID: \{folder_handler}",
    )
  }
  let typed_handler = @Windows_Storage.IAsyncOperation_StorageFolder::completed_handler_iid().to_string()
  if typed_handler != folder_handler {
    abort("IAsyncOperation_StorageFolder handler IID: \{typed_handler}")
  }
  let generic_checks = [
    (
      @Windows_Storage.IAsyncOperation_StorageFolder::iid(),
      "6be9e7d7-e83a-5cbc-802c-1768960b52c3",
    ),
    (
      @Windows_Storage.IVector_String::iid(),
      "98b9acc1-4b56-532e-ac73-03d5291cca90",
    ),
  ]
  for c in generic_checks {
    let (g, want) = c
    if g.to_string() != want {
      abort("generic IID mismatch: \{g.to_string()} != \{want}")
    }
  }
  if @Windows_Data_Json.IVector_IJsonValue::iid() ==
    @Windows_Storage.IVector_String::iid() {
    abort("IVector<IJsonValue> IID collides with IVector<String>")
  }
  let read_op = @Windows_Storage.IPathIOStatics::read_text_async_result_iid().to_string()
  if read_op != "3e1fe603-f897-5263-b328-0806426b8a79" {
    abort("IAsyncOperation<HSTRING> IID: \{read_op}")
  }
  let checks = [
    (
      @Windows_Data_Json.IJsonValue::iid(),
      "a3219ecb-f0b3-4dcd-beee-19d48cd3ed1e",
    ),
    (
      @Windows_Data_Json.IJsonObject::iid(),
      "064e24dd-29c2-4f83-9ac1-9ee11578beb3",
    ),
    (
      @Windows_Storage.IStorageItem::iid(),
      "4207a996-ca2f-42f7-bde8-8b10457a7f30",
    ),
    (
      @Windows_Foundation.IAsyncInfo::iid(),
      "00000036-0000-0000-c000-000000000046",
    ),
    (
      @Windows_Foundation.IUriRuntimeClass::iid(),
      "9e365e57-48b2-4160-956f-c7385120bbfc",
    ),
  ]
  for c in checks {
    let (g, want) = c
    if g.to_string() != want {
      abort("IID mismatch: \{g.to_string()} != \{want}")
    }
  }
  if @Windows_Storage.STORAGE_FOLDER_CLASS != "Windows.Storage.StorageFolder" ||
    @Windows_Data_Json.JSON_VALUE_TYPE_OBJECT != 5 ||
    @Windows_Foundation.ASYNC_STATUS_COMPLETED != 1 ||
    @Windows_Foundation.PROPERTY_TYPE_INT32 != 4 {
    abort("generated constant mismatch")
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
fn strip_trailing_backslash(path : String) -> String {
  let chars : Array[Char] = []
  for ch in path {
    chars.push(ch)
  }
  while chars.length() > 3 && chars[chars.length() - 1] == '\\' {
    ignore(chars.pop())
  }
  String::from_array(chars)
}

///|
#cfg(platform="windows")
fn uri_check() -> String raise @Win32Runtime.Win32Failure {
  let factory = @Windows_Foundation.uri_runtime_class_factory()
  let uri = factory.create_uri(
    "https://user@example.com:8443/a/b.txt?x=1&y=2#frag",
  )
  factory.release()
  defer uri.release()
  let host = uri.host()
  let port = uri.port()
  let scheme = uri.scheme_name()
  let path = uri.path()
  let query = uri.query_()
  let fragment = uri.fragment()
  if host != "example.com" ||
    port != 8443 ||
    scheme != "https" ||
    path != "/a/b.txt" ||
    query != "?x=1&y=2" ||
    fragment != "#frag" {
    abort(
      "Uri mismatch: host=\{host} port=\{port} scheme=\{scheme} path=\{path} query=\{query} fragment=\{fragment}",
    )
  }
  let s = @Windows_Foundation.IStringable::query(uri.as_com())
  let text = s.to_string()
  s.release()
  if !text.has_prefix("https://") {
    abort("IStringable::ToString: \{text}")
  }
  "\{scheme}://\{host}:\{port}"
}

///|
#cfg(platform="windows")
fn json_check() -> String raise @Win32Runtime.Win32Failure {
  let statics = @Windows_Data_Json.json_object_statics()
  let obj = statics.parse(
    "{\"name\":\"mbt-win32\",\"n\":42,\"ok\":true,\"arr\":[1.5,\"two\",false],\"u\":\"日本🚀\"}",
  )
  defer obj.release()
  if obj.get_named_string("name") != "mbt-win32" ||
    obj.get_named_number("n") != 42.0 ||
    !obj.get_named_boolean("ok") ||
    obj.get_named_string("u") != "日本🚀" {
    abort("JsonObject getters mismatch")
  }
  // Nested array (IJsonArray).
  let arr = obj.get_named_array("arr")
  let a0 = arr.get_number_at(0)
  let a1 = arr.get_string_at(1)
  let a2 = arr.get_boolean_at(2)
  let arr_value = @Windows_Data_Json.IJsonValue::query(arr.as_com())
  let arr_text = arr_value.stringify()
  let arr_kind = arr_value.value_type()
  arr_value.release()
  arr.release()
  if a0 != 1.5 ||
    a1 != "two" ||
    a2 ||
    arr_kind != @Windows_Data_Json.JSON_VALUE_TYPE_ARRAY {
    abort("JsonArray mismatch: \{a0} \{a1} \{a2} kind=\{arr_kind}")
  }
  // JsonArray.Parse.
  let arr_statics = @Windows_Data_Json.json_array_statics()
  let arr2 = arr_statics.parse(arr_text)
  arr_statics.release()
  let back = arr2.get_string_at(1)
  arr2.release()
  if back != "two" {
    abort("JsonArray.Parse round-trip: \{arr_text}")
  }
  // Generated generic wrapper: JsonArray as IVector<IJsonValue>.
  let arr3 = arr_statics_parse_again(arr_text)
  let vec = @Windows_Data_Json.IVector_IJsonValue::query(arr3.as_com())
  arr3.release()
  let vsize = vec.size()
  let first = vec.get_at(0)
  let first_text = first.stringify()
  first.release()
  let items : Array[@Windows_Data_Json.IJsonValue?] = [None, None, None, None]
  let got = vec.get_many(1, items)
  let second = match items[0] {
    Some(v) => {
      let s = v.get_string()
      v.release()
      s
    }
    None => abort("IVector<IJsonValue>::GetMany: item 0 missing")
  }
  match items[1] {
    Some(v) => v.release()
    None => abort("IVector<IJsonValue>::GetMany: item 1 missing")
  }
  if items[2] is Some(_) || items[3] is Some(_) {
    abort("IVector<IJsonValue>::GetMany filled past the end")
  }
  vec.release()
  if vsize != 3U || first_text != "1.5" || got != 2U || second != "two" {
    abort(
      "IVector<IJsonValue> mismatch: size=\{vsize} first=\{first_text} got=\{got} second=\{second}",
    )
  }
  // Stringify -> Parse round-trip of the object.
  let value = @Windows_Data_Json.IJsonValue::query(obj.as_com())
  let text = value.stringify()
  let kind = value.value_type()
  value.release()
  if kind != @Windows_Data_Json.JSON_VALUE_TYPE_OBJECT {
    abort("IJsonValue::ValueType = \{kind}")
  }
  let obj2 = statics.parse(text)
  statics.release()
  let name2 = obj2.get_named_string("name")
  obj2.release()
  if name2 != "mbt-win32" {
    abort("Stringify/Parse round-trip: \{text}")
  }
  // Build a new object from JsonValue statics (Double arg goes through callf).
  let values = @Windows_Data_Json.json_value_statics()
  let num = values.create_number_value(2.25)
  let str = values.create_string_value("hi")
  values.release()
  let built = @Windows_Data_Json.json_object_new()
  built.set_named_value("x", num)
  built.set_named_value("s", str)
  num.release()
  str.release()
  let x = built.get_named_number("x")
  let sv = built.get_named_string("s")
  built.release()
  if x != 2.25 || sv != "hi" {
    abort("JsonValue statics / SetNamedValue mismatch: x=\{x} s=\{sv}")
  }
  "fields=4 array=\{arr_text} ivector=\{vsize}"
}

///|
#cfg(platform="windows")
fn arr_statics_parse_again(
  text : String,
) -> @Windows_Data_Json.IJsonArray raise @Win32Runtime.Win32Failure {
  let s = @Windows_Data_Json.json_array_statics()
  defer s.release()
  s.parse(text)
}

///|
#cfg(platform="windows")
fn property_value_check() -> Unit raise @Win32Runtime.Win32Failure {
  let statics = @Windows_Foundation.property_value_statics()
  defer statics.release()
  let p32 = @Windows_Foundation.IPropertyValue::from_com(
    statics.create_int32(-7),
  )
  let t32 = p32.type_()
  let v32 = p32.get_int32()
  p32.release()
  let pd = @Windows_Foundation.IPropertyValue::from_com(
    statics.create_double(3.5),
  )
  let vd = pd.get_double()
  pd.release()
  // `query` takes a new reference; the inspectable itself is released too.
  let boxed = statics.create_string("pv")
  let ps = @Windows_Foundation.IPropertyValue::query(boxed)
  ignore(boxed.release())
  let vs = ps.get_string()
  ps.release()
  if t32 != @Windows_Foundation.PROPERTY_TYPE_INT32 ||
    v32 != -7 ||
    vd != 3.5 ||
    vs != "pv" {
    abort("PropertyValue mismatch: type=\{t32} i32=\{v32} f64=\{vd} str=\{vs}")
  }
}

///|
/// Box a value through `create`, QI the result for IPropertyValue and run `get`.
#cfg(platform="windows")
fn[T] pv_round_trip(
  boxed : @Win32Runtime.ComPtr,
  get : (@Windows_Foundation.IPropertyValue) -> T raise @Win32Runtime.Win32Failure,
) -> (Int, T) raise @Win32Runtime.Win32Failure {
  let pv = @Windows_Foundation.IPropertyValue::query(boxed)
  ignore(boxed.release())
  defer pv.release()
  (pv.type_(), get(pv))
}

///|
/// Guid / struct / array parameters and results (generated ABI lowering).
#cfg(platform="windows")
fn property_value_abi_check() -> String raise @Win32Runtime.Win32Failure {
  let statics = @Windows_Foundation.property_value_statics()
  defer statics.release()
  // Guid by value (pointer to a copy) -> GetGuid (16-byte retval buffer).
  let guid = match
    @Win32Runtime.Guid::parse("01234567-89ab-cdef-0123-456789abcdef") {
    Some(g) => g
    None => abort("Guid::parse")
  }
  let (gt, gv) = pv_round_trip(statics.create_guid(guid), pv => pv.get_guid())
  if gt != @Windows_Foundation.PROPERTY_TYPE_GUID || gv != guid {
    abort("PropertyValue Guid: type=\{gt} value=\{gv.to_string()}")
  }
  // Point: 8-byte struct in an integer register; Rect: 16 bytes by pointer.
  let pt : @Windows_Foundation.Point = { x: 1.5, y: -2.25 }
  let (ptt, ptv) = pv_round_trip(statics.create_point(pt), pv => pv.get_point())
  let rc : @Windows_Foundation.Rect = { x: 1.0, y: 2.0, width: 30.5, height: 40.25 }
  let (_, rcv) = pv_round_trip(statics.create_rect(rc), pv => pv.get_rect())
  let sz : @Windows_Foundation.Size = { width: 640.0, height: 480.0 }
  let (_, szv) = pv_round_trip(statics.create_size(sz), pv => pv.get_size())
  if ptt != @Windows_Foundation.PROPERTY_TYPE_POINT ||
    ptv != pt ||
    rcv != rc ||
    szv != sz {
    abort(
      "PropertyValue struct mismatch: point=(\{ptv.x}, \{ptv.y}) rect=(\{rcv.x}, \{rcv.y}, \{rcv.width}, \{rcv.height}) size=(\{szv.width}, \{szv.height})",
    )
  }
  // DateTime (single-field struct -> Int64).
  let (_, dt) = pv_round_trip(
    statics.create_date_time(133000000000000000L),
    pv => pv.get_date_time(),
  )
  if dt != 133000000000000000L {
    abort("PropertyValue DateTime: \{dt}")
  }
  // Pass-array Int32 -> receive-array (CoTaskMemFree'd).
  let ints = [7, -1, 2147483647, 0]
  let (it, iv) = pv_round_trip(statics.create_int32_array(ints), pv => pv.get_int32_array())
  if it != @Windows_Foundation.PROPERTY_TYPE_INT32_ARRAY || iv != ints {
    abort(
      "PropertyValue Int32Array: type=\{it} value=\{iv.map(x => x.to_string()).join(",")}",
    )
  }
  // HSTRING arrays (each element created / adopted + deleted).
  let strs = ["alpha", "", "日本🚀"]
  let (_, sv) = pv_round_trip(statics.create_string_array(strs), pv => pv.get_string_array())
  if sv != strs {
    abort("PropertyValue StringArray: \{sv.join(",")}")
  }
  // UInt8 array as Bytes; Point array (struct elements).
  let raw = b"\x00\x01\xfe\xff"
  let (_, bv) = pv_round_trip(statics.create_u_int8_array(raw), pv => pv.get_u_int8_array())
  let pts : Array[@Windows_Foundation.Point] = [pt, { x: 0.0, y: 9.0 }]
  let (_, pv2) = pv_round_trip(statics.create_point_array(pts), pv => pv.get_point_array())
  if bv != raw || pv2.length() != 2 || pv2[0] != pt || pv2[1] != pts[1] {
    abort("PropertyValue UInt8Array / PointArray mismatch")
  }
  // Interface pass-array / receive-array (Array[ComPtr?]).
  let a = statics.create_int32(1)
  let b = statics.create_string("b")
  let (_, objs) = pv_round_trip(
    statics.create_inspectable_array([a, b]),
    pv => pv.get_inspectable_array(),
  )
  ignore(a.release())
  ignore(b.release())
  let n_objs = objs.length()
  for o in objs {
    match o {
      Some(p) => ignore(p.release())
      None => abort("PropertyValue InspectableArray: null element")
    }
  }
  if n_objs != 2 {
    abort("PropertyValue InspectableArray: \{n_objs} elements")
  }
  "guid+point+rect+size+datetime+int32[\{iv.length()}]+string[\{sv.length()}]+bytes[\{bv.length()}]+objects[\{n_objs}]"
}

///|
/// IVector<String> generated wrapper (QueryOptions.FileTypeFilter).
#cfg(platform="windows")
fn ivector_string_check() -> String raise @Win32Runtime.Win32Failure {
  let opts = @Windows_Storage.query_options_new()
  let filter = match opts.file_type_filter() {
    Some(f) => f
    None => abort("QueryOptions.FileTypeFilter returned null")
  }
  opts.release()
  defer filter.release()
  filter.append(".txt")
  filter.append(".md")
  filter.insert_at(0, ".log")
  let size = filter.size()
  let at1 = filter.get_at(1)
  let idx = filter.index_of(".md")
  let missing = filter.index_of(".exe")
  let items = ["", "", "", "", ""]
  let got = filter.get_many(0, items)
  filter.replace_all([".a", ".b"])
  let size2 = filter.size()
  let last = filter.get_at(1)
  filter.remove_at_end()
  filter.clear()
  let size3 = filter.size()
  if size != 3U ||
    at1 != ".txt" ||
    idx != Some(2U) ||
    missing is Some(_) ||
    got != 3U ||
    items != [".log", ".txt", ".md", "", ""] ||
    size2 != 2U ||
    last != ".b" ||
    size3 != 0U {
    abort(
      "IVector<String> mismatch: size=\{size} at1=\{at1} idx=\{idx.map(i => i.to_string()).unwrap_or("none")} got=\{got} items=\{items.join(",")} size2=\{size2} last=\{last} size3=\{size3}",
    )
  }
  "ivector_string=\{got}"
}

///|
#cfg(platform="windows")
fn storage_check() -> String raise @Win32Runtime.Win32Failure {
  let timeout = 15000U
  let tmp = strip_trailing_backslash(@Fileapi.temp_path_string())
  if tmp == "" {
    abort("GetTempPathW failed")
  }
  let statics = @Windows_Storage.storage_folder_statics()
  // IAsyncOperation<StorageFolder>: generated wrapper (typed GetResults).
  let op = statics.get_folder_from_path_async(tmp)
  statics.release()
  @WinRT.await_async(
    op.as_com(),
    @Windows_Storage.IAsyncOperation_StorageFolder::completed_handler_iid(),
    timeout,
  )
  let info = @Windows_Foundation.IAsyncInfo::query(op.as_com())
  let status = info.status()
  info.release()
  let folder = op.get_results()
  op.release()
  if status != @Windows_Foundation.ASYNC_STATUS_COMPLETED {
    abort("IAsyncInfo::Status = \{status}")
  }
  let item = @Windows_Storage.IStorageItem::query(folder.as_com())
  folder.release()
  let name = item.name()
  let path = item.path()
  let is_folder = item.is_of_type(@Windows_Storage.STORAGE_ITEM_TYPES_FOLDER)
  item.release()
  if path.to_lower() != tmp.to_lower() || !is_folder {
    abort(
      "StorageFolder mismatch: path='\{path}' expected '\{tmp}' folder=\{is_folder}",
    )
  }
  // PathIO write (IAsyncAction) + read (IAsyncOperation<HSTRING>).
  let file = tmp + "\\mbt_winrt_gen_smoke.txt"
  @Fileapi.write_file_bytes(file, b"")
  let contents = "generated WinRT ✓ 你好 🚀"
  let pio = @Windows_Storage.path_io_statics()
  let wop = pio.write_text_async(file, contents)
  @WinRT.await_async(
    wop,
    @Windows_Storage.IPathIOStatics::write_text_async_completed_handler_iid(),
    timeout,
  )
  @WinRT.async_action_get_results(wop)
  ignore(wop.release())
  let rop = pio.read_text_async(file)
  pio.release()
  @WinRT.await_async(
    rop,
    @Windows_Storage.IPathIOStatics::read_text_async_completed_handler_iid(),
    timeout,
  )
  let read = @WinRT.async_operation_get_string(rop)
  ignore(rop.release())
  match @Fileapi.delete_file(file) {
    Ok(_) => ()
    Err(e) => abort("DeleteFileW failed: \{e}")
  }
  if read != contents {
    abort("PathIO round-trip mismatch: '\{read}'")
  }
  "folder=\{name} pathio_len=\{read.length()}"
}

///|
#cfg(platform="windows")
fn run_smoke() -> Unit {
  check_iids()
  @Roapi.ro_init_mta() catch {
    e => abort("ro_init_mta failed: \{e}")
  }
  let uri = uri_check() catch { e => abort("Uri failed: \{e}") }
  let json = json_check() catch { e => abort("JSON failed: \{e}") }
  property_value_check() catch {
    e => abort("PropertyValue failed: \{e}")
  }
  let abi = property_value_abi_check() catch {
    e => abort("PropertyValue ABI failed: \{e}")
  }
  let ivs = ivector_string_check() catch {
    e => abort("IVector<String> failed: \{e}")
  }
  let storage = storage_check() catch { e => abort("Storage failed: \{e}") }
  check_no_leaks("after WinRT calls")
  @Roapi.ro_uninit()
  println(
    "winrt_gen_smoke ok: uri=\{uri} json(\{json}) property_value=ok abi(\{abi}) \{ivs} \{storage} live_com=0 live_hstr=0 live_handlers=0 live_handles=0",
  )
}

///|
#cfg(not(platform="windows"))
fn run_smoke() -> Unit {
  check_iids()
  if strip_trailing_backslash("C:\\Temp\\") != "C:\\Temp" {
    abort("path helper broken")
  }
  ignore(@Fileapi.temp_path_string())
  if @Roapi.RO_INIT_MULTITHREADED != 1 {
    abort("RO_INIT_MULTITHREADED mismatch")
  }
  check_no_leaks("host")
  println(
    "winrt_gen_smoke: run on Windows (MSVC + vcvars64); generated IIDs ok (\{@Windows_Data_Json.WINRT_NAMESPACE}, \{@Windows_Foundation.WINRT_NAMESPACE}, \{@Windows_Storage.WINRT_NAMESPACE})",
  )
}

///|
fn main {
  run_smoke()
}