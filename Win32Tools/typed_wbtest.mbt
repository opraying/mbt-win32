///|
fn typed_m(
  name : String,
  ret : TypeIr,
  params : Array[ParamIr],
  ret_flags~ : Int32 = 0,
) -> MethodIr {
  { name, dll: "KERNEL32.dll", ret, ret_flags, params, }
}

///|
fn pwstr() -> TypeIr {
  { kind: "ptr", name: "PWSTR", inner: Some(ty_simple("u2")), }
}

///|
test "typed: names strip W, keep non-suffixed snake names" {
  assert_true(is_wide_api("CreateFileW"))
  assert_true(is_wide_api("DsCrackSpn3W"))
  assert_true(!is_wide_api("ShowWindow"))
  assert_true(is_ansi_api("CreateFileA"))
  assert_true(is_ansi_api("DnsValidateName_A"))
  assert_eq(typed_default_name("CreateFileW"), "create_file")
  assert_eq(typed_default_name("DsCrackSpn3W"), "ds_crack_spn3")
  assert_eq(typed_default_name("FlushFileBuffers"), "flush_file_buffers")
}

///|
test "typed: BOOL + SetLastError raises, [In] PWSTR becomes String" {
  let m = typed_m("DeleteFileW", ty_named("i4", "BOOL"), [
    make_param("lpFileName", pwstr(), flags=0x1),
  ])
  let out = emit_typed_wrapper(m, "delete_file", "delete_file_w", true).unwrap()
  assert_true(
    out.contains(
      "pub fn delete_file(file_name : String) -> Unit raise @Win32Runtime.Win32Failure {",
    ),
  )
  assert_true(
    out.contains("let file_name_w = @Win32Runtime.to_wide_cstr(file_name)"),
  )
  assert_true(out.contains("defer @Win32Runtime.keep_alive(file_name_w)"))
  assert_true(
    out.contains(
      "@Win32Runtime.check_win32_bool(delete_file_w(@Win32Runtime.wide_cstr_ptr(file_name_w)))",
    ),
  )
  // Host stub raises ERROR_CALL_NOT_IMPLEMENTED.
  assert_true(out.contains("#cfg(not(platform=\"windows\"))"))
  assert_true(out.contains("@Win32Runtime.raise_not_implemented()"))
}

///|
test "typed: BOOL without SetLastError is Bool; with an [Out] it is an Option" {
  let plain = typed_m("IsWindowVisible", ty_named("i4", "BOOL"), [
    make_param("hWnd", ty_named("usize", "HWND"), flags=0x1),
  ])
  let s = emit_typed_wrapper(
    plain, "is_window_visible", "is_window_visible_sys", false,
  ).unwrap()
  assert_true(s.contains("pub fn is_window_visible(hwnd : UInt64) -> Bool {"))
  assert_true(s.contains("is_window_visible_sys(hwnd) != 0"))
  let lookup = typed_m("GetThing", ty_named("i4", "BOOL"), [
    make_param("pValue", ty_ptr(ty_simple("u4")), flags=PARAM_FLAG_OUT),
  ])
  let o = emit_typed_wrapper(lookup, "get_thing", "get_thing_sys", false).unwrap()
  assert_true(o.contains("pub fn get_thing() -> UInt32? {"))
  assert_true(o.contains("let value_out = FixedArray::make(8, b'\\x00')"))
  assert_true(
    o.contains(
      "extern \"C\" fn get_thing_out_ffi(p_value : FixedArray[Byte]) -> Int32 = \"GetThing\"",
    ),
  )
  assert_true(
    o.contains(
      "if ok { Some(@Win32Runtime.read_u32_le_fixed(value_out, 0)) } else { None }",
    ),
  )
  assert_true(o.contains("  None\n}"))
}

