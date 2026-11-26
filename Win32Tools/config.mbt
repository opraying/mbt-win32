///|
/// Per-package `translation-config.toml` (objc2 style).
pub struct TranslationConfig {
  mut framework : String
  mut rdl : String
  mut winmd : String
  mut stub : String
  mut arch : Int32
  allowlist : Array[String]
  constants : Array[String]
  enums : Array[String]
  interfaces : Array[String]
  struct_sizes : Map[String, Int32]
  /// `[rename]`: Win32 API name → emitted Sys MoonBit name (e.g.
  /// `EnumWindows = "enum_windows_sys"`) so a Typed wrapper can own the
  /// natural snake_case name.
  renames : Map[String, String]
  msvc_libs : Array[String]
  /// Forward deps (objc2 `required-crates`): regenerated with `--with-deps`.
  required_crates : Array[String]
  /// `[nogil]`: allowlisted APIs whose Sys extern is bound to a generated
  /// GIL-releasing C trampoline (`generated/<Pkg>/nogil.generated.c`).
  nogil : Array[String]
  /// `[winrt] namespace`: WinRT namespace projected from `Windows.winmd`
  /// (non-empty switches the package to the WinRT generate path).
  mut winrt_namespace : String
  /// `[winrt] types`: short (in `namespace`) or full WinRT type names.
  winrt_types : Array[String]
  /// `[winrt] generics`: generic interface instantiations to project as
  /// concrete wrappers (`"Windows.Foundation.Collections.IVector\u{60}1<String>"`).
  winrt_generics : Array[String]
  /// `[winrt] deps`: other WinRT packages whose explicitly listed types are
  /// referenced as `@Pkg.Type` instead of `Int` / `ComPtr`.
  winrt_deps : Array[String]
  /// `[winrt] implement`: wrapper names that get a MoonBit implementation
  /// (`<Wrapper>Impl` + `<Wrapper>::implement`).
  winrt_implement : Array[String]
  /// `[raw_ptr]`: API name → pointer params (winmd names) emitted as raw
  /// `UInt64` addresses instead of `#borrow Bytes` copies
  /// (`CertGetNameStringW = ["pCertContext"]`).
  raw_ptr : Map[String, Array[String]]
  /// `[raw_ptr_types]`: struct names whose every `*T` param in this
  /// package's flat externs is a raw `UInt64` address (`CERT_CONTEXT = true`).
  raw_ptr_types : Array[String]
  /// `[struct_layouts]`: extra structs (not in any signature) that get
  /// winmd `SIZEOF_`/`OFF_` constants (`CERT_INFO = true`).
  struct_layouts : Array[String]
  /// `[struct_closure] depth`: follow struct fields (pointer or by-value)
  /// from signature / `[struct_layouts]` structs this many levels and emit
  /// `SIZEOF_`/`OFF_` for every struct reached. 0 (default) = off.
  mut struct_closure_depth : Int32
  /// `[typed]`: APIs that also get an idiomatic wrapper derived from metadata
  /// (`typed.mbt`). Value: wrapper name, or `""` for the default
  /// (`FooW` -> `foo`; otherwise the snake name, and the raw extern moves to
  /// `<name>_sys`). `CreateFileW = true` / `FlushFileBuffers = "flush"`.
  typed : Map[String, String]
  /// `[since]`: API name → first Windows build that exports it, for APIs
  /// whose winmd `[SupportedOSPlatform]` is missing or too old
  /// (`GetMachineTypeAttributes = 22000`). Overrides the metadata.
  since : Map[String, Int32]
  /// `[guids]`: static `GuidAttribute` fields (`CLSID_*`, `FOLDERID_*`, `GUID_*`, ...).
  guids : Array[String]
  /// `[property_keys]`: static `PKEY_*` / `DEVPKEY_*` fields (`PropertyKey`).
  property_keys : Array[String]
  /// `[typed_structs]`: struct names (`StructName = true`, `names = [...]`,
  /// or `closure = true`) emitted as `pub(all) struct` + `from_buf`/`to_buf`/`size`.
  typed_structs : Array[String]
  /// `[implement]`: Win32 COM interfaces (`IFoo = true` or `names = [...]`) that
  /// get `<IFoo>Impl` + `<IFoo>::vtable_spec` + `<IFoo>::implement`.
  implement : Array[String]
}

///|
fn empty_config() -> TranslationConfig {
  {
    framework: "",
    rdl: "",
    winmd: "",
    stub: "",
    arch: 0,
    allowlist: [],
    constants: [],
    enums: [],
    interfaces: [],
    struct_sizes: Map([]),
    renames: Map([]),
    msvc_libs: [],
    required_crates: [],
    nogil: [],
    winrt_namespace: "",
    winrt_types: [],
    winrt_generics: [],
    winrt_deps: [],
    winrt_implement: [],
    raw_ptr: Map([]),
    raw_ptr_types: [],
    struct_layouts: [],
    struct_closure_depth: 0,
    typed: Map([]),
    since: Map([]),
    guids: [],
    property_keys: [],
    typed_structs: [],
    implement: [],
  }
}

