///|
fn[T] die(msg : String) -> T {
  println("error: \{msg}")
  abort(msg)
}

///|
fn write_out(path : String, contents : String) -> Unit {
  match write_utf8_file(path, contents) {
    Err(e) => die(e)
    Ok(_) => println("wrote \{path}")
  }
}

///|
fn package_dir(config_path : String) -> String {
  match config_path.split_once("/") {
    None => config_path
    Some((pkg, _)) => pkg.to_owned()
  }
}

///|
fn merge_sizes(ir : UnitIr, sizes : Map[String, Int32]) -> UnitIr {
  for k, v in sizes {
    ir.struct_sizes.set(k, v)
  }
  ir
}

///|
/// Stage timings for one `load_unit_ir` / emit (microseconds). Reset per package.
let last_winmd_us : Array[Int32] = [0]

///|
let last_json_us : Array[Int32] = [0]

///|
let last_hir_us : Array[Int32] = [0]

///|
let last_emit_us : Array[Int32] = [0]

///|
let last_ir_source : Array[String] = [""]

///|
fn reset_stage_timing() -> Unit {
  last_winmd_us[0] = 0
  last_json_us[0] = 0
  last_hir_us[0] = 0
  last_emit_us[0] = 0
  last_ir_source[0] = ""
}

///|
fn print_stage_timing(pkg : String) -> Unit {
  if !gen_timing_enabled() {
    return
  }
  println(
    "timing pkg=\{pkg} source=\{last_ir_source[0]} winmd_ms=\{fmt_ms(last_winmd_us[0])} json_ms=\{fmt_ms(last_json_us[0])} hir_ms=\{fmt_ms(last_hir_us[0])} emit_ms=\{fmt_ms(last_emit_us[0])}",
  )
}

///|
/// Load `UnitIr` for a package.
///
/// Hot path: WIR2 disk cache → `UnitIr::from_hir_bytes` only.
/// **Never** calls `@json.parse` / `from_winmd_json_fast` on a cache hit.
/// Cold path (today): winmd → JSON string → `from_winmd_json_fast` (still JSON),
/// then store WIR2. When MethodDef lands `win32_winmd_ir_wir`, prefer Bytes WIR2
/// before JSON.
let cli_arch_override : Array[Int32] = [0]

///|
pub fn resolve_arch_mask(
  cfg : TranslationConfig,
  cli_arch~ : Int32 = 0,
) -> Int32 {
  if cli_arch > 0 {
    return cli_arch
  }
  if cfg.arch > 0 {
    return cfg.arch
  }
  match @env.get_env_var("WIN32_ARCH") {
    Some(v) => {
      let parsed = parse_arch_mask(v)
      if parsed > 0 {
        parsed
      } else {
        ARCH_DEFAULT
      }
    }
    None => ARCH_DEFAULT
  }
}

