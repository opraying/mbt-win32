///|
test "wir2_roundtrip" {
  let sizes : Map[String, Int32] = Map([("SYSTEM_INFO", 48)])
  let ir : UnitIr = {
    schema: "mbtwin-ir2",
    source: "test",
    methods: [
      {
        name: "GetTickCount",
        dll: "KERNEL32.dll",
        ret: ty_simple("u4"),
        ret_flags: 0,
        params: [],
      },
      {
        name: "GetSystemInfo",
        dll: "KERNEL32.dll",
        ret: ty_void(),
        ret_flags: 0,
        params: [
          {
            name: "lpSystemInfo",
            ty: ty_ptr(ty_valuetype("SYSTEM_INFO")),
            flags: 0,
          },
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
  let bytes = ir.to_hir_bytes()
  inspect(bytes.length() > 8, content="true")
  let back = match UnitIr::from_hir_bytes(bytes) {
    Err(e) => abort(e)
    Ok(x) => x
  }
  assert_eq(back.methods.length(), 2)
  assert_eq(back.methods[0].name, "GetTickCount")
  assert_eq(back.methods[1].params.length(), 1)
  inspect(back.methods[1].params[0].ty.kind, content="ptr")
  assert_eq(back.methods[1].params[0].name, "lpSystemInfo")
  assert_eq(back.struct_sizes.get("SYSTEM_INFO").unwrap(), 48)
}
