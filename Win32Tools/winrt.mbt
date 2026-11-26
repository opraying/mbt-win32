///|
/// WinRT metadata projection: `Windows.winmd` (union metadata) → JSON
/// (`winrt_ir.c`) → `RtUnit` → `generated/<Pkg>/winrt.generated.mbt`.
///
/// Requested in `<Pkg>/translation-config.toml`:
///
/// ```toml
/// [winrt]
/// namespace = "Windows.Data.Json"
/// types = ["JsonObject", "IJsonValue"]   # short (in namespace) or full names
/// generics = ["Windows.Foundation.Collections.IVector\u{60}1<String>"]  # optional
/// ```
///
/// Runtime classes pull in their default / factory / statics interfaces, and
/// interfaces pull in the same-namespace enums they use.

///|
/// Bump when `emit_winrt_mbt` output shape changes (busts WinRT emit stamps).
pub const WINRT_EMIT_SCHEMA : String = "27"

///|
#borrow(path, ns, types_csv)
extern "C" fn win32_winrt_ir_json(
  path : String,
  ns : String,
  types_csv : String,
) -> String = "win32_winrt_ir_json"

///|
/// Raw JSON for `types` in namespace `ns` (empty string on read/parse failure).
pub fn winrt_ir_json(
  path : String,
  ns : String,
  types : Array[String],
) -> String {
  win32_winrt_ir_json(path, ns, allow_csv(types))
}

///|
/// A WinRT type reference (parameter / return).
pub struct RtType {
  /// void prim string object guid enum struct iface class delegate ginst
  /// array byref ptr var unknown
  k : String
  /// `prim`: i1 u1 i2 u2 i4 u4 i8 u8 f4 f8 b1 c2
  t : String
  /// full name (enum / struct / iface / class / delegate / ginst)
  n : String
  /// WinRT type signature (`?` when not expressible)
  sig : String
  /// enum underlying (i4 / u4)
  u : String
  /// struct with one primitive field: that primitive
  scalar : String
  /// class: default interface full name
  default_iface : String
  /// ginst: generic definition IID; iface/delegate: IID
  guid : String
  /// async interfaces: completion handler (generic) IID
  handler_guid : String
  /// ginst: argument signatures
  argsigs : Array[String]
  /// ginst: argument types (may contain `var` inside generic definitions)
  args : Array[RtType]
  /// var: generic parameter index
  idx : Int32
  /// struct: instance fields in layout order
  fields : Array[RtField]
  /// byref / array element
  inner : RtType?
}

///|
/// One WinRT struct field.
pub struct RtField {
  name : String
  ty : RtType
}

///|
pub struct RtParam {
  name : String
  is_in : Bool
  is_out : Bool
  ty : RtType
}

///|
pub struct RtMethod {
  /// OverloadAttribute name when present, else the metadata name
  name : String
  abi : String
  special : Bool
  slot : Int32
  params : Array[RtParam]
  ret : RtType
}

///|
pub struct RtTypeDef {
  kind : String
  ns : String
  name : String
  guid : String
  generic : Bool
  methods : Array[RtMethod]
  default_iface : String
  default_guid : String
  sig : String
  activatable : Array[String]
  statics : Array[String]
  u : String
  values : Array[(String, Int64)]
  /// generic async interface: completion handler (generic) IID
  handler_guid : String
  /// `[ContractVersion]`: API contract (`Windows.Foundation.UniversalApiContract`)
  /// and version (`major << 16 | minor`); `""` / 0 when absent.
  contract : String
  contract_ver : Int32
}

///|
pub fn RtTypeDef::full_name(self : RtTypeDef) -> String {
  self.ns + "." + self.name
}

///|
pub struct RtUnit {
  types : Array[RtTypeDef]
  missing : Array[String]
  /// `=Full.Name` type references (generic arguments), by name
  refs : Map[String, RtType]
}

///|
fn rt_str(obj : Map[String, Json], key : String) -> String {
  match obj.get(key) {
    Some(String(s)) => s
    _ => ""
  }
}

///|
fn rt_num(obj : Map[String, Json], key : String) -> Double {
  match obj.get(key) {
    Some(Number(n, ..)) => n
    _ => 0.0
  }
}

///|
fn rt_arr(obj : Map[String, Json], key : String) -> Array[Json] {
  match obj.get(key) {
    Some(Array(a)) => a
    _ => []
  }
}

///|
fn rt_strs(obj : Map[String, Json], key : String) -> Array[String] {
  let out : Array[String] = []
  for j in rt_arr(obj, key) {
    match j {
      String(s) => out.push(s)
      _ => ()
    }
  }
  out
}

///|
fn rt_unknown() -> RtType {
  {
    k: "unknown",
    t: "",
    n: "",
    sig: "?",
    u: "",
    scalar: "",
    default_iface: "",
    guid: "",
    handler_guid: "",
    argsigs: [],
    args: [],
    idx: -1,
    fields: [],
    inner: None,
  }
}

///|
fn rt_type_from_json(j : Json) -> RtType {
  match j {
    Object(obj) =>
      {
        k: rt_str(obj, "k"),
        t: rt_str(obj, "t"),
        n: rt_str(obj, "n"),
        sig: rt_str(obj, "sig"),
        u: rt_str(obj, "u"),
        scalar: rt_str(obj, "scalar"),
        default_iface: rt_str(obj, "default"),
        guid: rt_str(obj, "guid"),
        handler_guid: rt_str(obj, "handler_guid"),
        argsigs: rt_strs(obj, "argsigs"),
        args: rt_arr(obj, "args").map(rt_type_from_json),
        idx: match obj.get("i") {
          Some(Number(n, ..)) => n.to_int()
          _ => -1
        },
        fields: rt_arr(obj, "fields").filter_map(fj => {
          match fj {
            Object(f) =>
              Some({
                name: rt_str(f, "name"),
                ty: match f.get("t") {
                  Some(t) => rt_type_from_json(t)
                  None => rt_unknown()
                },
              })
            _ => None
          }
        }),
        inner: match obj.get("t") {
          Some(Object(_) as inner) => Some(rt_type_from_json(inner))
          _ => None
        },
      }
    _ => rt_unknown()
  }
}

///|
fn rt_method_from_json(j : Json) -> RtMethod? {
  guard j is Object(obj) else { return None }
  let params : Array[RtParam] = []
  for pj in rt_arr(obj, "params") {
    guard pj is Object(p) else { continue }
    params.push({
      name: rt_str(p, "name"),
      is_in: rt_num(p, "in") != 0.0,
      is_out: rt_num(p, "out") != 0.0,
      ty: match p.get("t") {
        Some(t) => rt_type_from_json(t)
        None => rt_unknown()
      },
    })
  }
  Some({
    name: rt_str(obj, "name"),
    abi: rt_str(obj, "abi"),
    special: rt_num(obj, "special") != 0.0,
    slot: rt_num(obj, "slot").to_int(),
    params,
    ret: match obj.get("ret") {
      Some(t) => rt_type_from_json(t)
      None => rt_unknown()
    },
  })
}

///|
/// Parse the JSON produced by `win32_winrt_ir_json`.
pub fn RtUnit::from_json_text(text : String) -> Result[RtUnit, String] {
  if text.is_empty() {
    return Err("empty WinRT IR (winmd unreadable?)")
  }
  let root = @json.parse(text) catch { e => return Err("WinRT IR JSON: \{e}") }
  guard root is Object(obj) else { return Err("WinRT IR: expected object") }
  let types : Array[RtTypeDef] = []
  for tj in rt_arr(obj, "types") {
    guard tj is Object(t) else { continue }
    let methods : Array[RtMethod] = []
    for mj in rt_arr(t, "methods") {
      match rt_method_from_json(mj) {
        Some(m) => methods.push(m)
        None => ()
      }
    }
    let values : Array[(String, Int64)] = []
    for vj in rt_arr(t, "values") {
      guard vj is Object(v) else { continue }
      values.push((rt_str(v, "name"), rt_num(v, "value").to_int64()))
    }
    types.push({
      kind: rt_str(t, "kind"),
      ns: rt_str(t, "ns"),
      name: rt_str(t, "name"),
      guid: rt_str(t, "guid"),
      generic: rt_num(t, "generic") != 0.0,
      methods,
      default_iface: rt_str(t, "default"),
      default_guid: rt_str(t, "default_guid"),
      sig: rt_str(t, "sig"),
      activatable: rt_strs(t, "activatable"),
      statics: rt_strs(t, "statics"),
      u: rt_str(t, "u"),
      values,
      handler_guid: rt_str(t, "handler_guid"),
      contract: rt_str(t, "contract"),
      contract_ver: rt_num(t, "contract_ver").to_int(),
    })
  }
  let refs : Map[String, RtType] = Map([])
  for rj in rt_arr(obj, "refs") {
    guard rj is Object(r) else { continue }
    match r.get("t") {
      Some(t) => refs.set(rt_str(r, "name"), rt_type_from_json(t))
      None => ()
    }
  }
  Ok({ types, missing: rt_strs(obj, "missing"), refs, })
}

// ---------------------------------------------------------------------------
// Naming
// ---------------------------------------------------------------------------

///|
/// `GetNamedString` → `get_named_string`, `PathIO` → `path_io`,
/// `IPv4Address` → `i_pv4_address`, `Statics2` → `statics2`.
pub fn winrt_snake(name : String) -> String {
  let chars = name.to_array()
  let sb = StringBuilder()
  let n = chars.length()
  for i = 0; i < n; i = i + 1 {
    let ch = chars[i]
    let upper = ch >= 'A' && ch <= 'Z'
    if upper && i > 0 {
      let prev = chars[i - 1]
      let prev_lower = (prev >= 'a' && prev <= 'z') ||
        (prev >= '0' && prev <= '9')
      let prev_upper = prev >= 'A' && prev <= 'Z'
      let next_lower = i + 1 < n && chars[i + 1] >= 'a' && chars[i + 1] <= 'z'
      if prev_lower || (prev_upper && next_lower) {
        sb.write_char('_')
      }
    }
    if upper {
      sb.write_char(Int32::unsafe_to_char(ch.to_int() + 32))
    } else if ch == '\u{60}' || ch == '.' {
      sb.write_char('_')
    } else {
      sb.write_char(ch)
    }
  }
  sb.to_string()
}

///|
/// `JsonValueType` → `JSON_VALUE_TYPE`.
pub fn winrt_screaming(name : String) -> String {
  winrt_snake(name).to_upper()
}

///|
fn rt_keywords() -> Map[String, Bool] {
  let m : Map[String, Bool] = Map([])
  for
    k in [
      "as", "async", "break", "catch", "const", "continue", "defer", "derive", "else",
      "enum", "extern", "false", "fn", "for", "guard", "if", "impl", "import", "in",
      "init", "is", "let", "letrec", "loop", "main", "match", "mut", "noraise", "priv",
      "pub", "raise", "return", "self", "struct", "suberror", "test", "trait", "true",
      "try", "type", "typealias", "using", "where", "while", "with", "lexmatch",
      "fnalias", "traitalias", "module", "package", "virtual", "readonly", "sealed",
      "static", "abstract", "macro", "unsafe", "extends", "throw", "of", "local",
      "ref", "method", "Self",
    ] {
    m.set(k, true)
  }
  m
}

///|
fn rt_ident(name : String) -> String {
  if rt_keywords().contains(name) {
    name + "_"
  } else {
    name
  }
}

///|
/// MoonBit method name for a WinRT method: `get_Name` [propget] → `name`,
/// `put_Name` [propput] → `set_name`, `add_X` / `remove_X` (events) →
/// `add_x` / `remove_x`, anything else → snake case.
pub fn winrt_method_name(name : String, special : Bool) -> String {
  if special {
    if name.has_prefix("get_") {
      return rt_ident(winrt_snake(name[4:].to_owned()))
    }
    if name.has_prefix("put_") {
      return "set_" + winrt_snake(name[4:].to_owned())
    }
    if name.has_prefix("add_") {
      return "add_" + winrt_snake(name[4:].to_owned())
    }
    if name.has_prefix("remove_") {
      return "remove_" + winrt_snake(name[7:].to_owned())
    }
  }
  rt_ident(winrt_snake(name))
}

///|
/// `Windows.Data.Json` → `Windows_Data_Json`.
pub fn winrt_package_name(ns : String) -> String {
  ns.replace_all(old=".", new="_")
}

///|
fn rt_short(full : String) -> String {
  match full.rev_find(".") {
    Some(i) => full[i + 1:].to_owned()
    None => full
  }
}

///|
/// Accessor name for a class's factory / statics interface:
/// (`StorageFolder`, `IStorageFolderStatics2`) → `storage_folder_statics2`,
/// (`Uri`, `IUriEscapeStatics`) → `uri_escape_statics`.
pub fn winrt_class_accessor(class_name : String, iface_full : String) -> String {
  let short = rt_short(iface_full)
  let bare = if short.has_prefix("I") { short[1:].to_owned() } else { short }
  let rest = if bare.has_prefix(class_name) &&
    bare.length() > class_name.length() {
    bare[class_name.length():].to_owned()
  } else {
    bare
  }
  winrt_snake(class_name) + "_" + winrt_snake(rest)
}

// ---------------------------------------------------------------------------
// Generic instantiations (`[winrt] generics`)
// ---------------------------------------------------------------------------

///|
/// A parsed `[winrt] generics` entry (`Ns.IVector`1<String>`): a generic
/// definition full name with arguments, or a leaf argument type name.
pub struct RtGenSpec {
  name : String
  args : Array[RtGenSpec]
}

///|
fn rt_parse_spec(chars : Array[Char], pos : Ref[Int32]) -> RtGenSpec? {
  let sb = StringBuilder()
  while pos.val < chars.length() {
    let ch = chars[pos.val]
    if ch == '<' || ch == ',' || ch == '>' {
      break
    }
    sb.write_char(ch)
    pos.val = pos.val + 1
  }
  let name = sb.to_string().trim().to_owned()
  if name.is_empty() {
    return None
  }
  let args : Array[RtGenSpec] = []
  if pos.val < chars.length() && chars[pos.val] == '<' {
    pos.val = pos.val + 1
    while true {
      match rt_parse_spec(chars, pos) {
        Some(a) => args.push(a)
        None => return None
      }
      if pos.val >= chars.length() {
        return None
      }
      let ch = chars[pos.val]
      pos.val = pos.val + 1
      if ch == '>' {
        break
      }
      if ch != ',' {
        return None
      }
    }
  }
  Some({ name, args, })
}

///|
/// Parse `Windows.Foundation.Collections.IVector`1<String>` (arguments: WinRT
/// builtin names `String` `Int32` `Boolean` `Double` `Object` `Guid` …, full type names,
/// or nested instantiations). `None` when malformed or not generic.
pub fn parse_winrt_generic(s : String) -> RtGenSpec? {
  let chars = s.to_array()
  let pos : Ref[Int32] = { val: 0, }
  match rt_parse_spec(chars, pos) {
    Some(sp) if pos.val == chars.length() && sp.args.length() > 0 => Some(sp)
    _ => None
  }
}

///|
fn rt_mk(k : String, t : String, sig : String) -> RtType {
  { ..rt_unknown(), k, t, sig, }
}

///|
/// WinRT builtin type names usable as generic arguments.
fn rt_builtin(name : String) -> RtType? {
  let prim = match name {
    "Boolean" => "b1"
    "UInt8" => "u1"
    "Int16" => "i2"
    "UInt16" => "u2"
    "Char16" => "c2"
    "Int32" => "i4"
    "UInt32" => "u4"
    "Int64" => "i8"
    "UInt64" => "u8"
    "Single" => "f4"
    "Double" => "f8"
    _ => ""
  }
  if !prim.is_empty() {
    return Some(rt_mk("prim", prim, prim))
  }
  match name {
    "String" => Some(rt_mk("string", "", "string"))
    "Object" => Some(rt_mk("object", "", "cinterface(IInspectable)"))
    "Guid" => Some(rt_mk("guid", "", "g16"))
    _ => None
  }
}

