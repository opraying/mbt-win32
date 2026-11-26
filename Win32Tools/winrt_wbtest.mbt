///|
/// WinRT projection tests: naming, emitter (checked-in JSON fixture), and the
/// C reader against the real `_cache/Windows.winmd` when it is present
/// (skipped otherwise, so CI stays green without WinRT metadata).

///|
fn winrt_test_winmd() -> String? {
  for p in ["_cache/Windows.winmd", "../_cache/Windows.winmd"] {
    if win32_file_exists(p) != 0 {
      return Some(p)
    }
  }
  None
}

///|
test "winrt naming: snake case, propget/propput, accessors, packages" {
  assert_eq(winrt_snake("GetNamedString"), "get_named_string")
  assert_eq(winrt_snake("PathIO"), "path_io")
  assert_eq(winrt_snake("Statics2"), "statics2")
  assert_eq(winrt_snake("AbsoluteUri"), "absolute_uri")
  assert_eq(winrt_screaming("JsonValueType"), "JSON_VALUE_TYPE")
  assert_eq(winrt_method_name("get_ValueType", true), "value_type")
  assert_eq(winrt_method_name("put_Name", true), "set_name")
  assert_eq(winrt_method_name("add_Completed", true), "add_completed")
  assert_eq(winrt_method_name("remove_Completed", true), "remove_completed")
  // Not [SpecialName]: a plain method that merely starts with get_.
  assert_eq(winrt_method_name("get_Thing", false), "get_thing")
  assert_eq(winrt_method_name("get_Type", true), "type_")
  assert_eq(winrt_method_name("ToString", false), "to_string")
  assert_eq(
    winrt_class_accessor(
      "StorageFolder", "Windows.Storage.IStorageFolderStatics2",
    ),
    "storage_folder_statics2",
  )
  assert_eq(
    winrt_class_accessor("Uri", "Windows.Foundation.IUriEscapeStatics"),
    "uri_escape_statics",
  )
  assert_eq(
    winrt_class_accessor("PathIO", "Windows.Storage.IPathIOStatics"),
    "path_io_statics",
  )
  assert_eq(winrt_package_name("Windows.Data.Json"), "Windows_Data_Json")
}

///|
test "winrt config: [winrt] namespace + multi-line types" {
  let cfg = parse_config(
    "[unit]\nframework = \"Windows_Data_Json\"\nstub = \"winrt.generated\"\n\n[winrt]\nnamespace = \"Windows.Data.Json\"\ntypes = [\n  \"JsonObject\",  # class\n  \"IJsonValue\",\n]\n",
  )
  assert_eq(cfg.winrt_namespace, "Windows.Data.Json")
  assert_eq(cfg.winrt_types, ["JsonObject", "IJsonValue"])
  assert_eq(cfg.stub, "winrt.generated")
  let one = parse_config(
    "[winrt]\nnamespace = \"A.B\"\ntypes = [\"X\", \"A.C.Y\"]\n",
  )
  assert_eq(one.winrt_types, ["X", "A.C.Y"])
}

///|
let winrt_fixture : String =
  #|{"types":[
  #| {"kind":"interface","ns":"Test.Ns","name":"IFoo","guid":"11111111-2222-3333-4444-555555555555","generic":0,
  #|  "methods":[
  #|   {"name":"get_Name","abi":"get_Name","special":1,"slot":6,"params":[],"ret":{"k":"string","sig":"string"}},
  #|   {"name":"put_Name","abi":"put_Name","special":1,"slot":7,"params":[{"name":"value","in":1,"out":0,"t":{"k":"string","sig":"string"}}],"ret":{"k":"void","sig":""}},
  #|   {"name":"Scale","abi":"Scale","special":0,"slot":8,"params":[{"name":"factor","in":1,"out":0,"t":{"k":"prim","t":"f8","sig":"f8"}}],"ret":{"k":"prim","t":"i4","sig":"i4"}},
  #|   {"name":"TryGet","abi":"TryGet","special":0,"slot":9,"params":[{"name":"key","in":1,"out":0,"t":{"k":"enum","n":"Test.Ns.Kind","u":"i4","sig":"enum(Test.Ns.Kind;i4)"}},{"name":"result","in":0,"out":1,"t":{"k":"byref","t":{"k":"iface","n":"Test.Ns.IFoo","sig":"{11111111-2222-3333-4444-555555555555}"}}}],"ret":{"k":"prim","t":"b1","sig":"b1"}},
  #|   {"name":"LoadAsync","abi":"LoadAsync","special":0,"slot":10,"params":[],"ret":{"k":"ginst","n":"Windows.Foundation.IAsyncOperation`1","guid":"9fc2b0bb-e446-44e2-aa61-9cab8f636af2","args":[{"k":"string","sig":"string"}],"argsigs":["string"],"sig":"pinterface({9fc2b0bb-e446-44e2-aa61-9cab8f636af2};string)","handler_guid":"fcdcf02c-e5d8-4478-915a-4d90b74b83a5"}},
  #|   {"name":"Bytes","abi":"Bytes","special":0,"slot":11,"params":[{"name":"data","in":1,"out":0,"t":{"k":"array","t":{"k":"prim","t":"u1","sig":"u1"},"sig":"?"}}],"ret":{"k":"void","sig":""}},
  #|   {"name":"Query","abi":"Query","special":0,"slot":12,"params":[],"ret":{"k":"void","sig":""}}
  #|  ]},
  #| {"kind":"interface","ns":"Test.Ns","name":"IFooStatics","guid":"aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee","generic":0,"methods":[]},
  #| {"kind":"enum","ns":"Test.Ns","name":"Kind","guid":"","u":"i4","values":[{"name":"First","value":0},{"name":"Second","value":-1}]},
  #| {"kind":"class","ns":"Test.Ns","name":"Foo","guid":"","default":"Test.Ns.IFoo","default_guid":"11111111-2222-3333-4444-555555555555",
  #|  "sig":"rc(Test.Ns.Foo;{11111111-2222-3333-4444-555555555555})","activatable":[""],"statics":["Test.Ns.IFooStatics"]}
  #|],"missing":[]}

