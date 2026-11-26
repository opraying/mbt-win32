///|
/// Regression (wave 8): the cold IR path (winmd JSON / RDL) used to alias the
/// translation-config `[struct_sizes]` map and merge every winmd ClassLayout
/// size into it. Emit treats that map as `explicit_sizes`, so a cold generate
/// emitted hundreds of unrelated SIZEOF_*/OFF_* while a warm (IR-cache hit)
/// generate did not. Builders must leave the config map untouched.
test "from_json_text does not mutate config struct_sizes" {
  let json =
    #|{"schema":"mbtwin-ir5","source":"t","methods":[],
    #| "struct_sizes":{"RECT":16,"POINT":8},"constants":[],"struct_offsets":[]}
  let explicit : Map[String, Int32] = Map([("MY_STRUCT", 4)])
  let ir = match UnitIr::from_json_text(json, explicit) {
    Err(e) => abort(e)
    Ok(x) => x
  }
  assert_eq(explicit.length(), 1)
  assert_eq(ir.struct_sizes.get("RECT"), Some(16))
  assert_eq(ir.struct_sizes.get("MY_STRUCT"), Some(4))
}

///|
test "parse_rdl and ensure_struct_sizes do not mutate config struct_sizes" {
  let rdl =
    #|#[dll("kernel32")]
    #|extern fn GetSystemTime(lpSystemTime: *mut SYSTEMTIME);
  let explicit : Map[String, Int32] = Map([])
  let ir = ensure_struct_sizes(parse_rdl(rdl, "t.rdl", [], explicit))
  assert_eq(explicit.length(), 0)
  ignore(ir)
}

///|
test "cold and warm IR emit identical SIZEOF scope" {
  // Cold: JSON with winmd sizes for structs this package never references.
  let json =
    #|{"schema":"mbtwin-ir5","source":"t","methods":[],
    #| "struct_sizes":{"UNRELATED":12},"constants":[],
    #| "struct_offsets":[{"struct":"UNRELATED","field":"a","offset":4}]}
  let explicit : Map[String, Int32] = Map([])
  let cold = match UnitIr::from_json_text(json, explicit) {
    Err(e) => abort(e)
    Ok(x) => x
  }
  let cold_out = emit_mbt(cold, "T", explicit_sizes=explicit)
  // Warm: same IR through the .hir cache round-trip.
  let warm = match UnitIr::from_hir_bytes(cold.to_hir_bytes()) {
    Err(e) => abort(e)
    Ok(x) => x
  }
  let warm_out = emit_mbt(warm, "T", explicit_sizes=explicit)
  assert_eq(cold_out, warm_out)
  assert_eq(cold_out.contains("SIZEOF_UNRELATED"), false)
  assert_eq(cold_out.contains("OFF_UNRELATED"), false)
}