///|
fn rt_collect_spec(
  sp : RtGenSpec,
  out : Array[String],
  seen : Map[String, Bool],
) -> Unit {
  let tok = if sp.args.length() > 0 {
    sp.name
  } else if rt_builtin(sp.name) is Some(_) {
    ""
  } else {
    "=" + sp.name
  }
  if !tok.is_empty() && !seen.contains(tok) {
    seen.set(tok, true)
    out.push(tok)
  }
  for a in sp.args {
    rt_collect_spec(a, out, seen)
  }
}

///|
/// Extra reader inputs for `generics`: generic definitions (emitted as types)
/// and `=Full.Name` references for non-builtin arguments.
pub fn winrt_generic_inputs(
  generics : Array[String],
) -> Result[Array[String], String] {
  let out : Array[String] = []
  let seen : Map[String, Bool] = Map([])
  for g in generics {
    match parse_winrt_generic(g) {
      Some(sp) => rt_collect_spec(sp, out, seen)
      None => return Err("malformed [winrt] generics entry: " + g)
    }
  }
  Ok(out)
}

///|
/// `IVector`1` → `IVector`.
fn rt_generic_base(short : String) -> String {
  match short.find("\u{60}") {
    Some(i) => short[:i].to_owned()
    None => short
  }
}

///|
/// Wrapper type name of an instantiation: `IVector_String`,
/// `IAsyncOperation_StorageFolder`, `IMap_String_Object`.
pub fn winrt_generic_wrapper_name(sp : RtGenSpec) -> String {
  let base = rt_generic_base(rt_short(sp.name))
  if sp.args.is_empty() {
    base
  } else {
    base + "_" + sp.args.map(winrt_generic_wrapper_name).join("_")
  }
}

///|
fn rt_pinterface_sig(guid : String, argsigs : Array[String]) -> String {
  if guid.is_empty() {
    "?"
  } else {
    "pinterface({" + guid + "};" + argsigs.join(";") + ")"
  }
}

///|
/// Substitute generic parameters (`var i` → `targs[i]`), recomputing
/// generic-instance signatures.
fn rt_subst(t : RtType, targs : Array[RtType]) -> RtType {
  if targs.is_empty() {
    return t
  }
  match t.k {
    "var" => if t.idx >= 0 && t.idx < targs.length() { targs[t.idx] } else { t }
    "byref" | "array" | "ptr" =>
      { ..t, inner: t.inner.map(i => rt_subst(i, targs)), }
    "ginst" =>
      if t.args.is_empty() {
        t
      } else {
        let args = t.args.map(a => rt_subst(a, targs))
        let argsigs = args.map(a => a.sig)
        { ..t, args, argsigs, sig: rt_pinterface_sig(t.guid, argsigs), }
      }
    _ => t
  }
}

///|
/// A configured instantiation, resolved.
priv struct RtInst {
  display : String
  wrapper : String
  def : RtTypeDef
  args : Array[RtType]
  sig : String
}

// ---------------------------------------------------------------------------
// Emit
// ---------------------------------------------------------------------------

///|
/// How one WinRT type maps onto MoonBit + the vtable ABI.
priv struct RtMap {
  /// MoonBit type
  mbt : String
  /// prim code for scalars (b1 i4 f8 ...), "string", "com", "wrap", "guid",
  /// "struct"
  code : String
  /// wrapper type name (code "wrap") / struct helper suffix (code "struct")
  wrap : String
  /// ABI size / alignment of one value (8 for pointers / HSTRING)
  size : Int32
  align : Int32
}

///|
/// A projected multi-field WinRT struct.
priv struct RtStruct {
  mbt : String
  snake : String
  full : String
  size : Int32
  align : Int32
  fields : Array[(String, RtMap, Int32)]
  mut used_read : Bool
  mut used_read_fixed : Bool
  mut used_write : Bool
}

///|
priv struct RtEmitter {
  ifaces : Map[String, String] // full name -> wrapper type
  ginsts : Map[String, String] // instance signature -> wrapper type
  structs : Map[String, RtStruct] // full name -> struct
  enums : Map[String, (String, String)] // full name -> (MoonBit type, i4 / u4)
  type_names : Map[String, Bool] // MoonBit type names already taken
  externals : Map[String, String] // full name -> package of a [winrt] dep
  implement : Map[String, Bool] // wrappers that get IFoo::implement
  contracts : Map[String, (String, Int32)] // full name -> ([ContractVersion] contract, major)
  min_build : Int32 // windows-target.toml floor (0 = no guards)
  mut out : StringBuilder
  mut use_guid : Bool
  mut use_out : Bool
  mut use_adopt : Bool
  mut use_adopt_opt : Bool
  mut use_take_string : Bool
  mut use_guid_at : Bool
  mut use_guid_at_fixed : Bool
  mut use_put_guid : Bool
  mut use_recv : Bool
  mut use_recv_bytes : Bool
  mut nmethods : Int32
  mut nskipped : Int32
}

///|
fn rt_prim_mbt(p : String) -> String? {
  match p {
    "b1" => Some("Bool")
    "u1" => Some("Byte")
    "i1" => Some("Byte")
    "i2" => Some("Int")
    "u2" => Some("UInt16")
    "c2" => Some("UInt16")
    "i4" => Some("Int")
    "u4" => Some("UInt")
    "i8" => Some("Int64")
    "u8" => Some("UInt64")
    "f4" => Some("Float")
    "f8" => Some("Double")
    _ => None
  }
}

///|
fn rt_prim_size(p : String) -> Int32 {
  match p {
    "b1" | "u1" | "i1" => 1
    "i2" | "u2" | "c2" => 2
    "i4" | "u4" | "f4" => 4
    _ => 8
  }
}

///|
fn rt_prim_map(code : String) -> RtMap? {
  match rt_prim_mbt(code) {
    Some(m) => {
      let n = rt_prim_size(code)
      Some({ mbt: m, code, wrap: "", size: n, align: n, })
    }
    None => None
  }
}

///|
fn rt_ptr_map(mbt : String, code : String, wrap : String) -> RtMap {
  { mbt, code, wrap, size: 8, align: 8, }
}

///|
/// Plain-data codes (no ownership): may live in structs / by-copy buffers.
fn rt_is_value(m : RtMap) -> Bool {
  match m.code {
    "string" | "com" | "wrap" | "async" => false
    _ => true
  }
}

///|
fn rt_is_iface(m : RtMap) -> Bool {
  m.code == "com" || m.code == "wrap"
}

///|
fn rt_align_up(n : Int32, a : Int32) -> Int32 {
  if a <= 1 {
    n
  } else {
    (n + a - 1) / a * a
  }
}

///|
fn RtEmitter::map_type(self : RtEmitter, t : RtType) -> RtMap? {
  match t.k {
    "prim" => rt_prim_map(t.t)
    "enum" =>
      match self.enums.get(t.n) {
        // Projected (same-namespace) enum: typed MoonBit enum / flags newtype.
        Some((name, u)) =>
          Some({ mbt: name, code: "e" + u, wrap: name, size: 4, align: 4, })
        None =>
          match self.externals.get(t.n) {
            // Enum projected by a `[winrt] deps` package.
            Some(p) => {
              let name = "@\{p}.\{rt_short(t.n)}"
              let u = if t.u == "u4" { "u4" } else { "i4" }
              Some({ mbt: name, code: "e" + u, wrap: name, size: 4, align: 4, })
            }
            None =>
              if t.u == "u4" {
                rt_prim_map("u4")
              } else {
                rt_prim_map("i4")
              }
          }
      }
    "struct" =>
      match rt_prim_map(t.scalar) {
        Some(m) => Some(m)
        None => self.struct_map(t)
      }
    "guid" =>
      Some({
        mbt: "@Win32Runtime.Guid",
        code: "guid",
        wrap: "",
        size: 16,
        align: 4,
      })
    "string" => Some(rt_ptr_map("String", "string", ""))
    "object" | "delegate" => Some(rt_ptr_map("@Win32Runtime.ComPtr", "com", ""))
    "ginst" =>
      match self.ginsts.get(t.sig) {
        Some(w) => Some(rt_ptr_map(w, "wrap", w))
        None => Some(rt_ptr_map("@Win32Runtime.ComPtr", "com", ""))
      }
    "iface" =>
      match self.ifaces.get(t.n) {
        Some(w) => Some(rt_ptr_map(w, "wrap", w))
        None =>
          match self.externals.get(t.n) {
            Some(p) => {
              let w = "@\{p}.\{rt_short(t.n)}"
              Some(rt_ptr_map(w, "wrap", w))
            }
            None => Some(rt_ptr_map("@Win32Runtime.ComPtr", "com", ""))
          }
      }
    "class" =>
      match self.ifaces.get(t.default_iface) {
        Some(w) => Some(rt_ptr_map(w, "wrap", w))
        None =>
          match
            (
              match self.externals.get(t.n) {
                Some(p) => Some(p)
                None => self.externals.get(t.default_iface)
              },
              t.default_iface,
            ) {
            // Runtime class of a dep package: its default interface wrapper.
            (Some(p), d) if !d.is_empty() => {
              let w = "@\{p}.\{rt_short(d)}"
              Some(rt_ptr_map(w, "wrap", w))
            }
            _ => Some(rt_ptr_map("@Win32Runtime.ComPtr", "com", ""))
          }
      }
    _ => None
  }
}

///|
/// `IAsyncAction` / `IAsyncActionWithProgress<P>` / `IAsyncOperation<T>` /
/// `IAsyncOperationWithProgress<T, P>` (method return) → `@Win32Runtime.AsyncOperation[T]`.
/// `wrap` carries the constructor arguments after the adopted pointer;
/// `opt`: interface results may be null (`TryX` methods) → `T?`. `None` when
/// `t` is not an async interface or its result type is not projectable.
fn RtEmitter::async_map(self : RtEmitter, t : RtType, opt : Bool) -> RtMap? {
  // (result type, completed slot, results slot, progress type + progress
  // handler generic GUID for *WithProgress)
  let (result, completed, results, progress) = if t.k == "iface" &&
    t.n == "Windows.Foundation.IAsyncAction" &&
    !t.handler_guid.is_empty() {
    (None, 6, 8, None)
  } else if t.k == "ginst" && rt_sig_ok(t) && !t.handler_guid.is_empty() {
    match t.n {
      "Windows.Foundation.IAsyncOperation`1" if t.args.length() == 1 =>
        (Some(t.args[0]), 6, 8, None)
      "Windows.Foundation.IAsyncOperationWithProgress`2" if t.args.length() == 2 =>
        (
          Some(t.args[0]),
          8,
          10,
          Some((t.args[1], "55690902-0aab-421a-8778-f8ce5026d758")),
        )
      "Windows.Foundation.IAsyncActionWithProgress`1" if t.args.length() == 1 =>
        (None, 8, 10, Some((t.args[0], "6d844858-0cff-4590-ae89-95a5a5c8b4b8")))
      _ => return None
    }
  } else {
    return None
  }
  let handler = if t.k == "iface" {
    rt_guid_lit(t.handler_guid)
  } else {
    "@Win32Runtime.winrt_parameterized_iid(\{rt_guid_lit(t.handler_guid)}, \{rt_argsigs_lit(t.argsigs)})"
  }
  self.use_guid = true
  let (ty, size, decode) = match result {
    None => ("Unit", 0, "_ => ()")
    Some(rt) => {
      guard self.map_type(rt) is Some(mp) && mp.code != "async" else {
        return None
      }
      let o = opt && rt_is_iface(mp)
      let ty = if o { mp.mbt + "?" } else { mp.mbt }
      let size = if mp.size < 8 { 8 } else { mp.size }
      (ty, size, "w_b => \{self.out_expr(mp, "w_b", o)}")
    }
  }
  // Progress reports arrive by value in an integer register: integer P only
  // (other P keep the plain AsyncOperation; progress is then unavailable).
  let progress_decode = match progress {
    Some((pt, _)) if pt.k == "prim" =>
      match pt.t {
        "u4" => Some(("UInt", "v => v.to_uint()"))
        "u8" => Some(("UInt64", "v => v"))
        "i4" => Some(("Int", "v => v.to_int()"))
        "i8" => Some(("Int64", "v => v.reinterpret_as_int64()"))
        _ => None
      }
    _ => None
  }
  match (progress, progress_decode) {
    (Some((_, pguid)), Some((pty, pdec))) =>
      Some({
        mbt: "@Win32Runtime.AsyncOperationWithProgress[\{ty}, \{pty}]",
        code: "async",
        wrap: "AsyncOperationWithProgress::new|handler_iid=\{handler}, progress_iid=@Win32Runtime.winrt_parameterized_iid(\{rt_guid_lit(pguid)}, \{rt_argsigs_lit(t.argsigs)}), result_size=\{size}, \{decode}, \{pdec}",
        size: 8,
        align: 8,
      })
    _ =>
      Some({
        mbt: "@Win32Runtime.AsyncOperation[\{ty}]",
        code: "async",
        wrap: "AsyncOperation::new|handler_iid=\{handler}, completed_slot=\{completed}, results_slot=\{results}, result_size=\{size}, \{decode}",
        size: 8,
        align: 8,
      })
  }
}

///|
/// Unwrapped `(result_type, progress_type?)` for an async return, else `None`.
fn RtEmitter::async_result_info(
  self : RtEmitter,
  t : RtType,
  opt : Bool,
) -> (String, String?)? {
  guard self.async_map(t, opt) is Some(mp) else { return None }
  let prefix_p = "@Win32Runtime.AsyncOperationWithProgress["
  if mp.mbt.has_prefix(prefix_p) && mp.mbt.has_suffix("]") {
    let inner = mp.mbt[prefix_p.length():mp.mbt.length() - 1].to_owned()
    match inner.rev_find(", ") {
      Some(idx) => {
        let ty = inner[:idx].to_owned()
        let pty = inner[idx + 2:].to_owned()
        return Some((ty, Some(pty)))
      }
      None => ()
    }
  }
  let prefix_a = "@Win32Runtime.AsyncOperation["
  if mp.mbt.has_prefix(prefix_a) && mp.mbt.has_suffix("]") {
    let ty = mp.mbt[prefix_a.length():mp.mbt.length() - 1].to_owned()
    return Some((ty, None))
  }
  None
}

///|
/// Operation-returning name (`load_async` -> `load_op`, `open` -> `open_op`).
fn rt_async_op_name(base : String) -> String {
  if base.has_suffix("_async") {
    base[:base.length() - 6].to_owned() + "_op"
  } else {
    base + "_op"
  }
}

///|
/// Emit the `async fn` awaitable companion wrapping `<op_name>`.
fn RtEmitter::emit_async_wrapper(
  self : RtEmitter,
  td : RtTypeDef,
  wrapper : String,
  mname : String,
  op_name : String,
  abi : String,
  sig_params : Array[String],
  call_args : Array[String],
  ret_ty : String,
  progress_ty : String?,
) -> Unit {
  self.line("")
  self.line("///|")
  self.line("/// Await `\{td.name}::\{abi}` (`\{wrapper}::\{op_name}`).")
  self.line(
    "/// Cancelling the task cancels the underlying WinRT async operation.",
  )
  self.out.write_string(doc_line(winrt_member_summary(td.ns, td.name, abi)))
  self.out.write_string(winrt_member_link(td.full_name(), abi))
  let all_params = sig_params.copy()
  match progress_ty {
    Some(pty) => all_params.push("on_progress? : (\{pty}) -> Unit")
    None => ()
  }
  let params_s = if all_params.is_empty() {
    ""
  } else {
    ", " + all_params.join(", ")
  }
  self.line(
    "pub async fn \{wrapper}::\{mname}(self : \{wrapper}\{params_s}) -> \{ret_ty} {",
  )
  self.line("  let w_op = self.\{op_name}(\{call_args.join(", ")})")
  self.line("  defer w_op.release()")
  match progress_ty {
    Some(_) => {
      self.line("  match on_progress {")
      self.line(
        "    Some(cb) => @Win32Runtime.wait_async_with_progress(w_op, cb)",
      )
      self.line("    None => @Win32Runtime.wait_async(w_op.operation())")
      self.line("  }")
    }
    None => self.line("  @Win32Runtime.wait_async(w_op)")
  }
  self.line("}")
}

