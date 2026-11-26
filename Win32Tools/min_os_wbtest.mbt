///|
test "parse_min_build reads windows-target.toml" {
  assert_eq(parse_min_build("# floor\nmin_build = 19041 # 2004\n"), Ok(19041))
  assert_eq(parse_min_build(""), Ok(DEFAULT_MIN_BUILD))
  assert_true(parse_min_build("min_build = 7600\n") is Err(_))
  assert_true(parse_min_build("min_build = abc\n") is Err(_))
}

///|
test "os_platform_build and labels" {
  assert_eq(os_platform_build("windows10.0.19041"), 19041)
  assert_eq(os_platform_build("windows10.0"), 10240)
  assert_eq(os_platform_build("windows5.1.2600"), 0)
  assert_eq(windows_release_name(17763), "Windows 10 1809")
  assert_eq(windows_release_name(17800), "Windows 10 1809+")
  assert_eq(os_platform_label("windows6.0.6000"), "Windows Vista")
}

///|
test "ntddi_for_build and the target header" {
  assert_eq(ntddi_for_build(17763), (0x0A000006U, "NTDDI_WIN10_RS5"))
  assert_eq(ntddi_for_build(19045), (0x0A000008U, "NTDDI_WIN10_VB"))
  assert_eq(ntddi_for_build(10240), (0x0A000000U, "NTDDI_WIN10"))
  let h = emit_target_header(17763)
  assert_true(h.contains("#define WIN32_MIN_OS_BUILD 17763"))
  assert_true(h.contains("0x0A000006"))
  assert_true(h.contains("_WIN32_WINNT"))
}

///|
test "WinRT contract versions map to builds" {
  let uac = "Windows.Foundation.UniversalApiContract"
  assert_eq(contract_build(uac, 7), Some(17763))
  assert_eq(contract_build(uac, 10), Some(19041))
  assert_false(contract_above_floor(uac, 7, 17763))
  assert_true(contract_above_floor(uac, 10, 17763))
  assert_false(
    contract_above_floor("Windows.Foundation.FoundationContract", 1, 17763),
  )
  // Unknown contracts are guarded beyond v1.
  assert_true(contract_above_floor("Contoso.Contract", 2, 17763))
  assert_false(contract_above_floor("Contoso.Contract", 1, 17763))
}

///|
fn min_os_test_ir() -> UnitIr {
  {
    schema: "mbtwin-ir5",
    source: "t",
    methods: [
      {
        name: "GetNetworkConnectivityHint",
        dll: "IPHLPAPI.dll",
        ret: ty_named("u4", "WIN32_ERROR"),
        ret_flags: 0,
        params: [
          make_param(
            "connectivityHint",
            ty_ptr(ty_valuetype("NL_NETWORK_CONNECTIVITY_HINT")),
            flags=PARAM_FLAG_OUT,
          ),
        ],
      },
      {
        name: "GetTickCount64",
        dll: "KERNEL32.dll",
        ret: ty_simple("u8"),
        ret_flags: 0,
        params: [],
      },
      {
        name: "Sleep",
        dll: "KERNEL32.dll",
        ret: ty_void(),
        ret_flags: 0,
        params: [make_param("dwMilliseconds", ty_simple("u4"))],
      },
    ],
    struct_sizes: Map([("NL_NETWORK_CONNECTIVITY_HINT", 16)]),
    constants: [],
    struct_offsets: [],
    interfaces: [],
    doc_urls: Map([]),
    last_error: Map([]),
    min_os: Map([
      ("GetNetworkConnectivityHint", "windows10.0.19041"),
      ("GetTickCount64", "windows6.0.6000"),
    ]),
    guids: [],
    property_keys: [],
    struct_fields: [],
    bitfields: [],
  }
}

///|
test "lazy_methods picks APIs above the floor ([since] overrides win)" {
  let ir = min_os_test_ir()
  assert_eq(lazy_methods(ir, 17763, Map([])), ["GetNetworkConnectivityHint"])
  assert_eq(lazy_methods(ir, 19041, Map([])), [])
  assert_eq(lazy_methods(ir, 17763, Map([("Sleep", 18362)])), [
    "GetNetworkConnectivityHint", "Sleep",
  ])
  assert_eq(lazy_methods(ir, 0, Map([("Sleep", 18362)])), [])
}

