///|
fn nogil_test_ir() -> UnitIr {
  {
    schema: "mbtwin-ir5",
    source: "t",
    methods: [
      {
        name: "WaitForSingleObject",
        dll: "KERNEL32.dll",
        ret: ty_named("u4", "WAIT_EVENT"),
        ret_flags: 0,
        params: [
          make_param("hHandle", ty_named("usize", "HANDLE")),
          make_param("dwMilliseconds", ty_simple("u4")),
        ],
      },
      {
        name: "GetMessageW",
        dll: "USER32.dll",
        ret: ty_named("i4", "BOOL"),
        ret_flags: 0,
        params: [
          make_param("lpMsg", ty_ptr(ty_valuetype("MSG")), flags=PARAM_FLAG_OUT),
          make_param("hWnd", ty_named("usize", "HWND")),
          make_param("wMsgFilterMin", ty_simple("u4")),
          make_param("wMsgFilterMax", ty_simple("u4")),
        ],
      },
      {
        name: "Sleep",
        dll: "KERNEL32.dll",
        ret: ty_void(),
        ret_flags: 0,
        params: [make_param("dwMilliseconds", ty_simple("u4"))],
      },
      {
        name: "SetEvent",
        dll: "KERNEL32.dll",
        ret: ty_named("i4", "BOOL"),
        ret_flags: 0,
        params: [make_param("hEvent", ty_named("usize", "HANDLE"))],
      },
    ],
    struct_sizes: Map([("MSG", 48)]),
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
}

///|
test "parse_config reads [nogil]" {
  let cfg = parse_config(
    "[unit]\nframework = \"T\"\n[allowlist]\nSleep = true\n[nogil]\nSleep = true\nSetEvent = false\n",
  )
  assert_eq(cfg.nogil, ["Sleep"])
  assert_eq(cfg.allowlist, ["Sleep"])
}

///|
test "emit_mbt binds [nogil] externs to the package trampoline" {
  let out = emit_mbt(nogil_test_ir(), "T", nogil=[
    "WaitForSingleObject", "Sleep",
  ])
  assert_true(
    out.contains(
      "pub extern \"C\" fn wait_for_single_object(h_handle : UInt64, dw_milliseconds : UInt32) -> UInt32 = \"win32_nogil_T_WaitForSingleObject\"",
    ),
  )
  assert_true(out.contains("= \"win32_nogil_T_Sleep\""))
  // Not listed: still the DLL export.
  assert_true(out.contains("= \"SetEvent\""))
  assert_true(out.contains("= \"GetMessageW\""))
  // Without [nogil] the output is unchanged.
  let plain = emit_mbt(nogil_test_ir(), "T")
  assert_false(plain.contains("win32_nogil_"))
}

///|
test "emit_nogil_c mirrors the extern ABI and preserves GetLastError" {
  let c = emit_nogil_c(nogil_test_ir(), "T", [
    "GetMessageW", "Sleep", "WaitForSingleObject",
  ])
  assert_true(c.contains("#ifdef _WIN32"))
  assert_true(
    c.contains(
      "__declspec(dllimport) int32_t __stdcall GetMessageW(uint8_t *, uint64_t, uint32_t, uint32_t);",
    ),
  )
  assert_true(
    c.contains(
      "uint32_t win32_nogil_T_WaitForSingleObject(uint64_t a0, uint32_t a1) {",
    ),
  )
  assert_true(c.contains("void win32_nogil_T_Sleep(uint32_t a0) {"))
  assert_true(c.contains("  Sleep(a0);\n"))
  // Release → call → save error → restore → SetLastError, in that order.
  let seq = [
    "int32_t tok = win32_gil_release();", "uint32_t r = WaitForSingleObject(a0, a1);",
    "unsigned long err = GetLastError();", "win32_gil_restore(tok);", "SetLastError(err);",
    "return r;",
  ]
  let body = match c.split_once("win32_nogil_T_WaitForSingleObject(") {
    Some((_, rest)) => rest.to_owned()
    None => abort("no trampoline")
  }
  let mut at = 0
  for needle in seq {
    match body[at:].find(needle) {
      Some(i) => at = at + i + needle.length()
      None => abort("out of order / missing: " + needle)
    }
  }
  assert_true(
    c.contains("if (a0 == NULL || (size_t)Moonbit_array_length(a0) < 48u)"),
  )
  assert_true(c.contains("uint8_t tmp_0[48];"))
  assert_true(c.contains("int32_t r = GetMessageW(tmp_0, a1, a2, a3);"))
  assert_true(c.contains("memcpy(a0, tmp_0, 48u);"))
  assert_false(c.contains("SetEvent"))
  // Host builds compile an empty unit.
  assert_true(
    c.contains("#else\ntypedef int win32_nogil_T_host_empty_unit;\n#endif\n"),
  )
}

///|
test "nogil_unknown and moon.pkg checks" {
  assert_eq(nogil_unknown(nogil_test_ir(), ["Sleep", "Zzz", "Nope"]), [
    "Nope", "Zzz",
  ])
  assert_eq(
    nogil_moon_pkg_problems(
      "import {\n  \"opraying/win32/Win32Runtime\",\n}\noptions(\n  \"native-stub\": [ \"nogil.generated.c\" ],\n)\n",
    ).length(),
    0,
  )
  assert_eq(
    nogil_moon_pkg_problems("supported_targets = \"native\"\n").length(),
    2,
  )
}