///|
/// Multi-field struct of plain-data fields → a generated MoonBit struct
/// (natural x64 layout). `None` for structs holding strings / references.
fn RtEmitter::struct_map(self : RtEmitter, t : RtType) -> RtMap? {
  let s = match self.structs.get(t.n) {
    Some(s) => s
    None => {
      if t.fields.is_empty() {
        return None
      }
      let fields : Array[(String, RtMap, Int32)] = []
      let mut off = 0
      let mut align = 1
      for f in t.fields {
        guard self.map_type(f.ty) is Some(m) && rt_is_value(m) else {
          return None
        }
        off = rt_align_up(off, m.align)
        fields.push((rt_ident(winrt_snake(f.name)), m, off))
        off = off + m.size
        if m.align > align {
          align = m.align
        }
      }
      let short = rt_short(t.n)
      let mbt = if self.type_names.contains(short) {
        winrt_package_name(t.n)
      } else {
        short
      }
      self.type_names.set(mbt, true)
      let s : RtStruct = {
        mbt,
        snake: winrt_snake(mbt),
        full: t.n,
        size: rt_align_up(off, align),
        align,
        fields,
        used_read: false,
        used_read_fixed: false,
        used_write: false,
      }
      self.structs.set(t.n, s)
      s
    }
  }
  Some({
    mbt: s.mbt,
    code: "struct",
    wrap: s.snake,
    size: s.size,
    align: s.align,
  })
}

///|
/// Record that the read (or write) helper of a struct / Guid is emitted.
fn RtEmitter::mark(
  self : RtEmitter,
  m : RtMap,
  write : Bool,
  fixed~ : Bool = false,
) -> Unit {
  if m.code == "guid" {
    if write {
      self.use_put_guid = true
    } else if fixed {
      self.use_guid_at_fixed = true
    } else {
      self.use_guid_at = true
    }
    return
  }
  if m.code != "struct" {
    return
  }
  for _, s in self.structs {
    if s.snake == m.wrap {
      if write {
        s.used_write = true
      } else if fixed {
        s.used_read_fixed = true
      } else {
        s.used_read = true
      }
      for f in s.fields {
        self.mark(f.1, write, fixed~)
      }
    }
  }
}

///|
fn rt_describe(t : RtType) -> String {
  match t.k {
    "prim" => t.t
    "byref" | "array" | "ptr" =>
      match t.inner {
        Some(i) => t.k + " " + rt_describe(i)
        None => t.k
      }
    "" => "?"
    _ => if t.n.is_empty() { t.k } else { t.k + " " + t.n }
  }
}

///|
fn RtEmitter::line(self : RtEmitter, s : String) -> Unit {
  self.out.write_string(s)
  self.out.write_char('\n')
}

///|
/// Expression converting MoonBit value `v` of `m` into a raw UInt64 arg.
fn rt_arg_expr(m : RtMap, v : String) -> String {
  match m.code {
    "b1" => "(if \{v} { 1UL } else { 0UL })"
    "u1" | "i1" => "\{v}.to_uint64()"
    "i2" => "\{v}.reinterpret_as_uint().to_uint64()"
    "u2" | "c2" => "\{v}.to_uint64()"
    "i4" => "\{v}.reinterpret_as_uint().to_uint64()"
    "u4" => "\{v}.to_uint64()"
    "i8" => "\{v}.reinterpret_as_uint64()"
    "u8" => v
    "ei4" => "\{v}.to_int().reinterpret_as_uint().to_uint64()"
    "eu4" => "\{v}.bits().to_uint64()"
    "async" => "\{v}.as_com().raw()"
    "f4" => "@Win32Runtime.f32_arg(\{v})"
    "f8" => "@Win32Runtime.f64_arg(\{v})"
    "com" => "\{v}.raw()"
    "wrap" => "\{v}.as_com().raw()"
    _ => v
  }
}

///|
fn rt_off(base : String, n : Int32) -> String {
  if n == 0 {
    base
  } else {
    "\{base} + \{n}"
  }
}

///|
/// Expression reading one `m` from `Bytes` `b` at offset `o`. Strings and
/// interface pointers are adopted (receive-array elements).
/// `fixed`: `b` is a `FixedArray[Byte]` scratch buffer (out / fill params), read
/// in place with the `*_fixed` readers instead of copying it into `Bytes`.
fn RtEmitter::read_expr(
  self : RtEmitter,
  m : RtMap,
  b : String,
  o : String,
  fixed~ : Bool = false,
) -> String {
  let sfx = if fixed { "_fixed" } else { "" }
  match m.code {
    "b1" => "(\{b}[\{o}] != b'\\x00')"
    "u1" | "i1" => "\{b}[\{o}]"
    "i2" => "@Win32Runtime.read_i16_le\{sfx}(\{b}, \{o})"
    "u2" | "c2" => "@Win32Runtime.read_u16_le\{sfx}(\{b}, \{o})"
    "i4" => "@Win32Runtime.read_i32_le\{sfx}(\{b}, \{o})"
    "u4" => "@Win32Runtime.read_u32_le\{sfx}(\{b}, \{o})"
    "ei4" => "\{m.wrap}::from_int(@Win32Runtime.read_i32_le\{sfx}(\{b}, \{o}))"
    "eu4" => "\{m.wrap}::from_bits(@Win32Runtime.read_u32_le\{sfx}(\{b}, \{o}))"
    "i8" => "@Win32Runtime.read_i64_le\{sfx}(\{b}, \{o})"
    "u8" => "@Win32Runtime.read_u64_le\{sfx}(\{b}, \{o})"
    "f4" => "@Win32Runtime.read_f32_le\{sfx}(\{b}, \{o})"
    "f8" => "@Win32Runtime.read_f64_le\{sfx}(\{b}, \{o})"
    "guid" => {
      self.mark(m, false, fixed~)
      "winrt_guid_at\{sfx}(\{b}, \{o})"
    }
    "struct" => {
      self.mark(m, false, fixed~)
      "winrt_read_\{m.wrap}\{sfx}(\{b}, \{o})"
    }
    "string" => {
      self.use_take_string = true
      "winrt_take_string(@Win32Runtime.read_u64_le\{sfx}(\{b}, \{o}))"
    }
    "com" =>
      "@Win32Runtime.ComPtr::from_raw(@Win32Runtime.read_u64_le\{sfx}(\{b}, \{o}))"
    "wrap" =>
      "@Win32Runtime.ComPtr::from_raw(@Win32Runtime.read_u64_le\{sfx}(\{b}, \{o})).map(p => \{m.wrap}::from_com(p))"
    _ => "()"
  }
}

///|
/// Statement writing `v` (plain data or a borrowed interface) into
/// `FixedArray[Byte]` `buf` at offset `o`.
fn RtEmitter::write_stmt(
  self : RtEmitter,
  m : RtMap,
  buf : String,
  o : String,
  v : String,
) -> String {
  match m.code {
    "b1" => "\{buf}[\{o}] = if \{v} { b'\\x01' } else { b'\\x00' }"
    "u1" | "i1" => "\{buf}[\{o}] = \{v}"
    "i2" => "@Win32Runtime.write_i16_le(\{buf}, \{o}, \{v})"
    "u2" | "c2" => "@Win32Runtime.write_u16_le(\{buf}, \{o}, \{v})"
    "i4" => "@Win32Runtime.write_i32_le(\{buf}, \{o}, \{v})"
    "u4" => "@Win32Runtime.write_u32_le(\{buf}, \{o}, \{v})"
    "ei4" => "@Win32Runtime.write_i32_le(\{buf}, \{o}, \{v}.to_int())"
    "eu4" => "@Win32Runtime.write_u32_le(\{buf}, \{o}, \{v}.bits())"
    "i8" => "@Win32Runtime.write_i64_le(\{buf}, \{o}, \{v})"
    "u8" => "@Win32Runtime.write_u64_le(\{buf}, \{o}, \{v})"
    "f4" => "@Win32Runtime.write_f32_le(\{buf}, \{o}, \{v})"
    "f8" => "@Win32Runtime.write_f64_le(\{buf}, \{o}, \{v})"
    "guid" => {
      self.mark(m, true)
      "winrt_put_guid(\{buf}, \{o}, \{v})"
    }
    "struct" => {
      self.mark(m, true)
      "winrt_write_\{m.wrap}(\{buf}, \{o}, \{v})"
    }
    "com" => "@Win32Runtime.write_u64_le(\{buf}, \{o}, \{v}.raw())"
    "wrap" => "@Win32Runtime.write_u64_le(\{buf}, \{o}, \{v}.as_com().raw())"
    _ => "()"
  }
}

///|
/// Expression decoding out buffer `buf` as `m` (`opt`: a null interface is
/// `None` instead of E_POINTER).
fn RtEmitter::out_expr(
  self : RtEmitter,
  m : RtMap,
  buf : String,
  opt : Bool,
) -> String {
  match m.code {
    "b1" => "\{buf}[0] != b'\\x00'"
    "u1" | "i1" => "\{buf}[0]"
    "i2" => "@Win32Runtime.read_i16_le_fixed(\{buf}, 0)"
    "u2" | "c2" => "@Win32Runtime.read_u16_le_fixed(\{buf}, 0)"
    "i4" => "@Win32Runtime.read_i32_le_fixed(\{buf}, 0)"
    "u4" => "@Win32Runtime.read_u32_le_fixed(\{buf}, 0)"
    "ei4" | "eu4" => self.read_expr(m, buf, "0", fixed=true)
    "i8" => "@Win32Runtime.read_i64_le_fixed(\{buf}, 0)"
    "u8" => "@Win32Runtime.read_u64_le_fixed(\{buf}, 0)"
    "f4" =>
      "Float::reinterpret_from_uint(@Win32Runtime.read_u32_le_fixed(\{buf}, 0))"
    "f8" => "@Win32Runtime.read_u64_le_fixed(\{buf}, 0).reinterpret_as_double()"
    "guid" | "struct" => self.read_expr(m, buf, "0", fixed=true)
    "async" => {
      self.use_out = true
      self.use_adopt = true
      let (ctor, args) = match m.wrap.split_once("|") {
        Some((c, a)) => (c.to_owned(), a.to_owned())
        None => ("AsyncOperation::new", m.wrap)
      }
      "@Win32Runtime.\{ctor}(winrt_adopt(winrt_out_u64(\{buf})), \{args})"
    }
    "string" => {
      self.use_take_string = true
      self.use_out = true
      "winrt_take_string(winrt_out_u64(\{buf}))"
    }
    "com" => {
      self.use_out = true
      if opt {
        self.use_adopt_opt = true
        "winrt_adopt_opt(winrt_out_u64(\{buf}))"
      } else {
        self.use_adopt = true
        "winrt_adopt(winrt_out_u64(\{buf}))"
      }
    }
    "wrap" => {
      self.use_out = true
      if opt {
        self.use_adopt_opt = true
        "winrt_adopt_opt(winrt_out_u64(\{buf})).map(p => \{m.wrap}::from_com(p))"
      } else {
        self.use_adopt = true
        "\{m.wrap}::from_com(winrt_adopt(winrt_out_u64(\{buf})))"
      }
    }
    _ => "()"
  }
}

///|
fn rt_reserved_methods() -> Array[String] {
  [
    "iid", "from_com", "from_com_ptr", "query", "query_available", "cast", "query_as",
    "cast_as", "as_com", "as_com_ptr", "release", "completed_handler_iid",
  ]
}

///|
/// One method output: a value out buffer, or a receive array.
priv struct RtOut {
  /// MoonBit result type
  mbt : String
  /// result expression (after the call)
  expr : String
  ty : RtType
}

///|
/// A GUID literal as `winrt_guid(d1, d2, d3, d4)` integer arguments (no
/// string parsing at run time: parsing cost ~1.4 µs per call on every
/// `iid()` / QueryInterface / factory lookup).
fn rt_guid_lit(g : String) -> String {
  let parts = g.trim(char_set="{}").split("-").map(p => p.to_owned()).collect()
  guard parts.length() == 5 &&
    parts[0].length() == 8 &&
    parts[1].length() == 4 &&
    parts[2].length() == 4 &&
    parts[3].length() == 4 &&
    parts[4].length() == 12 else {
    abort("WinRT: malformed GUID \{g}")
  }
  let up = fn(s : String) { s.to_upper() }
  "winrt_guid(0x\{up(parts[0])}U, 0x\{up(parts[1])}, 0x\{up(parts[2])}, 0x\{up(parts[3])}\{up(parts[4])}UL)"
}

///|
fn rt_sig_ok(t : RtType) -> Bool {
  if t.guid.is_empty() {
    return false
  }
  for s in t.argsigs {
    if s.contains("?") {
      return false
    }
  }
  true
}

///|
fn rt_argsigs_lit(argsigs : Array[String]) -> String {
  let sb = StringBuilder()
  sb.write_string("[")
  for i, s in argsigs {
    if i > 0 {
      sb.write_string(", ")
    }
    sb.write_string("\"")
    sb.write_string(s)
    sb.write_string("\"")
  }
  sb.write_string("]")
  sb.to_string()
}

///|
/// IID helpers for a method returning a generic instance (`IAsyncOperation<T>`
/// / `IVector<T>` / ...) or `IAsyncAction`.
fn RtEmitter::emit_result_iids(
  self : RtEmitter,
  wrapper : String,
  mname : String,
  t : RtType,
) -> Unit {
  if t.k == "ginst" && rt_sig_ok(t) {
    self.use_guid = true
    self.line("")
    self.line("///|")
    self.line("/// IID of the `\{t.n}` instance returned by `\{mname}`")
    self.line("/// (signature `\{t.sig}`).")
    self.line(
      "pub fn \{wrapper}::\{mname}_result_iid() -> @Win32Runtime.Guid {",
    )
    self.line(
      "  @Win32Runtime.winrt_parameterized_iid(\{rt_guid_lit(t.guid)}, \{rt_argsigs_lit(t.argsigs)})",
    )
    self.line("}")
    if !t.handler_guid.is_empty() {
      self.line("")
      self.line("///|")
      self.line(
        "/// IID of the completion handler for `\{mname}`'s async result (pass to",
      )
      self.line(
        "/// `@WinRT.await_async`; a returned `AsyncOperation` already carries it).",
      )
      self.line(
        "pub fn \{wrapper}::\{mname}_completed_handler_iid() -> @Win32Runtime.Guid {",
      )
      self.line(
        "  @Win32Runtime.winrt_parameterized_iid(\{rt_guid_lit(t.handler_guid)}, \{rt_argsigs_lit(t.argsigs)})",
      )
      self.line("}")
    }
  } else if t.k == "iface" && !t.handler_guid.is_empty() {
    self.use_guid = true
    self.line("")
    self.line("///|")
    self.line(
      "/// IID of the completion handler for `\{mname}`'s `\{t.n}` (pass to",
    )
    self.line(
      "/// `@WinRT.await_async`; a returned `AsyncOperation` already carries it).",
    )
    self.line(
      "pub fn \{wrapper}::\{mname}_completed_handler_iid() -> @Win32Runtime.Guid {",
    )
    self.line("  \{rt_guid_lit(t.handler_guid)}")
    self.line("}")
  }
}