///|
test "emit_mbt binds above-floor APIs lazily, never as a static extern" {
  let ir = min_os_test_ir()
  let out = emit_mbt(ir, "Netioapi", min_build=17763)
  assert_false(out.contains("= \"GetNetworkConnectivityHint\""))
  assert_true(out.contains("win32_lazy_Netioapi_GetNetworkConnectivityHint"))
  assert_true(
    out.contains(
      "@Win32Runtime.requires_windows(\"GetNetworkConnectivityHint\", 19041)",
    ),
  )
  assert_true(
    out.contains(
      "/// Since: Windows 10 2004 (build 19041) (floor build 17763); older systems raise Win32Failure (is_unavailable()).",
    ),
  )
  assert_true(
    out.contains("pub fn get_network_connectivity_hint_available() -> Bool {"),
  )
  // Floor-or-older APIs stay static.
  assert_true(out.contains("= \"GetTickCount64\""))
  let c = emit_lazy_c(
    ir,
    "Netioapi",
    ["GetNetworkConnectivityHint"],
    Map([("GetNetworkConnectivityHint", 19041)]),
  )
  assert_true(c.contains("win32_lazy_resolve"))
  assert_true(c.contains("\"GetNetworkConnectivityHint\""))
}

///|
test "WinRT doc helpers" {
  assert_eq(winrt_class_of_iface("IStorageFileStatics2"), "StorageFile")
  assert_eq(winrt_class_of_iface("IJsonValue"), "JsonValue")
  assert_eq(winrt_class_of_iface("IUriRuntimeClassFactory"), "UriRuntimeClass")
  assert_eq(
    winrt_member_link("Windows.Storage.IStorageFile", "CopyAsync"),
    "/// Docs: <https://learn.microsoft.com/uwp/api/windows.storage.istoragefile.copyasync>\n",
  )
  assert_eq(
    winrt_member_link(
      "Windows.Foundation.Collections.IVector\u{60}1", "get_Size",
    ),
    "/// Docs: <https://learn.microsoft.com/uwp/api/windows.foundation.collections.ivector-1.size>\n",
  )
  // Lookups are off outside `generate`.
  assert_eq(win32_doc("GetTickCount64"), ("", ""))
  assert_eq(doc_line(""), "")
  assert_eq(doc_line("Sleeps."), "/// Sleeps.\n")
}

///|
#borrow(path)
extern "C" fn win32_docs_available(path : String) -> Int32 = "win32_docs_available"

///|
test "docs TSV binary search (prefix keys, tabs, misses)" {
  let dir = match @env.get_env_var("TMPDIR") {
    Some(d) if !d.is_empty() => d
    _ => "/tmp"
  }
  let path = dir + "/win32tools_docs_wbtest.tsv"
  // Sorted by bytes: "Get" < "GetA" < "GetA.B" < "GetAB" < "IFoo.Bar".
  let rows = "Get\tg\nGetA\tsum a\thttps://x/a\nGetA.B\tdotted\nGetAB\tab\nIFoo.Bar\tbar summary\n"
  assert_eq(win32_write_utf8_file(path, rows), 0)
  assert_eq(win32_docs_available(path), 1)
  assert_eq(win32_docs_lookup(path, "Get"), "g")
  assert_eq(win32_docs_lookup(path, "GetA"), "sum a\thttps://x/a")
  assert_eq(win32_docs_lookup(path, "GetA.B"), "dotted")
  assert_eq(win32_docs_lookup(path, "GetAB"), "ab")
  assert_eq(win32_docs_lookup(path, "IFoo.Bar"), "bar summary")
  assert_eq(win32_docs_lookup(path, "Ge"), "")
  assert_eq(win32_docs_lookup(path, "GetABC"), "")
  assert_eq(win32_docs_lookup(path, "Zzz"), "")
  assert_eq(win32_docs_available(path + ".missing"), 0)
}
