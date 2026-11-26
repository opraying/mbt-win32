///|
test "WIN-07: to_snake avoids double underscores after _" {
  assert_eq(to_snake("Shell_NotifyIconW"), "shell_notify_icon_w")
  assert_eq(to_snake("CM_Disable_DevNode"), "cm_disable_dev_node")
  assert_eq(to_snake("CreateWindowExW"), "create_window_ex_w")
  assert_eq(to_snake("_Foo_BarBaz"), "_foo_bar_baz")
}

///|
test "WIN-07: WinRT emitter generates is_arm64 HFA fp dispatch for float structs" {
  let unit = match RtUnit::from_json_text(winrt_fixture_abi) {
    Ok(u) => u
    Err(e) => fail(e)
  }
  let out = emit_winrt_mbt(unit, "T", "T", "fixture")
  assert_true(out.contains("if @Win32Runtime.is_arm64()"))
  assert_true(out.contains("@Win32Runtime.f32_arg("))
}

///|
test "WIN-05 & WIN-08: winmd extraction of GUIDs, PKEYs, union offsets, fixed arrays, bitfields" {
  let winmd = "_cache/Windows.Win32.winmd"
  if win32_file_exists(winmd) == 0 {
    return
  }
  let wir = winmd_ir_wir(
    winmd,
    ["ReadFile", "SendInput", "CreateFontIndirectW", "GetCommState"],
    guids=["CLSID_FileOpenDialog", "FOLDERID_Documents"],
    pkeys=["PKEY_Device_FriendlyName"],
  )
  let ir = match UnitIr::from_hir_bytes(wir) {
    Ok(x) => x
    Err(e) => fail(e)
  }
  assert_eq(ir.guids.length(), 2)
  assert_eq(ir.property_keys.length(), 1)
  assert_eq(ir.property_keys[0].name, "PKEY_Device_FriendlyName")
  // WIN-08 anonymous union offsets flattened inside OVERLAPPED & INPUT
  assert_true(
    ir.struct_offsets.any(fn(o) {
      o.struct_name == "OVERLAPPED" && o.field_name == "Offset"
    }),
  )
  assert_true(
    ir.struct_offsets.any(fn(o) {
      o.struct_name == "OVERLAPPED" && o.field_name == "Pointer"
    }),
  )
  assert_true(
    ir.struct_offsets.any(fn(o) {
      o.struct_name == "INPUT" && o.field_name == "mi"
    }),
  )
  // WIN-08 fixed inline array metadata for LOGFONTW.lfFaceName (WCHAR[32])
  assert_true(
    ir.struct_fields.any(fn(sf) {
      sf.struct_name == "LOGFONTW" &&
      sf.field_name == "lfFaceName" &&
      sf.array_len == 32 &&
      sf.elem_size == 2
    }),
  )
  // WIN-08 [NativeBitfield] metadata on DCB
  assert_true(
    ir.bitfields.any(fn(bf) {
      bf.struct_name == "DCB" && bf.field_name == "fBinary"
    }),
  )
  let mbt = emit_mbt(ir, "MetaP2Test")
  assert_true(
    mbt.contains("pub fn clsid_file_open_dialog() -> @Win32Runtime.Guid"),
  )
  assert_true(
    mbt.contains(
      "pub fn pkey_device_friendly_name() -> @Win32Runtime.PropertyKey",
    ),
  )
  assert_true(mbt.contains("pub const LEN_LOGFONTW_lfFaceName : Int = 32"))
  assert_true(mbt.contains("pub const ELEM_SIZE_LOGFONTW_lfFaceName : Int = 2"))
  assert_true(mbt.contains("pub const BITOFF_DCB_fBinary : Int ="))
  assert_true(mbt.contains("pub const BITLEN_DCB_fBinary : Int = 1"))
}

///|
test "WIN-04: Win32 typed_structs, COM query/to_base/checked, and Win32 COM implement" {
  let winmd = "_cache/Windows.Win32.winmd"
  if win32_file_exists(winmd) == 0 {
    return
  }
  let cfg = parse_config(
    "[unit]\nframework = \"P2ComTest\"\n[allowlist]\nRegisterDragDrop = true\n[interfaces]\nIDropTarget = true\nIDWriteTextRenderer = true\nIDWritePixelSnapping = true\nIUnknown = true\n[typed_structs]\nPOINTL = true\n[implement]\nIDropTarget = true\nIDWriteTextRenderer = true\n",
  )
  let wir = winmd_ir_wir(winmd, cfg.allowlist, ifaces=cfg.interfaces)
  let ir = match UnitIr::from_hir_bytes(wir) {
    Ok(x) => x
    Err(e) => fail(e)
  }
  let mbt = emit_mbt(
    ir,
    "P2ComTest",
    typed_structs=cfg.typed_structs,
    implement=cfg.implement,
  )
  // Typed struct codec
  assert_true(mbt.contains("pub(all) struct POINTL"))
  assert_true(mbt.contains("pub fn POINTL::from_buf"))
  assert_true(mbt.contains("pub fn POINTL::to_buf"))
  // COM ComInterface + IsComInterface impl + query + query_as/cast_as + to_base + checked
  assert_true(
    mbt.contains("pub impl @Win32Runtime.ComInterface for IDropTarget"),
  )
  assert_true(
    mbt.contains("pub impl @Win32Runtime.IsComInterface for IDropTarget"),
  )
  assert_true(mbt.contains("pub fn IDropTarget::query"))
  assert_true(
    mbt.contains(
      "pub fn[T : @Win32Runtime.IsComInterface] IDropTarget::query_as(",
    ),
  )
  assert_true(
    mbt.contains(
      "pub fn[T : @Win32Runtime.IsComInterface] IDropTarget::cast_as(",
    ),
  )
  assert_true(
    mbt.contains("pub fn IDWriteTextRenderer::to_id_write_pixel_snapping"),
  )
  assert_true(mbt.contains("_checked("))
  // Win32 COM [implement]
  assert_true(mbt.contains("pub(all) struct IDropTargetImpl"))
  assert_true(mbt.contains("pub fn IDropTarget::vtable_spec"))
  assert_true(mbt.contains("pub fn IDropTarget::implement"))
  assert_true(mbt.contains("pub(all) struct IDWriteTextRendererImpl"))
  assert_true(mbt.contains("pub fn IDWriteTextRenderer::implement"))
}
