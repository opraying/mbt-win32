///|
test "emit_link_json auto-infers msvc_libs from dlls and merges explicit libs" {
  let ir : UnitIr = {
    schema: "mbtwin-ir2",
    source: "test",
    methods: [
      {
        name: "CreateNamedPipeW",
        dll: "KERNEL32.dll",
        ret: ty_simple("usize"),
        ret_flags: 0,
        params: [],
      },
      {
        name: "ImpersonateNamedPipeClient",
        dll: "ADVAPI32.dll",
        ret: ty_valuetype("BOOL"),
        ret_flags: 0,
        params: [],
      },
    ],
    struct_sizes: Map([]),
    constants: [],
    struct_offsets: [],
    interfaces: [],
    doc_urls: Map([]),
    last_error: Map([]),
    min_os: Map([]),
    guids: [],
    property_keys: [],
    struct_fields: [],
    bitfields: [],
  }
  let json = emit_link_json(ir, "opraying/win32/Namedpipeapi", ["kernel32.lib"])
  assert_true(json.contains("\"advapi32.lib\""))
  assert_true(json.contains("\"kernel32.lib\""))
  assert_true(json.contains("\"advapi32.dll\""))
  assert_true(json.contains("\"kernel32.dll\""))
}

///|
test "emit_link_json maps special non-dll extensions and skips api-set dlls" {
  let ir : UnitIr = {
    schema: "mbtwin-ir2",
    source: "test",
    methods: [
      {
        name: "OpenPrinterW",
        dll: "WINSPOOL.DRV",
        ret: ty_valuetype("BOOL"),
        ret_flags: 0,
        params: [],
      },
      {
        name: "ApiSetFn",
        dll: "api-ms-win-core-path-l1-1-0.dll",
        ret: ty_simple("i4"),
        ret_flags: 0,
        params: [],
      },
    ],
    struct_sizes: Map([]),
    constants: [],
    struct_offsets: [],
    interfaces: [],
    doc_urls: Map([]),
    last_error: Map([]),
    min_os: Map([]),
    guids: [],
    property_keys: [],
    struct_fields: [],
    bitfields: [],
  }
  let json = emit_link_json(ir, "opraying/win32/Winspool", [])
  assert_true(json.contains("\"winspool.lib\""))
  assert_true(!json.contains("api-ms-win-core-path-l1-1-0.lib"))
}

///|
test "emit_mbt scopes SIZEOF_* to referenced structs and explicit overrides" {
  let sizes : Map[String, Int32] = Map([
    ("SYSTEM_INFO", 48),
    ("UNRELATED_GLOBAL", 16),
    ("EXPLICIT_ONLY", 24),
  ])
  let ir : UnitIr = {
    schema: "mbtwin-ir2",
    source: "test",
    methods: [
      {
        name: "GetSystemInfo",
        dll: "KERNEL32.dll",
        ret: ty_void(),
        ret_flags: 0,
        params: [
          make_param("lpSystemInfo", ty_ptr(ty_valuetype("SYSTEM_INFO"))),
        ],
      },
    ],
    struct_sizes: sizes,
    constants: [],
    struct_offsets: [],
    interfaces: [],
    doc_urls: Map([]),
    last_error: Map([]),
    min_os: Map([]),
    guids: [],
    property_keys: [],
    struct_fields: [],
    bitfields: [],
  }
  let explicit : Map[String, Int32] = Map([("EXPLICIT_ONLY", 24)])
  let mbt = emit_mbt(ir, "Sysinfoapi", explicit_sizes=explicit)
  assert_true(mbt.contains("pub const WIN32_PACKAGE : String = \"Sysinfoapi\""))
  assert_true(mbt.contains("SIZEOF_SYSTEM_INFO"))
  assert_true(mbt.contains("SIZEOF_EXPLICIT_ONLY"))
  assert_true(!mbt.contains("SIZEOF_UNRELATED_GLOBAL"))
}
