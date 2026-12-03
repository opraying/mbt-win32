///|
fn find_iface(ir : UnitIr, name : String) -> InterfaceIr? {
  for iface in ir.interfaces {
    if iface.name == name {
      return Some(iface)
    }
  }
  None
}

///|
fn find_com_method(iface : InterfaceIr, slot : Int32) -> ComMethodIr? {
  for m in iface.methods {
    if m.slot == slot {
      return Some(m)
    }
  }
  None
}

///|
test "parse_config parses optional interfaces section (array, multiline, bool)" {
  let toml =
    #|[unit]
    #|framework = "Dxgi"
    #|
    #|[allowlist]
    #|CreateDXGIFactory1 = true
    #|
    #|[interfaces]
    #|names = ["IUnknown", "IDXGIObject", "IDXGIFactory", "IDXGIFactory1"]
    #|
  let cfg = parse_config(toml)
  assert_eq(cfg.interfaces.length(), 4)
  assert_eq(cfg.interfaces[0], "IUnknown")
  assert_eq(cfg.interfaces[1], "IDXGIObject")
  assert_eq(cfg.interfaces[2], "IDXGIFactory")
  assert_eq(cfg.interfaces[3], "IDXGIFactory1")

  let multi =
    #|[unit]
    #|framework = "D2d1"
    #|[interfaces]
    #|names = [
    #|  "IUnknown",
    #|  "ID2D1Factory",
    #|]
    #|
  let cfg2 = parse_config(multi)
  assert_eq(cfg2.interfaces.length(), 2)
  assert_eq(cfg2.interfaces[0], "IUnknown")
  assert_eq(cfg2.interfaces[1], "ID2D1Factory")

  let bool_style =
    #|[unit]
    #|framework = "Dxgi"
    #|[interfaces]
    #|IDXGIFactory = true
    #|
  let cfg3 = parse_config(bool_style)
  assert_eq(cfg3.interfaces.length(), 1)
  assert_eq(cfg3.interfaces[0], "IDXGIFactory")

  // Omitted [interfaces] stays empty (100% backwards-compatible).
  let legacy = parse_config(
    "[unit]\nframework = \"Sysinfoapi\"\n[allowlist]\nGetTickCount = true\n",
  )
  assert_eq(legacy.interfaces.length(), 0)
}

///|
test "ir_cache_path changes when interfaces change and uses wir6" {
  let p0 = ir_cache_path(
    "metadata/win32/sysinfoapi.rdl",
    ["GetTickCount"],
    "Sysinfoapi",
  )
  let p1 = ir_cache_path(
    "metadata/win32/sysinfoapi.rdl",
    ["GetTickCount"],
    "Sysinfoapi",
    ifaces=["IUnknown"],
  )
  let p2 = ir_cache_path(
    "metadata/win32/sysinfoapi.rdl",
    ["GetTickCount"],
    "Sysinfoapi",
    ifaces=["IUnknown", "IDXGIFactory"],
  )
  assert_true(p0.contains("/v\{IR_CACHE_SCHEMA}/"))
  assert_true(p0 != p1)
  assert_true(p1 != p2)
  assert_true(p0 != p2)
}