///|
test "winrt emitter: slots, propget naming, IIDs, outs, generics, classes" {
  let unit = match RtUnit::from_json_text(winrt_fixture) {
    Ok(u) => u
    Err(e) => fail(e)
  }
  assert_eq(unit.types.length(), 4)
  let ifoo = unit.types[0]
  assert_eq(ifoo.methods.map(m => m.slot), [6, 7, 8, 9, 10, 11, 12])
  let out = emit_winrt_mbt(unit, "Test_Ns", "Test.Ns", "fixture")
  let missing : Array[String] = []
  for
    s in [
      // IID from GuidAttribute + wrapper type.
      "pub struct IFoo(@Win32Runtime.ComPtr)", "winrt_guid(0x11111111U, 0x2222, 0x3333, 0x4444555555555555UL)",
      // [propget] get_Name -> name, slot 6; [propput] put_Name -> set_name, slot 7.
       "pub fn IFoo::name(self : IFoo) -> String raise @Win32Runtime.Win32Failure {",
      "self.0.call1(6, @Win32Runtime.fixed_bytes_ptr(w_out0))", "pub fn IFoo::set_name(self : IFoo, value : String) -> Unit raise",
      "self.0.call1(7, w_h0.raw_ptr())",
      // Double in-param uses the float-aware trampoline with bit 0 set.
       "self.0.callf_i64(8, @Win32Runtime.f64_arg(factor), @Win32Runtime.fixed_bytes_ptr(w_out0), 0UL, 0UL, 0UL, 0UL, 1).to_int()",
      // Try pattern (out param + Boolean retval) -> Option; interface outs
      // adopt into the wrapper before the flag is checked (no leak on false).
       "pub fn IFoo::try_get(self : IFoo, key : Kind) -> IFoo? raise", "key.to_int().reinterpret_as_uint().to_uint64()",
      "let w_r0 = winrt_adopt_opt(winrt_out_u64(w_out0)).map(p => IFoo::from_com(p))",
      "if w_out1[0] != b'\\x00' { w_r0 } else { None }",
      // IAsyncOperation<String> -> async fn load_async -> String + load_op + IID helpers.
       "pub fn IFoo::load_op(self : IFoo) -> @Win32Runtime.AsyncOperation[String] raise",
      "completed_slot=6, results_slot=8, result_size=8, w_b => ", "@Win32Runtime.winrt_parameterized_iid(winrt_guid(0x9FC2B0BBU, 0xE446, 0x44E2, 0xAA619CAB8F636AF2UL), [\"string\"])",
      "pub async fn IFoo::load_async(self : IFoo) -> String {", "pub fn[T : @Win32Runtime.AsComPtr] IFoo::cast(x : T) -> IFoo? {",
      "pub fn[T : @Win32Runtime.IsComInterface] IFoo::query_as(", "pub fn[T : @Win32Runtime.IsComInterface] IFoo::cast_as(",
      "pub extend IFoo with @Win32Runtime.AsComPtr::{tap}", "pub fn IFoo::load_async_completed_handler_iid() -> @Win32Runtime.Guid {",
      // UInt8 pass-array -> Bytes (length + pointer).
       "pub fn IFoo::bytes(self : IFoo, data : Bytes) -> Unit raise", "self.0.call2(11, data.length().reinterpret_as_uint().to_uint64(), @Win32Runtime.bytes_ptr(data))",
      // Reserved helper name collision -> suffix.
       "pub fn IFoo::query_(self : IFoo) -> Unit raise",
      // Enums and runtime classes.
       "pub const KIND_SECOND : Int = -1", "pub(all) enum Kind {", "-1 => Second",
      "Unrecognized(v) => v", "pub const FOO_CLASS : String = \"Test.Ns.Foo\"", "pub const FOO_SIG : String = \"rc(Test.Ns.Foo;{11111111-2222-3333-4444-555555555555})\"",
      "pub fn foo_new() -> IFoo raise @Win32Runtime.Win32Failure {", "pub fn foo_statics() -> IFooStatics raise @Win32Runtime.Win32Failure {",
      "@Roapi.ro_get_activation_factory(FOO_CLASS, IFooStatics::iid())", "// methods=7 skipped=0",
    ] {
    if !out.contains(s) {
      missing.push(s)
    }
  }
  assert_eq(missing, [])
}

///|
test "winrt emitter: deterministic output" {
  let unit = match RtUnit::from_json_text(winrt_fixture) {
    Ok(u) => u
    Err(e) => fail(e)
  }
  assert_eq(
    emit_winrt_mbt(unit, "P", "Test.Ns", "x"),
    emit_winrt_mbt(unit, "P", "Test.Ns", "x"),
  )
  assert_true(RtUnit::from_json_text("") is Err(_))
}

///|
fn winrt_find(unit : RtUnit, name : String) -> RtTypeDef {
  for t in unit.types {
    if t.name == name {
      return t
    }
  }
  abort("type not found: " + name)
}