///|
test "typed: [Out] handle, optional string and flags get idiomatic shapes" {
  let m = typed_m("RegOpenKeyExW", ty_named("u4", "WIN32_ERROR"), [
    make_param("hKey", ty_named("usize", "HKEY"), flags=0x1),
    make_param("lpSubKey", pwstr(), flags=0x1 | PARAM_FLAG_OPTIONAL),
    make_param("dwFlags", ty_simple("u4"), flags=0x1),
    make_param(
      "phkResult",
      ty_ptr({ kind: "ptr", name: "HKEY", inner: Some(ty_simple("void")), }),
      flags=PARAM_FLAG_OUT,
    ),
  ])
  let out = emit_typed_wrapper(m, "reg_open_key_ex", "reg_open_key_ex_w", false).unwrap()
  assert_true(
    out.contains(
      "pub fn reg_open_key_ex(key : UInt64, sub_key? : String, flags? : UInt32 = 0U) -> UInt64 raise @Win32Runtime.Win32Failure {",
    ),
  )
  assert_true(out.contains("@Win32Runtime.wide_cstr_ptr_opt(sub_key_w)"))
  assert_true(
    out.contains("@Win32Runtime.check_win32_error(reg_open_key_ex_out_ffi("),
  )
  assert_true(
    out.contains("@Win32Runtime.read_u64_le_fixed(phk_result_out, 0)"),
  )
}

///|
test "typed: HRESULT / NTSTATUS / CONFIGRET / reserved params" {
  let hr = typed_m("CoThing", ty_named("i4", "HRESULT"), [
    make_param(
      "pvReserved",
      ty_ptr(ty_simple("void")),
      flags=PARAM_FLAG_RESERVED,
    ),
  ])
  let h = emit_typed_wrapper(hr, "co_thing", "co_thing_sys", false).unwrap()
  assert_true(
    h.contains("pub fn co_thing() -> Unit raise @Win32Runtime.Win32Failure {"),
  )
  assert_true(h.contains("@Win32Runtime.check_hresult(co_thing_sys(0UL))"))
  let nt = typed_m("BCryptThing", ty_named("i4", "NTSTATUS"), [])
  assert_true(
    emit_typed_wrapper(nt, "b_crypt_thing", "b_crypt_thing_sys", false)
    .unwrap()
    .contains("@Win32Runtime.check_ntstatus(b_crypt_thing_sys())"),
  )
  let cr = typed_m("CM_Thing", ty_named("u4", "CONFIGRET"), [])
  assert_true(
    emit_typed_wrapper(cr, "cm_thing", "cm_thing_sys", false)
    .unwrap()
    .contains("@Win32Runtime.check_configret(cm_thing_sys())"),
  )
}

///|
test "typed: ANSI-only strings rejected for A twins, UTF-8 for A-less APIs" {
  let pstr : TypeIr = {
    kind: "ptr",
    name: "PSTR",
    inner: Some(ty_simple("u1")),
  }
  let a = typed_m("FooA", ty_named("i4", "BOOL"), [
    make_param("lpName", pstr, flags=0x1),
  ])
  assert_true(emit_typed_wrapper(a, "foo", "foo_a", true) is Err(_))
  let proc = typed_m("GetProcAddress", ty_simple("fnptr"), [
    make_param("hModule", ty_named("usize", "HMODULE"), flags=0x1),
    make_param("lpProcName", pstr, flags=0x1),
  ])
  let s = emit_typed_wrapper(
    proc, "get_proc_address", "get_proc_address_sys", true,
  ).unwrap()
  assert_true(
    s.contains(
      "pub fn get_proc_address(h_module : UInt64, proc_name : String) -> UInt64 raise @Win32Runtime.Win32Failure {",
    ),
  )
  assert_true(s.contains("@Win32Runtime.to_cstr(proc_name)"))
  assert_true(
    s.contains("@Win32Runtime.check_win32_handle(get_proc_address_sys("),
  )
  // A W twin makes the narrow form the ANSI one.
  assert_true(
    emit_typed_wrapper(proc, "x", "x_sys", true, narrow_strings=false) is Err(_),
  )
}

