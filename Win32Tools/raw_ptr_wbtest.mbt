///|
fn raw_ptr_test_ir() -> UnitIr {
  {
    schema: "mbtwin-ir5",
    source: "t",
    methods: [
      {
        name: "CertGetNameStringW",
        dll: "CRYPT32.dll",
        ret: ty_simple("u4"),
        ret_flags: 0,
        params: [
          make_param("pCertContext", ty_ptr(ty_valuetype("CERT_CONTEXT"))),
          make_param("dwType", ty_simple("u4")),
          make_param("pszNameString", ty_ptr(ty_simple("u2"))),
          make_param("cchNameString", ty_simple("u4")),
        ],
      },
      {
        name: "CertGetCertificateContextProperty",
        dll: "CRYPT32.dll",
        ret: ty_named("i4", "BOOL"),
        ret_flags: 0,
        params: [
          make_param("pCertContext", ty_ptr(ty_valuetype("CERT_CONTEXT"))),
          make_param("dwPropId", ty_simple("u4")),
          make_param("pvData", ty_ptr(ty_void()), flags=PARAM_FLAG_OPTIONAL),
          make_param("pcbData", ty_ptr(ty_simple("u4"))),
        ],
      },
    ],
    struct_sizes: Map([("CERT_CONTEXT", 40)]),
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
test "parse_config reads [raw_ptr], [raw_ptr_types], [struct_layouts], [struct_closure]" {
  let toml =
    #|[unit]
    #|framework = "Wincrypt"
    #|[raw_ptr]
    #|CertGetNameStringW = ["pCertContext"]
    #|CertGetCertificateContextProperty = "pcbData"
    #|[raw_ptr_types]
    #|CERT_CONTEXT = true
    #|CRL_CONTEXT = false
    #|[struct_layouts]
    #|CERT_INFO = true
    #|[struct_closure]
    #|depth = 2
    #|
  let cfg = parse_config(toml)
  assert_eq(cfg.raw_ptr.get("CertGetNameStringW"), Some(["pCertContext"]))
  assert_eq(
    cfg.raw_ptr.get("CertGetCertificateContextProperty"),
    Some(["pcbData"]),
  )
  assert_eq(cfg.raw_ptr_types, ["CERT_CONTEXT"])
  assert_eq(cfg.struct_layouts, ["CERT_INFO"])
  assert_eq(cfg.struct_closure_depth, 2)
  let plain = parse_config("[unit]\nframework = \"T\"\n")
  assert_eq(plain.raw_ptr.length(), 0)
  assert_eq(plain.struct_closure_depth, 0)
}

///|
test "default emit keeps non-optional *STRUCT as #borrow Bytes" {
  let out = emit_mbt(raw_ptr_test_ir(), "Wincrypt")
  assert_true(
    out.contains(
      "#borrow(p_cert_context)\npub extern \"C\" fn cert_get_name_string_w(p_cert_context : Bytes,",
    ),
  )
}

///|
test "[raw_ptr_types] turns every *T param into a raw UInt64 address" {
  let raw = RawPtrConfig::new(types=["CERT_CONTEXT"])
  let out = emit_mbt(raw_ptr_test_ir(), "Wincrypt", raw~)
  assert_true(
    out.contains(
      "pub extern \"C\" fn cert_get_name_string_w(p_cert_context : UInt64, dw_type : UInt32,",
    ),
  )
  assert_true(
    out.contains("/// - `p_cert_context`: `*CERT_CONTEXT` (raw addr; [raw_ptr]"),
  )
  // Only pcbData is still borrowed.
  assert_true(
    out.contains(
      "#borrow(pcb_data)\npub extern \"C\" fn cert_get_certificate_context_property(p_cert_context : UInt64,",
    ),
  )
  assert_eq(raw_ptr_unknown(raw_ptr_test_ir(), raw), [])
}

///|
test "[raw_ptr] selects single params; nogil trampoline agrees" {
  let raw = RawPtrConfig::new(
    params=Map([("CertGetCertificateContextProperty", ["pcbData"])]),
  )
  let out = emit_mbt(raw_ptr_test_ir(), "Wincrypt", raw~)
  assert_true(
    out.contains(
      "#borrow(p_cert_context)\npub extern \"C\" fn cert_get_certificate_context_property(p_cert_context : Bytes, dw_prop_id : UInt32, pv_data : UInt64, pcb_data : UInt64)",
    ),
  )
  let c = emit_nogil_c(
    raw_ptr_test_ir(),
    "Wincrypt",
    ["CertGetCertificateContextProperty"],
    raw~,
  )
  assert_true(c.contains("uint8_t * a0, uint32_t a1, uint64_t a2, uint64_t a3"))
}

///|
test "raw_ptr_unknown reports typos, non-pointer params and unused types" {
  let raw = RawPtrConfig::new(
    params=Map([
      ("CertGetNameStringW", ["pCertContext", "dwType", "nope"]),
      ("Missing", ["x"]),
    ]),
    types=["CERT_CONTEXT", "CRL_CONTEXT"],
  )
  assert_eq(raw_ptr_unknown(raw_ptr_test_ir(), raw), [
    "CRL_CONTEXT", "CertGetNameStringW.dwType", "CertGetNameStringW.nope", "Missing",
  ])
}

///|
test "offset_scope / layouts widen SIZEOF_/OFF_ scope beyond signatures" {
  let ir = raw_ptr_test_ir()
  ir.struct_sizes.set("CERT_INFO", 208)
  ir.struct_offsets.push({
    struct_name: "CERT_INFO",
    field_name: "NotBefore",
    offset: 64,
  })
  ir.struct_offsets.push({
    struct_name: "CERT_CONTEXT",
    field_name: "pCertInfo",
    offset: 24,
  })
  let plain = emit_mbt(ir, "Wincrypt")
  assert_true(plain.contains("OFF_CERT_CONTEXT_pCertInfo : Int = 24"))
  assert_true(!plain.contains("CERT_INFO_NotBefore"))
  assert_true(!plain.contains("SIZEOF_CERT_INFO"))
  let wide = emit_mbt(ir, "Wincrypt", offset_scope=true)
  assert_true(wide.contains("pub const OFF_CERT_INFO_NotBefore : Int = 64"))
  assert_true(wide.contains("pub const SIZEOF_CERT_INFO : Int = 208"))
  let named = emit_mbt(ir, "Wincrypt", layouts=["CERT_INFO"])
  assert_true(named.contains("SIZEOF_CERT_INFO"))
}

///|
test "winmd [struct_closure] reaches CERT_INFO through CERT_CONTEXT.pCertInfo" {
  let winmd = "_cache/Windows.Win32.winmd"
  if win32_file_exists(winmd) == 0 {
    return
  }
  let allow = ["CertGetNameStringW"]
  let base = UnitIr::from_hir_bytes(winmd_ir_wir(winmd, allow)).unwrap()
  assert_eq(find_offset(base, "CERT_CONTEXT", "pCertInfo"), Some(24))
  assert_eq(find_offset(base, "CERT_INFO", "NotBefore"), None)
  let d1 = UnitIr::from_hir_bytes(winmd_ir_wir(winmd, allow, closure_depth=1)).unwrap()
  assert_eq(d1.struct_sizes.get("CERT_INFO"), Some(208))
  assert_eq(find_offset(d1, "CERT_INFO", "SerialNumber"), Some(8))
  assert_eq(find_offset(d1, "CERT_INFO", "NotBefore"), Some(64))
  assert_eq(find_offset(d1, "CERT_INFO", "NotAfter"), Some(72))
  // depth 1 stops at CERT_INFO's own fields' structs.
  assert_eq(find_offset(d1, "CERT_PUBLIC_KEY_INFO", "PublicKey"), None)
  let d2 = UnitIr::from_hir_bytes(winmd_ir_wir(winmd, allow, closure_depth=2)).unwrap()
  assert_true(find_offset(d2, "CERT_PUBLIC_KEY_INFO", "PublicKey") is Some(_))
  assert_true(
    find_offset(d2, "CRYPT_ALGORITHM_IDENTIFIER", "pszObjId") is Some(0),
  )
  // Explicit roots without closure.
  let named = UnitIr::from_hir_bytes(
    winmd_ir_wir(winmd, allow, layouts=["CERT_INFO"]),
  ).unwrap()
  assert_eq(find_offset(named, "CERT_INFO", "NotAfter"), Some(72))
  assert_eq(find_offset(named, "CERT_PUBLIC_KEY_INFO", "PublicKey"), None)
  // JSON fallback path agrees.
  let j = UnitIr::from_winmd_json_fast(
    winmd_ir_json(winmd, allow, closure_depth=1),
    Map([]),
  ).unwrap()
  assert_eq(find_offset(j, "CERT_INFO", "NotAfter"), Some(72))
}