///|
fn winrt_slot(t : RtTypeDef, name : String) -> Int32 {
  for m in t.methods {
    if m.name == name {
      return m.slot
    }
  }
  abort("method not found: " + name)
}

///|
fn winrt_load(
  winmd : String,
  ns : String,
  types : Array[String],
) -> RtUnit raise {
  match RtUnit::from_json_text(winrt_ir_json(winmd, ns, types)) {
    Ok(u) => u
    Err(e) => fail(e)
  }
}

///|
test "winrt reader: real Windows.winmd (skipped when absent)" {
  let winmd = match winrt_test_winmd() {
    Some(p) => p
    None => {
      println(
        "skip: _cache/Windows.winmd missing (scripts/fetch-winrt-winmd.sh)",
      )
      return
    }
  }
  let unit = winrt_load(winmd, "Windows.Data.Json", ["JsonObject", "IJsonValue"])
  assert_eq(unit.missing, [])
  // IID extraction (GuidAttribute).
  let value = winrt_find(unit, "IJsonValue")
  assert_eq(value.guid, "a3219ecb-f0b3-4dcd-beee-19d48cd3ed1e")
  // Slot numbering: IInspectable occupies 0..5.
  assert_eq(winrt_slot(value, "get_ValueType"), 6)
  assert_eq(winrt_slot(value, "Stringify"), 7)
  assert_eq(winrt_slot(value, "GetObject"), 12)
  assert_true(value.methods[0].special)
  assert_false(value.methods[1].special)
  // Class: default interface, activation, statics; closure pulls them in.
  let cls = winrt_find(unit, "JsonObject")
  assert_eq(cls.default_iface, "Windows.Data.Json.IJsonObject")
  assert_eq(cls.default_guid, "064e24dd-29c2-4f83-9ac1-9ee11578beb3")
  assert_eq(cls.activatable, [""])
  assert_eq(cls.statics, ["Windows.Data.Json.IJsonObjectStatics"])
  assert_eq(winrt_slot(winrt_find(unit, "IJsonObject"), "GetNamedString"), 10)
  assert_eq(
    winrt_find(unit, "IJsonObjectStatics").guid,
    "2289f159-54de-45d8-abcc-22603fa066a0",
  )
  // Same-namespace enums referenced by methods are pulled in.
  assert_eq(winrt_find(unit, "JsonValueType").values[5], ("Object", 5L))
  // Storage: overload names, generic async return signature + handler.
  let st = winrt_load(winmd, "Windows.Storage", [
    "StorageFolder", "IStorageItem",
  ])
  let item = winrt_find(st, "IStorageItem")
  assert_eq(winrt_slot(item, "get_Name"), 11)
  assert_eq(winrt_slot(item, "get_Path"), 12)
  assert_eq(winrt_slot(item, "RenameAsyncOverloadDefaultOptions"), 6)
  let ret = winrt_find(st, "IStorageFolderStatics").methods[0].ret
  assert_eq(ret.k, "ginst")
  assert_eq(
    ret.sig,
    "pinterface({9fc2b0bb-e446-44e2-aa61-9cab8f636af2};rc(Windows.Storage.StorageFolder;{72d1cb78-b3ef-4f75-a80b-6fd9dae2944b}))",
  )
  assert_eq(ret.handler_guid, "fcdcf02c-e5d8-4478-915a-4d90b74b83a5")
  // Uri: factory activation via ActivatableAttribute(Type, ...).
  let uri = winrt_find(winrt_load(winmd, "Windows.Foundation", ["Uri"]), "Uri")
  assert_eq(uri.activatable, ["Windows.Foundation.IUriRuntimeClassFactory"])
  assert_eq(uri.statics, ["Windows.Foundation.IUriEscapeStatics"])
  let miss = winrt_load(winmd, "Windows.Foundation", ["NoSuchType"])
  assert_eq(miss.missing, ["NoSuchType"])
}

