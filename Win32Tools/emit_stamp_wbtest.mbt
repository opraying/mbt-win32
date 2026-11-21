///|
test "emit_stamp_digest is stable" {
  let a = emit_stamp_digest("hello\nworld")
  let b = emit_stamp_digest("hello\nworld")
  let c = emit_stamp_digest("hello\nWORLD")
  inspect(a == b, content="true")
  inspect(a != c, content="true")
}

///|
test "emit_stamp_try_skip_roundtrip" {
  mkdir_p("_cache/emit-stamp-test")
  let mbt_out = "_cache/emit-stamp-test/out.mbt"
  let link_out = "_cache/emit-stamp-test/link.json"
  match write_utf8_file(mbt_out, "// stamp test\n") {
    Err(e) => abort(e)
    Ok(_) => ()
  }
  match write_utf8_file(link_out, "{}\n") {
    Err(e) => abort(e)
    Ok(_) => ()
  }
  let source = "metadata/win32/sysinfoapi.rdl"
  let allow = ["GetTickCount", "GetTickCount64"]
  let config = "[unit]\nframework = \"EmitStampTest\"\n"
  emit_stamp_reset_stats()
  emit_stamp_store("EmitStampTest", source, allow, config)
  let hit = emit_stamp_try_skip(
    "EmitStampTest",
    mbt_out,
    link_out,
    source,
    allow,
    config,
  )
  inspect(hit, content="true")
  assert_eq(emit_stamp_skip_count(), 1)
  // Config change busts the stamp.
  let miss = emit_stamp_try_skip(
    "EmitStampTest",
    mbt_out,
    link_out,
    source,
    allow,
    config + "stub = \"x\"\n",
  )
  inspect(miss, content="false")
  assert_eq(emit_stamp_skip_count(), 1)
}