///|
/// Lower one method onto the vtable ABI and emit it (or a `// skipped` line).
///
/// * in values → MoonBit params (HSTRING / Guid / by-value struct copies are
///   pinned until the call returns); `[in] ref T` → pointer to a copy.
/// * Guid / structs > 8 bytes (or not 1/2/4/8) → pointer to a caller copy;
///   1/2/4/8-byte structs → their raw bits in an integer register (MSVC x64).
/// * pass-array `T[]` → `(UInt32 length, T*)`; MoonBit `Array[T]` (`Bytes` for UInt8).
/// * fill-array `[out] T[]` → `(UInt32 capacity, T*)`; MoonBit `Array[T]` overwritten
///   in place (its length is the capacity; `Array[T?]` for interfaces).
/// * receive-array `[out] T[]&` / `T[]` return → `(UInt32*, T**)`; result `Array[T]`
///   (`Bytes` for UInt8, `Array[T?]` for interfaces); elements adopted, buffer
///   `CoTaskMemFree`d.
/// * out params + return value → result (tuple when several). Interface-typed
///   `[out]` params and `[propget]` results are `T?` (null → `None`); other
///   interface results raise E_POINTER on null.
fn RtEmitter::emit_method(
  self : RtEmitter,
  td : RtTypeDef,
  wrapper : String,
  m : RtMethod,
  mname : String,
  targs : Array[RtType],
  vis~ : String = "pub ",
  iids~ : Bool = true,
) -> (String, Array[String])? {
  let sig_params : Array[String] = []
  let prelude : Array[String] = []
  let x64_prelude : Array[String] = []
  let post : Array[String] = []
  let args : Array[String] = []
  let arm64_args : Array[String] = []
  let outs : Array[RtOut] = []
  let mut fp_mask = 0
  let mut arm64_fp_mask = 0
  let mut has_hfa = false
  let mut unsupported = ""
  let used : Map[String, Bool] = Map([])
  let propget = m.special && m.abi.has_prefix("get_")
  // Value out buffer (≥ 8 bytes) → RtOut.
  fn value_out(mp : RtMap, ty : RtType, opt : Bool) -> (RtOut, String) {
    let buf = "w_out\{outs.length()}"
    let n = if mp.size < 8 { 8 } else { mp.size }
    prelude.push("let \{buf} = FixedArray::make(\{n}, b'\\x00')")
    let ptr = "@Win32Runtime.fixed_bytes_ptr(\{buf})"
    args.push(ptr)
    arm64_args.push(ptr)
    let o = opt && rt_is_iface(mp)
    ({ mbt: if o { mp.mbt + "?" } else { mp.mbt }, expr: "", ty, }, buf)
  }
  for i, p in m.params {
    let t = rt_subst(p.ty, targs)
    let base = if p.name.is_empty() { "arg\{i}" } else { winrt_snake(p.name) }
    let mut pn = rt_ident(base)
    if pn.has_prefix("w_") || used.contains(pn) {
      pn = pn + "_\{i}"
    }
    // Receive array: [out] T[]& (byref array).
    if t.k == "byref" && t.inner is Some(arr) && arr.k == "array" {
      guard p.is_out else {
        unsupported = "by-ref in array " + p.name
        break
      }
      guard arr.inner is Some(et) && self.map_type(et) is Some(em) else {
        unsupported = "out " + p.name + ": " + rt_describe(arr)
        break
      }
      outs.push(
        self.recv_out(em, arr, outs.length(), prelude, args, arm64_args~),
      )
      continue
    }
    if t.k == "byref" || p.is_out {
      let inner = match t.inner {
        Some(x) if t.k == "byref" => x
        _ => t
      }
      if p.is_out && inner.k == "array" {
        // Fill array: [out] T[] (caller-allocated).
        guard inner.inner is Some(et) && self.map_type(et) is Some(em) else {
          unsupported = "fill " + p.name + ": " + rt_describe(inner)
          break
        }
        used.set(pn, true)
        let et = if rt_is_iface(em) { em.mbt + "?" } else { em.mbt }
        sig_params.push("\{pn} : Array[\{et}]")
        let fb = "w_f\{i}"
        prelude.push(
          "let \{fb} = FixedArray::make(\{pn}.length() * \{em.size}, b'\\x00')",
        )
        let fb_ptr = "@Win32Runtime.fixed_bytes_ptr(\{fb})"
        let fb_len = "\{pn}.length().reinterpret_as_uint().to_uint64()"
        args.push(fb_len)
        args.push(fb_ptr)
        arm64_args.push(fb_len)
        arm64_args.push(fb_ptr)
        post.push("for w_i = 0; w_i < \{pn}.length(); w_i = w_i + 1 {")
        post.push(
          "  \{pn}[w_i] = \{self.read_expr(em, fb, "w_i * \{em.size}", fixed=true)}",
        )
        post.push("}")
        continue
      }
      guard self.map_type(inner) is Some(mp) else {
        unsupported = (if p.is_out { "out " } else { "by-ref in " }) +
          p.name +
          ": " +
          rt_describe(inner)
        break
      }
      if !p.is_out {
        // [in] ref T: pointer to a pinned copy.
        if !rt_is_value(mp) {
          unsupported = "by-ref in param " + p.name + ": " + rt_describe(inner)
          break
        }
        used.set(pn, true)
        sig_params.push("\{pn} : \{mp.mbt}")
        let e = self.pinned_copy(mp, pn, i, prelude)
        args.push(e)
        arm64_args.push(e)
        continue
      }
      let (o, buf) = value_out(mp, inner, true)
      outs.push({ ..o, expr: self.out_expr(mp, buf, rt_is_iface(mp)), })
      continue
    }
    if t.k == "array" {
      // Pass array: T[] in.
      guard t.inner is Some(et) && self.map_type(et) is Some(em) else {
        unsupported = p.name + ": " + rt_describe(t)
        break
      }
      used.set(pn, true)
      self.pass_array(em, pn, i, sig_params, prelude, args, arm64_args~)
      continue
    }
    guard self.map_type(t) is Some(mp) else {
      unsupported = p.name + ": " + rt_describe(t)
      break
    }
    used.set(pn, true)
    sig_params.push("\{pn} : \{mp.mbt}")
    match mp.code {
      "string" => {
        let h = "w_h\{i}"
        prelude.push("let \{h} = @Win32Runtime.HString::from_string(\{pn})")
        prelude.push("defer \{h}.delete()")
        args.push("\{h}.raw_ptr()")
        arm64_args.push("\{h}.raw_ptr()")
      }
      "guid" => {
        let e = self.pinned_copy(mp, pn, i, prelude)
        args.push(e)
        arm64_args.push(e)
      }
      "struct" => {
        let mut x64_arg = ""
        if mp.size == 1 || mp.size == 2 || mp.size == 4 || mp.size == 8 {
          let v = "w_v\{i}"
          x64_prelude.push("let \{v} = FixedArray::make(\{mp.size}, b'\\x00')")
          x64_prelude.push(self.write_stmt(mp, v, "0", pn))
          x64_arg = "@Win32Runtime.struct_arg_fixed(\{v}, \{mp.size})"
        } else {
          x64_arg = self.pinned_copy(mp, pn, i, x64_prelude)
        }
        args.push(x64_arg)
        match self.hfa_scalars(mp, pn) {
          Some((_kind, items)) => {
            has_hfa = true
            for item in items {
              arm64_fp_mask = arm64_fp_mask | (1 << arm64_args.length())
              arm64_args.push("@Win32Runtime.\{item.1}(\{item.0})")
            }
          }
          None => arm64_args.push(x64_arg)
        }
      }
      "com" => {
        prelude.push("defer @Win32Runtime.keep_alive_com(\{pn})")
        let e = rt_arg_expr(mp, pn)
        args.push(e)
        arm64_args.push(e)
      }
      "wrap" => {
        prelude.push("defer @Win32Runtime.keep_alive_com(\{pn}.as_com())")
        let e = rt_arg_expr(mp, pn)
        args.push(e)
        arm64_args.push(e)
      }
      _ => {
        if mp.code == "f4" || mp.code == "f8" {
          fp_mask = fp_mask | (1 << args.length())
          arm64_fp_mask = arm64_fp_mask | (1 << arm64_args.length())
        }
        let e = rt_arg_expr(mp, pn)
        args.push(e)
        arm64_args.push(e)
      }
    }
  }
  if unsupported.is_empty() && m.ret.k != "void" {
    let rt = rt_subst(m.ret, targs)
    if rt.k == "array" {
      let em = match rt.inner {
        Some(et) => self.map_type(et)
        None => None
      }
      match em {
        Some(em) =>
          outs.push(
            self.recv_out(em, rt, outs.length(), prelude, args, arm64_args~),
          )
        None => unsupported = "return " + rt_describe(rt)
      }
    } else {
      let mapped = match self.async_map(rt, m.name.has_prefix("Try")) {
        Some(a) => Some(a)
        None => self.map_type(rt)
      }
      match mapped {
        None => unsupported = "return " + rt_describe(rt)
        Some(mp) => {
          let (o, buf) = value_out(mp, rt, propget)
          outs.push({
            ..o,
            expr: self.out_expr(mp, buf, propget && rt_is_iface(mp)),
          })
        }
      }
    }
  }
  if unsupported.is_empty() && args.length() > 12 {
    unsupported = "more than 12 ABI arguments"
  }
  if !unsupported.is_empty() {
    self.nskipped = self.nskipped + 1
    self.line("")
    self.line(
      "// skipped \{td.name}::\{m.name} (slot \{m.slot}): unsupported \{unsupported}",
    )
    return None
  }
  self.nmethods = self.nmethods + 1
  // WinRT "Try" convention: `TryX(..., out T) -> Boolean` / `IndexOf(v, out
  // UInt32) -> Boolean` project to `T?` (None when the flag is false).
  let try_opt = outs.length() == 2 &&
    outs[1].mbt == "Bool" &&
    !outs[0].mbt.has_prefix("Array[") &&
    (m.name.has_prefix("Try") || m.name == "IndexOf")
  let ret_ty = match outs.length() {
    0 => "Unit"
    1 => outs[0].mbt
    _ if try_opt =>
      if outs[0].mbt.has_suffix("?") {
        outs[0].mbt
      } else {
        outs[0].mbt + "?"
      }
    _ => "(" + outs.map(o => o.mbt).join(", ") + ")"
  }
  let mut async_info : (String, String?)? = None
  if m.ret.k != "void" && !try_opt {
    async_info = self.async_result_info(rt_subst(m.ret, targs), false)
  }
  let emit_op_async = vis == "pub " && async_info is Some(_)
  let op_name = if emit_op_async { rt_async_op_name(mname) } else { mname }
  let kind = if propget {
    " [propget]"
  } else if m.special && m.abi.has_prefix("put_") {
    " [propput]"
  } else if m.special {
    " [event]"
  } else {
    ""
  }
  self.line("")
  self.line("///|")
  self.line("/// `\{td.name}::\{m.name}`\{kind} (vtable slot \{m.slot}).")
  self.out.write_string(doc_line(winrt_member_summary(td.ns, td.name, m.abi)))
  self.out.write_string(winrt_member_link(td.full_name(), m.abi))
  if vis == "pub " &&
    (td.name == "IVector`1" || td.name == "IVectorView`1") &&
    op_name == "get_at" {
    self.line("#alias(\"_[_]\")")
  } else if vis == "pub " && td.name == "IVector`1" && op_name == "set_at" {
    self.line("#alias(\"_[_]=_\")")
  }
  let params_s = if sig_params.length() == 0 {
    ""
  } else {
    ", " + sig_params.join(", ")
  }
  self.line(
    "\{vis}fn \{wrapper}::\{op_name}(self : \{wrapper}\{params_s}) -> \{ret_ty} raise @Win32Runtime.Win32Failure {",
  )
  for s in prelude {
    self.line("  " + s)
  }
  fn fmt_call(a : Array[String], msk : Int32) -> String {
    if msk != 0 {
      let padded = a.copy()
      let width = if a.length() <= 6 { 6 } else { 12 }
      while padded.length() < width {
        padded.push("0UL")
      }
      let f = if width == 6 { "callf_i64" } else { "callf12_i64" }
      "self.0.\{f}(\{m.slot}, \{padded.join(", ")}, \{msk}).to_int()"
    } else if a.length() == 0 {
      "self.0.call0(\{m.slot})"
    } else {
      "self.0.call\{a.length()}(\{m.slot}, \{a.join(", ")})"
    }
  }
  if has_hfa && arm64_args.length() <= 12 {
    self.line("  let w_hr = if @Win32Runtime.is_arm64() {")
    self.line("    " + fmt_call(arm64_args, arm64_fp_mask))
    self.line("  } else {")
    for s in x64_prelude {
      self.line("    " + s)
    }
    self.line("    " + fmt_call(args, fp_mask))
    self.line("  }")
  } else {
    for s in x64_prelude {
      self.line("  " + s)
    }
    self.line("  let w_hr = \{fmt_call(args, fp_mask)}")
  }
  self.line("  @Win32Runtime.check_hresult(w_hr)")
  for s in post {
    self.line("  " + s)
  }
  match outs.length() {
    0 => ()
    1 => self.line("  " + outs[0].expr)
    _ if try_opt => {
      // Decode (and adopt) the out value first so a non-null pointer returned
      // alongside `false` is still released.
      self.line("  let w_r0 = \{outs[0].expr}")
      let some = if outs[0].mbt.has_suffix("?") { "w_r0" } else { "Some(w_r0)" }
      self.line("  if \{outs[1].expr} { \{some} } else { None }")
    }
    _ => self.line("  (" + outs.map(o => o.expr).join(", ") + ")")
  }
  self.line("}")
  match async_info {
    Some((async_ty, progress_ty)) if emit_op_async => {
      let call_args = sig_params.map(s => {
        match s.split(" : ").next() {
          Some(n) => n.to_owned()
          None => s
        }
      })
      self.emit_async_wrapper(
        td,
        wrapper,
        mname,
        op_name,
        m.abi,
        sig_params,
        call_args,
        async_ty,
        progress_ty,
      )
    }
    _ => ()
  }
  if !iids {
    ()
  } else if try_opt {
    self.emit_result_iids(wrapper, mname, outs[0].ty)
  } else if outs.length() > 0 {
    self.emit_result_iids(wrapper, mname, outs[outs.length() - 1].ty)
  }
  Some((ret_ty, sig_params))
}

///|
/// Flatten a WinRT value type if it is an ARM64 HFA (`float[2..4]` or
/// `double[2..4]`), returning `(scalar_kind, [(field_expr, arg_helper)])`.
fn RtEmitter::hfa_scalars(
  self : RtEmitter,
  mp : RtMap,
  expr : String,
) -> (String, Array[(String, String)])? {
  if mp.code != "struct" {
    return None
  }
  fn collect(m : RtMap, ex : String, out : Array[(String, String)]) -> String? {
    if m.code == "f4" {
      out.push((ex, "f32_arg"))
      return Some("f4")
    }
    if m.code == "f8" {
      out.push((ex, "f64_arg"))
      return Some("f8")
    }
    if m.code != "struct" {
      return None
    }
    for _, s in self.structs {
      if s.snake == m.wrap {
        let mut kind = ""
        for f in s.fields {
          guard collect(f.1, "\{ex}.\{f.0}", out) is Some(fk) else {
            return None
          }
          if kind.is_empty() {
            kind = fk
          } else if kind != fk {
            return None
          }
        }
        return if kind.is_empty() { None } else { Some(kind) }
      }
    }
    None
  }
  let out : Array[(String, String)] = []
  match collect(mp, expr, out) {
    Some(kind) if out.length() >= 2 && out.length() <= 4 => Some((kind, out))
    _ => None
  }
}