///|
let winrt_fixture_abi : String =
  #|{"types":[
  #| {"kind":"interface","ns":"T","name":"IAbi","guid":"22222222-2222-3333-4444-555555555555","generic":0,
  #|  "methods":[
  #|   {"name":"GetGuid","abi":"GetGuid","special":0,"slot":6,"params":[],"ret":{"k":"guid","sig":"g16"}},
  #|   {"name":"PutGuid","abi":"PutGuid","special":0,"slot":7,"params":[{"name":"value","in":1,"out":0,"t":{"k":"guid","sig":"g16"}}],"ret":{"k":"void","sig":""}},
  #|   {"name":"PutPoint","abi":"PutPoint","special":0,"slot":8,"params":[{"name":"value","in":1,"out":0,"t":{"k":"struct","n":"T.Point","sig":"struct(T.Point;f4;f4)","fields":[{"name":"X","t":{"k":"prim","t":"f4","sig":"f4"}},{"name":"Y","t":{"k":"prim","t":"f4","sig":"f4"}}]}}],"ret":{"k":"void","sig":""}},
  #|   {"name":"GetRect","abi":"GetRect","special":0,"slot":9,"params":[{"name":"value","in":0,"out":1,"t":{"k":"byref","t":{"k":"struct","n":"T.Rect","sig":"struct(T.Rect;f4;u1;f8)","fields":[{"name":"X","t":{"k":"prim","t":"f4","sig":"f4"}},{"name":"Flag","t":{"k":"prim","t":"b1","sig":"b1"}},{"name":"Height","t":{"k":"prim","t":"f8","sig":"f8"}}]},"sig":"?"}}],"ret":{"k":"void","sig":""}},
  #|   {"name":"PutRect","abi":"PutRect","special":0,"slot":10,"params":[{"name":"value","in":1,"out":0,"t":{"k":"struct","n":"T.Rect","sig":"struct(T.Rect;f4;u1;f8)","fields":[{"name":"X","t":{"k":"prim","t":"f4","sig":"f4"}},{"name":"Flag","t":{"k":"prim","t":"b1","sig":"b1"}},{"name":"Height","t":{"k":"prim","t":"f8","sig":"f8"}}]}}],"ret":{"k":"void","sig":""}},
  #|   {"name":"GetStrings","abi":"GetStrings","special":0,"slot":11,"params":[{"name":"value","in":0,"out":1,"t":{"k":"byref","t":{"k":"array","t":{"k":"string","sig":"string"},"sig":"?"},"sig":"?"}}],"ret":{"k":"void","sig":""}},
  #|   {"name":"PutInts","abi":"PutInts","special":0,"slot":12,"params":[{"name":"value","in":1,"out":0,"t":{"k":"array","t":{"k":"prim","t":"i4","sig":"i4"},"sig":"?"}}],"ret":{"k":"void","sig":""}},
  #|   {"name":"Fill","abi":"Fill","special":0,"slot":13,"params":[{"name":"items","in":0,"out":1,"t":{"k":"array","t":{"k":"prim","t":"u4","sig":"u4"},"sig":"?"}}],"ret":{"k":"prim","t":"u4","sig":"u4"}},
  #|   {"name":"PutRef","abi":"PutRef","special":0,"slot":14,"params":[{"name":"value","in":1,"out":0,"t":{"k":"byref","t":{"k":"prim","t":"i8","sig":"i8"},"sig":"i8"}}],"ret":{"k":"void","sig":""}},
  #|   {"name":"get_Child","abi":"get_Child","special":1,"slot":15,"params":[],"ret":{"k":"iface","n":"T.IAbi","sig":"{22222222-2222-3333-4444-555555555555}"}},
  #|   {"name":"Objects","abi":"Objects","special":0,"slot":16,"params":[],"ret":{"k":"array","t":{"k":"iface","n":"T.IAbi","sig":"{x}"},"sig":"?"}},
  #|   {"name":"Data","abi":"Data","special":0,"slot":17,"params":[],"ret":{"k":"array","t":{"k":"prim","t":"u1","sig":"u1"},"sig":"?"}},
  #|   {"name":"Bad","abi":"Bad","special":0,"slot":18,"params":[{"name":"value","in":1,"out":0,"t":{"k":"struct","n":"T.Named","sig":"?","fields":[{"name":"Name","t":{"k":"string","sig":"string"}}]}}],"ret":{"k":"void","sig":""}}
  #|  ]}
  #|],"missing":[]}

///|
test "winrt emitter: Guid, structs, arrays, by-ref in, nullable getters" {
  let unit = match RtUnit::from_json_text(winrt_fixture_abi) {
    Ok(u) => u
    Err(e) => fail(e)
  }
  let out = emit_winrt_mbt(unit, "T", "T", "fixture")
  let missing : Array[String] = []
  for
    s in [
      // Guid return: 16-byte retval buffer; Guid in: pointer to a pinned copy.
      "pub fn IAbi::get_guid(self : IAbi) -> @Win32Runtime.Guid raise", "let w_out0 = FixedArray::make(16, b'\\x00')",
      "winrt_guid_at_fixed(w_out0, 0)", "let w_b0 = value.to_bytes()", "self.0.call1(7, @Win32Runtime.bytes_ptr(w_b0))",
      // 8-byte struct by value: raw bits in an integer register (no fp_mask).
       "pub fn IAbi::put_point(self : IAbi, value : Point) -> Unit raise", "self.0.call1(8, @Win32Runtime.struct_arg_fixed(w_v0, 8))",
      // 16-byte struct (f4, b1 padded, f8 at offset 8): pointer to a copy; out buffer 16.
       "pub fn IAbi::get_rect(self : IAbi) -> Rect raise", "winrt_read_rect_fixed(w_out0, 0)",
      "self.0.call1(10, @Win32Runtime.fixed_bytes_ptr(w_v0))", "defer @Win32Runtime.keep_alive_fixed(w_v0)",
      "/// `T.Rect` (WinRT struct; 16 bytes, align 8).", "pub(all) struct Rect {",
      "  height : Double", "flag: (b[off + 4] != b'\\x00'), height: @Win32Runtime.read_f64_le_fixed(b, off + 8)",
      "@Win32Runtime.write_f64_le(buf, off + 8, v.height)",
      // Receive-array of HSTRING: (UInt32*, T**), elements adopted, CoTaskMemFree.
       "pub fn IAbi::get_strings(self : IAbi) -> Array[String] raise", "self.0.call2(11, @Win32Runtime.fixed_bytes_ptr(w_n0), @Win32Runtime.fixed_bytes_ptr(w_p0))",
      "winrt_recv_array(w_n0, w_p0, 8, (w_b, w_o) => winrt_take_string(@Win32Runtime.read_u64_le(w_b, w_o)))",
      "extern \"C\" fn winrt_co_task_mem_free(p : UInt64) -> Unit = \"CoTaskMemFree\"",
      // Pass-array Int32: length + pointer to a pinned packed copy.
       "pub fn IAbi::put_ints(self : IAbi, value : ArrayView[Int]) -> Unit raise",
      "@Win32Runtime.write_i32_le(w_a0, w_i * 4, w_e)", "self.0.call2(12, value.length().reinterpret_as_uint().to_uint64(), @Win32Runtime.fixed_bytes_ptr(w_a0))",
      // Fill-array: caller capacity, overwritten in place.
       "pub fn IAbi::fill(self : IAbi, items : Array[UInt]) -> UInt raise", "items[w_i] = @Win32Runtime.read_u32_le_fixed(w_f0, w_i * 4)",
      "pub impl @Win32Runtime.IsComInterface for IAbi with iid() {",
      // [in] ref Int64: pointer to a copy.
       "pub fn IAbi::put_ref(self : IAbi, value : Int64) -> Unit raise", "@Win32Runtime.write_i64_le(w_v0, 0, value)",
      // [propget] interface -> Option; receive-array of interfaces -> Array[T?].
       "pub fn IAbi::child(self : IAbi) -> IAbi? raise", "pub fn IAbi::objects(self : IAbi) -> Array[IAbi?] raise",
      "pub fn IAbi::data(self : IAbi) -> Bytes raise", "winrt_recv_bytes(w_n0, w_p0)",
      // Struct holding a string: not plain data -> documented skip.
       "// skipped IAbi::Bad (slot 18): unsupported value: struct T.Named", "// methods=12 skipped=1",
    ] {
    if !out.contains(s) {
      missing.push(s)
    }
  }
  assert_eq(missing, [])
  // Point is only passed in: its reader is not emitted (no unused-fn warning).
  assert_false(out.contains("fn winrt_read_point("))
  // Out / fill buffers are read in place: no per-call Bytes copy.
  assert_false(out.contains("Bytes::from_array"))
  assert_true(
    out.contains(
      "fn winrt_read_rect_fixed(b : FixedArray[Byte], off : Int) -> Rect {",
    ),
  )
  assert_true(out.contains("fn winrt_write_point("))
}

