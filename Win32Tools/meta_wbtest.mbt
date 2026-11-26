///|
test "parse_config parses optional constants and enums sections" {
  let toml =
    #|[unit]
    #|framework = "Winuser"
    #|
    #|[allowlist]
    #|RegisterClassExW = true
    #|GetMessageW = true
    #|
    #|[constants]
    #|WM_DESTROY = true
    #|WM_PAINT = true
    #|
    #|[enums]
    #|SHOW_WINDOW_CMD = true
    #|COINIT = true
    #|
  let cfg = parse_config(toml)
  assert_eq(cfg.framework, "Winuser")
  assert_eq(cfg.allowlist.length(), 2)
  assert_eq(cfg.constants.length(), 2)
  assert_eq(cfg.constants[0], "WM_DESTROY")
  assert_eq(cfg.constants[1], "WM_PAINT")
  assert_eq(cfg.enums.length(), 2)
  assert_eq(cfg.enums[0], "SHOW_WINDOW_CMD")
  assert_eq(cfg.enums[1], "COINIT")

  // Omitted sections stay empty (100% backwards-compatible).
  let legacy = parse_config(
    "[unit]\nframework = \"Sysinfoapi\"\n[allowlist]\nGetTickCount = true\n",
  )
  assert_eq(legacy.constants.length(), 0)
  assert_eq(legacy.enums.length(), 0)
}