///|
/// Pin a copy of plain-data value `pn` and return its address expression.
fn RtEmitter::pinned_copy(
  self : RtEmitter,
  mp : RtMap,
  pn : String,
  i : Int32,
  prelude : Array[String],
) -> String {
  if mp.code == "guid" {
    let b = "w_b\{i}"
    prelude.push("let \{b} = \{pn}.to_bytes()")
    prelude.push("defer @Win32Runtime.keep_alive(\{b})")
    return "@Win32Runtime.bytes_ptr(\{b})"
  }
  let v = "w_v\{i}"
  prelude.push("let \{v} = FixedArray::make(\{mp.size}, b'\\x00')")
  prelude.push(self.write_stmt(mp, v, "0", pn))
  prelude.push("defer @Win32Runtime.keep_alive_fixed(\{v})")
  "@Win32Runtime.fixed_bytes_ptr(\{v})"
}

///|
/// Pass-array parameter `pn` of element `em`.
fn RtEmitter::pass_array(
  self : RtEmitter,
  em : RtMap,
  pn : String,
  i : Int32,
  sig_params : Array[String],
  prelude : Array[String],
  args : Array[String],
  arm64_args~ : Array[String] = [],
) -> Unit {
  if em.code == "u1" {
    sig_params.push("\{pn} : Bytes")
    prelude.push("defer @Win32Runtime.keep_alive(\{pn})")
    let l = "\{pn}.length().reinterpret_as_uint().to_uint64()"
    let p = "@Win32Runtime.bytes_ptr(\{pn})"
    args.push(l)
    args.push(p)
    arm64_args.push(l)
    arm64_args.push(p)
    return
  }
  sig_params.push("\{pn} : ArrayView[\{em.mbt}]")
  let a = "w_a\{i}"
  if em.code == "string" {
    let hs = "w_hs\{i}"
    prelude.push("let \{hs} : Array[@Win32Runtime.HString] = []")
    prelude.push("defer \{hs}.each(h => h.delete())")
    prelude.push("let \{a} = FixedArray::make(\{pn}.length() * 8, b'\\x00')")
    prelude.push("for w_i, w_e in \{pn} {")
    prelude.push("  let w_h = @Win32Runtime.HString::from_string(w_e)")
    prelude.push("  \{hs}.push(w_h)")
    prelude.push("  @Win32Runtime.write_u64_le(\{a}, w_i * 8, w_h.raw_ptr())")
    prelude.push("}")
  } else {
    if em.code == "com" {
      prelude.push("defer \{pn}.each(w_e => @Win32Runtime.keep_alive_com(w_e))")
    } else if em.code == "wrap" {
      prelude.push(
        "defer \{pn}.each(w_e => @Win32Runtime.keep_alive_com(w_e.as_com()))",
      )
    }
    prelude.push(
      "let \{a} = FixedArray::make(\{pn}.length() * \{em.size}, b'\\x00')",
    )
    prelude.push("for w_i, w_e in \{pn} {")
    prelude.push("  " + self.write_stmt(em, a, "w_i * \{em.size}", "w_e"))
    prelude.push("}")
  }
  prelude.push("defer @Win32Runtime.keep_alive_fixed(\{a})")
  let al = "\{pn}.length().reinterpret_as_uint().to_uint64()"
  let ap = "@Win32Runtime.fixed_bytes_ptr(\{a})"
  args.push(al)
  args.push(ap)
  arm64_args.push(al)
  arm64_args.push(ap)
}

///|
/// Receive-array output (`UInt32* length, T** data`).
fn RtEmitter::recv_out(
  self : RtEmitter,
  em : RtMap,
  arr : RtType,
  k : Int32,
  prelude : Array[String],
  args : Array[String],
  arm64_args~ : Array[String] = [],
) -> RtOut {
  let nb = "w_n\{k}"
  let pb = "w_p\{k}"
  prelude.push("let \{nb} = FixedArray::make(8, b'\\x00')")
  prelude.push("let \{pb} = FixedArray::make(8, b'\\x00')")
  args.push("@Win32Runtime.fixed_bytes_ptr(\{nb})")
  args.push("@Win32Runtime.fixed_bytes_ptr(\{pb})")
  arm64_args.push("@Win32Runtime.fixed_bytes_ptr(\{nb})")
  arm64_args.push("@Win32Runtime.fixed_bytes_ptr(\{pb})")
  self.use_out = true
  if em.code == "u1" {
    self.use_recv_bytes = true
    return { mbt: "Bytes", expr: "winrt_recv_bytes(\{nb}, \{pb})", ty: arr, }
  }
  self.use_recv = true
  let elem = self.read_expr(em, "w_b", "w_o")
  let et = if rt_is_iface(em) { em.mbt + "?" } else { em.mbt }
  {
    mbt: "Array[\{et}]",
    expr: "winrt_recv_array(\{nb}, \{pb}, \{em.size}, (w_b, w_o) => \{elem})",
    ty: arr,
  }
}

///|
/// `/// Since: …` for a type with `[ContractVersion]` above the floor (D9).
fn RtEmitter::since_doc(self : RtEmitter, full : String) -> Unit {
  guard self.contracts.get(full) is Some((c, major)) else { return }
  if contract_above_floor(c, major, self.min_build) {
    self.line(
      "/// Since: \{contract_label(c, major)} (floor build \{self.min_build}); older systems raise Win32Failure (is_unavailable()).",
    )
  }
}

///|
/// Runtime availability predicate for `full` if above the floor, else `None`.
fn RtEmitter::contract_cond(self : RtEmitter, full : String) -> String? {
  guard self.contracts.get(full) is Some((c, major)) else { return None }
  if !contract_above_floor(c, major, self.min_build) {
    return None
  }
  Some("@Win32Runtime.api_contract_present(\"\{c}\", \{major})")
}

///|
/// The runtime guard line for `full` (a type newer than the floor), or "".
fn RtEmitter::contract_guard(
  self : RtEmitter,
  full : String,
  indent : String,
) -> String {
  guard self.contracts.get(full) is Some((c, major)) else { return "" }
  if !contract_above_floor(c, major, self.min_build) {
    return ""
  }
  let build = contract_build(c, major).unwrap_or(0)
  "\{indent}@Win32Runtime.require_api_contract(\"\{c}\", \{major}, \{build}, api=\"\{full}\")\n"
}

///|
/// Emit an interface wrapper (struct + iid + helpers + one fn per method).
fn RtEmitter::emit_wrapper(
  self : RtEmitter,
  td : RtTypeDef,
  wrapper : String,
  title : String,
  doc : String,
  iid_expr : String,
  targs : Array[RtType],
  handler_iid : String,
) -> Unit {
  self.use_guid = true
  self.line("")
  self.line(
    "// ---------------------------------------------------------------------------",
  )
  self.line("// \{title}")
  self.line(
    "// ---------------------------------------------------------------------------",
  )
  self.line("")
  self.line("///|")
  self.line("/// \{doc}: an owned interface pointer.")
  self.out.write_string(doc_line(winrt_type_summary(td.ns, td.name)))
  self.since_doc(td.full_name())
  self.line(
    "/// Docs: <https://learn.microsoft.com/uwp/api/\{td.full_name().to_lower()}>",
  )
  self.line("pub struct \{wrapper}(@Win32Runtime.ComPtr)")
  self.line("")
  self.line("///|")
  self.line("/// IID of `\{td.name}`.")
  self.line("pub fn \{wrapper}::iid() -> @Win32Runtime.Guid {")
  self.line("  \{iid_expr}")
  self.line("}")
  if !handler_iid.is_empty() {
    self.line("")
    self.line("///|")
    self.line(
      "/// IID of this operation's completion handler (pass to `@WinRT.await_async`).",
    )
    self.line(
      "pub fn \{wrapper}::completed_handler_iid() -> @Win32Runtime.Guid {",
    )
    self.line("  \{handler_iid}")
    self.line("}")
  }
  self.line("")
  self.line("///|")
  self.line(
    "/// Adopt an owned pointer that already is a `\{td.name}` (no QueryInterface).",
  )
  self.line(
    "pub fn \{wrapper}::from_com(ptr : @Win32Runtime.ComPtr) -> \{wrapper} {",
  )
  self.line("  \{wrapper}(ptr)")
  self.line("}")
  self.line("")
  self.line("///|")
  self.line(
    "/// Adopt an owned pointer that already is a `\{td.name}` (`IsComInterface` alias).",
  )
  self.line(
    "pub fn \{wrapper}::from_com_ptr(ptr : @Win32Runtime.ComPtr) -> \{wrapper} {",
  )
  self.line("  \{wrapper}(ptr)")
  self.line("}")
  self.line("")
  self.line("///|")
  self.line(
    "/// `QueryInterface` `obj` for `\{td.name}` (new reference; `obj` stays owned",
  )
  self.line("/// by the caller).")
  self.line(
    "pub fn \{wrapper}::query(obj : @Win32Runtime.ComPtr) -> \{wrapper} raise @Win32Runtime.Win32Failure {",
  )
  let guard_q = if targs.is_empty() {
    self.contract_guard(td.full_name(), "  ")
  } else {
    ""
  }
  if !guard_q.is_empty() {
    self.out.write_string(guard_q)
  }
  self.line("  \{wrapper}(obj.query_interface(\{wrapper}::iid()))")
  self.line("}")
  if targs.is_empty() && self.contract_cond(td.full_name()) is Some(cond) {
    self.line("")
    self.line("///|")
    self.line("/// Whether `\{td.name}` is available on the running Windows.")
    self.line("pub fn \{wrapper}::query_available() -> Bool {")
    self.line("  \{cond}")
    self.line("}")
  }
  self.line("")
  self.line("///|")
  self.line("/// The underlying `ComPtr` (still owned by `self`).")
  self.line(
    "pub fn \{wrapper}::as_com(self : \{wrapper}) -> @Win32Runtime.ComPtr {",
  )
  self.line("  self.0")
  self.line("}")
  self.line("")
  self.line("///|")
  self.line("/// Expose the underlying `ComPtr` for generic casting.")
  self.line(
    "pub fn \{wrapper}::as_com_ptr(self : \{wrapper}) -> @Win32Runtime.ComPtr {",
  )
  self.line("  self.0")
  self.line("}")
  self.line("")
  self.line("///|")
  self.line(
    "pub impl @Win32Runtime.AsComPtr for \{wrapper} with as_com_ptr(self) {",
  )
  self.line("  self.0")
  self.line("}")
  self.line("")
  self.line("///|")
  self.line(
    "pub impl @Win32Runtime.ComInterface for \{wrapper} with com_iid(_) {",
  )
  self.line("  \{wrapper}::iid()")
  self.line("}")
  self.line("")
  self.line("///|")
  self.line(
    "pub impl @Win32Runtime.ComInterface for \{wrapper} with com_from_ptr(p) {",
  )
  self.line("  \{wrapper}::from_com(p)")
  self.line("}")
  self.line("")
  self.line("///|")
  self.line("#deprecated(\"use \{wrapper}::iid / \{wrapper}::from_com\")")
  self.line(
    "pub extend \{wrapper} with @Win32Runtime.ComInterface::{com_iid, com_from_ptr}",
  )
  self.line("")
  self.line("///|")
  self.line("pub impl @Win32Runtime.IsComInterface for \{wrapper} with iid() {")
  self.line("  \{wrapper}::iid()")
  self.line("}")
  self.line("")
  self.line("///|")
  self.line(
    "pub impl @Win32Runtime.IsComInterface for \{wrapper} with from_com_ptr(p) {",
  )
  self.line("  \{wrapper}::from_com(p)")
  self.line("}")
  self.line("")
  self.line("///|")
  self.line(
    "pub impl @Win32Runtime.IsComInterface for \{wrapper} with as_com_ptr(self) {",
  )
  self.line("  self.0")
  self.line("}")
  self.line("")
  self.line("///|")
  self.line(
    "/// Cast `x` (`ComPtr`, `ComObject`, or any Win32/WinRT wrapper) to `\{wrapper}`",
  )
  self.line(
    "/// via `QueryInterface`; returns `None` if unsupported (`E_NOINTERFACE`).",
  )
  self.line(
    "pub fn[T : @Win32Runtime.AsComPtr] \{wrapper}::cast(x : T) -> \{wrapper}? {",
  )
  self.line("  try Some(\{wrapper}::query(x.as_com_ptr())) catch {")
  self.line("    _ => None")
  self.line("  }")
  self.line("}")
  self.line("")
  self.line("///|")
  self.line(
    "/// Query this WinRT/COM interface for another typed interface `T : IsComInterface`.",
  )
  self.line(
    "pub fn[T : @Win32Runtime.IsComInterface] \{wrapper}::query_as(self : \{wrapper}) -> T raise @Win32Runtime.Win32Failure {",
  )
  self.line("  self.0.query_interface_as()")
  self.line("}")
  self.line("")
  self.line("///|")
  self.line(
    "/// Try querying this WinRT/COM interface for `T : IsComInterface`; returns `None` if unsupported.",
  )
  self.line(
    "pub fn[T : @Win32Runtime.IsComInterface] \{wrapper}::cast_as(self : \{wrapper}) -> T? {",
  )
  self.line("  try Some(self.0.query_interface_as()) catch {")
  self.line("    _ => None")
  self.line("  }")
  self.line("}")
  self.line("")
  self.line("///|")
  self.line("/// Release the interface pointer.")
  self.line("pub fn \{wrapper}::release(self : \{wrapper}) -> Unit {")
  self.line("  ignore(self.0.release())")
  self.line("}")
  let taken : Map[String, Bool] = Map([])
  let emitted : Map[String, String] = Map([])
  for r in rt_reserved_methods() {
    taken.set(r, true)
  }
  // Overload families (same metadata name, each member's parameters a
  // prefix of the next): one public method with the extra parameters as
  // labelled optional arguments.
  let families = rt_overload_families(td.methods)
  let in_family : Map[Int32, Bool] = Map([])
  for f in families {
    for m in f {
      in_family.set(m.slot, true)
    }
  }
  // Plain methods whose metadata name is unique in this interface use it
  // even when an `[Overload]` name exists (`GetFilesAsyncOverloadDefault...`
  // → `get_files_async`).
  let abi_count : Map[String, Int32] = Map([])
  for m in td.methods {
    if !m.special {
      abi_count.set(m.abi, abi_count.get(m.abi).unwrap_or(0) + 1)
    }
  }
  let done : Map[Int32, Bool] = Map([])
  for m in td.methods {
    if in_family.contains(m.slot) {
      if done.contains(m.slot) {
        continue
      }
      guard families.iter().find_first(f => f.iter().any(x => x.slot == m.slot))
        is Some(fam) else {
        continue
      }
      for x in fam {
        done.set(x.slot, true)
      }
      if self.emit_family(td, wrapper, fam, targs, taken, emitted) {
        continue
      }
      // Not mergeable after all: emit the members one by one.
      for x in fam {
        self.emit_one(td, wrapper, x, targs, taken, emitted)
      }
      continue
    }
    if !m.special &&
      m.name != m.abi &&
      abi_count.get(m.abi) == Some(1) &&
      !taken.contains(winrt_method_name(m.abi, false)) {
      self.emit_one(td, wrapper, { ..m, name: m.abi, }, targs, taken, emitted)
    } else {
      self.emit_one(td, wrapper, m, targs, taken, emitted)
    }
  }
  self.emit_vector_iter(td, wrapper, emitted, taken)
  if !taken.contains("tap") {
    self.line("")
    self.line("///|")
    self.line("pub extend \{wrapper} with @Win32Runtime.AsComPtr::{tap}")
  }
  if self.implement.contains(wrapper) {
    self.emit_implement(td, wrapper, targs, title)
  }
}

