///|
fn abi_unit(
  methods : Array[MethodIr],
  interfaces : Array[InterfaceIr],
  sizes : Map[String, Int32],
) -> UnitIr {
  {
    schema: "mbtwin-ir5",
    source: "test",
    methods,
    struct_sizes: sizes,
    constants: [],
    struct_offsets: [],
    interfaces,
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
fn abi_sizes() -> Map[String, Int32] {
  Map([
    ("D2D_SIZE_F", 8),
    ("D2D_SIZE_U", 8),
    ("D2D1_PIXEL_FORMAT", 8),
    ("D2D1_COLOR_F", 16),
    ("TINY3", 3),
    ("WORD2", 2),
  ])
}

///|
test "COM by-value struct return uses hidden pointer after this and returns Bytes" {
  let ir = abi_unit(
    [],
    [
      {
        name: "IRt",
        ns: "Test",
        guid: None,
        base: "IUnknown",
        methods: [
          {
            slot: 53,
            name: "GetSize",
            ret: ty_valuetype("D2D_SIZE_F"),
            params: [],
          },
          {
            slot: 54,
            name: "GetColorAt",
            ret: ty_valuetype("D2D1_COLOR_F"),
            params: [
              make_param("x", ty_simple("r4")),
              make_param("y", ty_simple("u4")),
            ],
          },
          {
            slot: 55,
            name: "GetMystery",
            ret: ty_valuetype("UNKNOWN_SZ"),
            params: [],
          },
        ],
      },
    ],
    abi_sizes(),
  )
  let mbt = emit_mbt(ir, "Rt")
  assert_true(
    mbt.contains(
      "/// Returns `D2D_SIZE_F` by value (8 bytes, via the MSVC hidden return pointer).\npub fn IRt::get_size(self : IRt) -> Bytes {\n  let struct_ret = @Win32Runtime.struct_alloc(8)\n  ignore(self.0.call1(53, @Win32Runtime.bytes_ptr(struct_ret)))\n  @Win32Runtime.keep_alive(struct_ret)\n  struct_ret\n}",
    ),
  )
  // FP arg after the hidden pointer shifts to position 1 (fp_mask bit 1).
  assert_true(
    mbt.contains(
      "  ignore(self.0.callf_i64(54, @Win32Runtime.bytes_ptr(struct_ret), @Win32Runtime.f32_arg(x), y.to_uint64(), 0UL, 0UL, 0UL, 2))\n",
    ),
  )
  assert_true(
    mbt.contains(
      "// skipped IRt::GetMystery (vtable[55]): unsupported return type valuetype:UNKNOWN_SZ",
    ),
  )
}

///|
test "COM by-value struct params: register bits for 1/2/4/8 bytes, caller copy otherwise" {
  let ir = abi_unit(
    [],
    [
      {
        name: "IRt",
        ns: "Test",
        guid: None,
        base: "IUnknown",
        methods: [
          {
            slot: 4,
            name: "CreateBitmap",
            ret: ty_named("i4", "HRESULT"),
            params: [
              make_param("size", ty_valuetype("D2D_SIZE_U")),
              make_param("srcData", ty_ptr(ty_simple("void"))),
              make_param("pitch", ty_simple("u4")),
              make_param("bitmap", ty_ptr(ty_ptr(ty_class("ID2D1Bitmap")))),
            ],
          },
          {
            slot: 5,
            name: "Clear",
            ret: ty_void(),
            params: [make_param("color", ty_valuetype("D2D1_COLOR_F"))],
          },
          {
            slot: 6,
            name: "Odd",
            ret: ty_named("i4", "HRESULT"),
            params: [
              make_param("t", ty_valuetype("TINY3")),
              make_param("w", ty_valuetype("WORD2")),
            ],
          },
        ],
      },
    ],
    abi_sizes(),
  )
  let mbt = emit_mbt(ir, "Rt")
  assert_true(
    mbt.contains(
      "pub fn IRt::create_bitmap(self : IRt, size : Bytes, src_data : UInt64, pitch : UInt32, bitmap : UInt64) -> Int32 {\n  self.0.call4(4, @Win32Runtime.struct_arg(size, 8), src_data, pitch.to_uint64(), bitmap)\n}",
    ),
  )
  assert_true(
    mbt.contains(
      "/// `size`: `D2D_SIZE_U` by value (8 bytes, passed in an integer register).",
    ),
  )
  assert_true(
    mbt.contains(
      "pub fn IRt::clear(self : IRt, color : Bytes) -> Unit {\n  let color_copy = @Win32Runtime.struct_copy(color, 16)\n  ignore(self.0.call1(5, @Win32Runtime.bytes_ptr(color_copy)))\n  @Win32Runtime.keep_alive(color_copy)\n}",
    ),
  )
  // 3-byte structs are not register-sized: copy; 2-byte ones are.
  assert_true(
    mbt.contains(
      "  let t_copy = @Win32Runtime.struct_copy(t, 3)\n  let result = self.0.call2(6, @Win32Runtime.bytes_ptr(t_copy), @Win32Runtime.struct_arg(w, 2))\n  @Win32Runtime.keep_alive(t_copy)\n  result\n}",
    ),
  )
}

///|
test "COM methods with 7..12 args use call7..call12 or callf12_*" {
  let p = fn(n : String, k : String) { make_param(n, ty_simple(k)) }
  let ir = abi_unit(
    [],
    [
      {
        name: "IDw",
        ns: "Test",
        guid: None,
        base: "IUnknown",
        methods: [
          {
            slot: 15,
            name: "CreateTextFormat",
            ret: ty_named("i4", "HRESULT"),
            params: [
              make_param("fontFamilyName", ty_ptr(ty_simple("u2"))),
              make_param("fontCollection", ty_class("IDWriteFontCollection")),
              p("fontWeight", "i4"),
              p("fontStyle", "i4"),
              p("fontStretch", "i4"),
              p("fontSize", "r4"),
              make_param("localeName", ty_ptr(ty_simple("u2"))),
              make_param(
                "textFormat",
                ty_ptr(ty_ptr(ty_class("IDWriteTextFormat"))),
              ),
            ],
          },
          {
            slot: 16,
            name: "Twelve",
            ret: ty_named("i4", "HRESULT"),
            params: [
              p("a", "u4"),
              p("b", "u4"),
              p("c", "u4"),
              p("d", "u4"),
              p("e", "u4"),
              p("f", "u4"),
              p("g", "u4"),
              p("h", "u4"),
              p("i", "u4"),
              p("j", "u4"),
              p("k", "u4"),
              p("l", "u4"),
            ],
          },
          {
            slot: 17,
            name: "Thirteen",
            ret: ty_void(),
            params: [
              p("a", "u4"),
              p("b", "u4"),
              p("c", "u4"),
              p("d", "u4"),
              p("e", "u4"),
              p("f", "u4"),
              p("g", "u4"),
              p("h", "u4"),
              p("i", "u4"),
              p("j", "u4"),
              p("k", "u4"),
              p("l", "u4"),
              p("m", "u4"),
            ],
          },
        ],
      },
    ],
    Map([]),
  )
  let mbt = emit_mbt(ir, "Dw")
  assert_true(
    mbt.contains(
      "  self.0.callf12_i64(15, font_family_name, font_collection, font_weight.to_int64().reinterpret_as_uint64(), font_style.to_int64().reinterpret_as_uint64(), font_stretch.to_int64().reinterpret_as_uint64(), @Win32Runtime.f32_arg(font_size), locale_name, text_format, 0UL, 0UL, 0UL, 0UL, 32).to_int()\n",
    ),
  )
  assert_true(
    mbt.contains(
      "  self.0.call12(16, a.to_uint64(), b.to_uint64(), c.to_uint64(), d.to_uint64(), e.to_uint64(), f.to_uint64(), g.to_uint64(), h.to_uint64(), i.to_uint64(), j.to_uint64(), k.to_uint64(), l.to_uint64())\n",
    ),
  )
  assert_true(
    mbt.contains("// skipped IDw::Thirteen (vtable[17]): 13 params (>12)"),
  )
}

///|
test "flat by-value structs: register ints for 1/2/4/8, hidden pointers otherwise" {
  let ir = abi_unit(
    [
      {
        name: "D2D1MakeRotateMatrix",
        dll: "d2d1.dll",
        ret: ty_void(),
        ret_flags: 0,
        params: [
          make_param("angle", ty_simple("r4")),
          make_param("center", ty_valuetype("D2D_POINT_2F")),
          make_param("matrix", ty_ptr(ty_valuetype("D2D_MATRIX_3X2_F"))),
        ],
      },
      {
        name: "GetColor",
        dll: "test.dll",
        ret: ty_valuetype("D2D1_COLOR_F"),
        ret_flags: 0,
        params: [make_param("in", ty_valuetype("D2D1_COLOR_F"))],
      },
      {
        name: "GetSmall",
        dll: "test.dll",
        ret: ty_valuetype("WORD2"),
        ret_flags: 0,
        params: [],
      },
      {
        name: "GdipCreateEffect",
        dll: "gdiplus.dll",
        ret: ty_named("i4", "Status"),
        ret_flags: 0,
        params: [make_param("guid", ty_valuetype("Guid"))],
      },
    ],
    [],
    Map([
      ("D2D_POINT_2F", 8),
      ("D2D_MATRIX_3X2_F", 24),
      ("D2D1_COLOR_F", 16),
      ("WORD2", 2),
    ]),
  )
  let mbt = emit_mbt(ir, "Flat")
  assert_true(
    mbt.contains(
      "pub extern \"C\" fn d2d1_make_rotate_matrix(angle : Float, center : UInt64, matrix : Bytes) -> Unit = \"D2D1MakeRotateMatrix\"",
    ),
  )
  assert_true(
    mbt.contains(
      "/// - `center`: `D2D_POINT_2F` by-value (8 bytes in an integer register; `@Win32Runtime.struct_arg(bytes, 8)`)",
    ),
  )
  assert_true(
    mbt.contains(
      "#borrow(ret_buf, in_)\npub extern \"C\" fn get_color(ret_buf : Bytes, in_ : Bytes) -> UInt64 = \"GetColor\"",
    ),
  )
  assert_true(
    mbt.contains("pub extern \"C\" fn get_small() -> UInt16 = \"GetSmall\""),
  )
  assert_true(mbt.contains("SIZEOF_D2D1_COLOR_F"))
  // System.Guid has no TypeDef row: 16 bytes, pointer to a caller copy.
  assert_true(
    mbt.contains(
      "#borrow(guid)\npub extern \"C\" fn gdip_create_effect(guid : Bytes) -> Int32 = \"GdipCreateEffect\"",
    ),
  )
}

///|
test "[rename] maps Sys extern names and COM struct sizes are scoped" {
  let toml =
    #|[unit]
    #|framework = "Winuser"
    #|[allowlist]
    #|EnumWindows = true
    #|[rename]
    #|EnumWindows = "enum_windows_sys"  # Typed owns enum_windows
    #|
  let cfg = parse_config(toml)
  assert_eq(cfg.renames.get("EnumWindows"), Some("enum_windows_sys"))
  let ir = abi_unit(
    [
      {
        name: "EnumWindows",
        dll: "USER32.dll",
        ret: ty_named("i4", "BOOL"),
        ret_flags: 0,
        params: [
          make_param("lpEnumFunc", ty_named("fnptr", "WNDENUMPROC")),
          make_param("lParam", ty_named("isize", "LPARAM")),
        ],
      },
    ],
    [
      {
        name: "IRt",
        ns: "Test",
        guid: None,
        base: "IUnknown",
        methods: [
          {
            slot: 3,
            name: "GetSize",
            ret: ty_valuetype("D2D_SIZE_F"),
            params: [],
          },
        ],
      },
    ],
    Map([("D2D_SIZE_F", 8)]),
  )
  let mbt = emit_mbt(ir, "Winuser", renames=cfg.renames)
  assert_true(
    mbt.contains(
      "pub extern \"C\" fn enum_windows_sys(lp_enum_func : UInt64, l_param : Int64) -> Int32 = \"EnumWindows\"",
    ),
  )
  assert_true(!mbt.contains("fn enum_windows("))
  assert_true(mbt.contains("pub const SIZEOF_D2D_SIZE_F : Int = 8"))
}