///|
test "wir5 roundtrip preserves COM interfaces, GUIDs, and vtable slots" {
  let ir : UnitIr = {
    schema: "mbtwin-ir5",
    source: "test.winmd",
    methods: [],
    struct_sizes: Map([]),
    constants: [],
    struct_offsets: [],
    interfaces: [
      {
        name: "ITest",
        ns: "Windows.Win32.Test",
        guid: Some({
          data1: 0x12345678U,
          data2: 0x9ABC,
          data3: 0xDEF0,
          data4: [
            b'\x11', b'\x22', b'\x33', b'\x44', b'\x55', b'\x66', b'\x77', b'\x88',
          ],
        }),
        base: "IUnknown",
        methods: [
          {
            slot: 0,
            name: "QueryInterface",
            ret: ty_valuetype("HRESULT"),
            params: [
              { name: "riid", ty: ty_ptr(ty_valuetype("Guid")), flags: 0, },
              { name: "ppvObject", ty: ty_ptr(ty_ptr(ty_void())), flags: 0, },
            ],
          },
          { slot: 1, name: "AddRef", ret: ty_simple("u4"), params: [], },
          { slot: 2, name: "Release", ret: ty_simple("u4"), params: [], },
          {
            slot: 3,
            name: "DoWork",
            ret: ty_valuetype("HRESULT"),
            params: [
              { name: "index", ty: ty_simple("u4"), flags: 0, },
              { name: "target", ty: ty_class("IUnknown"), flags: 0, },
            ],
          },
        ],
      },
    ],
    doc_urls: Map([]),
    last_error: Map([]),
    min_os: Map([]),
    guids: [],
    property_keys: [],
    struct_fields: [],
    bitfields: [],
  }
  let bytes = ir.to_hir_bytes()
  let back = match UnitIr::from_hir_bytes(bytes) {
    Err(e) => abort(e)
    Ok(x) => x
  }
  assert_eq(back.interfaces.length(), 1)
  let iface = back.interfaces[0]
  assert_eq(iface.name, "ITest")
  assert_eq(iface.base, "IUnknown")
  assert_eq(iface.methods.length(), 4)
  assert_eq(iface.methods[3].slot, 3)
  assert_eq(iface.methods[3].name, "DoWork")
  assert_eq(iface.methods[3].params[1].ty.kind, "class")
  match iface.guid {
    None => abort("missing guid")
    Some(g) =>
      assert_eq(format_guid_uuid(g), "12345678-9abc-def0-1122-334455667788")
  }
}

