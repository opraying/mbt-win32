///|
test "rdl_parse_sysinfoapi_allowlist" {
  let text = match read_utf8_file("metadata/win32/sysinfoapi.rdl") {
    Err(e) => abort(e)
    Ok(t) => t
  }
  let sizes : Map[String, Int32] = Map([("SYSTEM_INFO", 48)])
  let allow = [
    "GetTickCount", "GetTickCount64", "GetSystemInfo", "GetPhysicallyInstalledSystemMemory",
  ]
  let ir = parse_rdl(text, "sysinfoapi.rdl", allow, sizes)
  assert_eq(ir.methods.length(), 4)
  let mut names = ""
  for m in ir.methods {
    if !names.is_empty() {
      names = names + ","
    }
    names = names + m.name
  }
  inspect(names.contains("GetTickCount"), content="true")
  inspect(names.contains("GetSystemInfo"), content="true")
  let mbt = emit_mbt(ir, "Sysinfoapi")
  inspect(mbt.contains("fn get_tick_count()"), content="true")
  inspect(mbt.contains("= \"GetTickCount\""), content="true")
  inspect(mbt.contains("#cfg(platform=\"windows\")"), content="true")
  inspect(mbt.contains("SIZEOF_SYSTEM_INFO"), content="true")
  // Out-buffer stays Bytes + borrow; Param names snake_cased from RDL/winmd.
  inspect(
    mbt.contains("get_system_info(lp_system_info : Bytes)"),
    content="true",
  )
  inspect(mbt.contains("#borrow(lp_system_info)"), content="true")
}

