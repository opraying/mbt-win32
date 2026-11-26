///|
/// Win32Tools signature-correctness tests (WIR5): pointer-ness from the winmd
/// signature only, TypeDef-resolved enums / [NativeTypedef]s / delegates,
/// [Optional] params, LPARAM/WPARAM/LRESULT, and r4/r8 COM params & returns.

///|
fn find_method(ir : UnitIr, name : String) -> MethodIr {
  for m in ir.methods {
    if m.name == name {
      return m
    }
  }
  abort("method \{name} not extracted")
}

///|
fn find_param(m : MethodIr, name : String) -> ParamIr {
  for p in m.params {
    if p.name == name || p.name == sanitize_param_name(name) {
      return p
    }
  }
  let names = m.params.map(p => p.name).join(", ")
  abort("param \{name} not in \{m.name}: \{names}")
}

///|
fn extern_line(mbt : String, c_name : String) -> String {
  for line in mbt.split("\n") {
    if line.has_suffix("= \"\{c_name}\"") {
      return line.to_owned()
    }
  }
  abort("extern for \{c_name} not emitted")
}

///|
test "winmd WIR5 resolves typedef kinds, optional params, delegates and floats" {
  let winmd = "_cache/Windows.Win32.winmd"
  if win32_file_exists(winmd) == 0 {
    return
  }
  let allow = [
    "CreateProcessW", "OpenProcess", "ReadFile", "DefWindowProcW", "EnumWindows",
    "GetStdHandle", "RegQueryValueExW",
  ]
  let ifaces = ["ID2D1Resource", "ID2D1RenderTarget", "IWICBitmapFrameEncode"]
  let wir = winmd_ir_wir(winmd, allow, ifaces~)
  let ir = match UnitIr::from_hir_bytes(wir) {
    Err(e) => abort(e)
    Ok(x) => x
  }
  // Enums are their integer type, whatever their spelling (no P* heuristic).
  let cp = find_method(ir, "CreateProcessW")
  let flags = find_param(cp, "dwCreationFlags")
  assert_eq(flags.ty.kind, "u4")
  assert_eq(flags.ty.name, "PROCESS_CREATION_FLAGS")
  let access = find_param(find_method(ir, "OpenProcess"), "dwDesiredAccess")
  assert_eq(access.ty.kind, "u4")
  assert_eq(access.ty.name, "PROCESS_ACCESS_RIGHTS")
  // [NativeTypedef] PWSTR -> ptr u2 (name kept); [Optional] flag carried.
  let app = find_param(cp, "lpApplicationName")
  assert_eq(app.ty.kind, "ptr")
  assert_eq(app.ty.name, "PWSTR")
  assert_eq(app.ty.inner.unwrap().kind, "u2")
  assert_true(app.nullable())
  // OVERLAPPED* is [Optional] in ReadFile.
  let ov = find_param(find_method(ir, "ReadFile"), "lpOverlapped")
  assert_eq(ov.ty.kind, "ptr")
  assert_eq(ov.ty.inner.unwrap().name, "OVERLAPPED")
  assert_true((ov.flags & PARAM_FLAG_OPTIONAL) != 0)
  // [Reserved] pointer.
  let reserved = find_param(find_method(ir, "RegQueryValueExW"), "lpReserved")
  assert_true((reserved.flags & PARAM_FLAG_RESERVED) != 0)
  // LPARAM / WPARAM / LRESULT resolve to pointer-sized integers.
  let dwp = find_method(ir, "DefWindowProcW")
  assert_eq(dwp.ret.kind, "isize")
  assert_eq(dwp.ret.name, "LRESULT")
  assert_eq(find_param(dwp, "wParam").ty.kind, "usize")
  assert_eq(find_param(dwp, "lParam").ty.name, "LPARAM")
  // Delegates are code addresses.
  let cb = find_param(find_method(ir, "EnumWindows"), "lpEnumFunc")
  assert_eq(cb.ty.kind, "fnptr")
  assert_eq(cb.ty.name, "WNDENUMPROC")
  let mbt = emit_mbt(ir, "SigTest")
  assert_true(
    extern_line(mbt, "CreateProcessW").contains("dw_creation_flags : UInt32"),
  )
  assert_true(
    extern_line(mbt, "OpenProcess").contains("(dw_desired_access : UInt32,"),
  )
  let rf = extern_line(mbt, "ReadFile")
  assert_true(rf.contains("lp_overlapped : UInt64"))
  assert_true(rf.contains("lp_number_of_bytes_read : UInt64"))
  assert_true(!mbt.contains("#borrow(lp_number_of_bytes_read"))
  assert_true(
    extern_line(mbt, "DefWindowProcW").contains(
      "w_param : UInt64, l_param : Int64) -> Int64",
    ),
  )
  assert_true(
    extern_line(mbt, "EnumWindows").contains(
      "(lp_enum_func : UInt64, l_param : Int64)",
    ),
  )
  assert_true(
    extern_line(mbt, "GetStdHandle").contains("(n_std_handle : UInt32)"),
  )
  assert_true(
    extern_line(mbt, "RegQueryValueExW").contains("lp_reserved : UInt64"),
  )
  // r4 COM param: DrawRectangle(rect, brush, FLOAT strokeWidth, style) at slot 16.
  assert_true(
    mbt.contains(
      "pub fn ID2D1RenderTarget::draw_rectangle(self : ID2D1RenderTarget, rect : UInt64, brush : UInt64, stroke_width : Float, stroke_style : UInt64) -> Unit {",
    ),
  )
  assert_true(
    mbt.contains(
      "self.0.callf_i64(16, rect, brush, @Win32Runtime.f32_arg(stroke_width), stroke_style, 0UL, 0UL, 4)",
    ),
  )
  // r8 COM params: IWICBitmapFrameEncode::SetResolution(double, double).
  assert_true(mbt.contains("dpi_x : Double, dpi_y : Double) -> Int32 {"))
  assert_true(
    mbt.contains(
      "@Win32Runtime.f64_arg(dpi_x), @Win32Runtime.f64_arg(dpi_y), 0UL, 0UL, 0UL, 0UL, 3).to_int()",
    ),
  )
  // JSON fallback resolves identically.
  let jir = match
    UnitIr::from_json_text(winmd_ir_json(winmd, allow, ifaces~), Map([])) {
    Err(e) => abort(e)
    Ok(x) => x
  }
  let jflags = find_param(find_method(jir, "CreateProcessW"), "dwCreationFlags")
  assert_eq(jflags.ty.kind, "u4")
  assert_eq(jflags.ty.name, "PROCESS_CREATION_FLAGS")
  let jov = find_param(find_method(jir, "ReadFile"), "lpOverlapped")
  assert_true(jov.nullable())
  assert_eq(emit_mbt(jir, "SigTest"), mbt)
}