///|
test "emit_mbt skips >6 params and unsupported by-value structs with comments, and emits no Win32Runtime without interfaces" {
  let no_iface_ir : UnitIr = {
    schema: "mbtwin-ir5",
    source: "test",
    methods: [
      {
        name: "GetTickCount",
        dll: "KERNEL32.dll",
        ret: ty_simple("u4"),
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
  let no_iface_mbt = emit_mbt(no_iface_ir, "Sysinfoapi")
  assert_true(!no_iface_mbt.contains("@Win32Runtime"))

  let edge_ir : UnitIr = {
    schema: "mbtwin-ir5",
    source: "test",
    methods: [],
    struct_sizes: Map([]),
    constants: [],
    struct_offsets: [],
    interfaces: [
      {
        name: "IEdge",
        ns: "Test",
        guid: None,
        base: "IUnknown",
        methods: [
          {
            slot: 3,
            name: "TooMany",
            ret: ty_valuetype("HRESULT"),
            params: [
              { name: "a0", ty: ty_simple("u4"), flags: 0, },
              { name: "a1", ty: ty_simple("u4"), flags: 0, },
              { name: "a2", ty: ty_simple("u4"), flags: 0, },
              { name: "a3", ty: ty_simple("u4"), flags: 0, },
              { name: "a4", ty: ty_simple("u4"), flags: 0, },
              { name: "a5", ty: ty_simple("u4"), flags: 0, },
              { name: "a6", ty: ty_simple("u4"), flags: 0, },
            ],
          },
          {
            slot: 4,
            name: "BigStruct",
            ret: ty_valuetype("HRESULT"),
            params: [
              { name: "desc", ty: ty_valuetype("BIG_UNKNOWN_DESC"), flags: 0, },
            ],
          },
        ],
      },
    ],
    doc_urls: Map([]),
    last_error: Map([]),
    min_os: Map([]),
    guids: [],
    property_keys: [],
    struct_fields: [],
    bitfields: [],
  }
  let mbt = emit_mbt(edge_ir, "Edge")
  assert_true(
    mbt.contains(
      "pub fn IEdge::too_many(self : IEdge, a0 : UInt32, a1 : UInt32, a2 : UInt32, a3 : UInt32, a4 : UInt32, a5 : UInt32, a6 : UInt32) -> Int32 {\n  self.0.call7(3, a0.to_uint64(), a1.to_uint64(), a2.to_uint64(), a3.to_uint64(), a4.to_uint64(), a5.to_uint64(), a6.to_uint64())\n}",
    ),
  )
  assert_true(
    mbt.contains("pub extend IEdge with @Win32Runtime.AsComPtr::{tap}"),
  )
  assert_true(
    mbt.contains(
      "// skipped IEdge::BigStruct (vtable[4]): unsupported param desc (valuetype:BIG_UNKNOWN_DESC)",
    ),
  )
}

///|
test "winmd real extraction for IUnknown, IDXGIObject, IDXGIFactory, IDXGIFactory1, ID2D1Factory" {
  let winmd = "_cache/Windows.Win32.winmd"
  if win32_file_exists(winmd) == 0 {
    return
  }
  let want = [
    "IUnknown", "IDXGIObject", "IDXGIFactory", "IDXGIFactory1", "ID2D1Factory",
  ]
  let wir = winmd_ir_wir(winmd, [], ifaces=want)
  assert_true(wir.length() > 0)
  let ir = match UnitIr::from_hir_bytes(wir) {
    Err(e) => abort(e)
    Ok(x) => x
  }
  assert_eq(ir.interfaces.length(), 5)

  // Verify JSON path produces identical interfaces.
  let json = winmd_ir_json(winmd, [], ifaces=want)
  let ir_json = match UnitIr::from_json_text(json, Map([])) {
    Err(e) => abort(e)
    Ok(x) => x
  }
  assert_eq(ir_json.interfaces.length(), 5)

  // 1. IUnknown
  let iu = find_iface(ir, "IUnknown").unwrap()
  assert_eq(iu.base, "")
  assert_eq(
    format_guid_uuid(iu.guid.unwrap()),
    "00000000-0000-0000-c000-000000000046",
  )
  assert_eq(iu.methods.length(), 3)
  assert_eq(find_com_method(iu, 0).unwrap().name, "QueryInterface")
  assert_eq(find_com_method(iu, 1).unwrap().name, "AddRef")
  assert_eq(find_com_method(iu, 2).unwrap().name, "Release")

  // 2. IDXGIObject (inherits IUnknown)
  let dxgi_obj = find_iface(ir, "IDXGIObject").unwrap()
  assert_eq(dxgi_obj.base, "IUnknown")
  assert_eq(
    format_guid_uuid(dxgi_obj.guid.unwrap()),
    "aec22fb8-76f3-4639-9be0-28eb43a67a2e",
  )
  assert_eq(dxgi_obj.methods.length(), 7)
  assert_eq(find_com_method(dxgi_obj, 0).unwrap().name, "QueryInterface")
  assert_eq(find_com_method(dxgi_obj, 3).unwrap().name, "SetPrivateData")
  assert_eq(
    find_com_method(dxgi_obj, 4).unwrap().name,
    "SetPrivateDataInterface",
  )
  assert_eq(find_com_method(dxgi_obj, 5).unwrap().name, "GetPrivateData")
  assert_eq(find_com_method(dxgi_obj, 6).unwrap().name, "GetParent")

  // 3. IDXGIFactory (inherits IDXGIObject -> IUnknown)
  let dxgi_fac = find_iface(ir, "IDXGIFactory").unwrap()
  assert_eq(dxgi_fac.base, "IDXGIObject")
  assert_eq(
    format_guid_uuid(dxgi_fac.guid.unwrap()),
    "7b7166ec-21c7-44ae-b21a-c9ae321ae369",
  )
  assert_eq(dxgi_fac.methods.length(), 12)
  assert_eq(find_com_method(dxgi_fac, 7).unwrap().name, "EnumAdapters")
  assert_eq(find_com_method(dxgi_fac, 8).unwrap().name, "MakeWindowAssociation")
  assert_eq(find_com_method(dxgi_fac, 9).unwrap().name, "GetWindowAssociation")
  assert_eq(find_com_method(dxgi_fac, 10).unwrap().name, "CreateSwapChain")
  assert_eq(
    find_com_method(dxgi_fac, 11).unwrap().name,
    "CreateSoftwareAdapter",
  )

  // 4. IDXGIFactory1 (inherits IDXGIFactory -> IDXGIObject -> IUnknown)
  let dxgi_fac1 = find_iface(ir, "IDXGIFactory1").unwrap()
  assert_eq(dxgi_fac1.base, "IDXGIFactory")
  assert_eq(
    format_guid_uuid(dxgi_fac1.guid.unwrap()),
    "770aae78-f26f-4dba-a829-253c83d1b387",
  )
  assert_eq(dxgi_fac1.methods.length(), 14)
  assert_eq(find_com_method(dxgi_fac1, 12).unwrap().name, "EnumAdapters1")
  assert_eq(find_com_method(dxgi_fac1, 13).unwrap().name, "IsCurrent")

  // 5. ID2D1Factory (inherits IUnknown)
  let d2d = find_iface(ir, "ID2D1Factory").unwrap()
  assert_eq(d2d.base, "IUnknown")
  assert_eq(
    format_guid_uuid(d2d.guid.unwrap()),
    "06152247-6f50-465a-9245-118bfd3b6007",
  )
  assert_true(d2d.methods.length() >= 15)
  assert_eq(find_com_method(d2d, 0).unwrap().name, "QueryInterface")
  assert_eq(find_com_method(d2d, 3).unwrap().name, "ReloadSystemMetrics")
  assert_eq(find_com_method(d2d, 4).unwrap().name, "GetDesktopDpi")

  // Verify emitted MoonBit code shape.
  let mbt = emit_mbt(ir, "Dxgi")
  assert_true(mbt.contains("pub fn iid_i_unknown() -> @Win32Runtime.Guid"))
  assert_true(mbt.contains("pub fn iid_idxgi_object() -> @Win32Runtime.Guid"))
  assert_true(mbt.contains("pub fn iid_idxgi_factory() -> @Win32Runtime.Guid"))
  assert_true(mbt.contains("pub fn iid_idxgi_factory1() -> @Win32Runtime.Guid"))
  assert_true(mbt.contains("pub fn iid_id2d1_factory() -> @Win32Runtime.Guid"))
  assert_true(mbt.contains("0x770AAE78U"))
  assert_true(mbt.contains("0x06152247U"))
  assert_true(mbt.contains("pub struct IDXGIFactory(@Win32Runtime.ComPtr)"))
  assert_true(mbt.contains("pub fn IDXGIFactory::from_com_ptr("))
  assert_true(mbt.contains("pub fn IDXGIFactory::from_raw("))
  assert_true(mbt.contains("pub fn IDXGIFactory::as_com_ptr("))
  assert_true(mbt.contains("pub fn IDXGIFactory::raw_ptr("))
  assert_true(mbt.contains("pub fn IDXGIFactory::release("))
  assert_true(
    mbt.contains("pub extend IDXGIFactory with @Win32Runtime.AsComPtr::{tap}"),
  )
  assert_true(mbt.contains("pub fn IDXGIFactory::enum_adapters("))
  assert_true(mbt.contains("self.0.call2(7,"))
  assert_true(mbt.contains("pub fn IDXGIFactory1::enum_adapters1("))
  assert_true(mbt.contains("self.0.call2(12,"))
  assert_true(
    mbt.contains(
      "pub fn IDXGIFactory1::is_current(self : IDXGIFactory1) -> Int32 {\n  self.0.call0(13)\n}",
    ),
  )
  assert_true(
    mbt.contains(
      "pub fn ID2D1Factory::reload_system_metrics(self : ID2D1Factory) -> Int32 {\n  self.0.call0(3)\n}",
    ),
  )
  assert_true(mbt.contains("pub fn ID2D1Factory::get_desktop_dpi("))
  assert_true(mbt.contains("ignore(self.0.call2(4,"))
  // Verify `module` keyword is escaped in CreateSoftwareAdapter (no [0035] warning).
  assert_true(
    mbt.contains(
      "pub fn IDXGIFactory::create_software_adapter(self : IDXGIFactory, module_ : UInt64, pp_adapter : UInt64) -> Int32",
    ),
  )
}

///|
test "is_mbt_keyword and sanitize_param_name escape MoonBit v0.10.20 keywords" {
  let kws = [
    "using", "declare", "raise", "noraise", "async", "test", "extern", "trait", "impl",
    "derive", "suberror", "is", "as", "in", "mut", "let", "fn", "pub", "priv", "struct",
    "enum", "type", "typealias", "const", "letrec", "loop", "while", "for", "break",
    "continue", "return", "if", "else", "match", "try", "catch", "throw", "defer",
    "import", "package", "module", "readonly", "where", "lexmatch", "ref", "super",
    "local",
  ]
  for kw in kws {
    assert_true(is_mbt_keyword(kw))
    assert_eq(sanitize_param_name(kw), kw + "_")
  }
  assert_eq(sanitize_param_name("Module"), "module_")
  assert_eq(sanitize_param_name("Package"), "package_")
  assert_eq(sanitize_param_name("count"), "count")
}

///|
test "emit_mbt disambiguates overloaded COM methods, keyword names, and duplicate params" {
  let ir : UnitIr = {
    schema: "mbtwin-ir5",
    source: "test",
    methods: [
      {
        name: "TestDupParams",
        dll: "KERNEL32.dll",
        ret: ty_simple("u4"),
        ret_flags: 0,
        params: [
          { name: "x_2", ty: ty_simple("u4"), flags: 0, },
          { name: "x", ty: ty_simple("u4"), flags: 0, },
          { name: "x", ty: ty_simple("u4"), flags: 0, },
          { name: "Module", ty: ty_simple("usize"), flags: 0, },
        ],
      },
    ],
    struct_sizes: Map([]),
    constants: [],
    struct_offsets: [],
    interfaces: [
      {
        name: "IOverload",
        ns: "Test",
        guid: None,
        base: "IUnknown",
        methods: [
          {
            slot: 3,
            name: "DrawLine",
            ret: ty_void(),
            params: [
              { name: "x_2", ty: ty_simple("u4"), flags: 0, },
              { name: "x", ty: ty_simple("u4"), flags: 0, },
              { name: "x", ty: ty_simple("u4"), flags: 0, },
            ],
          },
          {
            slot: 4,
            name: "DrawLine",
            ret: ty_void(),
            params: [
              { name: "module", ty: ty_simple("u4"), flags: 0, },
              { name: "name", ty: ty_valuetype("HSTRING"), flags: 0, },
            ],
          },
          { slot: 5, name: "Module", ret: ty_simple("u4"), params: [], },
        ],
      },
    ],
    doc_urls: Map([]),
    last_error: Map([]),
    min_os: Map([]),
    guids: [],
    property_keys: [],
    struct_fields: [],
    bitfields: [],
  }
  let mbt = emit_mbt(ir, "Overload")
  // Regular method duplicate param + keyword escaping
  assert_true(
    mbt.contains(
      "pub extern \"C\" fn test_dup_params(x_2 : UInt32, x : UInt32, x_3 : UInt32, module_ : UInt64) -> UInt32",
    ),
  )
  // COM overloaded method disambiguation + duplicate param + keyword + HSTRING
  assert_true(
    mbt.contains(
      "pub fn IOverload::draw_line(self : IOverload, x_2 : UInt32, x : UInt32, x_3 : UInt32) -> Unit",
    ),
  )
  assert_true(
    mbt.contains(
      "pub fn IOverload::draw_line_v4(self : IOverload, module_ : UInt32, name : UInt64) -> Unit",
    ),
  )
  assert_true(
    mbt.contains("pub fn IOverload::module_(self : IOverload) -> UInt32"),
  )
}

///|
test "winmd real extraction for IInspectable, IDXGIAdapter1, ID2D1Factory, IDWriteFactory, ID3D11Device, IWICImagingFactory" {
  let winmd = "_cache/Windows.Win32.winmd"
  if win32_file_exists(winmd) == 0 {
    return
  }
  let want = [
    "IInspectable", "IDXGIAdapter1", "ID2D1Factory", "IDWriteFactory", "ID3D11Device",
    "IWICImagingFactory",
  ]
  let wir = winmd_ir_wir(winmd, [], ifaces=want)
  let ir = match UnitIr::from_hir_bytes(wir) {
    Err(e) => abort(e)
    Ok(x) => x
  }
  assert_eq(ir.interfaces.length(), 6)

  // 1. IInspectable (WinRT base interface, slots 0..5)
  let insp = find_iface(ir, "IInspectable").unwrap()
  assert_eq(insp.base, "IUnknown")
  assert_eq(
    format_guid_uuid(insp.guid.unwrap()),
    "af86e2e0-b12d-4c6a-9c5a-d7aa65101e90",
  )
  assert_eq(insp.methods.length(), 6)
  assert_eq(find_com_method(insp, 0).unwrap().name, "QueryInterface")
  assert_eq(find_com_method(insp, 1).unwrap().name, "AddRef")
  assert_eq(find_com_method(insp, 2).unwrap().name, "Release")
  assert_eq(find_com_method(insp, 3).unwrap().name, "GetIids")
  assert_eq(find_com_method(insp, 4).unwrap().name, "GetRuntimeClassName")
  assert_eq(find_com_method(insp, 5).unwrap().name, "GetTrustLevel")

  // 2. IDXGIAdapter1 (inherits IDXGIAdapter -> IDXGIObject -> IUnknown)
  let ad1 = find_iface(ir, "IDXGIAdapter1").unwrap()
  assert_eq(ad1.base, "IDXGIAdapter")
  assert_eq(
    format_guid_uuid(ad1.guid.unwrap()),
    "29038f61-3839-4626-91fd-086879011a05",
  )
  assert_true(ad1.methods.length() >= 11)
  assert_eq(find_com_method(ad1, 10).unwrap().name, "GetDesc1")

  // 3. IDWriteFactory
  let dw = find_iface(ir, "IDWriteFactory").unwrap()
  assert_eq(dw.base, "IUnknown")
  assert_eq(
    format_guid_uuid(dw.guid.unwrap()),
    "b859ee5a-d838-4b5b-a2e8-1adc7d93db48",
  )
  assert_true(dw.methods.length() >= 20)

  // 4. ID3D11Device
  let d3d = find_iface(ir, "ID3D11Device").unwrap()
  assert_eq(d3d.base, "IUnknown")
  assert_eq(
    format_guid_uuid(d3d.guid.unwrap()),
    "db6f6ddb-ac77-4e88-8253-819df9bbf140",
  )
  assert_true(d3d.methods.length() >= 40)

  // 5. IWICImagingFactory
  let wic = find_iface(ir, "IWICImagingFactory").unwrap()
  assert_eq(wic.base, "IUnknown")
  assert_eq(
    format_guid_uuid(wic.guid.unwrap()),
    "ec5ec8a9-c395-4314-9c77-54d7a935ff70",
  )
  assert_true(wic.methods.length() >= 25)

  // Verify emitted MoonBit code has no duplicate method definitions and no unescaped `module :`
  let mbt = emit_mbt(ir, "ComAudit")
  assert_true(mbt.contains("pub fn iid_i_inspectable() -> @Win32Runtime.Guid"))
  assert_true(mbt.contains("pub fn IInspectable::get_iids("))
  assert_true(mbt.contains("pub fn IInspectable::get_runtime_class_name("))
  assert_true(mbt.contains("pub fn IInspectable::get_trust_level("))
  assert_true(mbt.contains("pub fn IDXGIAdapter1::get_desc1("))
  assert_true(!mbt.contains(" module : "))
  let seen_defs : Map[String, Bool] = Map([])
  for line_sv in mbt.split("\n") {
    let line = line_sv.to_owned()
    if line.has_prefix("pub fn ") {
      let rest = line[7:].to_owned()
      match rest.find("(") {
        Some(idx) => {
          let sig_name = rest[:idx].to_owned()
          assert_true(!seen_defs.contains(sig_name))
          seen_defs.set(sig_name, true)
        }
        None => ()
      }
    }
  }
}

///|
test "COM emit omits tap from AsComPtr extend when interface already defines Tap" {
  let ir : UnitIr = {
    schema: "mbtwin-ir5",
    source: "test",
    methods: [],
    struct_sizes: Map([]),
    constants: [],
    struct_offsets: [],
    interfaces: [
      {
        name: "ITap",
        ns: "Test",
        guid: None,
        base: "IUnknown",
        methods: [{ slot: 3, name: "Tap", ret: ty_void(), params: [], }],
      },
    ],
    doc_urls: Map([]),
    last_error: Map([]),
    min_os: Map([]),
    guids: [],
    property_keys: [],
    struct_fields: [],
    bitfields: [],
  }
  let mbt = emit_mbt(ir, "Tap")
  assert_true(mbt.contains("pub fn ITap::tap(self : ITap) -> Unit"))
  assert_false(mbt.contains("pub extend ITap with @Win32Runtime.AsComPtr::"))
}

///|
test "COM checked [Out] void** maps to ComPtr only with ComOutPtr or prior GUID*, else UInt64" {
  let ty_hresult : TypeIr = { kind: "i4", name: "HRESULT", inner: None, }
  let ty_bool : TypeIr = { kind: "i4", name: "BOOL", inner: None, }
  let ty_void_pp = ty_ptr(ty_ptr(ty_void()))
  let ir : UnitIr = {
    schema: "mbtwin-ir5",
    source: "test",
    methods: [],
    struct_sizes: Map([]),
    constants: [],
    struct_offsets: [],
    interfaces: [
      {
        name: "IFontFaceDemo",
        ns: "Test",
        guid: None,
        base: "IUnknown",
        methods: [
          {
            // Non-COM raw out void** (IDWriteFontFace::TryGetFontTable pattern)
            slot: 3,
            name: "TryGetFontTable",
            ret: ty_hresult,
            params: [
              make_param("openTypeTableTag", {
                kind: "u4",
                name: "",
                inner: None,
              }),
              make_param("tableData", ty_void_pp, flags=PARAM_FLAG_OUT),
              make_param(
                "tableSize",
                ty_ptr({ kind: "u4", name: "", inner: None, }),
                flags=PARAM_FLAG_OUT,
              ),
              make_param("tableContext", ty_void_pp, flags=PARAM_FLAG_OUT),
              make_param("exists", ty_ptr(ty_bool), flags=PARAM_FLAG_OUT),
            ],
          },
          {
            // Explicit [ComOutPtr] without preceding GUID*
            slot: 4,
            name: "GetComByFlag",
            ret: ty_hresult,
            params: [
              make_param(
                "ppv",
                ty_void_pp,
                flags=PARAM_FLAG_OUT | PARAM_FLAG_COM_OUT_PTR,
              ),
            ],
          },
          {
            // Preceding GUID* (riid) QueryInterface / Create* pattern
            slot: 5,
            name: "CreateService",
            ret: ty_hresult,
            params: [
              make_param("riid", ty_ptr(ty_valuetype("GUID"))),
              make_param("ppvObject", ty_void_pp, flags=PARAM_FLAG_OUT),
            ],
          },
        ],
      },
    ],
    doc_urls: Map([]),
    last_error: Map([]),
    min_os: Map([]),
    guids: [],
    property_keys: [],
    struct_fields: [],
    bitfields: [],
  }
  let mbt = emit_mbt(ir, "VoidOutTest")
  // Raw void** -> UInt64 (never wrapped in ComPtr whose finalizer calls Release!)
  assert_true(
    mbt.contains(
      "pub fn IFontFaceDemo::try_get_font_table_checked(self : IFontFaceDemo, open_type_table_tag : UInt32) -> (UInt64, UInt32, UInt64, Bool) raise @Win32Runtime.Win32Failure",
    ),
  )
  // Explicit PARAM_FLAG_COM_OUT_PTR -> ComPtr
  assert_true(
    mbt.contains(
      "pub fn IFontFaceDemo::get_com_by_flag_checked(self : IFontFaceDemo) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure",
    ),
  )
  // Preceding GUID* (riid) -> ComPtr
  assert_true(
    mbt.contains(
      "pub fn IFontFaceDemo::create_service_checked(self : IFontFaceDemo, riid : UInt64) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure",
    ),
  )
}
