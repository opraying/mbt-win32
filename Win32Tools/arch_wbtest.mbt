///|
test "parse_arch_mask and ir_cache_path separate x64 and arm64" {
  assert_eq(parse_arch_mask(""), 0)
  assert_eq(parse_arch_mask("x64"), ARCH_X64)
  assert_eq(parse_arch_mask("x86_64"), ARCH_X64)
  assert_eq(parse_arch_mask("arm64"), ARCH_ARM64)
  assert_eq(parse_arch_mask("aarch64"), ARCH_ARM64)
  assert_eq(parse_arch_mask("x64|arm64"), ARCH_X64 | ARCH_ARM64)
  assert_eq(parse_arch_mask("x86"), ARCH_X86)

  let src = "metadata/win32/sysinfoapi.rdl"
  let allow = ["GetTickCount"]
  let p_default = ir_cache_path(src, allow, "Sysinfoapi")
  let p_x64 = ir_cache_path(src, allow, "Sysinfoapi", arch=ARCH_X64)
  let p_arm64 = ir_cache_path(src, allow, "Sysinfoapi", arch=ARCH_ARM64)
  let p_both = ir_cache_path(
    src,
    allow,
    "Sysinfoapi",
    arch=ARCH_X64 | ARCH_ARM64,
  )
  assert_eq(p_default, p_x64)
  assert_true(p_x64 != p_arm64)
  assert_true(p_arm64 != p_both)
  assert_true(p_x64 != p_both)

  let cfg = parse_config("[unit]\nframework = \"Test\"\narch = \"arm64\"\n")
  assert_eq(cfg.arch, ARCH_ARM64)
  assert_eq(resolve_arch_mask(cfg), ARCH_ARM64)
  assert_eq(resolve_arch_mask(cfg, cli_arch=ARCH_X64), ARCH_X64)
}

///|
test "SupportedArchitecture filters X64 vs Arm64 methods and structs in winmd" {
  let winmd = "_cache/Windows.Win32.winmd"
  if win32_file_exists(winmd) == 0 {
    return
  }
  // RtlAddFunctionTable has distinct X64 (arch=2) and Arm64 (arch=4) MethodDefs,
  // and RtlUnwindEx is X64|Arm64 (arch=6), while GetTickCount is universal (arch=0).
  let allow = ["RtlAddFunctionTable", "RtlUnwindEx", "GetTickCount"]

  let wir_x64 = winmd_ir_wir(winmd, allow, arch=ARCH_X64)
  let ir_x64 = UnitIr::from_hir_bytes(wir_x64).unwrap()
  assert_eq(ir_x64.methods.length(), 3)

  let wir_arm64 = winmd_ir_wir(winmd, allow, arch=ARCH_ARM64)
  let ir_arm64 = UnitIr::from_hir_bytes(wir_arm64).unwrap()
  assert_eq(ir_arm64.methods.length(), 3)

  // RtlLookupFunctionEntry takes a CONTEXT / RUNTIME_FUNCTION; on X64 vs Arm64
  // CONTEXT resolves to the architecture-specific TypeDef with different sizes.
  let wir_ctx_x64 = winmd_ir_wir(winmd, ["GetThreadContext"], arch=ARCH_X64)
  let ir_ctx_x64 = UnitIr::from_hir_bytes(wir_ctx_x64).unwrap()
  let wir_ctx_arm64 = winmd_ir_wir(winmd, ["GetThreadContext"], arch=ARCH_ARM64)
  let ir_ctx_arm64 = UnitIr::from_hir_bytes(wir_ctx_arm64).unwrap()
  let sz_x64 = ir_ctx_x64.struct_sizes.get("CONTEXT").unwrap()
  let sz_arm64 = ir_ctx_arm64.struct_sizes.get("CONTEXT").unwrap()
  assert_eq(sz_x64, 1232)
  assert_true(sz_arm64 != sz_x64)
  assert_true(sz_arm64 > 0)

  // X86-only method (e.g. SetWindowLongA is X86|X64? Wait: RtlAddFunctionTable is X64|Arm64 only).
  // When requesting X86 only, RtlAddFunctionTable (X64|Arm64) must be filtered out,
  // while universal GetTickCount remains.
  let wir_x86 = winmd_ir_wir(
    winmd,
    ["RtlAddFunctionTable", "GetTickCount"],
    arch=ARCH_X86,
  )
  let ir_x86 = UnitIr::from_hir_bytes(wir_x86).unwrap()
  assert_eq(ir_x86.methods.length(), 1)
  assert_eq(ir_x86.methods[0].name, "GetTickCount")

  // JSON path must apply the same architecture filter.
  let json_arm64 = winmd_ir_json(winmd, ["GetThreadContext"], arch=ARCH_ARM64)
  let jir_arm64 = UnitIr::from_json_text(json_arm64, Map([])).unwrap()
  assert_eq(jir_arm64.struct_sizes.get("CONTEXT").unwrap(), sz_arm64)
}