///|
test "emit has no P*-prefix pointer heuristic and maps optional / callback / LPARAM params" {
  let ir : UnitIr = {
    schema: "mbtwin-ir5",
    source: "test",
    methods: [
      {
        name: "Legacy",
        dll: "KERNEL32.dll",
        ret: ty_named("isize", "LRESULT"),
        ret_flags: 0,
        params: [
          // Unresolved enum spelled P*: must not become a pointer any more.
          make_param("dwFlags", ty_valuetype("PROCESS_CREATION_FLAGS")),
          // [Optional] struct pointer -> address.
          make_param(
            "lpOverlapped",
            ty_ptr(ty_valuetype("OVERLAPPED")),
            flags=PARAM_FLAG_OPTIONAL,
          ),
          // Non-optional out struct pointer stays a borrowed buffer.
          make_param("lpInfo", ty_ptr(ty_valuetype("SYSTEM_INFO"))),
          make_param("lpfn", ty_named("fnptr", "WNDENUMPROC")),
          make_param("wParam", ty_named("usize", "WPARAM")),
          make_param("lParam", ty_named("isize", "LPARAM")),
          make_param("hWnd", ty_named("isize", "HWND")),
          make_param("x", ty_simple("r4")),
          make_param("y", ty_simple("r8")),
          make_param("s", ty_simple("i2")),
        ],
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
  let mbt = emit_mbt(ir, "SigTest")
  let line = extern_line(mbt, "Legacy")
  assert_eq(
    line, "pub extern \"C\" fn legacy(dw_flags : Int32, lp_overlapped : UInt64, lp_info : Bytes, lpfn : UInt64, w_param : UInt64, l_param : Int64, h_wnd : UInt64, x : Float, y : Double, s : Int16) -> Int64 = \"Legacy\"",
  )
  assert_true(mbt.contains("#borrow(lp_info)\n"))
  assert_true(
    mbt.contains(
      "/// - `lp_overlapped`: `*OVERLAPPED` (addr; optional, 0=NULL)",
    ),
  )
  assert_true(
    mbt.contains("/// - `lpfn`: callback `WNDENUMPROC` (code address)"),
  )
}

///|
test "COM emit routes r4/r8 and 64-bit returns through callf trampolines" {
  let ir : UnitIr = {
    schema: "mbtwin-ir5",
    source: "test",
    methods: [],
    struct_sizes: Map([]),
    constants: [],
    struct_offsets: [],
    interfaces: [
      {
        name: "IFoo",
        ns: "Test",
        guid: None,
        base: "",
        methods: [
          { slot: 3, name: "GetWidth", ret: ty_simple("r4"), params: [], },
          {
            slot: 4,
            name: "Scale",
            ret: ty_simple("r8"),
            params: [make_param("k", ty_simple("r8"))],
          },
          {
            slot: 5,
            name: "Handle",
            ret: ty_named("isize", "HWND"),
            params: [make_param("n", ty_simple("u4"))],
          },
          {
            slot: 6,
            name: "SetOpacity",
            ret: ty_named("i4", "HRESULT"),
            params: [
              make_param("p", ty_ptr(ty_void())),
              make_param("opacity", ty_simple("r4")),
            ],
          },
          {
            slot: 7,
            name: "Plain",
            ret: ty_named("i4", "HRESULT"),
            params: [make_param("e", ty_named("i4", "D2D1_FILL_MODE"))],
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
  let mbt = emit_mbt(ir, "SigTest")
  assert_true(
    mbt.contains(
      "pub fn IFoo::get_width(self : IFoo) -> Float {\n  self.0.callf_f32(3, 0UL, 0UL, 0UL, 0UL, 0UL, 0UL, 0)\n}",
    ),
  )
  assert_true(
    mbt.contains(
      "pub fn IFoo::scale(self : IFoo, k : Double) -> Double {\n  self.0.callf_f64(4, @Win32Runtime.f64_arg(k), 0UL, 0UL, 0UL, 0UL, 0UL, 1)\n}",
    ),
  )
  assert_true(
    mbt.contains(
      "pub fn IFoo::handle(self : IFoo, n : UInt32) -> UInt64 {\n  self.0.callf_i64(5, n.to_uint64(), 0UL, 0UL, 0UL, 0UL, 0UL, 0).reinterpret_as_uint64()\n}",
    ),
  )
  assert_true(
    mbt.contains(
      "self.0.callf_i64(6, p, @Win32Runtime.f32_arg(opacity), 0UL, 0UL, 0UL, 0UL, 2).to_int()",
    ),
  )
  // Integer-only / 32-bit return methods keep the call0..6 trampolines.
  assert_true(
    mbt.contains("self.0.call1(7, e.to_int64().reinterpret_as_uint64())"),
  )
}

///|
test "WIR5 roundtrip keeps param flags and typedef names on primitive kinds" {
  let ir : UnitIr = {
    schema: "mbtwin-ir5",
    source: "test",
    methods: [
      {
        name: "F",
        dll: "X.dll",
        ret: ty_named("i4", "HRESULT"),
        ret_flags: 0,
        params: [
          make_param("a", ty_named("u4", "PROCESS_CREATION_FLAGS"), flags=0x13),
          make_param(
            "b",
            { kind: "ptr", name: "PWSTR", inner: Some(ty_simple("u2")), },
            flags=PARAM_FLAG_RESERVED,
          ),
        ],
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
  let back = match UnitIr::from_hir_bytes(ir.to_hir_bytes()) {
    Err(e) => abort(e)
    Ok(x) => x
  }
  let m = back.methods[0]
  assert_eq(m.ret.name, "HRESULT")
  assert_eq(m.params[0].flags, 0x13)
  assert_eq(m.params[0].ty.name, "PROCESS_CREATION_FLAGS")
  assert_eq(m.params[1].flags, PARAM_FLAG_RESERVED)
  assert_eq(m.params[1].ty.name, "PWSTR")
  assert_true(m.params[1].nullable())
}