///|
test "winrt generics: spec parsing, reader inputs, wrapper names" {
  let sp = match
    parse_winrt_generic(
      "Windows.Foundation.Collections.IMap`2<String, Windows.Foundation.Collections.IVector`1<Int32>>",
    ) {
    Some(s) => s
    None => fail("parse")
  }
  assert_eq(sp.name, "Windows.Foundation.Collections.IMap`2")
  assert_eq(sp.args.length(), 2)
  assert_eq(sp.args[1].args[0].name, "Int32")
  assert_eq(winrt_generic_wrapper_name(sp), "IMap_String_IVector_Int32")
  assert_true(parse_winrt_generic("Ns.IVector`1") is None)
  assert_true(parse_winrt_generic("Ns.IVector`1<String") is None)
  assert_true(parse_winrt_generic("Ns.IVector`1<String>x") is None)
  match
    winrt_generic_inputs([
      "A.IVector`1<String>", "A.IAsyncOperation`1<B.Folder>", "A.IVector`1<B.Folder>",
    ]) {
    Ok(xs) => assert_eq(xs, ["A.IVector`1", "A.IAsyncOperation`1", "=B.Folder"])
    Err(e) => fail(e)
  }
  assert_true(winrt_generic_inputs(["bad<"]) is Err(_))
  let cfg = parse_config(
    "[winrt]\nnamespace = \"A\"\ngenerics = [\n  \"A.IMap`2<String, Object>\",  # comment\n  \"A.IVector`1<String>\",\n]\n",
  )
  assert_eq(cfg.winrt_generics, [
    "A.IMap`2<String, Object>", "A.IVector`1<String>",
  ])
  let one = parse_config("[winrt]\ngenerics = [\"A.IVector`1<String>\"]\n")
  assert_eq(one.winrt_generics, ["A.IVector`1<String>"])
}

///|
let winrt_fixture_generic : String =
  #|{"types":[
  #| {"kind":"interface","ns":"W.F","name":"IVec`1","guid":"913337e9-11a1-4345-a3a2-4e7f956e222d","generic":1,
  #|  "methods":[
  #|   {"name":"GetAt","abi":"GetAt","special":0,"slot":6,"params":[{"name":"index","in":1,"out":0,"t":{"k":"prim","t":"u4","sig":"u4"}}],"ret":{"k":"var","i":0,"sig":"?"}},
  #|   {"name":"GetView","abi":"GetView","special":0,"slot":7,"params":[],"ret":{"k":"ginst","n":"W.F.IView`1","guid":"bbe1fa4c-b0e3-4583-baef-1f1b2e483e56","args":[{"k":"var","i":0,"sig":"?"}],"argsigs":["?"],"sig":"pinterface({bbe1fa4c-b0e3-4583-baef-1f1b2e483e56};?)"}},
  #|   {"name":"ReplaceAll","abi":"ReplaceAll","special":0,"slot":8,"params":[{"name":"items","in":1,"out":0,"t":{"k":"array","t":{"k":"var","i":0,"sig":"?"},"sig":"?"}}],"ret":{"k":"void","sig":""}}
  #|  ]},
  #| {"kind":"interface","ns":"W.F","name":"IOp`1","guid":"9fc2b0bb-e446-44e2-aa61-9cab8f636af2","generic":1,"handler_guid":"fcdcf02c-e5d8-4478-915a-4d90b74b83a5",
  #|  "methods":[
  #|   {"name":"GetResults","abi":"GetResults","special":0,"slot":8,"params":[],"ret":{"k":"var","i":0,"sig":"?"}}
  #|  ]},
  #| {"kind":"interface","ns":"S","name":"IFolder","guid":"72d1cb78-b3ef-4f75-a80b-6fd9dae2944b","generic":0,
  #|  "methods":[
  #|   {"name":"Names","abi":"Names","special":0,"slot":6,"params":[],"ret":{"k":"ginst","n":"W.F.IVec`1","guid":"913337e9-11a1-4345-a3a2-4e7f956e222d","args":[{"k":"string","sig":"string"}],"argsigs":["string"],"sig":"pinterface({913337e9-11a1-4345-a3a2-4e7f956e222d};string)"}},
  #|   {"name":"Open","abi":"Open","special":0,"slot":7,"params":[],"ret":{"k":"ginst","n":"W.F.IOp`1","guid":"9fc2b0bb-e446-44e2-aa61-9cab8f636af2","args":[],"argsigs":["rc(S.Folder;{72d1cb78-b3ef-4f75-a80b-6fd9dae2944b})"],"sig":"pinterface({9fc2b0bb-e446-44e2-aa61-9cab8f636af2};rc(S.Folder;{72d1cb78-b3ef-4f75-a80b-6fd9dae2944b}))","handler_guid":"fcdcf02c-e5d8-4478-915a-4d90b74b83a5"}}
  #|  ]}
  #|],"missing":[],
  #| "refs":[{"name":"S.Folder","t":{"k":"class","n":"S.Folder","sig":"rc(S.Folder;{72d1cb78-b3ef-4f75-a80b-6fd9dae2944b})","default":"S.IFolder"}}]}