///|
test "typed: renames, collisions and the W fallback name" {
  let ir : UnitIr = {
    schema: "mbtwin-ir5",
    source: "test",
    methods: [
      typed_m("Module32First", ty_named("i4", "BOOL"), []),
      typed_m("Module32FirstW", ty_named("i4", "BOOL"), []),
      typed_m("FlushFileBuffers", ty_named("i4", "BOOL"), []),
    ],
    struct_sizes: Map([]),
    constants: [],
    struct_offsets: [],
    interfaces: [],
    doc_urls: Map([]),
    last_error: Map([("FlushFileBuffers", true)]),
    min_os: Map([]),
    guids: [],
    property_keys: [],
    struct_fields: [],
    bitfields: [],
  }
  assert_true(ir.sets_last_error("FlushFileBuffers"))
  assert_true(!ir.sets_last_error("Module32First"))
  // `module32_first` is the ANSI raw extern, so the W wrapper keeps `_w`.
  assert_eq(typed_name(ir, "Module32FirstW", ""), "module32_first_w")
  let typed : Map[String, String] = Map([
    ("Module32FirstW", ""),
    ("FlushFileBuffers", ""),
  ])
  let ren = typed_renames(ir, typed, Map([]))
  assert_eq(ren.get("FlushFileBuffers"), Some("flush_file_buffers_sys"))
  assert_eq(ren.get("Module32FirstW"), Some("module32_first_w_sys"))
  assert_eq(typed_problems(ir, typed, Map([])), [])
  let bad : Map[String, String] = Map([
    ("Nope", ""),
    ("FlushFileBuffers", "module32_first"),
  ])
  let probs = typed_problems(ir, bad, Map([]))
  assert_eq(probs.length(), 2)
  let mbt = emit_mbt(ir, "Fileapi", typed~)
  assert_true(
    mbt.contains(
      "pub extern \"C\" fn flush_file_buffers_sys() -> Int32 = \"FlushFileBuffers\"",
    ),
  )
  assert_true(
    mbt.contains(
      "pub fn flush_file_buffers() -> Unit raise @Win32Runtime.Win32Failure {",
    ),
  )
  // WIR8 keeps the SetLastError set.
  let back = UnitIr::from_hir_bytes(ir.to_hir_bytes()).unwrap()
  assert_true(back.sets_last_error("FlushFileBuffers"))
}

///|
test "typed: [Out] string / array buffers stay caller-sized; optionals go last" {
  // FindExecutableW-like: [Out] PWSTR result buffer (MAX_PATH) must not be
  // decoded as a UInt16 scalar out of an 8-byte scratch buffer.
  let m = typed_m("FindExecutableW", ty_named("ptr", "HINSTANCE"), [
    make_param("lpFile", pwstr(), flags=0x1),
    make_param("lpDirectory", pwstr(), flags=0x1 | PARAM_FLAG_OPTIONAL),
    make_param("lpResult", pwstr(), flags=PARAM_FLAG_OUT),
  ])
  let out = emit_typed_wrapper(m, "find_executable", "find_executable_w", false).unwrap()
  assert_true(
    out.contains(
      "pub fn find_executable(file : String, result : FixedArray[Byte], directory? : String) -> UInt64 {",
    ),
  )
  assert_true(out.contains("defer @Win32Runtime.keep_alive_fixed(result)"))
  assert_true(out.contains("@Win32Runtime.fixed_bytes_ptr(result))"))
  assert_false(out.contains("result_out"))
  // [NativeArrayInfo] u4 out: caller buffer, not a scalar.
  let a = typed_m("GetThings", ty_named("i4", "BOOL"), [
    make_param(
      "pItems",
      ty_ptr(ty_simple("u4")),
      flags=PARAM_FLAG_OUT | PARAM_FLAG_ARRAY,
    ),
    make_param("cItems", ty_simple("u4"), flags=0x1),
  ])
  let s = emit_typed_wrapper(a, "get_things", "get_things_sys", true).unwrap()
  assert_true(
    s.contains(
      "pub fn get_things(items : Bytes, c_items : UInt32) -> Unit raise @Win32Runtime.Win32Failure {",
    ),
  )
  // Hungarian prefixes: sz_ / h_ / pwz_ stripped, h_wnd -> hwnd, w_param kept.
  assert_eq(strip_hungarian("sz_app"), "app")
  assert_eq(strip_hungarian("h_icon"), "icon")
  assert_eq(strip_hungarian("pwz_base_url"), "base_url")
  assert_eq(strip_hungarian("h_wnd"), "hwnd")
  assert_eq(strip_hungarian("w_param"), "w_param")
}