///|
test "wir3 roundtrip preserves constants and struct_offsets" {
  let ir : UnitIr = {
    schema: "mbtwin-ir3",
    source: "test.winmd",
    methods: [
      {
        name: "GetWindowRect",
        dll: "USER32.dll",
        ret: ty_valuetype("BOOL"),
        ret_flags: 0,
        params: [
          { name: "hWnd", ty: ty_valuetype("HWND"), flags: 0, },
          { name: "lpRect", ty: ty_ptr(ty_valuetype("RECT")), flags: 0, },
        ],
      },
    ],
    struct_sizes: Map([("RECT", 16)]),
    constants: [
      { name: "E_FAIL", ty: "i32", value: "-2147467259", },
      { name: "WM_DESTROY", ty: "u32", value: "2", },
      { name: "NEG_I64", ty: "i64", value: "-9223372036854775808", },
      { name: "MAX_U64", ty: "u64", value: "18446744073709551615", },
    ],
    struct_offsets: [
      { struct_name: "RECT", field_name: "left", offset: 0, },
      { struct_name: "RECT", field_name: "top", offset: 4, },
      { struct_name: "RECT", field_name: "right", offset: 8, },
      { struct_name: "RECT", field_name: "bottom", offset: 12, },
    ],
    interfaces: [],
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
  assert_eq(back.schema, "mbtwin-ir3")
  assert_eq(back.constants.length(), 4)
  assert_eq(back.constants[0].name, "E_FAIL")
  assert_eq(back.constants[0].ty, "i32")
  assert_eq(back.constants[0].value, "-2147467259")
  assert_eq(back.constants[3].name, "MAX_U64")
  assert_eq(back.constants[3].ty, "u64")
  assert_eq(back.constants[3].value, "18446744073709551615")
  assert_eq(back.struct_offsets.length(), 4)
  assert_eq(back.struct_offsets[2].struct_name, "RECT")
  assert_eq(back.struct_offsets[2].field_name, "right")
  assert_eq(back.struct_offsets[2].offset, 8)
}

///|
test "ir_json parses constants and struct_offsets and handles legacy json" {
  let json =
    #|{
    #|  "schema": "mbtwin-ir3",
    #|  "source": "test",
    #|  "methods": [],
    #|  "struct_sizes": {"RECT": 16},
    #|  "constants": [
    #|    {"name": "S_OK", "ty": "i32", "value": "0"},
    #|    {"name": "WM_PAINT", "ty": "u32", "value": "15"}
    #|  ],
    #|  "struct_offsets": [
    #|    {"struct": "RECT", "field": "left", "offset": 0},
    #|    {"struct": "RECT", "field": "bottom", "offset": 12}
    #|  ]
    #|}
  let parsed = match UnitIr::from_json_text(json, Map([])) {
    Err(e) => abort(e)
    Ok(x) => x
  }
  assert_eq(parsed.constants.length(), 2)
  assert_eq(parsed.constants[0].name, "S_OK")
  assert_eq(parsed.constants[1].value, "15")
  assert_eq(parsed.struct_offsets.length(), 2)
  assert_eq(parsed.struct_offsets[1].offset, 12)

  // Legacy JSON without constants / struct_offsets still parses cleanly.
  let legacy_json = "{\"schema\":\"mbtwin-ir2\",\"source\":\"old\",\"methods\":[]}"
  let legacy = match UnitIr::from_json_text(legacy_json, Map([])) {
    Err(e) => abort(e)
    Ok(x) => x
  }
  assert_eq(legacy.constants.length(), 0)
  assert_eq(legacy.struct_offsets.length(), 0)
}

///|
test "emit_mbt emits sorted constants and scoped struct offsets" {
  let ir : UnitIr = {
    schema: "mbtwin-ir3",
    source: "test",
    methods: [
      {
        name: "GetWindowRect",
        dll: "USER32.dll",
        ret: ty_valuetype("BOOL"),
        ret_flags: 0,
        params: [
          { name: "hWnd", ty: ty_valuetype("HWND"), flags: 0, },
          { name: "lpRect", ty: ty_ptr(ty_valuetype("RECT")), flags: 0, },
        ],
      },
    ],
    struct_sizes: Map([("RECT", 16), ("UNRELATED", 32)]),
    constants: [
      { name: "WM_TIMER", ty: "u32", value: "275", },
      { name: "E_FAIL", ty: "i32", value: "-2147467259", },
      { name: "BIG_I64", ty: "i64", value: "-42", },
      { name: "BIG_U64", ty: "u64", value: "18446744073709551615", },
      { name: "WM_TIMER", ty: "u32", value: "275", }, // duplicate should be deduped
    ],
    struct_offsets: [
      { struct_name: "RECT", field_name: "bottom", offset: 12, },
      { struct_name: "RECT", field_name: "left", offset: 0, },
      { struct_name: "UNRELATED", field_name: "x", offset: 0, },
    ],
    interfaces: [],
    doc_urls: Map([]),
    last_error: Map([]),
    min_os: Map([]),
    guids: [],
    property_keys: [],
    struct_fields: [],
    bitfields: [],
  }
  let mbt = emit_mbt(ir, "Winuser")
  assert_true(mbt.contains("pub const SIZEOF_RECT : Int = 16"))
  assert_true(mbt.contains("pub const OFF_RECT_left : Int = 0"))
  assert_true(mbt.contains("pub const OFF_RECT_bottom : Int = 12"))
  assert_true(!mbt.contains("OFF_UNRELATED_x"))
  assert_true(mbt.contains("pub const BIG_I64 : Int64 = -42L"))
  assert_true(
    mbt.contains("pub const BIG_U64 : UInt64 = 18446744073709551615UL"),
  )
  assert_true(mbt.contains("pub const E_FAIL : Int32 = -2147467259"))
  assert_true(mbt.contains("pub const WM_TIMER : UInt32 = 275U"))
  // Verify lexical sorting of constants: BIG_I64 < BIG_U64 < E_FAIL < WM_TIMER
  let i1 = mbt.find("pub const BIG_I64").unwrap()
  let i2 = mbt.find("pub const BIG_U64").unwrap()
  let i3 = mbt.find("pub const E_FAIL").unwrap()
  let i4 = mbt.find("pub const WM_TIMER").unwrap()
  assert_true(i1 < i2)
  assert_true(i2 < i3)
  assert_true(i3 < i4)
  // Verify offsets ordered by offset ascending within struct: left(0) < bottom(12)
  let o1 = mbt.find("OFF_RECT_left").unwrap()
  let o2 = mbt.find("OFF_RECT_bottom").unwrap()
  assert_true(o1 < o2)
}

///|
test "ir_cache_path changes when constants or enums change" {
  let p0 = ir_cache_path(
    "metadata/win32/sysinfoapi.rdl",
    ["GetTickCount"],
    "Sysinfoapi",
  )
  let p1 = ir_cache_path(
    "metadata/win32/sysinfoapi.rdl",
    ["GetTickCount"],
    "Sysinfoapi",
    consts=["WM_DESTROY"],
  )
  let p2 = ir_cache_path(
    "metadata/win32/sysinfoapi.rdl",
    ["GetTickCount"],
    "Sysinfoapi",
    enums=["SHOW_WINDOW_CMD"],
  )
  assert_true(p0.contains("/v\{IR_CACHE_SCHEMA}/"))
  assert_true(p0 != p1)
  assert_true(p1 != p2)
  assert_true(p0 != p2)
}

///|
fn find_const(ir : UnitIr, name : String) -> ConstIr? {
  for c in ir.constants {
    if c.name == name {
      return Some(c)
    }
  }
  None
}

///|
fn find_offset(
  ir : UnitIr,
  struct_name : String,
  field_name : String,
) -> Int32? {
  for o in ir.struct_offsets {
    if o.struct_name == struct_name && o.field_name == field_name {
      return Some(o.offset)
    }
  }
  None
}

///|
test "winmd extracts real win32 constants and enums via WIR3 and JSON" {
  let winmd = "_cache/Windows.Win32.winmd"
  if win32_file_exists(winmd) == 0 {
    return
  }
  let want_consts = [
    "WM_DESTROY", "WM_PAINT", "WM_TIMER", "WS_OVERLAPPEDWINDOW", "SW_SHOW", "SM_CXSCREEN",
    "COINIT_APARTMENTTHREADED", "NIM_ADD", "S_OK", "E_FAIL",
  ]
  let wir = winmd_ir_wir(winmd, [], consts=want_consts)
  let ir = match UnitIr::from_hir_bytes(wir) {
    Err(e) => abort(e)
    Ok(x) => x
  }
  assert_eq(ir.methods.length(), 0)
  assert_eq(ir.constants.length(), 10)
  assert_eq(find_const(ir, "WM_DESTROY").unwrap().ty, "u32")
  assert_eq(find_const(ir, "WM_DESTROY").unwrap().value, "2")
  assert_eq(find_const(ir, "WM_PAINT").unwrap().value, "15")
  assert_eq(find_const(ir, "WM_TIMER").unwrap().value, "275")
  assert_eq(find_const(ir, "WS_OVERLAPPEDWINDOW").unwrap().ty, "u32")
  assert_eq(find_const(ir, "WS_OVERLAPPEDWINDOW").unwrap().value, "13565952")
  assert_eq(find_const(ir, "SW_SHOW").unwrap().ty, "i32")
  assert_eq(find_const(ir, "SW_SHOW").unwrap().value, "5")
  assert_eq(find_const(ir, "SM_CXSCREEN").unwrap().value, "0")
  assert_eq(find_const(ir, "COINIT_APARTMENTTHREADED").unwrap().value, "2")
  assert_eq(find_const(ir, "NIM_ADD").unwrap().ty, "u32")
  assert_eq(find_const(ir, "NIM_ADD").unwrap().value, "0")
  assert_eq(find_const(ir, "S_OK").unwrap().ty, "i32")
  assert_eq(find_const(ir, "S_OK").unwrap().value, "0")
  assert_eq(find_const(ir, "E_FAIL").unwrap().ty, "i32")
  assert_eq(find_const(ir, "E_FAIL").unwrap().value, "-2147467259")

  // JSON path must match WIR3 path identically.
  let json = winmd_ir_json(winmd, [], consts=want_consts)
  let jir = match UnitIr::from_json_text(json, Map([])) {
    Err(e) => abort(e)
    Ok(x) => x
  }
  assert_eq(jir.constants.length(), 10)
  assert_eq(find_const(jir, "E_FAIL").unwrap().value, "-2147467259")
  assert_eq(find_const(jir, "WS_OVERLAPPEDWINDOW").unwrap().value, "13565952")

  // Enum allowlist extraction.
  let ewir = winmd_ir_wir(winmd, [], enums=["SHOW_WINDOW_CMD", "COINIT"])
  let eir = match UnitIr::from_hir_bytes(ewir) {
    Err(e) => abort(e)
    Ok(x) => x
  }
  assert_true(eir.constants.length() >= 10)
  assert_eq(find_const(eir, "SW_HIDE").unwrap().value, "0")
  assert_eq(find_const(eir, "SW_SHOW").unwrap().value, "5")
  assert_eq(find_const(eir, "COINIT_MULTITHREADED").unwrap().value, "0")
  assert_eq(find_const(eir, "COINIT_APARTMENTTHREADED").unwrap().value, "2")
}

///|
test "winmd extracts exact x64 struct sizes and field offsets for WNDCLASSEXW, MSG, SYSTEM_INFO, RECT" {
  let winmd = "_cache/Windows.Win32.winmd"
  if win32_file_exists(winmd) == 0 {
    return
  }
  let allow = [
    "RegisterClassExW", "GetMessageW", "GetSystemInfo", "GetWindowRect",
  ]
  let wir = winmd_ir_wir(winmd, allow)
  let ir = match UnitIr::from_hir_bytes(wir) {
    Err(e) => abort(e)
    Ok(x) => x
  }
  // Exact MSVC x64 struct sizes
  assert_eq(ir.struct_sizes.get("RECT").unwrap(), 16)
  assert_eq(ir.struct_sizes.get("SYSTEM_INFO").unwrap(), 48)
  assert_eq(ir.struct_sizes.get("WNDCLASSEXW").unwrap(), 80)
  assert_eq(ir.struct_sizes.get("MSG").unwrap(), 48)

  // RECT offsets
  assert_eq(find_offset(ir, "RECT", "left").unwrap(), 0)
  assert_eq(find_offset(ir, "RECT", "top").unwrap(), 4)
  assert_eq(find_offset(ir, "RECT", "right").unwrap(), 8)
  assert_eq(find_offset(ir, "RECT", "bottom").unwrap(), 12)

  // SYSTEM_INFO offsets
  assert_eq(find_offset(ir, "SYSTEM_INFO", "Anonymous").unwrap(), 0)
  assert_eq(find_offset(ir, "SYSTEM_INFO", "dwPageSize").unwrap(), 4)
  assert_eq(
    find_offset(ir, "SYSTEM_INFO", "lpMinimumApplicationAddress").unwrap(),
    8,
  )
  assert_eq(
    find_offset(ir, "SYSTEM_INFO", "lpMaximumApplicationAddress").unwrap(),
    16,
  )
  assert_eq(
    find_offset(ir, "SYSTEM_INFO", "dwActiveProcessorMask").unwrap(),
    24,
  )
  assert_eq(find_offset(ir, "SYSTEM_INFO", "dwNumberOfProcessors").unwrap(), 32)
  assert_eq(find_offset(ir, "SYSTEM_INFO", "dwProcessorType").unwrap(), 36)
  assert_eq(
    find_offset(ir, "SYSTEM_INFO", "dwAllocationGranularity").unwrap(),
    40,
  )
  assert_eq(find_offset(ir, "SYSTEM_INFO", "wProcessorLevel").unwrap(), 44)
  assert_eq(find_offset(ir, "SYSTEM_INFO", "wProcessorRevision").unwrap(), 46)

  // WNDCLASSEXW offsets (includes MulticastDelegate WNDPROC at offset 8)
  assert_eq(find_offset(ir, "WNDCLASSEXW", "cbSize").unwrap(), 0)
  assert_eq(find_offset(ir, "WNDCLASSEXW", "style").unwrap(), 4)
  assert_eq(find_offset(ir, "WNDCLASSEXW", "lpfnWndProc").unwrap(), 8)
  assert_eq(find_offset(ir, "WNDCLASSEXW", "cbClsExtra").unwrap(), 16)
  assert_eq(find_offset(ir, "WNDCLASSEXW", "cbWndExtra").unwrap(), 20)
  assert_eq(find_offset(ir, "WNDCLASSEXW", "hInstance").unwrap(), 24)
  assert_eq(find_offset(ir, "WNDCLASSEXW", "hIcon").unwrap(), 32)
  assert_eq(find_offset(ir, "WNDCLASSEXW", "hCursor").unwrap(), 40)
  assert_eq(find_offset(ir, "WNDCLASSEXW", "hbrBackground").unwrap(), 48)
  assert_eq(find_offset(ir, "WNDCLASSEXW", "lpszMenuName").unwrap(), 56)
  assert_eq(find_offset(ir, "WNDCLASSEXW", "lpszClassName").unwrap(), 64)
  assert_eq(find_offset(ir, "WNDCLASSEXW", "hIconSm").unwrap(), 72)

  // MSG offsets (POINT has size 8, align 4 => pt is at offset 36, not 40!)
  assert_eq(find_offset(ir, "MSG", "hwnd").unwrap(), 0)
  assert_eq(find_offset(ir, "MSG", "message").unwrap(), 8)
  assert_eq(find_offset(ir, "MSG", "wParam").unwrap(), 16)
  assert_eq(find_offset(ir, "MSG", "lParam").unwrap(), 24)
  assert_eq(find_offset(ir, "MSG", "time").unwrap(), 32)
  assert_eq(find_offset(ir, "MSG", "pt").unwrap(), 36)

  // Emit check: OFF_* constants appear in emitted MoonBit
  let mbt = emit_mbt(ir, "Winuser")
  assert_true(mbt.contains("pub const SIZEOF_WNDCLASSEXW : Int = 80"))
  assert_true(mbt.contains("pub const OFF_WNDCLASSEXW_lpfnWndProc : Int = 8"))
  assert_true(mbt.contains("pub const OFF_MSG_pt : Int = 36"))
  assert_true(
    mbt.contains("pub const OFF_SYSTEM_INFO_dwNumberOfProcessors : Int = 32"),
  )
  assert_true(mbt.contains("pub const OFF_RECT_bottom : Int = 12"))
  // NativeTypedef handle wrappers must not leak OFF_HWND_Value
  assert_true(!mbt.contains("OFF_HWND_"))

  // JSON path must match WIR3 path
  let json = winmd_ir_json(winmd, allow)
  let jir = match UnitIr::from_json_text(json, Map([])) {
    Err(e) => abort(e)
    Ok(x) => x
  }
  assert_eq(find_offset(jir, "MSG", "pt").unwrap(), 36)
  assert_eq(find_offset(jir, "WNDCLASSEXW", "hIconSm").unwrap(), 72)
}
