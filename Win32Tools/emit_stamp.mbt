///|
/// Skip emit/write when inputs are unchanged since the last successful
/// generate for that package. Stamp covers emit schema, IR cache schema,
/// translation-config text, allowlist, and the winmd/RDL source fingerprint.
///
/// Sidecar: `_cache/emit-stamps/<Pkg>.stamp` (gitignored via `_cache/`).

///|
/// Bump when emitter output shape changes without an IR schema bump.
pub const EMIT_SCHEMA : String = "32"

///|
let emit_stamp_skips : Array[Int32] = [0]

///|
pub fn emit_stamp_skip_count() -> Int32 {
  emit_stamp_skips[0]
}

///|
pub fn emit_stamp_reset_stats() -> Unit {
  emit_stamp_skips[0] = 0
}

///|
fn emit_stamp_path(pkg : String) -> String {
  "_cache/emit-stamps/\{pkg}.stamp"
}

///|
/// Resolve the metadata source path used for IR (and stamp fingerprint).
pub fn emit_stamp_source_path(cfg : TranslationConfig) -> String {
  let winmd_path = if cfg.winmd.is_empty() {
    "_cache/Windows.Win32.winmd"
  } else {
    cfg.winmd
  }
  if win32_file_exists(winmd_path) != 0 {
    winmd_path
  } else if cfg.rdl.is_empty() {
    "metadata/win32/\{cfg.framework.to_lower()}.rdl"
  } else {
    cfg.rdl
  }
}

///|
fn join_allowlist(allow : Array[String]) -> String {
  let mut s = ""
  let mut i = 0
  for a in allow {
    if i > 0 {
      s = s + ","
    }
    s = s + a
    i = i + 1
  }
  s
}

///|
/// Material hashed into the stamp (deterministic; fingerprint is the only FS probe).
pub fn emit_stamp_material(
  pkg : String,
  source : String,
  allow : Array[String],
  config_text : String,
) -> String {
  let fp = win32_file_fingerprint(source)
  let buf = StringBuilder()
  buf.write_string("emit=")
  buf.write_string(EMIT_SCHEMA)
  buf.write_char('\n')
  buf.write_string("ir=")
  buf.write_string(IR_CACHE_SCHEMA)
  buf.write_char('\n')
  buf.write_string("pkg=")
  buf.write_string(pkg)
  buf.write_char('\n')
  buf.write_string("source=")
  buf.write_string(source)
  buf.write_char('\n')
  buf.write_string("fingerprint=")
  buf.write_string(fp)
  buf.write_char('\n')
  buf.write_string("allowlist=")
  buf.write_string(join_allowlist(allow))
  buf.write_char('\n')
  buf.write_string("config=\n")
  buf.write_string(config_text)
  buf.write_char('\n')
  buf.to_string()
}

///|
pub fn emit_stamp_digest(material : String) -> String {
  let h1 = Hasher(seed=0)
  h1.combine_string(material)
  let a = h1.finalize()
  let h2 = Hasher(seed=2)
  h2.combine_string("win32-emit-stamp")
  h2.combine_string(material)
  let b = h2.finalize()
  "\{a}_\{b}"
}

///|
fn outputs_present(mbt_out : String, link_out : String) -> Bool {
  if win32_file_exists(mbt_out) == 0 {
    return false
  }
  if win32_file_exists(link_out) == 0 {
    return false
  }
  true
}

///|
/// `true` if outputs are present and the stamp matches current inputs.
pub fn emit_stamp_try_skip(
  pkg : String,
  mbt_out : String,
  link_out : String,
  source : String,
  allow : Array[String],
  config_text : String,
) -> Bool {
  if pkg.is_empty() {
    return false
  }
  if !outputs_present(mbt_out, link_out) {
    return false
  }
  if win32_file_exists(source) == 0 {
    return false
  }
  let digest = emit_stamp_digest(
    emit_stamp_material(pkg, source, allow, config_text),
  )
  match read_utf8_file(emit_stamp_path(pkg)) {
    Err(_) => false
    Ok(prev) =>
      if prev != digest {
        false
      } else {
        emit_stamp_skips[0] = emit_stamp_skips[0] + 1
        true
      }
  }
}

///|
pub fn emit_stamp_store(
  pkg : String,
  source : String,
  allow : Array[String],
  config_text : String,
) -> Unit {
  if pkg.is_empty() {
    return
  }
  mkdir_p("_cache/emit-stamps")
  let digest = emit_stamp_digest(
    emit_stamp_material(pkg, source, allow, config_text),
  )
  match write_utf8_file(emit_stamp_path(pkg), digest) {
    Err(e) => println("note: emit-stamp store fail \{pkg}: \{e}")
    Ok(_) => ()
  }
}