///|
test "typed: RAIIFree(CloseHandle) maps HANDLE returns and params to OwnedHandle (W2)" {
  let ev = typed_m(
    "CreateEventW",
    ty_named("isize", "HANDLE"),
    [
      make_param(
        "lpEventAttributes",
        ty_ptr(ty_void()),
        flags=PARAM_FLAG_OPTIONAL,
      ),
      make_param("bManualReset", ty_named("i4", "BOOL")),
      make_param("bInitialState", ty_named("i4", "BOOL")),
      make_param("lpName", pwstr(), flags=PARAM_FLAG_OPTIONAL),
    ],
    ret_flags=PARAM_FLAG_RAII_CLOSE_HANDLE,
  )
  let ev_out = emit_typed_wrapper(ev, "create_event", "create_event_w", true).unwrap()
  assert_true(
    ev_out.contains(
      "pub fn create_event(manual_reset : Bool, initial_state : Bool, event_attributes? : UInt64 = 0UL, name? : String) -> @Win32Runtime.OwnedHandle raise @Win32Runtime.Win32Failure {",
    ),
  )
  assert_true(ev_out.contains("@Win32Runtime.OwnedHandle::from_raw_checked("))
  let ch = typed_m("CloseHandle", ty_named("i4", "BOOL"), [
    make_param(
      "hObject",
      ty_named("isize", "HANDLE"),
      flags=PARAM_FLAG_RAII_CLOSE_HANDLE,
    ),
  ])
  let ch_out = emit_typed_wrapper(ch, "close_handle", "close_handle_sys", true).unwrap()
  assert_true(
    ch_out.contains(
      "pub fn close_handle(object : @Win32Runtime.OwnedHandle) -> Unit raise @Win32Runtime.Win32Failure {",
    ),
  )
  assert_true(ch_out.contains("@Win32Runtime.unwrap_win32(object.close())"))
  let se = typed_m("SetEvent", ty_named("i4", "BOOL"), [
    make_param(
      "hEvent",
      ty_named("isize", "HANDLE"),
      flags=PARAM_FLAG_RAII_CLOSE_HANDLE,
    ),
  ])
  let se_out = emit_typed_wrapper(se, "set_event", "set_event_sys", true).unwrap()
  assert_true(
    se_out.contains(
      "pub fn set_event(event : @Win32Runtime.OwnedHandle) -> Unit",
    ),
  )
  assert_true(se_out.contains("defer @Win32Runtime.keep_alive_handle(event)"))
  assert_true(se_out.contains("set_event_sys(event.raw())"))
  // DoNotRelease stays UInt64.
  let cp = typed_m(
    "GetCurrentProcess",
    ty_named("isize", "HANDLE"),
    [],
    ret_flags=PARAM_FLAG_DO_NOT_RELEASE,
  )
  let cp_out = emit_typed_wrapper(
    cp, "get_current_process", "get_current_process_sys", true,
  ).unwrap()
  assert_true(cp_out.contains("-> UInt64 raise @Win32Runtime.Win32Failure"))
  assert_false(cp_out.contains("OwnedHandle"))
  // Lazy typed wrapper emits _available() twin (W8).
  let lazy_out = emit_typed_wrapper(
    se,
    "set_event",
    "set_event_sys",
    true,
    sys_raises=true,
  ).unwrap()
  assert_true(lazy_out.contains("pub fn set_event_available() -> Bool"))
}