///|
fn load_unit_ir(pkg : String, cfg : TranslationConfig) -> UnitIr {
  let arch = resolve_arch_mask(cfg, cli_arch=cli_arch_override[0])
  let winmd_path = if cfg.winmd.is_empty() {
    "_cache/Windows.Win32.winmd"
  } else {
    cfg.winmd
  }
  let source_key = if win32_file_exists(winmd_path) != 0 {
    winmd_path
  } else if cfg.rdl.is_empty() {
    "metadata/win32/\{cfg.framework.to_lower()}.rdl"
  } else {
    cfg.rdl
  }
  let cache_path = ir_cache_path(
    source_key,
    cfg.allowlist,
    pkg,
    consts=cfg.constants,
    enums=cfg.enums,
    ifaces=cfg.interfaces,
    layouts=cfg.struct_layouts,
    closure_depth=cfg.struct_closure_depth,
    guids=cfg.guids,
    pkeys=cfg.property_keys,
    arch~,
  )
  if ir_cache_enabled() {
    let t_hir = now_us()
    match ir_cache_try_load(cache_path) {
      Some(ir) => {
        last_hir_us[0] = elapsed_us(t_hir)
        last_winmd_us[0] = 0
        last_json_us[0] = 0
        last_ir_source[0] = "cache"
        let ir2 = merge_sizes(ir, cfg.struct_sizes)
        println(
          "ir source=cache methods=\{ir2.methods.length()} path=\{cache_path}",
        )
        // Cache hit: return WIR4 decode only — no JSON parse.
        return ir2
      }
      None => last_hir_us[0] = elapsed_us(t_hir)
    }
  }
  let mut ir : UnitIr = {
    schema: "mbtwin-ir5",
    source: "",
    methods: [],
    struct_sizes: copy_struct_sizes(cfg.struct_sizes),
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
  let mut got = false
  if win32_file_exists(winmd_path) != 0 &&
    (
      cfg.allowlist.length() != 0 ||
      cfg.constants.length() != 0 ||
      cfg.enums.length() != 0 ||
      cfg.interfaces.length() != 0 ||
      cfg.guids.length() != 0 ||
      cfg.property_keys.length() != 0
    ) {
    // Prefer C→WIR (no JSON). Fall back to JSON then RDL.
    let t_winmd = now_us()
    let wir = winmd_ir_wir(
      winmd_path,
      cfg.allowlist,
      consts=cfg.constants,
      enums=cfg.enums,
      ifaces=cfg.interfaces,
      layouts=cfg.struct_layouts,
      closure_depth=cfg.struct_closure_depth,
      guids=cfg.guids,
      pkeys=cfg.property_keys,
      arch~,
    )
    last_winmd_us[0] = elapsed_us(t_winmd)
    if wir.length() != 0 {
      let t_hir = now_us()
      match UnitIr::from_hir_bytes(wir) {
        Ok(parsed) => {
          last_hir_us[0] = last_hir_us[0] + elapsed_us(t_hir)
          last_json_us[0] = 0
          if parsed.methods.length() != 0 ||
            parsed.constants.length() != 0 ||
            parsed.interfaces.length() != 0 ||
            parsed.guids.length() != 0 ||
            parsed.property_keys.length() != 0 {
            ir = merge_sizes(parsed, cfg.struct_sizes)
            got = true
            last_ir_source[0] = "winmd-wir"
            println(
              "ir source=winmd-wir methods=\{ir.methods.length()} consts=\{ir.constants.length()} offsets=\{ir.struct_offsets.length()} ifaces=\{ir.interfaces.length()} guids=\{ir.guids.length()} pkeys=\{ir.property_keys.length()} path=\{winmd_path}",
            )
          }
        }
        Err(e) => {
          last_hir_us[0] = last_hir_us[0] + elapsed_us(t_hir)
          println("note: winmd WIR decode failed (\{e}); trying JSON")
        }
      }
    }
    if !got {
      let t_winmd2 = now_us()
      let json = winmd_ir_json(
        winmd_path,
        cfg.allowlist,
        consts=cfg.constants,
        enums=cfg.enums,
        ifaces=cfg.interfaces,
        layouts=cfg.struct_layouts,
        closure_depth=cfg.struct_closure_depth,
        guids=cfg.guids,
        pkeys=cfg.property_keys,
        arch~,
      )
      last_winmd_us[0] = last_winmd_us[0] + elapsed_us(t_winmd2)
      let t_json = now_us()
      match UnitIr::from_winmd_json_fast(json, cfg.struct_sizes) {
        Ok(parsed) => {
          last_json_us[0] = elapsed_us(t_json)
          if parsed.methods.length() != 0 ||
            parsed.constants.length() != 0 ||
            parsed.interfaces.length() != 0 ||
            parsed.guids.length() != 0 ||
            parsed.property_keys.length() != 0 {
            ir = parsed
            got = true
            last_ir_source[0] = "winmd-json"
            println(
              "ir source=winmd-json methods=\{ir.methods.length()} consts=\{ir.constants.length()} offsets=\{ir.struct_offsets.length()} ifaces=\{ir.interfaces.length()} path=\{winmd_path}",
            )
          } else {
            println("note: winmd returned 0 methods; falling back to RDL")
          }
        }
        Err(e) => {
          last_json_us[0] = elapsed_us(t_json)
          println("note: winmd JSON parse failed (\{e}); falling back to RDL")
        }
      }
    }
  }
  if !got {
    let rdl_path = if cfg.rdl.is_empty() {
      "metadata/win32/\{cfg.framework.to_lower()}.rdl"
    } else {
      cfg.rdl
    }
    let rdl_text = match read_utf8_file(rdl_path) {
      Err(e) => die(e)
      Ok(t) => t
    }
    ir = parse_rdl(rdl_text, rdl_path, cfg.allowlist, cfg.struct_sizes)
    last_ir_source[0] = "rdl"
    last_winmd_us[0] = 0
    last_json_us[0] = 0
    println("ir source=rdl methods=\{ir.methods.length()} path=\{rdl_path}")
  }
  ir = ensure_struct_sizes(ir)
  if ir_cache_enabled() {
    let t_store = now_us()
    ir_cache_store(cache_path, ir)
    // Cold path: hir_ms is WIR2 encode+write (decode was a miss).
    last_hir_us[0] = last_hir_us[0] + elapsed_us(t_store)
  }
  ir
}

///|
fn ensure_pkg_symlink(pkg : String, stub : String) -> Unit {
  let link_path = "\{pkg}/\{stub}.mbt"
  match symlink_or_copy(link_path, "../generated/\{pkg}/\{stub}.mbt") {
    Err(e) => die(e)
    Ok(_) => println("link \{link_path} -> ../generated/\{pkg}/\{stub}.mbt")
  }
}

///|
/// `[nogil]` names that are not methods of this package's IR (typo, or not
/// in `[allowlist]`). Sorted, for a deterministic error.
pub fn nogil_unknown(ir : UnitIr, nogil : Array[String]) -> Array[String] {
  let have : Map[String, Bool] = Map([])
  for m in ir.methods {
    have.set(m.name, true)
  }
  let out : Array[String] = []
  for n in nogil {
    if !have.contains(n) {
      out.push(n)
    }
  }
  sorted_strings(out)
}

///|
/// Missing `moon.pkg` wiring for a package that ships `nogil.generated.c`
/// (Win32Tools never edits the hand-written moon.pkg; it only checks it).
pub fn nogil_moon_pkg_problems(moon_pkg : String) -> Array[String] {
  let out : Array[String] = []
  if !moon_pkg.contains("\"nogil.generated.c\"") {
    out.push("options(\"native-stub\": [ ..., \"nogil.generated.c\" ])")
  }
  if !moon_pkg.contains("\"opraying/win32/Win32Runtime\"") {
    out.push(
      "import \"opraying/win32/Win32Runtime\" (links win32_gil_release/restore)",
    )
  }
  out
}

///|
/// Emit `generated/<Pkg>/nogil.generated.c` + `<Pkg>/nogil.generated.c`
/// symlink for `[nogil]` APIs; die on unknown names or missing moon.pkg wiring.
fn generate_nogil(
  pkg : String,
  cfg : TranslationConfig,
  ir : UnitIr,
  raw : RawPtrConfig,
  deferred : Array[String],
) -> Unit {
  if cfg.nogil.length() == 0 {
    return
  }
  let unknown = nogil_unknown(ir, cfg.nogil)
  if unknown.length() != 0 {
    die(
      "\{pkg}/translation-config.toml: [nogil] names not in this package's methods (add to [allowlist]?): \{join_csv(unknown)}",
    )
  }
  // Lazy APIs release the GIL in their lazy.generated.c trampoline instead
  // (a nogil trampoline would import the export statically).
  let static_nogil = cfg.nogil.filter(n => !deferred.contains(n))
  let c_out = "generated/\{pkg}/nogil.generated.c"
  write_out(
    c_out,
    emit_nogil_c(ir, pkg, static_nogil, renames=cfg.renames, raw~),
  )
  let link_path = "\{pkg}/nogil.generated.c"
  match symlink_or_copy(link_path, "../generated/\{pkg}/nogil.generated.c") {
    Err(e) => die(e)
    Ok(_) =>
      println("link \{link_path} -> ../generated/\{pkg}/nogil.generated.c")
  }
  let moon_pkg = match read_utf8_file("\{pkg}/moon.pkg") {
    Err(e) => die(e)
    Ok(t) => t
  }
  let problems = nogil_moon_pkg_problems(moon_pkg)
  if problems.length() != 0 {
    die("\{pkg}/moon.pkg: [nogil] needs \{join_csv(problems)}")
  }
}

///|
/// Missing `moon.pkg` wiring for a package that ships `lazy.generated.c`.
pub fn lazy_moon_pkg_problems(moon_pkg : String) -> Array[String] {
  let out : Array[String] = []
  if !moon_pkg.contains("\"lazy.generated.c\"") {
    out.push("options(\"native-stub\": [ ..., \"lazy.generated.c\" ])")
  }
  if !moon_pkg.contains("\"opraying/win32/Win32Runtime\"") {
    out.push(
      "import \"opraying/win32/Win32Runtime\" (requires_windows, win32_lazy_resolve)",
    )
  }
  out
}

///|
/// Emit `generated/<Pkg>/lazy.generated.c` + `<Pkg>/lazy.generated.c` symlink
/// for APIs newer than the floor; die on missing moon.pkg wiring.
fn generate_lazy(
  pkg : String,
  cfg : TranslationConfig,
  ir : UnitIr,
  raw : RawPtrConfig,
  deferred : Array[String],
  min_build : Int32,
) -> Unit {
  if deferred.length() == 0 {
    return
  }
  let builds : Map[String, Int32] = Map([])
  for n in deferred {
    match method_since(ir, cfg.since, n) {
      Some((b, _)) => builds.set(n, b)
      None => ()
    }
  }
  let c_out = "generated/\{pkg}/lazy.generated.c"
  write_out(
    c_out,
    emit_lazy_c(
      ir,
      pkg,
      deferred,
      builds,
      renames=cfg.renames,
      raw~,
      nogil=cfg.nogil.filter(n => deferred.contains(n)),
    ),
  )
  let link_path = "\{pkg}/lazy.generated.c"
  match symlink_or_copy(link_path, "../generated/\{pkg}/lazy.generated.c") {
    Err(e) => die(e)
    Ok(_) =>
      println("link \{link_path} -> ../generated/\{pkg}/lazy.generated.c")
  }
  let moon_pkg = match read_utf8_file("\{pkg}/moon.pkg") {
    Err(e) => die(e)
    Ok(t) => t
  }
  let problems = lazy_moon_pkg_problems(moon_pkg)
  if problems.length() != 0 {
    die(
      "\{pkg}/moon.pkg: \{deferred.length()} API(s) newer than the floor (build \{min_build}) need \{join_csv(problems)}",
    )
  }
}

///|
fn generate_pkg(pkg : String) -> Unit {
  reset_stage_timing()
  let cfg_path = "\{pkg}/translation-config.toml"
  let cfg = match load_config_file(cfg_path) {
    Err(e) => die(e)
    Ok(c) => c
  }
  write_package_readme(pkg, cfg)
  if cfg.framework.is_empty() {
    die("\{cfg_path}: missing [unit] framework")
  }
  if !cfg.winrt_namespace.is_empty() {
    generate_winrt_pkg(pkg, cfg)
    return
  }
  let stub = if cfg.stub.is_empty() {
    "\{cfg.framework.to_lower()}.generated"
  } else {
    cfg.stub
  }
  let gen_dir = "generated/\{pkg}"
  let mbt_out = "\{gen_dir}/\{stub}.mbt"
  let link_out = "\{gen_dir}/link.json"
  let config_text = match read_utf8_file(cfg_path) {
    Err(e) => die(e)
    Ok(t) => t
  }
  let source = emit_stamp_source_path(cfg)
  // The floor changes which APIs are bound lazily: part of the stamp input.
  let min_build = load_min_build()
  let arch = resolve_arch_mask(cfg, cli_arch=cli_arch_override[0])
  let arch_tag = if arch != ARCH_DEFAULT { "\n# arch=\{arch}" } else { "" }
  let config_text = config_text +
    "\n# windows-target min_build=\{min_build}\n# docs \{docs_fingerprint(WIN32_DOCS_PATH)}\{arch_tag}\n"
  if emit_stamp_try_skip(
      pkg,
      mbt_out,
      link_out,
      source,
      cfg.allowlist,
      config_text,
    ) {
    println("emit-stamp skip \{pkg}")
    ensure_pkg_symlink(pkg, stub)
    last_ir_source[0] = "stamp"
    print_stage_timing(pkg)
    return
  }
  let ir = load_unit_ir(pkg, cfg)
  let raw = RawPtrConfig::new(params=cfg.raw_ptr, types=cfg.raw_ptr_types)
  let raw_bad = raw_ptr_unknown(ir, raw)
  if raw_bad.length() > 0 {
    die(
      "\{cfg_path}: [raw_ptr]/[raw_ptr_types] entries match no pointer param of an allowlisted API: \{join_csv(raw_bad)}",
    )
  }
  mkdir_p(gen_dir)
  let t_emit = now_us()
  let typed_errs = typed_problems(ir, cfg.typed, cfg.renames, raw~)
  if typed_errs.length() > 0 {
    die("\{pkg}/translation-config.toml: [typed] \{join_csv(typed_errs)}")
  }
  let deferred = lazy_methods(ir, min_build, cfg.since)

  write_out(
    mbt_out,
    emit_mbt(
      ir,
      pkg,
      typed=cfg.typed,
      explicit_sizes=cfg.struct_sizes,
      renames=cfg.renames,
      nogil=cfg.nogil,
      raw~,
      layouts=cfg.struct_layouts,
      offset_scope=cfg.struct_closure_depth > 0 ||
        cfg.struct_layouts.length() > 0,
      min_build~,
      since=cfg.since,
      typed_structs=cfg.typed_structs,
      implement=cfg.implement,
    ),
  )
  write_out(
    link_out,
    emit_link_json(ir, "opraying/win32/\{pkg}", cfg.msvc_libs),
  )
  ensure_pkg_symlink(pkg, stub)
  generate_nogil(pkg, cfg, ir, raw, deferred)
  generate_lazy(pkg, cfg, ir, raw, deferred, min_build)
  emit_stamp_store(pkg, source, cfg.allowlist, config_text)
  last_emit_us[0] = elapsed_us(t_emit)
  print_stage_timing(pkg)
}

///|
/// WinRT path: `Windows.winmd` → `winrt_ir.c` JSON → `emit_winrt_mbt`.
/// A missing winmd keeps the checked-in output (WinRT metadata is fetched
/// separately: `scripts/fetch-winrt-winmd.sh`).
fn generate_winrt_pkg(pkg : String, cfg : TranslationConfig) -> Unit {
  let cfg_path = "\{pkg}/translation-config.toml"
  let stub = if cfg.stub.is_empty() { "winrt.generated" } else { cfg.stub }
  let winmd = if cfg.winmd.is_empty() {
    "_cache/Windows.winmd"
  } else {
    cfg.winmd
  }
  let gen_dir = "generated/\{pkg}"
  let mbt_out = "\{gen_dir}/\{stub}.mbt"
  let link_out = "\{gen_dir}/link.json"
  if win32_file_exists(winmd) == 0 {
    println(
      "note: \{pkg}: \{winmd} missing (scripts/fetch-winrt-winmd.sh); keeping \{mbt_out}",
    )
    if win32_file_exists(mbt_out) != 0 {
      ensure_pkg_symlink(pkg, stub)
    }
    last_ir_source[0] = "winrt-missing"
    print_stage_timing(pkg)
    return
  }
  let mut config_text = match read_utf8_file(cfg_path) {
    Err(e) => die(e)
    Ok(t) => t
  }
  // `[winrt] deps`: types listed in a dep's config are referenced as
  // `@Dep.Type`; the dep configs are part of the stamp input.
  let externals : Map[String, String] = Map([])
  for dep in cfg.winrt_deps {
    let dep_path = "\{dep}/translation-config.toml"
    let dep_text = match read_utf8_file(dep_path) {
      Err(e) => die("\{cfg_path}: [winrt] deps: \{e}")
      Ok(t) => t
    }
    let dep_cfg = parse_config(dep_text)
    if dep_cfg.winrt_namespace.is_empty() {
      die("\{cfg_path}: [winrt] deps: \{dep} is not a WinRT package")
    }
    for t in dep_cfg.winrt_types {
      let full = if t.contains(".") {
        t
      } else {
        "\{dep_cfg.winrt_namespace}.\{t}"
      }
      if !externals.contains(full) {
        externals.set(full, dep)
      }
    }
    config_text = config_text + "\n# dep \{dep}\n" + dep_text
  }
  // Stamp key: emitter schema + requested types (+ config text, winmd fingerprint).
  let min_build = load_min_build()
  if !docs_table_present(WINRT_DOCS_PATH) {
    die(
      "\{WINRT_DOCS_PATH} missing: run ./scripts/fetch-api-docs.sh --winrt (same Windows SDK source as fetch-winrt-winmd.sh)",
    )
  }
  let stamp_key = [
    "winrt-emit=\{WINRT_EMIT_SCHEMA}",
    "min_build=\{min_build}",
    "docs=\{docs_fingerprint(WINRT_DOCS_PATH)}",
  ]
  for t in cfg.winrt_types {
    stamp_key.push(t)
  }
  for g in cfg.winrt_generics {
    stamp_key.push("generic=" + g)
  }
  for i in cfg.winrt_implement {
    stamp_key.push("implement=" + i)
  }
  let reader_types = cfg.winrt_types.copy()
  match winrt_generic_inputs(cfg.winrt_generics) {
    Ok(extra) =>
      for x in extra {
        reader_types.push(x)
      }
    Err(e) => die("\{cfg_path}: \{e}")
  }
  if emit_stamp_try_skip(pkg, mbt_out, link_out, winmd, stamp_key, config_text) {
    println("emit-stamp skip \{pkg}")
    ensure_pkg_symlink(pkg, stub)
    last_ir_source[0] = "stamp"
    print_stage_timing(pkg)
    return
  }
  let t_winmd = now_us()
  let json = winrt_ir_json(winmd, cfg.winrt_namespace, reader_types)
  last_winmd_us[0] = elapsed_us(t_winmd)
  let unit = match RtUnit::from_json_text(json) {
    Err(e) => die("\{pkg}: \{e}")
    Ok(u) => u
  }
  if unit.missing.length() != 0 {
    die(
      "\{cfg_path}: [winrt] types not found in \{cfg.winrt_namespace}: \{join_csv(unit.missing)}",
    )
  }
  last_ir_source[0] = "winrt"
  println("ir source=winrt types=\{unit.types.length()} path=\{winmd}")
  mkdir_p(gen_dir)
  let t_emit = now_us()
  write_out(
    mbt_out,
    emit_winrt_mbt(
      unit,
      pkg,
      cfg.winrt_namespace,
      winmd,
      generics=cfg.winrt_generics,
      externals~,
      implement=cfg.winrt_implement,
      min_build~,
    ),
  )
  write_out(link_out, emit_winrt_link_json("opraying/win32/\{pkg}"))
  ensure_pkg_symlink(pkg, stub)
  emit_stamp_store(pkg, winmd, stamp_key, config_text)
  last_emit_us[0] = elapsed_us(t_emit)
  print_stage_timing(pkg)
}

///|
fn load_all_configs() -> Map[String, TranslationConfig] {
  let out : Map[String, TranslationConfig] = Map([])
  for path in list_translation_configs() {
    let pkg = package_dir(path)
    match load_config_file(path) {
      Err(e) => println("note: skip config \{path}: \{e}")
      Ok(cfg) => out.set(pkg, cfg)
    }
  }
  out
}

///|
/// Forward closure: selected packages + their `required-crates` (objc2 style).
/// `with_inferred` also walks type-inferred deps (`--with-inferred-deps`).
fn only_closure(
  only : Array[String],
  with_deps : Bool,
  with_inferred : Bool,
  configs : Map[String, TranslationConfig],
) -> Array[String] {
  let selected : Map[String, Bool] = Map([])
  let order : Array[String] = []
  fn add(p : String) -> Unit {
    if selected.contains(p) {
      return
    }
    selected.set(p, true)
    order.push(p)
  }
  for p in only {
    add(p)
  }
  if with_deps || with_inferred {
    let mut i = 0
    while i < order.length() {
      let p = order[i]
      match configs.get(p) {
        None => ()
        Some(cfg) => {
          if with_deps {
            for dep in cfg.required_crates {
              add(dep)
            }
          }
          if with_inferred {
            for dep in infer_required_crates_for_pkg(p, configs) {
              add(dep)
            }
          }
        }
      }
      i = i + 1
    }
  }
  order
}

///|
fn join_csv(xs : Array[String]) -> String {
  let mut out = ""
  let mut first = true
  for x in xs {
    if first {
      first = false
    } else {
      out = out + ","
    }
    out = out + x
  }
  out
}

///|
fn sorted_strings(xs : Array[String]) -> Array[String] {
  let ys = xs.copy()
  let n = ys.length()
  let mut i = 1
  while i < n {
    let key = ys[i]
    let mut j = i
    while j > 0 && ys[j - 1].lexical_compare(key) > 0 {
      ys[j] = ys[j - 1]
      j = j - 1
    }
    ys[j] = key
    i = i + 1
  }
  ys
}

///|
/// Kahn / topo waves from `[required-crates]` for parallel generate.
fn topo_pkg_waves(
  configs : Map[String, TranslationConfig],
) -> Array[Array[String]] {
  let pkgs : Array[String] = []
  for p, _ in configs {
    pkgs.push(p)
  }
  let pkgs_sorted = sorted_strings(pkgs)
  let indeg : Map[String, Int32] = Map([])
  let dependents : Map[String, Array[String]] = Map([])
  for p in pkgs_sorted {
    indeg.set(p, 0)
    dependents.set(p, [])
  }
  for p, cfg in configs {
    let mut d = 0
    for dep in cfg.required_crates {
      if configs.contains(dep) {
        d = d + 1
        match dependents.get(dep) {
          None => dependents.set(dep, [p])
          Some(arr) => arr.push(p)
        }
      }
    }
    indeg.set(p, d)
  }
  let waves : Array[Array[String]] = []
  let placed : Map[String, Bool] = Map([])
  let mut placed_n = 0
  let total = pkgs_sorted.length()
  while placed_n < total {
    let ready : Array[String] = []
    for p in pkgs_sorted {
      if placed.contains(p) {
        continue
      }
      match indeg.get(p) {
        Some(0) => ready.push(p)
        _ => ()
      }
    }
    let wave = if ready.length() == 0 {
      // Cycle / missing edge: dump remaining so generate still progresses.
      let rest : Array[String] = []
      for p in pkgs_sorted {
        if !placed.contains(p) {
          rest.push(p)
        }
      }
      rest
    } else {
      ready
    }
    for p in wave {
      placed.set(p, true)
      placed_n = placed_n + 1
      match dependents.get(p) {
        None => ()
        Some(succ) =>
          for s in succ {
            match indeg.get(s) {
              None => ()
              Some(n) => indeg.set(s, n - 1)
            }
          }
      }
    }
    waves.push(wave)
  }
  waves
}

///|
/// Copy configs, appending inferred deps into `required_crates` for topo / waves.
fn configs_with_inferred(
  configs : Map[String, TranslationConfig],
) -> Map[String, TranslationConfig] {
  let out : Map[String, TranslationConfig] = Map([])
  for p, cfg in configs {
    let inferred = infer_required_crates_for_pkg(p, configs)
    if inferred.length() == 0 {
      out.set(p, cfg)
      continue
    }
    let merged = empty_config()
    merged.framework = cfg.framework
    merged.rdl = cfg.rdl
    merged.winmd = cfg.winmd
    merged.stub = cfg.stub
    merged.arch = cfg.arch
    for a in cfg.allowlist {
      merged.allowlist.push(a)
    }
    for c in cfg.constants {
      merged.constants.push(c)
    }
    for e in cfg.enums {
      merged.enums.push(e)
    }
    for iface in cfg.interfaces {
      merged.interfaces.push(iface)
    }
    for k, v in cfg.renames {
      merged.renames.set(k, v)
    }
    for k, v in cfg.struct_sizes {
      merged.struct_sizes.set(k, v)
    }
    for lib in cfg.msvc_libs {
      merged.msvc_libs.push(lib)
    }
    for n in cfg.nogil {
      merged.nogil.push(n)
    }
    for k, v in cfg.raw_ptr {
      merged.raw_ptr.set(k, v)
    }
    for t in cfg.raw_ptr_types {
      merged.raw_ptr_types.push(t)
    }
    for s in cfg.struct_layouts {
      merged.struct_layouts.push(s)
    }
    for k, v in cfg.since {
      merged.since.set(k, v)
    }
    merged.struct_closure_depth = cfg.struct_closure_depth
    merged.winrt_namespace = cfg.winrt_namespace
    for t in cfg.winrt_types {
      merged.winrt_types.push(t)
    }
    for g in cfg.winrt_generics {
      merged.winrt_generics.push(g)
    }
    for g in cfg.guids {
      merged.guids.push(g)
    }
    for pk in cfg.property_keys {
      merged.property_keys.push(pk)
    }
    for ts in cfg.typed_structs {
      merged.typed_structs.push(ts)
    }
    for imp in cfg.implement {
      merged.implement.push(imp)
    }
    let seen : Map[String, Bool] = Map([])
    for d in cfg.required_crates {
      if !seen.contains(d) {
        seen.set(d, true)
        merged.required_crates.push(d)
      }
    }
    for d in inferred {
      if !seen.contains(d) {
        seen.set(d, true)
        merged.required_crates.push(d)
      }
    }
    out.set(p, merged)
  }
  out
}

///|
fn print_pkg_waves(
  configs : Map[String, TranslationConfig],
  only : Array[String],
  with_deps : Bool,
  with_inferred : Bool,
) -> Unit {
  let graph = if with_inferred {
    configs_with_inferred(configs)
  } else {
    configs
  }
  let selected : Map[String, Bool] = Map([])
  if only.length() == 0 {
    for p, _ in configs {
      selected.set(p, true)
    }
  } else {
    for p in only_closure(only, with_deps, with_inferred, configs) {
      selected.set(p, true)
    }
  }
  let mut wi = 0
  for wave in topo_pkg_waves(graph) {
    let filtered : Array[String] = []
    for p in wave {
      if selected.contains(p) {
        filtered.push(p)
      }
    }
    if filtered.length() == 0 {
      continue
    }
    println("wave\{wi}:\{join_csv(filtered)}")
    wi = wi + 1
  }
}

///|
fn print_pkg_deps(
  configs : Map[String, TranslationConfig],
  only : Array[String],
) -> Unit {
  let pkgs : Array[String] = []
  if only.length() == 0 {
    for p, _ in configs {
      pkgs.push(p)
    }
  } else {
    for p in only {
      pkgs.push(p)
    }
  }
  for p in sorted_strings(pkgs) {
    match configs.get(p) {
      None => println("\{p}: (no translation-config)")
      Some(cfg) => {
        let inferred = infer_required_crates_for_pkg(p, configs)
        print_deps_line(p, cfg.required_crates, inferred)
        write_deps_sidecar(p, inferred)
      }
    }
  }
}

///|
fn usage_tools() -> Unit {
  println(
    "Usage: moon run Win32Tools --target native -- generate [Pkg ...] [--with-deps] [--with-inferred-deps]",
  )
  println(
    "       moon run Win32Tools --target native -- --print-waves [Pkg ...] [--with-deps] [--with-inferred-deps]",
  )
  println(
    "       moon run Win32Tools --target native -- --print-deps [Pkg ...]",
  )
  println("       moon run Win32Tools --target native -- --readmes")
  println("       moon run Win32Tools --target native -- --os-table")
  println(
    "  Prefers _cache/Windows.Win32.winmd; falls back to metadata/win32/*.rdl",
  )
  println(
    "  --with-deps: also regenerate [required-crates] forward closure (toml)",
  )
  println(
    "  --with-inferred-deps: also walk type-inferred deps (*FOO → owner pkg)",
  )
  println("  --print-waves: print required-crates topo waves (waveN:Pkg,...)")
  println(
    "  --print-deps: print declared+inferred deps; write _cache/deps/<Pkg>.required.txt",
  )
}

///|
fn main {
  ir_cache_reset_stats()
  emit_stamp_reset_stats()
  let args = @env.args()
  let mut mode = ""
  let mut pkgs : Array[String] = []
  let mut with_deps = false
  let mut with_inferred = false
  let mut print_waves = false
  let mut print_deps = false
  let mut readmes = false
  let mut os_table = false
  let mut i = 1
  while i < args.length() {
    let a = args[i]
    if a == "generate" {
      mode = "generate"
    } else if a == "--print-waves" {
      print_waves = true
    } else if a == "--print-deps" {
      print_deps = true
    } else if a == "--readmes" {
      readmes = true
    } else if a == "--os-table" {
      os_table = true
    } else if a == "--with-deps" {
      with_deps = true
    } else if a == "--with-inferred-deps" {
      with_inferred = true
    } else if a.has_prefix("--arch=") {
      cli_arch_override[0] = parse_arch_mask(a[7:].to_owned())
    } else if a == "--arch" && i + 1 < args.length() {
      i = i + 1
      cli_arch_override[0] = parse_arch_mask(args[i])
    } else if a == "--help" || a == "-h" {
      usage_tools()
      return
    } else if !a.has_prefix("-") {
      pkgs.push(a)
    }
    i = i + 1
  }
  if os_table {
    // Every Win10+ P/Invoke with its [SupportedOSPlatform] build
    // (scripts/check-min-os.sh filters by the floor).
    println("# min_build=\{load_min_build()}")
    for line in os_table_above("_cache/Windows.Win32.winmd", 0) {
      println(line)
    }
    return
  }
  let configs = load_all_configs()
  if readmes {
    println("readmes \{write_package_readmes(configs)}")
    return
  }
  if print_deps {
    print_pkg_deps(configs, pkgs)
    return
  }
  if print_waves {
    print_pkg_waves(configs, pkgs, with_deps, with_inferred)
    return
  }
  if mode != "generate" {
    usage_tools()
    return
  }
  ensure_target_header(load_min_build())
  if !docs_table_present(WIN32_DOCS_PATH) {
    die(
      "\{WIN32_DOCS_PATH} missing: run ./scripts/fetch-api-docs.sh --win32 (win32-build.sh generate fetches it)",
    )
  }
  enable_docs()
  let mut ncfg = 0
  for _, _ in configs {
    ncfg = ncfg + 1
  }
  if pkgs.length() == 0 {
    if ncfg == 0 {
      pkgs.push("Sysinfoapi")
    } else {
      for p, _ in configs {
        pkgs.push(p)
      }
    }
  } else {
    pkgs = only_closure(pkgs, with_deps, with_inferred, configs)
  }
  for p in pkgs {
    if !configs.contains(p) && p != "Sysinfoapi" {
      // still try generate_pkg — may fail with clear error
      ()
    }
    generate_pkg(p)
    report_pkg_deps(p, configs)
  }
  let (hits, misses) = ir_cache_stats()
  let stamp_skips = emit_stamp_skip_count()
  println("ir-cache hit=\{hits} miss=\{misses} emit-stamp skip=\{stamp_skips}")
}