///|
fn strip_comment(line : String) -> String {
  match line.split_once("#") {
    None => line
    Some((a, _)) => a.to_owned()
  }
}

///|
fn unquote(s : String) -> String {
  let t = s.trim()
  let chars = t.to_array()
  if chars.length() >= 2 && chars[0] == '"' && chars[chars.length() - 1] == '"' {
    String::from_array(chars[1:chars.length() - 1])
  } else {
    t.to_owned()
  }
}

///|
fn parse_int(s : String) -> Int32? {
  let t = s.trim()
  if t.is_empty() {
    return None
  }
  let mut n = 0
  for c in t {
    if c < '0' || c > '9' {
      return None
    }
    n = n * 10 + (c.to_int() - '0'.to_int())
  }
  Some(n)
}

///|
fn parse_string_list_items(raw : String, out : Array[String]) -> Unit {
  for part in raw.split(",") {
    let item = unquote(part.to_owned())
    if !item.is_empty() {
      out.push(item)
    }
  }
}

///|
/// Items of a TOML string list where items may contain commas
/// (`"IMap\u{60}2<String, Object>"`): every double-quoted run is one item.
fn parse_quoted_list_items(raw : String, out : Array[String]) -> Unit {
  let mut cur : StringBuilder? = None
  for ch in raw {
    match cur {
      None => if ch == '"' { cur = Some(StringBuilder()) }
      Some(sb) =>
        if ch == '"' {
          let item = sb.to_string().trim().to_owned()
          if !item.is_empty() {
            out.push(item)
          }
          cur = None
        } else {
          sb.write_char(ch)
        }
    }
  }
}