///|
/// Decode raw argument slot `a` (a `UInt64`) as a parameter of map `m` for a
/// MoonBit-implemented method; `None` when the type cannot be received by
/// value in an integer register. Interface arguments are borrowed: the
/// expression yields an owned wrapper the generated code releases after the
/// call (bound in `pre`).
fn RtEmitter::impl_arg(
  self : RtEmitter,
  m : RtMap,
  a : String,
  name : String,
  pre : Array[String],
) -> String? {
  ignore(self)
  match m.code {
    "b1" => Some("(\{a} & 0xFFUL) != 0UL")
    "u1" | "i1" => Some("\{a}.to_byte()")
    "i2" => Some("(\{a}.to_int() << 16) >> 16")
    "u2" | "c2" => Some("\{a}.to_uint16()")
    "i4" => Some("\{a}.to_int()")
    "u4" => Some("\{a}.to_uint()")
    "i8" => Some("\{a}.reinterpret_as_int64()")
    "u8" => Some(a)
    "ei4" => Some("\{m.wrap}::from_int(\{a}.to_int())")
    "eu4" => Some("\{m.wrap}::from_bits(\{a}.to_uint())")
    "string" => Some("@Win32Runtime.hstring_arg(\{a})")
    "com" => {
      pre.push("let \{name} = @Win32Runtime.borrow_com(\{a})")
      pre.push("defer ignore(\{name}.release())")
      Some(name)
    }
    "wrap" => {
      pre.push(
        "let \{name} = \{m.wrap}::from_com(@Win32Runtime.borrow_com(\{a}))",
      )
      pre.push("defer \{name}.release()")
      Some(name)
    }
    _ => None
  }
}

///|
/// Statement writing result `v` of map `m` through out pointer `p`; `None`
/// when unsupported. Interface / string results pass ownership to the caller.
fn rt_impl_result(m : RtMap, p : String, v : String) -> String? {
  let w = "@Win32Runtime.write_result_"
  match m.code {
    "b1" => Some("\{w}u8(\{p}, if \{v} { b'\\x01' } else { b'\\x00' })")
    "u1" | "i1" => Some("\{w}u8(\{p}, \{v})")
    "i2" => Some("\{w}u16(\{p}, \{v}.to_uint16())")
    "u2" | "c2" => Some("\{w}u16(\{p}, \{v})")
    "i4" => Some("\{w}u32(\{p}, \{v}.reinterpret_as_uint())")
    "u4" => Some("\{w}u32(\{p}, \{v})")
    "i8" => Some("\{w}u64(\{p}, \{v}.reinterpret_as_uint64())")
    "u8" => Some("\{w}u64(\{p}, \{v})")
    "ei4" => Some("\{w}u32(\{p}, \{v}.to_int().reinterpret_as_uint())")
    "eu4" => Some("\{w}u32(\{p}, \{v}.bits())")
    "string" => Some("\{w}u64(\{p}, @Win32Runtime.hstring_result(\{v}))")
    "com" => Some("\{w}u64(\{p}, @Win32Runtime.com_result(\{v}))")
    "wrap" => Some("\{w}u64(\{p}, @Win32Runtime.com_result(\{v}.as_com()))")
    _ => None
  }
}

///|
/// `[winrt] implement`: a handler struct `<Wrapper>Impl` (one closure per
/// implementable method) and `<Wrapper>::implement` building a
/// `@Win32Runtime.ComObject` whose vtable runs them. Methods taking or
/// returning floats, structs, arrays or extra `out` parameters, or needing
/// more than six argument slots, answer `E_NOTIMPL`.
fn RtEmitter::emit_implement(
  self : RtEmitter,
  td : RtTypeDef,
  wrapper : String,
  targs : Array[RtType],
  class_name : String,
) -> Unit {
  let methods = td.methods.copy()
  methods.sort_by((a, b) => a.slot.compare(b.slot))
  let fields : Array[String] = []
  let bodies : Array[String] = []
  let names : Map[String, Bool] = Map([])
  let mut next_slot = 6
  for m in methods {
    while next_slot < m.slot {
      bodies.push("_ => @Win32Runtime.raise_hresult(@Win32Runtime.E_NOTIMPL)")
      next_slot = next_slot + 1
    }
    next_slot = m.slot + 1
    let pre : Array[String] = []
    let args : Array[String] = []
    let tys : Array[String] = []
    let mut ok = true
    let mut i = 0
    for p in m.params {
      if p.is_out || !p.is_in {
        ok = false
        break
      }
      match self.map_type(rt_subst(p.ty, targs)) {
        Some(mp) =>
          match self.impl_arg(mp, "w_a[\{i}]", "w_p\{i}", pre) {
            Some(e) => {
              args.push(e)
              tys.push(mp.mbt)
            }
            None => ok = false
          }
        None => ok = false
      }
      i = i + 1
    }
    let ret = rt_subst(m.ret, targs)
    let (ret_ty, store) = if ret.k == "void" {
      ("Unit", None)
    } else {
      match self.map_type(ret) {
        Some(mp) if mp.code != "async" =>
          match rt_impl_result(mp, "w_a[\{i}]", "w_r") {
            Some(s) => (mp.mbt, Some(s))
            None => {
              ok = false
              ("Unit", None)
            }
          }
        _ => {
          ok = false
          ("Unit", None)
        }
      }
    }
    if store is Some(_) {
      i = i + 1
    }
    if !ok || i > 6 {
      bodies.push("_ => @Win32Runtime.raise_hresult(@Win32Runtime.E_NOTIMPL)")
      continue
    }
    let mut fname = winrt_method_name(m.name, m.special)
    if names.contains(fname) {
      fname = fname + "_\{m.slot}"
    }
    names.set(fname, true)
    fields.push(
      "  \{fname} : (\{tys.join(", ")}) -> \{ret_ty} raise @Win32Runtime.Win32Failure",
    )
    let call = "(impl_.\{fname})(\{args.join(", ")})"
    let lines : Array[String] = pre.copy()
    match store {
      Some(s) => {
        lines.push("let w_r = \{call}")
        lines.push(s)
      }
      None => lines.push(call)
    }
    let body = lines.join("\n      ")
    let param = if body.contains("w_a[") { "w_a" } else { "_" }
    bodies.push("\{param} => {\n      \{body}\n    }")
  }
  self.line("")
  self.line("///|")
  self.line(
    "/// Closures implementing `\{td.name}` in MoonBit (`\{wrapper}::implement`).",
  )
  self.line(
    "/// Interface arguments are borrowed for the call (`query` / AddRef to keep",
  )
  self.line(
    "/// them); returned interfaces and strings are owned and handed to the caller.",
  )
  self.line("pub(all) struct \{wrapper}Impl {")
  for f in fields {
    self.line(f)
  }
  self.line("}")
  self.line("")
  self.line("///|")
  self.line(
    "/// A MoonBit COM object implementing `\{td.name}` with `impl_` (methods it cannot",
  )
  self.line(
    "/// express answer `E_NOTIMPL`). `\{wrapper}::query(obj.com())` gives a client",
  )
  self.line(
    "/// wrapper; `close()` the object when done (see `@Win32Runtime.ComObject`).",
  )
  self.line(
    "pub fn \{wrapper}::implement(impl_ : \{wrapper}Impl) -> @Win32Runtime.ComObject raise @Win32Runtime.Win32Failure {",
  )
  self.line("  @Win32Runtime.ComObject::new(")
  self.line("    [\{wrapper}::iid()],")
  self.line("    [")
  for b in bodies {
    self.line("    \{b},")
  }
  self.line("    ],")
  self.line("    inspectable=true,")
  self.line("    class_name=\"\{class_name}\",")
  self.line("  )")
  self.line("}")
}

///|
fn rt_take_name(
  taken : Map[String, Bool],
  base : String,
  slot : Int32,
) -> String {
  let mut mname = base
  if taken.contains(mname) {
    mname = base + "_"
  }
  if taken.contains(mname) {
    mname = base + "_\{slot}"
  }
  taken.set(mname, true)
  mname
}

///|
fn RtEmitter::emit_one(
  self : RtEmitter,
  td : RtTypeDef,
  wrapper : String,
  m : RtMethod,
  targs : Array[RtType],
  taken : Map[String, Bool],
  emitted : Map[String, String],
) -> Unit {
  let mname = rt_take_name(taken, winrt_method_name(m.name, m.special), m.slot)
  if m.ret.k != "void" && !m.name.has_prefix("Try") {
    if self.async_result_info(rt_subst(m.ret, targs), false) is Some(_) {
      taken.set(rt_async_op_name(mname), true)
    }
  }
  if self.emit_method(td, wrapper, m, mname, targs) is Some((ret, _)) {
    emitted.set(mname, ret)
  }
}

///|
/// Overload families of `methods`: plain (non-accessor) methods sharing a
/// metadata name, sorted by parameter count, each member's parameter types a
/// strict prefix of the next one's, all parameters `[in]` scalars / strings /
/// interfaces (no arrays or by-ref), same return type.
fn rt_overload_families(methods : Array[RtMethod]) -> Array[Array[RtMethod]] {
  let groups : Map[String, Array[RtMethod]] = Map([])
  let order : Array[String] = []
  for m in methods {
    if m.special {
      continue
    }
    match groups.get(m.abi) {
      Some(g) => g.push(m)
      None => {
        groups.set(m.abi, [m])
        order.push(m.abi)
      }
    }
  }
  let out : Array[Array[RtMethod]] = []
  for name in order {
    guard groups.get(name) is Some(g) && g.length() >= 2 else { continue }
    let fam = g.copy()
    fam.sort_by((a, b) => a.params.length().compare(b.params.length()))
    let mut ok = true
    for i in 1..<fam.length() {
      let a = fam[i - 1]
      let b = fam[i]
      if a.params.length() >= b.params.length() ||
        rt_describe(a.ret) != rt_describe(b.ret) {
        ok = false
        break
      }
      for j, p in a.params {
        if rt_describe(p.ty) != rt_describe(b.params[j].ty) {
          ok = false
          break
        }
      }
    }
    for m in fam {
      for p in m.params {
        match p.ty.k {
          "array" | "byref" | "ptr" | "var" | "unknown" => ok = false
          _ => ()
        }
      }
    }
    if ok {
      out.push(fam)
    }
  }
  out
}

///|
/// Emit overload family `fam` as private per-member methods plus one public
/// dispatcher named after the metadata name; `false` (nothing written) when a
/// member is not projectable.
fn RtEmitter::emit_family(
  self : RtEmitter,
  td : RtTypeDef,
  wrapper : String,
  fam : Array[RtMethod],
  targs : Array[RtType],
  taken : Map[String, Bool],
  emitted : Map[String, String],
) -> Bool {
  let longest = fam[fam.length() - 1]
  let public = winrt_method_name(longest.abi, false)
  if taken.contains(public) {
    return false
  }
  // Dry run into a scratch buffer: every member must be projectable.
  let saved = self.out
  let (nm, ns) = (self.nmethods, self.nskipped)
  self.out = StringBuilder()
  let sigs : Array[(String, Array[String])] = []
  let privs : Array[String] = []
  for m in fam {
    let p = "\{public}_slot\{m.slot}"
    privs.push(p)
    match self.emit_method(td, wrapper, m, p, targs, vis="", iids=false) {
      Some(s) => sigs.push(s)
      None => break
    }
  }
  let body = self.out.to_string()
  self.out = saved
  if sigs.length() != fam.length() {
    self.nmethods = nm
    self.nskipped = ns
    return false
  }
  self.nmethods = nm + 1
  self.out.write_string(body)
  taken.set(public, true)
  let fam_async = if longest.ret.k != "void" {
    self.async_result_info(rt_subst(longest.ret, targs), false)
  } else {
    None
  }
  let public_op = if fam_async is Some(_) {
    let opn = rt_async_op_name(public)
    taken.set(opn, true)
    opn
  } else {
    public
  }
  let all = sigs[sigs.length() - 1].1
  let base_n = sigs[0].1.length()
  let names = all.map(s => {
    match s.split(" : ").next() {
      Some(n) => n.to_owned()
      None => s
    }
  })
  let tys = all.map(s => {
    let parts = s.split(" : ").collect()
    if parts.length() >= 2 {
      parts[1].to_owned()
    } else {
      ""
    }
  })
  let sig_s : Array[String] = []
  for i, n in names {
    sig_s.push(
      if i < base_n {
        "\{n} : \{tys[i]}"
      } else {
        "\{n}? : \{tys[i]}"
      },
    )
  }
  let ret = sigs[0].0
  self.line("")
  self.line("///|")
  self.line(
    "/// `\{td.name}::\{longest.abi}` overloads: " +
    fam
    .map(m => "`\{m.name}` (slot \{m.slot}, \{m.params.length()} params)")
    .join(", ") +
    ".",
  )
  self.line(
    "/// Optional arguments select the overload; giving only some of one overload's",
  )
  self.line("/// extra arguments raises `E_INVALIDARG`.")
  self.out.write_string(
    doc_line(winrt_member_summary(td.ns, td.name, longest.abi)),
  )
  self.out.write_string(winrt_member_link(td.full_name(), longest.abi))
  let params_s = if sig_s.is_empty() { "" } else { ", " + sig_s.join(", ") }
  self.line(
    "pub fn \{wrapper}::\{public_op}(self : \{wrapper}\{params_s}) -> \{ret} raise @Win32Runtime.Win32Failure {",
  )
  let extras = names[base_n:].to_owned()
  if extras.length() == 1 {
    let e = extras[0]
    let base_args = names[:base_n].to_owned()
    self.line("  match \{e} {")
    self.line(
      "    Some(\{e}) => self.\{privs[1]}(\{[..base_args, e].join(", ")})",
    )
    self.line("    None => self.\{privs[0]}(\{base_args.join(", ")})")
    self.line("  }")
  } else {
    self.line("  match (\{extras.join(", ")}) {")
    for k, s in sigs {
      let n_k = s.1.length() - base_n
      let pats = extras.mapi((j, e) => {
        if j < n_k {
          "Some(\{e})"
        } else {
          "None"
        }
      })
      self.line(
        "    (\{pats.join(", ")}) => self.\{privs[k]}(\{names[:base_n + n_k].to_owned().join(", ")})",
      )
    }
    if fam.length() < 1 << extras.length() {
      self.line(
        "    _ => @Win32Runtime.raise_hresult(-2147024809) // E_INVALIDARG",
      )
    }
    self.line("  }")
  }
  self.line("}")
  match fam_async {
    Some((async_ty, progress_ty)) => {
      let call_args : Array[String] = []
      for i, n in names {
        call_args.push(if i < base_n { n } else { "\{n}?" })
      }
      self.emit_async_wrapper(
        td,
        wrapper,
        public,
        public_op,
        longest.abi,
        sig_s,
        call_args,
        async_ty,
        progress_ty,
      )
    }
    None => ()
  }
  // IID helpers under the public name (the result type is shared).
  if self.async_map(rt_subst(longest.ret, targs), false) is Some(_) ||
    rt_subst(longest.ret, targs).k == "ginst" {
    self.emit_result_iids(wrapper, public, rt_subst(longest.ret, targs))
  }
  emitted.set(public, ret)
  true
}