///|
test "emit_create_event_a_null_abi" {
  let sizes : Map[String, Int32] = Map([("SECURITY_ATTRIBUTES", 24)])
  let ir : UnitIr = {
    schema: "mbtwin-ir2",
    source: "test",
    methods: [
      {
        name: "CreateEventA",
        dll: "KERNEL32.dll",
        ret: ty_simple("usize"),
        ret_flags: 0,
        params: [
          {
            name: "lpEventAttributes",
            ty: ty_ptr(ty_valuetype("SECURITY_ATTRIBUTES")),
            flags: 0,
          },
          { name: "bManualReset", ty: ty_valuetype("BOOL"), flags: 0, },
          { name: "bInitialState", ty: ty_valuetype("BOOL"), flags: 0, },
          { name: "lpName", ty: ty_valuetype("PSTR"), flags: 0, },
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
  let mbt = emit_mbt(ir, "Synchapi")
  inspect(
    mbt.contains(
      "fn create_event_a(lp_event_attributes : UInt64, b_manual_reset : Int32, b_initial_state : Int32, lp_name : UInt64) -> UInt64",
    ),
    content="true",
  )
  inspect(mbt.contains("#borrow"), content="false")
  inspect(mbt.contains("0=NULL"), content="true")
}

///|
test "rdl_create_event_a_null_abi" {
  let text = match read_utf8_file("metadata/win32/synchapi.rdl") {
    Err(e) => abort(e)
    Ok(t) => t
  }
  let sizes : Map[String, Int32] = Map([("SECURITY_ATTRIBUTES", 24)])
  let ir = parse_rdl(text, "synchapi.rdl", ["CreateEventA"], sizes)
  assert_eq(ir.methods.length(), 1)
  let mbt = emit_mbt(ensure_struct_sizes(ir), "Synchapi")
  inspect(
    mbt.contains(
      "fn create_event_a(lp_event_attributes : UInt64, b_manual_reset : Int32, b_initial_state : Int32, lp_name : UInt64) -> UInt64",
    ),
    content="true",
  )
}

///|
test "emit_methods_sorted_by_name" {
  let sizes : Map[String, Int32] = Map([])
  let ir : UnitIr = {
    schema: "mbtwin-ir2",
    source: "test",
    methods: [
      {
        name: "WaitForSingleObject",
        dll: "KERNEL32.dll",
        ret: ty_simple("u4"),
        ret_flags: 0,
        params: [
          { name: "hHandle", ty: ty_simple("usize"), flags: 0, },
          { name: "dwMilliseconds", ty: ty_simple("u4"), flags: 0, },
        ],
      },
      {
        name: "Sleep",
        dll: "KERNEL32.dll",
        ret: ty_void(),
        ret_flags: 0,
        params: [{ name: "dwMilliseconds", ty: ty_simple("u4"), flags: 0, }],
      },
      {
        name: "CreateEventA",
        dll: "KERNEL32.dll",
        ret: ty_simple("usize"),
        ret_flags: 0,
        params: [],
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
  let mbt = emit_mbt(ir, "Synchapi")
  let i_create = match mbt.find("fn create_event_a(") {
    None => -1
    Some(i) => i
  }
  let i_sleep = match mbt.find("fn sleep(") {
    None => -1
    Some(i) => i
  }
  let i_wait = match mbt.find("fn wait_for_single_object(") {
    None => -1
    Some(i) => i
  }
  inspect(i_create >= 0, content="true")
  inspect(i_sleep >= 0, content="true")
  inspect(i_wait >= 0, content="true")
  // Lexical API-name order: CreateEventA < Sleep < WaitForSingleObject
  inspect(i_create < i_sleep, content="true")
  inspect(i_sleep < i_wait, content="true")
}

///|
test "emit_coord_by_value_abi" {
  let sizes : Map[String, Int32] = Map([("COORD", 4)])
  let ir : UnitIr = {
    schema: "mbtwin-ir2",
    source: "test",
    methods: [
      {
        name: "SetConsoleCursorPosition",
        dll: "KERNEL32.dll",
        ret: ty_valuetype("BOOL"),
        ret_flags: 0,
        params: [
          { name: "hConsoleOutput", ty: ty_simple("usize"), flags: 0, },
          { name: "dwCursorPosition", ty: ty_valuetype("COORD"), flags: 0, },
        ],
      },
      {
        name: "GetLargestConsoleWindowSize",
        dll: "KERNEL32.dll",
        ret: ty_valuetype("COORD"),
        ret_flags: 0,
        params: [{ name: "hConsoleOutput", ty: ty_simple("usize"), flags: 0, }],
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
  let mbt = emit_mbt(ir, "Consoleapi2")
  inspect(
    mbt.contains(
      "fn set_console_cursor_position(h_console_output : UInt64, dw_cursor_position : Int32) -> Int32",
    ),
    content="true",
  )
  inspect(
    mbt.contains(
      "fn get_largest_console_window_size(h_console_output : UInt64) -> Int32",
    ),
    content="true",
  )
  inspect(mbt.contains("COORD by-value"), content="true")
  inspect(mbt.contains("coord_pack"), content="true")
  inspect(mbt.contains("#borrow"), content="false")
}

///|
test "emit_small_rect_and_point_by_value" {
  let sizes : Map[String, Int32] = Map([])
  let ir : UnitIr = {
    schema: "mbtwin-ir2",
    source: "test",
    methods: [
      {
        name: "FakeSmallRectIn",
        dll: "KERNEL32.dll",
        ret: ty_void(),
        ret_flags: 0,
        params: [{ name: "rc", ty: ty_valuetype("SMALL_RECT"), flags: 0, }],
      },
      {
        name: "FakePointRet",
        dll: "USER32.dll",
        ret: ty_valuetype("POINT"),
        ret_flags: 0,
        params: [],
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
  let mbt = emit_mbt(ir, "Test")
  inspect(
    mbt.contains("fn fake_small_rect_in(rc : Int64) -> Unit"),
    content="true",
  )
  inspect(mbt.contains("fn fake_point_ret() -> Int64"), content="true")
  inspect(mbt.contains("SMALL_RECT by-value"), content="true")
  inspect(mbt.contains("POINT by-value"), content="true")
}

///|
test "sanitize_param_name_basics" {
  assert_eq(sanitize_param_name("lpBuffer"), "lp_buffer")
  assert_eq(sanitize_param_name("nSize"), "n_size")
  assert_eq(
    sanitize_param_name("TotalMemoryInKilobytes"),
    "total_memory_in_kilobytes",
  )
  assert_eq(sanitize_param_name(""), "")
  assert_eq(sanitize_param_name("  "), "")
  assert_eq(sanitize_param_name("2bad"), "p_2bad")
  assert_eq(sanitize_param_name("fn"), "fn_")
  assert_eq(sanitize_param_name("lp-Buffer"), "lp_buffer")
  assert_eq(
    param_arg_name({ name: "", ty: ty_simple("u4"), flags: 0, }, 3),
    "arg3",
  )
  assert_eq(
    param_arg_name({ name: "lpBuffer", ty: ty_simple("u4"), flags: 0, }, 0),
    "lp_buffer",
  )
}