///|
pub fn parse_config(text : String) -> TranslationConfig {
  let cfg = empty_config()
  let mut section = ""
  let mut in_iface_array = false
  let mut in_winrt_types = false
  let mut in_winrt_generics = false
  let mut in_array_target : Array[String]? = None
  for raw in text.split("\n") {
    let line = strip_comment(raw.to_owned()).trim().to_owned()
    if line.is_empty() {
      continue
    }
    match in_array_target {
      Some(target) => {
        match line.split_once("]") {
          Some((before, _)) => {
            parse_string_list_items(before.to_owned(), target)
            in_array_target = None
          }
          None => parse_string_list_items(line, target)
        }
        continue
      }
      None => ()
    }
    if in_winrt_generics {
      match line.split_once("]") {
        Some((before, _)) => {
          parse_quoted_list_items(before.to_owned(), cfg.winrt_generics)
          in_winrt_generics = false
        }
        None => parse_quoted_list_items(line, cfg.winrt_generics)
      }
      continue
    }
    if in_iface_array || in_winrt_types {
      let target = if in_iface_array { cfg.interfaces } else { cfg.winrt_types }
      match line.split_once("]") {
        Some((before, _)) => {
          parse_string_list_items(before.to_owned(), target)
          in_iface_array = false
          in_winrt_types = false
        }
        None => parse_string_list_items(line, target)
      }
      continue
    }
    if line.has_prefix("[") && line.has_suffix("]") {
      section = line[1:line.length() - 1].to_owned()
      continue
    }
    match line.split_once("=") {
      None => ()
      Some((k0, v0)) => {
        let k = k0.trim().to_owned()
        let v = v0.trim().to_owned()
        if section == "unit" {
          if k == "framework" {
            cfg.framework = unquote(v)
          } else if k == "rdl" {
            cfg.rdl = unquote(v)
          } else if k == "winmd" {
            cfg.winmd = unquote(v)
          } else if k == "stub" {
            cfg.stub = unquote(v)
          } else if k == "arch" {
            cfg.arch = parse_arch_mask(unquote(v))
          }
        } else if section == "allowlist" {
          if v == "true" || v == "True" {
            cfg.allowlist.push(unquote(k))
          }
        } else if section == "constants" {
          if v == "true" || v == "True" {
            cfg.constants.push(unquote(k))
          }
        } else if section == "enums" {
          if v == "true" || v == "True" {
            cfg.enums.push(unquote(k))
          }
        } else if section == "interfaces" {
          if k == "names" && v.has_prefix("[") {
            let after_open = v[1:].to_owned()
            match after_open.split_once("]") {
              Some((inner, _)) =>
                parse_string_list_items(inner.to_owned(), cfg.interfaces)
              None => {
                parse_string_list_items(after_open, cfg.interfaces)
                in_iface_array = true
              }
            }
          } else if v == "true" || v == "True" {
            cfg.interfaces.push(unquote(k))
          }
        } else if section == "winrt" {
          if k == "namespace" {
            cfg.winrt_namespace = unquote(v)
          } else if k == "winmd" {
            cfg.winmd = unquote(v)
          } else if k == "types" && v.has_prefix("[") {
            let after_open = v[1:].to_owned()
            match after_open.split_once("]") {
              Some((inner, _)) =>
                parse_string_list_items(inner.to_owned(), cfg.winrt_types)
              None => {
                parse_string_list_items(after_open, cfg.winrt_types)
                in_winrt_types = true
              }
            }
          } else if k == "implement" && v.has_prefix("[") {
            match v[1:].to_owned().split_once("]") {
              Some((inner, _)) =>
                parse_string_list_items(inner.to_owned(), cfg.winrt_implement)
              None => ()
            }
          } else if k == "deps" && v.has_prefix("[") {
            match v[1:].to_owned().split_once("]") {
              Some((inner, _)) =>
                parse_string_list_items(inner.to_owned(), cfg.winrt_deps)
              None => ()
            }
          } else if k == "generics" && v.has_prefix("[") {
            let after_open = v[1:].to_owned()
            match after_open.split_once("]") {
              Some((inner, _)) =>
                parse_quoted_list_items(inner.to_owned(), cfg.winrt_generics)
              None => {
                parse_quoted_list_items(after_open, cfg.winrt_generics)
                in_winrt_generics = true
              }
            }
          }
        } else if section == "nogil" {
          if v == "true" || v == "True" {
            cfg.nogil.push(unquote(k))
          }
        } else if section == "required-crates" {
          if v == "true" || v == "True" {
            cfg.required_crates.push(unquote(k))
          }
        } else if section == "struct_sizes" {
          match parse_int(unquote(v)) {
            None => ()
            Some(n) => cfg.struct_sizes.set(unquote(k), n)
          }
        } else if section == "raw_ptr" {
          let names : Array[String] = []
          if v.has_prefix("[") {
            parse_quoted_list_items(v, names)
          } else {
            parse_string_list_items(v, names)
          }
          if names.length() > 0 {
            let key = unquote(k)
            match cfg.raw_ptr.get(key) {
              Some(xs) =>
                for n in names {
                  xs.push(n)
                }
              None => cfg.raw_ptr.set(key, names)
            }
          }
        } else if section == "raw_ptr_types" {
          if v == "true" || v == "True" {
            cfg.raw_ptr_types.push(unquote(k))
          }
        } else if section == "struct_layouts" {
          if v == "true" || v == "True" {
            cfg.struct_layouts.push(unquote(k))
          }
        } else if section == "struct_closure" {
          if k == "depth" {
            match parse_int(unquote(v)) {
              Some(n) => cfg.struct_closure_depth = n
              None => ()
            }
          }
        } else if section == "typed" {
          if v == "true" || v == "True" {
            cfg.typed.set(unquote(k), "")
          } else if v != "false" && v != "False" {
            cfg.typed.set(unquote(k), unquote(v))
          }
        } else if section == "since" {
          match parse_int(unquote(v)) {
            Some(n) => cfg.since.set(unquote(k), n)
            None => ()
          }
        } else if section == "guids" ||
          section == "property_keys" ||
          section == "typed_structs" ||
          section == "implement" {
          let target = if section == "guids" {
            cfg.guids
          } else if section == "property_keys" {
            cfg.property_keys
          } else if section == "typed_structs" {
            cfg.typed_structs
          } else {
            cfg.implement
          }
          if k == "names" && v.has_prefix("[") {
            let after_open = v[1:].to_owned()
            match after_open.split_once("]") {
              Some((inner, _)) =>
                parse_string_list_items(inner.to_owned(), target)
              None => {
                parse_string_list_items(after_open, target)
                in_array_target = Some(target)
              }
            }
          } else if section == "typed_structs" &&
            k == "closure" &&
            (v == "true" || v == "True") {
            target.push("*")
          } else if v == "true" || v == "True" {
            target.push(unquote(k))
          }
        } else if section == "rename" {
          let to = unquote(v)
          if !to.is_empty() {
            cfg.renames.set(unquote(k), to)
          }
        } else if section == "link" {
          if k == "msvc_libs" {
            for part in unquote(v).split(";") {
              let p = part.trim().to_owned()
              if !p.is_empty() {
                cfg.msvc_libs.push(p)
              }
            }
          }
        }
      }
    }
  }
  if cfg.stub.is_empty() && !cfg.framework.is_empty() {
    cfg.stub = "\{cfg.framework.to_lower()}.generated"
  }
  cfg
}

///|
pub fn load_config_file(path : String) -> Result[TranslationConfig, String] {
  match read_utf8_file(path) {
    Err(e) => Err(e)
    Ok(text) => Ok(parse_config(text))
  }
}