///|
/// `IVector<T>` / `IVectorView<T>` instances: `to_array()` + `iter()` over
/// `Size()` / `GetAt(i)`, so callers can write `for x in v.iter() { ... }`.
fn RtEmitter::emit_vector_iter(
  self : RtEmitter,
  td : RtTypeDef,
  wrapper : String,
  emitted : Map[String, String],
  taken : Map[String, Bool],
) -> Unit {
  guard td.name == "IVector`1" || td.name == "IVectorView`1" else { return }
  guard emitted.get("size") is Some("UInt") &&
    emitted.get("get_at") is Some(elem) &&
    !taken.contains("to_array") &&
    !taken.contains("iter") else {
    return
  }
  self.line("")
  self.line("///|")
  self.line(
    "/// Snapshot every element (`Size()` then `GetAt(0..Size)`) into an `Array`.",
  )
  self.line(
    "pub fn \{wrapper}::to_array(self : \{wrapper}) -> Array[\{elem}] raise @Win32Runtime.Win32Failure {",
  )
  self.line("  let w_n = self.size().reinterpret_as_int()")
  self.line("  let w_items : Array[\{elem}] = Array(capacity=w_n)")
  self.line("  for w_i in 0..<w_n {")
  self.line("    w_items.push(self.get_at(w_i.reinterpret_as_uint()))")
  self.line("  }")
  self.line("  w_items")
  self.line("}")
  self.line("")
  self.line("///|")
  self.line(
    "/// Iterate over a snapshot of the elements (`for x in v.iter() { ... }`).",
  )
  self.line(
    "pub fn \{wrapper}::iter(self : \{wrapper}) -> Iter[\{elem}] raise @Win32Runtime.Win32Failure {",
  )
  self.line("  self.to_array().iter()")
  self.line("}")
}

///|
fn RtEmitter::emit_interface(self : RtEmitter, td : RtTypeDef) -> Unit {
  let wrapper = match self.ifaces.get(td.full_name()) {
    Some(w) => w
    None => return
  }
  self.emit_wrapper(
    td,
    wrapper,
    td.full_name(),
    "\u{60}\{td.full_name()}\u{60} {\{td.guid}}",
    rt_guid_lit(td.guid),
    [],
    "",
  )
}

///|
fn RtEmitter::emit_instance(self : RtEmitter, inst : RtInst) -> Unit {
  let argsigs = inst.args.map(a => a.sig)
  let lit = rt_argsigs_lit(argsigs)
  let iid = "@Win32Runtime.winrt_parameterized_iid(\{rt_guid_lit(inst.def.guid)}, \{lit})"
  let handler = if inst.def.handler_guid.is_empty() {
    ""
  } else {
    "@Win32Runtime.winrt_parameterized_iid(\{rt_guid_lit(inst.def.handler_guid)}, \{lit})"
  }
  self.emit_wrapper(
    inst.def,
    inst.wrapper,
    inst.display,
    "\u{60}\{inst.display}\u{60} (\u{60}\{inst.sig}\u{60})",
    iid,
    inst.args,
    handler,
  )
}

///|
fn RtEmitter::emit_enum(self : RtEmitter, td : RtTypeDef) -> Unit {
  let prefix = winrt_screaming(td.name)
  let ty = if td.u == "u4" { "UInt" } else { "Int" }
  self.line("")
  self.line("// `\{td.full_name()}` (\{td.u})")
  for v in td.values {
    let (name, value) = v
    let lit = if td.u == "u4" { "\{value}U" } else { value.to_string() }
    self.line("")
    self.line("///|")
    self.line("/// `\{td.full_name()}::\{name}` = `\{lit}`.")
    self.out.write_string(
      doc_line(winrt_summary("F:\{td.full_name()}.\{name}")),
    )
    self.line("pub const \{prefix}_\{winrt_screaming(name)} : \{ty} = \{lit}")
  }
  match self.enums.get(td.full_name()) {
    Some((mbt, "u4")) => self.emit_flags_type(td, mbt)
    Some((mbt, _)) => self.emit_enum_type(td, mbt)
    None => ()
  }
}

///|
/// Constructor name for enum member `name` (upper-case first letter).
fn rt_variant(name : String) -> String {
  if name.is_empty() {
    return "V"
  }
  let c = name[0:1].to_owned()
  if c.to_upper() == c {
    name
  } else {
    c.to_upper() + name[1:].to_owned()
  }
}

///|
/// `Int32` WinRT enum → MoonBit `enum` with one constructor per member plus
/// `Unrecognized(Int)` for values this projection does not know.
fn RtEmitter::emit_enum_type(
  self : RtEmitter,
  td : RtTypeDef,
  mbt : String,
) -> Unit {
  let names = td.values.map(v => rt_variant(v.0))
  let mut other = "Unrecognized"
  while names.contains(other) {
    other = other + "Value"
  }
  self.line("")
  self.line("///|")
  self.line(
    "/// `\{td.full_name()}` (WinRT enum, Int32). `\{other}(v)` carries values",
  )
  self.line(
    "/// newer than this projection; `to_int` / `from_int` give the ABI value",
  )
  self.line("/// (the `\{prefix_of(td)}_*` constants stay for `Int` interop).")
  self.out.write_string(doc_line(winrt_summary("T:\{td.full_name()}")))
  self.since_doc(td.full_name())
  self.line(
    "/// Docs: <https://learn.microsoft.com/uwp/api/\{td.full_name().to_lower()}>",
  )
  self.line("#derive(Eq, Hash, Debug)")
  self.line("pub(all) enum \{mbt} {")
  for n in names {
    self.line("  \{n}")
  }
  self.line("  \{other}(Int)")
  self.line("}")
  for
    tr in [
      "Eq::{equal, not_equal}", "Hash::{hash_combine, hash}", "@debug.Debug::{to_repr}",
    ] {
    self.line("")
    self.line("///|")
    self.line("pub extend \{mbt} with \{tr}")
  }
  self.line("")
  self.line("///|")
  self.line("/// The ABI value.")
  self.line("pub fn \{mbt}::to_int(self : \{mbt}) -> Int {")
  self.line("  match self {")
  for i, v in td.values {
    self.line("    \{names[i]} => \{v.1}")
  }
  self.line("    \{other}(v) => v")
  self.line("  }")
  self.line("}")
  self.line("")
  self.line("///|")
  self.line("/// From the ABI value (unknown values → `\{other}(v)`).")
  self.line("pub fn \{mbt}::from_int(v : Int) -> \{mbt} {")
  self.line("  match v {")
  let seen : Map[Int64, Bool] = Map([])
  for i, v in td.values {
    if !seen.contains(v.1) {
      seen.set(v.1, true)
      self.line("    \{v.1} => \{names[i]}")
    }
  }
  self.line("    _ => \{other}(v)")
  self.line("  }")
  self.line("}")
  self.line("")
  self.line("///|")
  self.line("/// The WinRT member name (`\"\{other}(v)\"` for unknown values).")
  self.line("pub fn \{mbt}::name(self : \{mbt}) -> String {")
  self.line("  match self {")
  for i, v in td.values {
    self.line("    \{names[i]} => \"\{v.0}\"")
  }
  self.line("    \{other}(v) => \"\{other}(\\{v})\"")
  self.line("  }")
  self.line("}")
  self.line("")
  self.line("///|")
  self.line("pub impl Show for \{mbt} with output(self, logger) {")
  self.line("  logger.write_string(self.name())")
  self.line("}")
  self.line("")
  self.line("///|")
  self.line("pub extend \{mbt} with Show::{output, to_string}")
}

///|
fn prefix_of(td : RtTypeDef) -> String {
  winrt_screaming(td.name)
}

///|
/// `UInt32` (`[Flags]`) WinRT enum → MoonBit newtype over the bits with one
/// constructor function per member, `|` / `&`, `contains` and a `Show` that
/// lists the member names.
fn RtEmitter::emit_flags_type(
  self : RtEmitter,
  td : RtTypeDef,
  mbt : String,
) -> Unit {
  let reserved = [
    "bits", "from_bits", "contains", "is_empty", "without", "lor", "land", "lxor",
    "output", "to_string", "hash", "hash_combine", "equal", "not_equal", "to_repr",
  ]
  let fns : Array[String] = []
  for v in td.values {
    let mut f = rt_ident(winrt_snake(v.0))
    while reserved.contains(f) || fns.contains(f) {
      f = f + "_"
    }
    fns.push(f)
  }
  self.line("")
  self.line("///|")
  self.line(
    "/// `\{td.full_name()}` (WinRT `[Flags]` enum, UInt32): the raw bits, combined",
  )
  self.line(
    "/// with `|` (e.g. `\{mbt}::\{fns[fns.length() - 1]}() | ...`); the",
  )
  self.line("/// `\{prefix_of(td)}_*` constants stay for `UInt` interop.")
  self.out.write_string(doc_line(winrt_summary("T:\{td.full_name()}")))
  self.since_doc(td.full_name())
  self.line(
    "/// Docs: <https://learn.microsoft.com/uwp/api/\{td.full_name().to_lower()}>",
  )
  self.line("#derive(Eq, Hash, Debug)")
  self.line("pub(all) struct \{mbt}(UInt)")
  for
    tr in [
      "Eq::{equal, not_equal}", "Hash::{hash_combine, hash}", "@debug.Debug::{to_repr}",
    ] {
    self.line("")
    self.line("///|")
    self.line("pub extend \{mbt} with \{tr}")
  }
  for i, v in td.values {
    self.line("")
    self.line("///|")
    self.line("/// `\{v.0}` (`\{v.1}`).")
    self.line("pub fn \{mbt}::\{fns[i]}() -> \{mbt} {")
    self.line("  \{mbt}(\{v.1}U)")
    self.line("}")
  }
  self.line("")
  self.line("///|")
  self.line("/// The raw bits (ABI value).")
  self.line("pub fn \{mbt}::bits(self : \{mbt}) -> UInt {")
  self.line("  self.0")
  self.line("}")
  self.line("")
  self.line("///|")
  self.line("/// From raw bits (unknown bits are kept).")
  self.line("pub fn \{mbt}::from_bits(bits : UInt) -> \{mbt} {")
  self.line("  \{mbt}(bits)")
  self.line("}")
  self.line("")
  self.line("///|")
  self.line("/// Every bit of `other` is set in `self`.")
  self.line("pub fn \{mbt}::contains(self : \{mbt}, other : \{mbt}) -> Bool {")
  self.line("  (self.0 & other.0) == other.0")
  self.line("}")
  self.line("")
  self.line("///|")
  self.line("/// No bit set.")
  self.line("pub fn \{mbt}::is_empty(self : \{mbt}) -> Bool {")
  self.line("  self.0 == 0U")
  self.line("}")
  self.line("")
  self.line("///|")
  self.line("pub impl BitOr for \{mbt} with lor(a, b) {")
  self.line("  \{mbt}(a.0 | b.0)")
  self.line("}")
  self.line("")
  self.line("///|")
  self.line("pub extend \{mbt} with BitOr::{lor}")
  self.line("")
  self.line("///|")
  self.line("pub impl BitAnd for \{mbt} with land(a, b) {")
  self.line("  \{mbt}(a.0 & b.0)")
  self.line("}")
  self.line("")
  self.line("///|")
  self.line("pub extend \{mbt} with BitAnd::{land}")
  self.line("")
  self.line("///|")
  self.line("pub impl BitXOr for \{mbt} with lxor(a, b) {")
  self.line("  \{mbt}(a.0 ^ b.0)")
  self.line("}")
  self.line("")
  self.line("///|")
  self.line("pub extend \{mbt} with BitXOr::{lxor}")
  self.line("")
  self.line("///|")
  self.line("/// Clear every bit set in `other` from `self` (`self & ~other`).")
  self.line("pub fn \{mbt}::without(self : \{mbt}, other : \{mbt}) -> \{mbt} {")
  self.line("  \{mbt}(self.0 & (other.0 ^ 0xFFFFFFFFU))")
  self.line("}")
  // Show: "ReadOnly | Archive", zero member name for 0, leftover bits as hex.
  let zero = td.values.filter(v => v.1 == 0L)
  self.line("")
  self.line("///|")
  self.line("/// Member names joined with ` | ` (unknown bits as `0x...`).")
  self.line("pub impl Show for \{mbt} with output(self, logger) {")
  if zero.length() > 0 {
    self.line("  if self.0 == 0U {")
    self.line("    logger.write_string(\"\{zero[0].0}\")")
    self.line("    return")
    self.line("  }")
  } else {
    self.line("  if self.0 == 0U {")
    self.line("    logger.write_string(\"0\")")
    self.line("    return")
    self.line("  }")
  }
  self.line("  let mut rest = self.0")
  self.line("  let mut first = true")
  for v in td.values {
    if v.1 != 0L {
      self.line(
        "  if (self.0 & \{v.1}U) == \{v.1}U && (rest & \{v.1}U) != 0U {",
      )
      self.line("    if !first {")
      self.line("      logger.write_string(\" | \")")
      self.line("    }")
      self.line("    logger.write_string(\"\{v.0}\")")
      self.line("    first = false")
      self.line("    rest = rest & (\{v.1}U ^ 0xFFFFFFFFU)")
      self.line("  }")
    }
  }
  self.line("  if rest != 0U {")
  self.line("    if !first {")
  self.line("      logger.write_string(\" | \")")
  self.line("    }")
  self.line("    logger.write_string(\"0x\" + rest.to_string(radix=16))")
  self.line("  }")
  self.line("}")
  self.line("")
  self.line("///|")
  self.line("pub extend \{mbt} with Show::{output, to_string}")
}

///|
fn RtEmitter::emit_struct(self : RtEmitter, s : RtStruct) -> Unit {
  self.line("")
  self.line("///|")
  self.line(
    "/// `\{s.full}` (WinRT struct; \{s.size} bytes, align \{s.align}).",
  )
  self.out.write_string(doc_line(winrt_summary("T:\{s.full}")))
  self.line(
    "/// Docs: <https://learn.microsoft.com/uwp/api/\{s.full.to_lower()}>",
  )
  // Debug for assert_eq / debug(); Hash only when every field is hashable
  // (core has no `Hash for Float`).
  let hashable = s.fields
    .iter()
    .all(f => f.1.code != "f4" && f.1.code != "struct")
  self.line(
    if hashable {
      "#derive(Eq, Hash, Debug)"
    } else {
      "#derive(Eq, Debug)"
    },
  )
  self.line("pub(all) struct \{s.mbt} {")
  for f in s.fields {
    self.line("  \{f.0} : \{f.1.mbt}")
  }
  self.line("}")
  self.line("")
  self.line("///|")
  self.line("pub extend \{s.mbt} with Eq::{equal, not_equal}")
  if hashable {
    self.line("")
    self.line("///|")
    self.line("pub extend \{s.mbt} with Hash::{hash_combine, hash}")
  }
  self.line("")
  self.line("///|")
  self.line("pub extend \{s.mbt} with @debug.Debug::{to_repr}")
  if s.used_read {
    self.line("")
    self.line("///|")
    self.line("fn winrt_read_\{s.snake}(b : Bytes, off : Int) -> \{s.mbt} {")
    let parts = s.fields.map(f => {
      "\{f.0}: \{self.read_expr(f.1, "b", rt_off("off", f.2))}"
    })
    self.line("  \{s.mbt}::{ \{parts.join(", ")} }")
    self.line("}")
  }
  if s.used_read_fixed {
    self.line("")
    self.line("///|")
    self.line(
      "fn winrt_read_\{s.snake}_fixed(b : FixedArray[Byte], off : Int) -> \{s.mbt} {",
    )
    let parts = s.fields.map(f => {
      "\{f.0}: \{self.read_expr(f.1, "b", rt_off("off", f.2), fixed=true)}"
    })
    self.line("  \{s.mbt}::{ \{parts.join(", ")} }")
    self.line("}")
  }
  if s.used_write {
    self.line("")
    self.line("///|")
    self.line(
      "fn winrt_write_\{s.snake}(buf : FixedArray[Byte], off : Int, v : \{s.mbt}) -> Unit {",
    )
    for f in s.fields {
      self.line(
        "  " + self.write_stmt(f.1, "buf", rt_off("off", f.2), "v.\{f.0}"),
      )
    }
    self.line("}")
  }
}