///|
test "winrt generics: instantiated wrappers, substitution, typed returns" {
  let unit = match RtUnit::from_json_text(winrt_fixture_generic) {
    Ok(u) => u
    Err(e) => fail(e)
  }
  assert_eq(unit.types[1].handler_guid, "fcdcf02c-e5d8-4478-915a-4d90b74b83a5")
  let out = emit_winrt_mbt(unit, "S", "S", "fixture", generics=[
    "W.F.IVec`1<String>", "W.F.IOp`1<S.Folder>", "W.F.IVec`1<No.Such>",
  ])
  let missing : Array[String] = []
  for
    s in [
      "pub struct IVec_String(@Win32Runtime.ComPtr)", "@Win32Runtime.winrt_parameterized_iid(winrt_guid(0x913337E9U, 0x11A1, 0x4345, 0xA3A24E7F956E222DUL), [\"string\"])",
      // var 0 -> String
       "pub fn IVec_String::get_at(self : IVec_String, index : UInt) -> String raise",
      // nested instance signature recomputed after substitution
       "@Win32Runtime.winrt_parameterized_iid(winrt_guid(0xBBE1FA4CU, 0xB0E3, 0x4583, 0xBAEF1F1B2E483E56UL), [\"string\"])",
      "pub fn IVec_String::replace_all(self : IVec_String, items : ArrayView[String]) -> Unit raise",
      // async instance: completion handler IID + typed result (class -> default iface)
       "pub fn IOp_Folder::completed_handler_iid() -> @Win32Runtime.Guid {", "@Win32Runtime.winrt_parameterized_iid(winrt_guid(0xFCDCF02CU, 0xE5D8, 0x4478, 0x915A4D90B74B83A5UL), [\"rc(S.Folder;{72d1cb78-b3ef-4f75-a80b-6fd9dae2944b})\"])",
      "pub fn IOp_Folder::get_results(self : IOp_Folder) -> IFolder raise",
      // methods elsewhere returning a configured instance use its wrapper
       "pub fn IFolder::names(self : IFolder) -> IVec_String raise", "pub fn IFolder::open(self : IFolder) -> IOp_Folder raise",
      "IOp_Folder::from_com(winrt_adopt(winrt_out_u64(w_out0)))", "// generic instantiation W.F.IVec`1<No.Such>: unresolved",
    ] {
    if !out.contains(s) {
      missing.push(s)
    }
  }
  assert_eq(missing, [])
  // Without configuration the same methods keep returning ComPtr.
  let plain = emit_winrt_mbt(unit, "S", "S", "fixture")
  assert_true(
    plain.contains(
      "pub fn IFolder::names(self : IFolder) -> @Win32Runtime.ComPtr raise",
    ),
  )
  assert_false(plain.contains("IVec_String"))
}

///|
test "winrt reader: struct fields, generic defs, refs (skipped when absent)" {
  let winmd = match winrt_test_winmd() {
    Some(p) => p
    None => return
  }
  let unit = winrt_load(winmd, "Windows.Foundation", [
    "IPropertyValueStatics", "Windows.Foundation.Collections.IVector`1", "Windows.Foundation.IAsyncOperation`1",
    "=Windows.Storage.StorageFolder",
  ])
  assert_eq(unit.missing, [])
  let statics = winrt_find(unit, "IPropertyValueStatics")
  let mut point : RtType? = None
  for m in statics.methods {
    if m.name == "CreatePoint" {
      point = Some(m.params[0].ty)
    }
  }
  guard point is Some(p) else { fail("CreatePoint") }
  assert_eq(p.k, "struct")
  assert_eq(p.fields.map(f => f.name), ["X", "Y"])
  assert_eq(p.fields.map(f => f.ty.t), ["f4", "f4"])
  let vec = winrt_find(unit, "IVector`1")
  assert_true(vec.generic)
  assert_eq(vec.guid, "913337e9-11a1-4345-a3a2-4e7f956e222d")
  assert_eq(vec.methods[0].ret.k, "var")
  assert_eq(vec.methods[0].ret.idx, 0)
  assert_eq(
    winrt_find(unit, "IAsyncOperation`1").handler_guid,
    "fcdcf02c-e5d8-4478-915a-4d90b74b83a5",
  )
  match unit.refs.get("Windows.Storage.StorageFolder") {
    Some(r) => {
      assert_eq(r.k, "class")
      assert_eq(
        r.sig,
        "rc(Windows.Storage.StorageFolder;{72d1cb78-b3ef-4f75-a80b-6fd9dae2944b})",
      )
    }
    None => fail("refs")
  }
  // Instantiated IVector<String> / IAsyncOperation<StorageFolder> wrappers.
  let out = emit_winrt_mbt(unit, "P", "Windows.Foundation", winmd, generics=[
    "Windows.Foundation.Collections.IVector`1<String>", "Windows.Foundation.IAsyncOperation`1<Windows.Storage.StorageFolder>",
  ])
  assert_true(out.contains("pub struct IVector_String(@Win32Runtime.ComPtr)"))
  assert_true(out.contains("#alias(\"_[_]\")\npub fn IVector_String::get_at("))
  assert_true(
    out.contains("#alias(\"_[_]=_\")\npub fn IVector_String::set_at("),
  )
  assert_true(
    out.contains("pub fn IAsyncOperation_StorageFolder::get_results("),
  )
  // IVector<T> instances get snapshot iteration over Size + GetAt.
  assert_true(
    out.contains(
      "pub fn IVector_String::iter(self : IVector_String) -> Iter[String] raise @Win32Runtime.Win32Failure {",
    ),
  )
  assert_true(
    out.contains("    w_items.push(self.get_at(w_i.reinterpret_as_uint()))"),
  )
  assert_false(out.contains("IAsyncOperation_StorageFolder::iter("))
}