///|
fn RtEmitter::emit_class(self : RtEmitter, td : RtTypeDef) -> Unit {
  let snake = winrt_snake(td.name)
  let screaming = winrt_screaming(td.name)
  let cls_const = "\{screaming}_CLASS"
  self.line("")
  self.line(
    "// ---------------------------------------------------------------------------",
  )
  self.line("// runtime class \{td.full_name()}")
  self.line(
    "// ---------------------------------------------------------------------------",
  )
  self.line("")
  self.line("///|")
  self.line("/// Runtime class name of `\{td.full_name()}`.")
  self.out.write_string(doc_line(winrt_summary("T:\{td.full_name()}")))
  self.since_doc(td.full_name())
  self.line(
    "/// Docs: <https://learn.microsoft.com/uwp/api/\{td.full_name().to_lower()}>",
  )
  self.line("pub const \{cls_const} : String = \"\{td.full_name()}\"")
  if !td.sig.is_empty() && !td.sig.contains("?") {
    self.line("")
    self.line("///|")
    self.line(
      "/// WinRT signature of `\{td.name}` (for parameterized IIDs, e.g.",
    )
    self.line("/// `IAsyncOperation<\{td.name}>`).")
    self.line("pub const \{screaming}_SIG : String = \"\{td.sig}\"")
  }
  let default_wrap = self.ifaces.get(td.default_iface)
  if !td.default_guid.is_empty() {
    self.use_guid = true
    self.line("")
    self.line("///|")
    self.line("/// IID of the default interface `\{td.default_iface}`.")
    self.line("pub fn \{snake}_default_iid() -> @Win32Runtime.Guid {")
    self.line("  \{rt_guid_lit(td.default_guid)}")
    self.line("}")
  }
  for f in td.activatable {
    if f.is_empty() {
      self.line("")
      self.line("///|")
      self.line(
        "/// `RoActivateInstance(\"\{td.full_name()}\")` → default interface.",
      )
      match default_wrap {
        Some(w) => {
          self.line(
            "pub fn \{snake}_new() -> \{w} raise @Win32Runtime.Win32Failure {",
          )
          self.out.write_string(self.contract_guard(td.full_name(), "  "))
          self.line("  let obj = @Roapi.ro_activate_instance(\{cls_const})")
          self.line("  defer ignore(obj.release())")
          self.line("  \{w}::query(obj)")
          self.line("}")
          if self.contract_cond(td.full_name()) is Some(cond) {
            self.line("")
            self.line("///|")
            self.line(
              "/// Whether `\{td.name}` is available on the running Windows.",
            )
            self.line("pub fn \{snake}_new_available() -> Bool {")
            self.line("  \{cond}")
            self.line("}")
          }
        }
        None => {
          self.line(
            "pub fn \{snake}_new() -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {",
          )
          self.out.write_string(self.contract_guard(td.full_name(), "  "))
          self.line("  @Roapi.ro_activate_instance(\{cls_const})")
          self.line("}")
          if self.contract_cond(td.full_name()) is Some(cond) {
            self.line("")
            self.line("///|")
            self.line(
              "/// Whether `\{td.name}` is available on the running Windows.",
            )
            self.line("pub fn \{snake}_new_available() -> Bool {")
            self.line("  \{cond}")
            self.line("}")
          }
        }
      }
    } else {
      self.emit_factory(td, cls_const, f, "activation factory")
    }
  }
  for s in td.statics {
    self.emit_factory(td, cls_const, s, "statics")
  }
}

///|
fn RtEmitter::emit_factory(
  self : RtEmitter,
  td : RtTypeDef,
  cls_const : String,
  iface : String,
  what : String,
) -> Unit {
  let acc = winrt_class_accessor(td.name, iface)
  self.line("")
  self.line("///|")
  match self.ifaces.get(iface) {
    Some(w) => {
      self.line(
        "/// `\{td.name}` \{what} (`\{rt_short(iface)}`, via RoGetActivationFactory).",
      )
      self.since_doc(iface)
      self.line("pub fn \{acc}() -> \{w} raise @Win32Runtime.Win32Failure {")
      self.out.write_string(self.contract_guard(td.full_name(), "  "))
      self.out.write_string(self.contract_guard(iface, "  "))
      self.line(
        "  \{w}::from_com(@Roapi.ro_get_activation_factory(\{cls_const}, \{w}::iid()))",
      )
      self.line("}")
      let conds : Array[String] = []
      if self.contract_cond(td.full_name()) is Some(c1) {
        conds.push(c1)
      }
      if self.contract_cond(iface) is Some(c2) && !conds.contains(c2) {
        conds.push(c2)
      }
      if !conds.is_empty() {
        self.line("")
        self.line("///|")
        self.line("/// Whether `\{acc}` is available on the running Windows.")
        self.line("pub fn \{acc}_available() -> Bool {")
        self.line("  \{conds.join(" && ")}")
        self.line("}")
      }
    }
    None => self.line("// \{acc}: `\{iface}` not projected in this package")
  }
}

///|
fn rt_sorted_types(types : Array[RtTypeDef], kind : String) -> Array[RtTypeDef] {
  let out = types.filter(t => t.kind == kind)
  out.sort_by((a, b) => a.full_name().compare(b.full_name()))
  out
}

///|
/// Emit `winrt.generated.mbt` for `unit`. `source` is the winmd path shown in
/// the header; `generics` are the configured instantiations (`[winrt] generics`).
pub fn emit_winrt_mbt(
  unit : RtUnit,
  pkg : String,
  ns : String,
  source : String,
  generics~ : Array[String] = [],
  externals~ : Map[String, String] = Map([]),
  implement~ : Array[String] = [],
  min_build~ : Int32 = 0,
) -> String {
  let contracts : Map[String, (String, Int32)] = Map([])
  for t in unit.types {
    if !t.contract.is_empty() {
      contracts.set(t.full_name(), (t.contract, t.contract_ver >> 16))
    }
  }
  let ifaces : Map[String, String] = Map([])
  let type_names : Map[String, Bool] = Map([])
  let defs : Map[String, RtTypeDef] = Map([])
  let enums : Map[String, (String, String)] = Map([])
  for t in unit.types {
    if t.kind == "interface" && !t.generic && !t.guid.is_empty() {
      ifaces.set(t.full_name(), t.name)
      type_names.set(t.name, true)
    }
    if t.kind == "enum" && !t.values.is_empty() && !type_names.contains(t.name) {
      enums.set(t.full_name(), (t.name, if t.u == "u4" { "u4" } else { "i4" }))
      type_names.set(t.name, true)
    }
    if t.kind == "interface" && t.generic {
      defs.set(t.full_name(), t)
    }
  }
  // Resolve configured instantiations (type args: builtins, refs, nested).
  fn resolve(sp : RtGenSpec) -> RtType? {
    if sp.args.is_empty() {
      match rt_builtin(sp.name) {
        Some(t) => Some(t)
        None => unit.refs.get(sp.name)
      }
    } else {
      guard defs.get(sp.name) is Some(d) else { return None }
      let args : Array[RtType] = []
      for a in sp.args {
        guard resolve(a) is Some(t) else { return None }
        args.push(t)
      }
      let argsigs = args.map(a => a.sig)
      Some({
        ..rt_unknown(),
        k: "ginst",
        n: d.full_name(),
        guid: d.guid,
        handler_guid: d.handler_guid,
        args,
        argsigs,
        sig: rt_pinterface_sig(d.guid, argsigs),
      })
    }
  }
  let insts : Array[RtInst] = []
  let ginsts : Map[String, String] = Map([])
  let bad : Array[String] = []
  for g in generics {
    guard parse_winrt_generic(g) is Some(sp) &&
      defs.get(sp.name) is Some(d) &&
      resolve(sp) is Some(t) &&
      !t.sig.contains("?") else {
      bad.push(g)
      continue
    }
    let wrapper = winrt_generic_wrapper_name(sp)
    if ginsts.contains(t.sig) || type_names.contains(wrapper) {
      continue
    }
    ginsts.set(t.sig, wrapper)
    type_names.set(wrapper, true)
    insts.push({ display: g, wrapper, def: d, args: t.args, sig: t.sig, })
  }
  let body : RtEmitter = {
    ifaces,
    ginsts,
    structs: Map([]),
    enums,
    type_names,
    externals,
    implement: Map(implement.map(n => (n, true))),
    contracts,
    min_build,
    out: StringBuilder(),
    use_guid: false,
    use_out: false,
    use_adopt: false,
    use_adopt_opt: false,
    use_take_string: false,
    use_guid_at: false,
    use_guid_at_fixed: false,
    use_put_guid: false,
    use_recv: false,
    use_recv_bytes: false,
    nmethods: 0,
    nskipped: 0,
  }
  for g in bad {
    body.line("")
    body.line(
      "// generic instantiation \{g}: unresolved (check [winrt] generics)",
    )
  }
  for t in rt_sorted_types(unit.types, "enum") {
    body.emit_enum(t)
  }
  for t in rt_sorted_types(unit.types, "interface") {
    if t.generic {
      body.line("")
      body.line(
        "// generic \{t.full_name()} {\{t.guid}}: unconfigured instances are returned as ComPtr;",
      )
      body.line(
        "// IID = @Win32Runtime.winrt_parameterized_iid(generic IID, [arg sigs]).",
      )
      continue
    }
    body.emit_interface(t)
  }
  for inst in insts {
    body.emit_instance(inst)
  }
  for t in rt_sorted_types(unit.types, "class") {
    body.emit_class(t)
  }
  let structs : Array[RtStruct] = []
  for _, s in body.structs {
    structs.push(s)
  }
  structs.sort_by((a, b) => a.mbt.compare(b.mbt))
  if structs.length() > 0 {
    body.line("")
    body.line(
      "// ---------------------------------------------------------------------------",
    )
    body.line("// structs")
    body.line(
      "// ---------------------------------------------------------------------------",
    )
  }
  for s in structs {
    body.emit_struct(s)
  }
  let head = StringBuilder()
  head.write_string(
    "// Generated by Win32Tools (WinRT projection). Do not edit.\n",
  )
  head.write_string("// winrt namespace=\{ns} group=\{pkg}\n")
  head.write_string("// source=\{source}\n")
  head.write_string(
    "// methods=\{body.nmethods} skipped=\{body.nskipped} (see \"skipped\" comments)\n",
  )
  head.write_string("\n///|\n")
  head.write_string("pub const WINRT_NAMESPACE : String = \"\{ns}\"\n")
  if body.use_guid {
    head.write_string(
      "\n///|\nfn winrt_guid(d1 : UInt, d2 : UInt16, d3 : UInt16, d4 : UInt64) -> @Win32Runtime.Guid {\n  let b = fn(s : Int) { (d4 >> s).to_byte() }\n  @Win32Runtime.Guid::new(d1, d2, d3, b(56), b(48), b(40), b(32), b(24), b(16), b(8), b(0))\n}\n",
    )
  }
  if body.use_out {
    head.write_string(
      "\n///|\nfn winrt_out_u64(buf : FixedArray[Byte]) -> UInt64 {\n  @Win32Runtime.read_u64_le_fixed(buf, 0)\n}\n",
    )
  }
  if body.use_adopt {
    head.write_string(
      "\n///|\n/// Adopt a returned interface pointer; a null result raises E_POINTER.\nfn winrt_adopt(\n  raw : UInt64,\n) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {\n  match @Win32Runtime.ComPtr::from_raw(raw) {\n    Some(p) => p\n    None => @Win32Runtime.raise_hresult(0x80004003)\n  }\n}\n",
    )
  }
  if body.use_adopt_opt {
    head.write_string(
      "\n///|\n/// Adopt a returned interface pointer that may legitimately be null\n/// (`[propget]` results and `[out]` params).\nfn winrt_adopt_opt(raw : UInt64) -> @Win32Runtime.ComPtr? {\n  @Win32Runtime.ComPtr::from_raw(raw)\n}\n",
    )
  }
  if body.use_take_string {
    head.write_string(
      "\n///|\n/// Decode and delete a returned HSTRING (0 = empty string).\nfn winrt_take_string(raw : UInt64) -> String {\n  let h = @Win32Runtime.HString::from_raw(raw)\n  defer h.delete()\n  h.to_string()\n}\n",
    )
  }
  if body.use_guid_at {
    head.write_string(
      "\n///|\n/// Decode a 16-byte GUID at `off` (received-array element).\nfn winrt_guid_at(b : Bytes, off : Int) -> @Win32Runtime.Guid {\n  @Win32Runtime.Guid::{\n    data1: @Win32Runtime.read_u32_le(b, off),\n    data2: @Win32Runtime.read_u16_le(b, off + 4),\n    data3: @Win32Runtime.read_u16_le(b, off + 6),\n    data4: Bytes::makei(8, i => b[off + 8 + i]),\n  }\n}\n",
    )
  }
  if body.use_guid_at_fixed {
    head.write_string(
      "\n///|\n/// Decode a 16-byte GUID at `off` of a scratch buffer (no `Bytes` copy).\nfn winrt_guid_at_fixed(b : FixedArray[Byte], off : Int) -> @Win32Runtime.Guid {\n  match @Win32Runtime.Guid::from_fixed(b, off) {\n    Some(v) => v\n    None => abort(\"WinRT: short GUID buffer\")\n  }\n}\n",
    )
  }
  if body.use_put_guid {
    head.write_string(
      "\n///|\n/// Encode a GUID (16 bytes) at `off`.\nfn winrt_put_guid(buf : FixedArray[Byte], off : Int, g : @Win32Runtime.Guid) -> Unit {\n  let b = g.to_bytes()\n  for i = 0; i < 16; i = i + 1 {\n    buf[off + i] = b[i]\n  }\n}\n",
    )
  }
  if body.use_recv || body.use_recv_bytes {
    head.write_string(
      "\n///|\n/// `CoTaskMemFree` (receive-array buffers; ole32.lib via link.json).\n#cfg(platform=\"windows\")\nextern \"C\" fn winrt_co_task_mem_free(p : UInt64) -> Unit = \"CoTaskMemFree\"\n\n///|\n#cfg(not(platform=\"windows\"))\nfn winrt_co_task_mem_free(p : UInt64) -> Unit {\n  ignore(p)\n}\n",
    )
  }
  if body.use_recv {
    head.write_string(
      "\n///|\n/// Take a receive-array (`UInt32* length, T** data`): decode every element\n/// (adopting HSTRINGs / interface pointers), then `CoTaskMemFree` the buffer.\nfn[T] winrt_recv_array(\n  n_buf : FixedArray[Byte],\n  p_buf : FixedArray[Byte],\n  size : Int,\n  elem : (Bytes, Int) -> T,\n) -> Array[T] {\n  let n = @Win32Runtime.read_u32_le_fixed(n_buf, 0).reinterpret_as_int()\n  let p = winrt_out_u64(p_buf)\n  let raw = @Win32Runtime.ptr_read_bytes(p, n * size)\n  winrt_co_task_mem_free(p)\n  Array::makei(n, i => elem(raw, i * size))\n}\n",
    )
  }
  if body.use_recv_bytes {
    head.write_string(
      "\n///|\n/// Take a UInt8 receive-array as `Bytes` (buffer `CoTaskMemFree`d).\nfn winrt_recv_bytes(n_buf : FixedArray[Byte], p_buf : FixedArray[Byte]) -> Bytes {\n  let n = @Win32Runtime.read_u32_le_fixed(n_buf, 0).reinterpret_as_int()\n  let p = winrt_out_u64(p_buf)\n  let raw = @Win32Runtime.ptr_read_bytes(p, n)\n  winrt_co_task_mem_free(p)\n  raw\n}\n",
    )
  }
  head.to_string() + body.out.to_string()
}

///|
/// `generated/<Pkg>/link.json` for a WinRT package (activation goes through
/// `opraying/win32/Roapi`, which carries runtimeobject.lib).
pub fn emit_winrt_link_json(pkg_name : String) -> String {
  "{\n  \"package\": \"\{pkg_name}\",\n  \"dlls\": [],\n  \"msvc_libs\": [\"runtimeobject.lib\", \"ole32.lib\"]\n}\n"
}