///|
let winrt_fixture2 : String =
  #|{"types":[
  #| {"kind":"interface","ns":"Test.Ns","name":"IBar","guid":"22222222-2222-3333-4444-555555555555","generic":0,
  #|  "methods":[
  #|   {"name":"get_Attrs","abi":"get_Attrs","special":1,"slot":6,"params":[],"ret":{"k":"enum","n":"Test.Ns.Attrs","u":"u4","sig":"enum(Test.Ns.Attrs;u4)"}},
  #|   {"name":"OpenOverloadDefault","abi":"Open","special":0,"slot":7,"params":[{"name":"name","in":1,"out":0,"t":{"k":"string","sig":"string"}}],"ret":{"k":"iface","n":"Windows.Foundation.IAsyncAction","sig":"{5a648006-843a-4da9-865b-9d26e5dfad7b}","handler_guid":"a4ed5c81-76c9-40bd-8be6-b1d90fb20ae7"}},
  #|   {"name":"Open","abi":"Open","special":0,"slot":8,"params":[{"name":"name","in":1,"out":0,"t":{"k":"string","sig":"string"}},{"name":"attrs","in":1,"out":0,"t":{"k":"enum","n":"Test.Ns.Attrs","u":"u4","sig":"enum(Test.Ns.Attrs;u4)"}}],"ret":{"k":"iface","n":"Windows.Foundation.IAsyncAction","sig":"{5a648006-843a-4da9-865b-9d26e5dfad7b}","handler_guid":"a4ed5c81-76c9-40bd-8be6-b1d90fb20ae7"}},
  #|   {"name":"FetchOverloadDefault","abi":"Fetch","special":0,"slot":9,"params":[],"ret":{"k":"ginst","n":"Windows.Foundation.IAsyncOperationWithProgress`2","guid":"b5d036d7-e297-498f-ba60-0289e76e23dd","args":[{"k":"prim","t":"u4","sig":"u4"},{"k":"prim","t":"u4","sig":"u4"}],"argsigs":["u4","u4"],"sig":"pinterface({b5d036d7-e297-498f-ba60-0289e76e23dd};u4;u4)","handler_guid":"e85df41d-6aa7-46e3-a8e2-f009d840c627"}}
  #|  ]},
  #| {"kind":"enum","ns":"Test.Ns","name":"Attrs","guid":"","u":"u4","values":[{"name":"None","value":0},{"name":"ReadOnly","value":1},{"name":"Hidden","value":2}]}
  #|],"missing":[]}

///|
test "winrt emitter: flags enums, overload families, async shapes" {
  let unit = match RtUnit::from_json_text(winrt_fixture2) {
    Ok(u) => u
    Err(e) => fail(e)
  }
  let out = emit_winrt_mbt(unit, "Test_Ns", "Test.Ns", "fixture2")
  let missing : Array[String] = []
  for
    s in [
      // [Flags] (UInt32) enum -> newtype struct with member constructors + BitOr.
      "pub(all) struct Attrs(UInt)", "pub fn Attrs::read_only() -> Attrs", "pub impl BitOr for Attrs",
      "pub impl BitXOr for Attrs", "pub extend Attrs with BitXOr::{lxor}", "pub fn Attrs::without(self : Attrs, other : Attrs) -> Attrs {",
      "pub fn Attrs::contains(self : Attrs, other : Attrs) -> Bool", "pub fn IBar::attrs(self : IBar) -> Attrs raise",
      "Attrs::from_bits(@Win32Runtime.read_u32_le_fixed(w_out0, 0))",
      // Overload family -> *_op + awaitable async fn.
       "pub fn IBar::open_op(self : IBar, name : String, attrs? : Attrs) -> @Win32Runtime.AsyncOperation[Unit] raise",
      "pub async fn IBar::open(self : IBar, name : String, attrs? : Attrs) -> Unit {",
      "Some(attrs) => self.open_slot8(name, attrs)", "None => self.open_slot7(name)",
      "fn IBar::open_slot7(", "attrs.bits().to_uint64()",
      // IAsyncAction: handler a4ed5c81, slots 6/8, no result.
       "handler_iid=winrt_guid(0xA4ED5C81U, 0x76C9, 0x40BD, 0x8BE6B1D90FB20AE7UL), completed_slot=6, results_slot=8, result_size=0, _ => ()",
      // WithProgress<UInt, UInt>: fetch_op + async fn fetch(on_progress?).
       "pub fn IBar::fetch_op(self : IBar) -> @Win32Runtime.AsyncOperationWithProgress[UInt, UInt] raise",
      "pub async fn IBar::fetch(self : IBar, on_progress? : (UInt) -> Unit) -> UInt {",
      "@Win32Runtime.AsyncOperationWithProgress::new(winrt_adopt(", "progress_iid=@Win32Runtime.winrt_parameterized_iid(winrt_guid(0x55690902U, 0x0AAB, 0x421A, 0x8778F8CE5026D758UL), [\"u4\", \"u4\"]), result_size=8, w_b => ",
      ", v => v.to_uint())",
    ] {
    if !out.contains(s) {
      missing.push(s)
    }
  }
  assert_eq(missing, [])
  assert_false(out.contains("pub fn IBar::open_overload_default"))
}

///|
test "winrt emitter: [winrt] implement" {
  let unit = match RtUnit::from_json_text(winrt_fixture) {
    Ok(u) => u
    Err(e) => fail(e)
  }
  let out = emit_winrt_mbt(unit, "Test_Ns", "Test.Ns", "fixture", implement=[
    "IFoo",
  ])
  let missing : Array[String] = []
  for
    s in [
      "pub(all) struct IFooImpl {", "  name : () -> String raise @Win32Runtime.Win32Failure",
      "  set_name : (String) -> Unit raise @Win32Runtime.Win32Failure", "  query : () -> Unit raise @Win32Runtime.Win32Failure",
      "pub fn IFoo::implement(impl_ : IFooImpl) -> @Win32Runtime.ComObject raise @Win32Runtime.Win32Failure {",
      "[IFoo::iid()],", "@Win32Runtime.write_result_u64(w_a[0], @Win32Runtime.hstring_result(w_r))",
      "(impl_.set_name)(@Win32Runtime.hstring_arg(w_a[0]))", "inspectable=true,",
      "class_name=\"Test.Ns.IFoo\",",
    ] {
    if !out.contains(s) {
      missing.push(s)
    }
  }
  assert_eq(missing, [])
  // Double parameter, out parameter, array: not implementable. An async
  // result is an interface like any other (the closure returns the ComPtr).
  assert_eq(
    out
    .split("_ => @Win32Runtime.raise_hresult(@Win32Runtime.E_NOTIMPL)")
    .count() -
    1,
    3,
  )
  assert_true(
    out.contains(
      "  load_async : () -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure",
    ),
  )
  assert_false(out.contains("  scale :"))
  assert_false(out.contains("  try_get :"))
  // Not requested: no implement helpers.
  let plain = emit_winrt_mbt(unit, "Test_Ns", "Test.Ns", "fixture")
  assert_false(plain.contains("IFooImpl"))
}

///|
test "winrt emitter: ContractVersion > floor emits D9 Since line and _available twins (W8)" {
  let json =
    #|{"types":[{"kind":"interface","ns":"Test.Ns","name":"IFuture","guid":"22222222-3333-4444-5555-666666666666","generic":false,"contract":"Windows.Foundation.UniversalApiContract","contract_ver":655360,"methods":[]},{"kind":"class","ns":"Test.Ns","name":"Future","default":"Test.Ns.IFuture","default_guid":"22222222-3333-4444-5555-666666666666","sig":"rc(Test.Ns.Future;{22222222-3333-4444-5555-666666666666})","contract":"Windows.Foundation.UniversalApiContract","contract_ver":655360,"activatable":[""],"statics":["Test.Ns.IFutureStatics"]},{"kind":"interface","ns":"Test.Ns","name":"IFutureStatics","guid":"33333333-4444-5555-6666-777777777777","generic":false,"contract":"Windows.Foundation.UniversalApiContract","contract_ver":655360,"methods":[]}],"missing":[]}
  let unit = match RtUnit::from_json_text(json) {
    Ok(u) => u
    Err(e) => fail(e)
  }
  let out = emit_winrt_mbt(
    unit,
    "Test_Ns",
    "Test.Ns",
    "fixture",
    min_build=17763,
  )
  assert_true(
    out.contains(
      "/// Since: `Windows.Foundation.UniversalApiContract` v10 (Windows 10 2004, build 19041) (floor build 17763); older systems raise Win32Failure (is_unavailable()).",
    ),
  )
  assert_true(out.contains("pub fn IFuture::query_available() -> Bool"))
  assert_true(out.contains("pub fn future_new_available() -> Bool"))
  assert_true(out.contains("pub fn future_statics_available() -> Bool"))
}

///|
test "winrt emitter: omits tap from AsComPtr extend when interface defines Tap" {
  let json =
    #|{"types":[{"kind":"interface","ns":"Test.Ns","name":"ITapRt","guid":"22222222-3333-4444-5555-666666666666","generic":0,"methods":[{"name":"Tap","abi":"Tap","special":0,"slot":6,"params":[],"ret":{"k":"void","sig":""}}]}],"missing":[]}
  let unit = match RtUnit::from_json_text(json) {
    Ok(u) => u
    Err(e) => fail(e)
  }
  let out = emit_winrt_mbt(unit, "Test_Ns", "Test.Ns", "fixture")
  assert_true(out.contains("pub fn ITapRt::tap(self : ITapRt) -> Unit"))
  assert_false(out.contains("pub extend ITapRt with @Win32Runtime.AsComPtr::"))
}
