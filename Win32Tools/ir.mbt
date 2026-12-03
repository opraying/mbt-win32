///|
/// Intermediate representation for one Win32 API (sys layer).
pub struct TypeIr {
  kind : String // void|u4|u8|i4|ptr|valuetype|...
  name : String // for valuetype
  inner : TypeIr? // for ptr
}

///|
pub struct ParamIr {
  name : String
  ty : TypeIr
  /// winmd Param flags: In=0x1, Out=0x2, Optional=0x10 (ECMA ParamAttributes),
  /// plus `PARAM_FLAG_RESERVED` for `[Reserved]` params and `PARAM_FLAG_ARRAY`
  /// for `[NativeArrayInfo]` / `[MemorySize]` buffers. 0 when unknown (RDL).
  flags : Int32
}

///|
pub const PARAM_FLAG_OUT : Int32 = 0x2

///|
pub const PARAM_FLAG_OPTIONAL : Int32 = 0x10

///|
pub const PARAM_FLAG_RESERVED : Int32 = 0x10000

///|
/// `[NativeArrayInfo]` / `[MemorySize]`: the pointer is a caller-sized buffer.
pub const PARAM_FLAG_ARRAY : Int32 = 0x20000

///|
/// `[RAIIFree("CloseHandle")]` (on Param or resolved `HANDLE` TypeDef).
pub const PARAM_FLAG_RAII_CLOSE_HANDLE : Int32 = 0x40000

///|
/// `[DoNotRelease]` or a non-`CloseHandle` `[RAIIFree]`.
pub const PARAM_FLAG_DO_NOT_RELEASE : Int32 = 0x80000

///|
/// `[ComOutPtr]` (`Windows.Win32.Foundation.Metadata.ComOutPtrAttribute`):
/// `[Out] void**` parameter receives a COM `IUnknown*` (+1 reference).
pub const PARAM_FLAG_COM_OUT_PTR : Int32 = 0x100000

///|
/// `[Optional]` or `[Reserved]` (NULL must be passable).
pub fn ParamIr::nullable(self : ParamIr) -> Bool {
  (self.flags & (PARAM_FLAG_OPTIONAL | PARAM_FLAG_RESERVED)) != 0
}

///|
/// Sanitize a Win32/RDL parameter name into a MoonBit identifier.
/// Empty input stays empty (emit falls back to `arg{i}`).
fn camel_to_snake(s : String) -> String {
  let chars = s.to_array()
  let mut out = ""
  let mut i = 0
  let n = chars.length()
  while i < n {
    let ch = chars[i]
    let is_upper = ch >= 'A' && ch <= 'Z'
    if is_upper && i > 0 {
      let prev = chars[i - 1]
      let prev_lower = prev >= 'a' && prev <= 'z'
      let next_lower = i + 1 < n && chars[i + 1] >= 'a' && chars[i + 1] <= 'z'
      let prev_upper = prev >= 'A' && prev <= 'Z'
      // lpSystemInfo → lp_system_info; CreateEvent → create_event
      if prev_lower || (prev_upper && next_lower) {
        out = out + "_"
      }
    }
    out = out + String::from_array([ch]).to_lower()
    i = i + 1
  }
  out
}

///|
/// Win32/RDL parameter name → MoonBit identifier (must start lowercase).
/// Empty input stays empty (emit falls back to `arg{i}`).
pub fn sanitize_param_name(raw : String) -> String {
  let s = raw.trim()
  if s.is_empty() {
    return ""
  }
  let chars = s.to_array()
  let mut cleaned = ""
  let mut i = 0
  while i < chars.length() {
    let ch = chars[i]
    let ok = (ch >= 'a' && ch <= 'z') ||
      (ch >= 'A' && ch <= 'Z') ||
      (ch >= '0' && ch <= '9') ||
      ch == '_'
    if ok {
      cleaned = cleaned + String::from_array([ch])
    } else {
      cleaned = cleaned + "_"
    }
    i = i + 1
  }
  if cleaned.is_empty() {
    return ""
  }
  let mut out = camel_to_snake(cleaned)
  // collapse repeat underscores
  out = out.trim_start(chars="_").to_owned()
  if out.is_empty() {
    return ""
  }
  let first = out.to_array()[0]
  if first >= '0' && first <= '9' {
    out = "p_" + out
  }
  if is_mbt_keyword(out) {
    out = out + "_"
  }
  out
}

///|
fn is_mbt_keyword(s : String) -> Bool {
  match s {
    "as"
    | "else"
    | "fn"
    | "if"
    | "let"
    | "match"
    | "mut"
    | "type"
    | "while"
    | "loop"
    | "break"
    | "continue"
    | "return"
    | "raise"
    | "noraise"
    | "try"
    | "catch"
    | "throw"
    | "defer"
    | "priv"
    | "pub"
    | "enum"
    | "struct"
    | "trait"
    | "impl"
    | "for"
    | "in"
    | "is"
    | "and"
    | "or"
    | "not"
    | "async"
    | "test"
    | "guard"
    | "derive"
    | "typealias"
    | "extern"
    | "fnalias"
    | "with"
    | "using"
    | "declare"
    | "suberror"
    | "const"
    | "letrec"
    | "import"
    | "package"
    | "module"
    | "readonly"
    | "where"
    | "lexmatch"
    | "ref"
    | "super"
    | "local"
    | "yield"
    | "await"
    | "move"
    | "dyn"
    | "macro"
    | "use"
    | "static"
    | "virtual"
    | "override"
    | "final"
    | "abstract"
    | "sealed"
    | "namespace"
    | "export"
    | "do"
    | "typeof"
    | "void"
    | "var"
    | "true"
    | "false"
    | "self"
    | "_"
    | "Unit"
    | "Bytes" => true
    _ => false
  }
}

///|
/// Prefer `ParamIr.name`; empty → `arg{i}`.
pub fn param_arg_name(p : ParamIr, i : Int32) -> String {
  // Re-sanitize in case older WIR/cache stored unsanitized Win32 names.
  let n = sanitize_param_name(p.name)
  if n.is_empty() {
    "arg\{i}"
  } else {
    n
  }
}

///|
pub fn make_param(name : String, ty : TypeIr, flags~ : Int32 = 0) -> ParamIr {
  { name: sanitize_param_name(name), ty, flags, }
}

///|
pub fn ty_named(kind : String, name : String) -> TypeIr {
  { kind, name, inner: None, }
}

///|
pub struct MethodIr {
  name : String
  dll : String
  ret : TypeIr
  ret_flags : Int32
  params : Array[ParamIr]
}

///|
/// Integer constant or enum value extracted from winmd Field/Constant tables.
/// `ty` is `"i32"`, `"u32"`, `"i64"`, or `"u64"`.
/// `value` is the exact decimal integer string (preserves full 64-bit precision).
pub struct ConstIr {
  name : String
  ty : String
  value : String
}

///|
/// Extracted x64 byte offset of a field in a Win32 struct.
pub struct FieldOffsetIr {
  struct_name : String
  field_name : String
  offset : Int32
}

///|
/// Static GUID / CLSID / FOLDERID / MF_* field extracted from `[Guid(...)]`.
pub struct GuidConstIr {
  name : String
  guid : GuidIr
}

///|
/// Static `PROPERTYKEY` / `DEVPROPKEY` extracted from `[Constant("{...}, pid")]`.
pub struct PropertyKeyIr {
  name : String
  guid : GuidIr
  pid : UInt32
}

///|
/// Full field metadata for a Win32 struct (used for fixed-array constants and
/// typed struct codecs).
pub struct StructFieldIr {
  struct_name : String
  field_name : String
  offset : Int32
  size : Int32
  ty : TypeIr
  array_len : Int32
  elem_size : Int32
}

///|
/// Bitfield metadata extracted from `[NativeBitfield(name, offset, length)]`.
pub struct BitfieldIr {
  struct_name : String
  field_name : String
  byte_offset : Int32
  bit_offset : Int32
  bit_length : Int32
}

///|
/// 128-bit COM interface GUID extracted from `[Guid(...)]` in winmd.
pub struct GuidIr {
  data1 : UInt32
  data2 : UInt16
  data3 : UInt16
  data4 : Array[Byte]
}

///|
/// One method in a COM interface's vtable (including inherited base methods).
pub struct ComMethodIr {
  slot : Int32
  name : String
  ret : TypeIr
  params : Array[ParamIr]
}

///|
/// COM interface extracted from winmd TypeDef + `[Guid]` + `InterfaceImpl` chain.
pub struct InterfaceIr {
  name : String
  ns : String
  guid : GuidIr?
  base : String
  methods : Array[ComMethodIr]
}

///|
pub struct UnitIr {
  schema : String
  source : String
  methods : Array[MethodIr]
  struct_sizes : Map[String, Int32]
  constants : Array[ConstIr]
  struct_offsets : Array[FieldOffsetIr]
  interfaces : Array[InterfaceIr]
  doc_urls : Map[String, String]
  /// APIs whose ImplMap has `SupportsLastError` (`[DllImport(SetLastError=true)]`):
  /// on failure they set the thread's last error (WIR8 trailing section).
  last_error : Map[String, Bool]
  /// `[SupportedOSPlatform("windows10.0.N")]` of methods and requested COM
  /// interfaces (WIR10 trailing section): API name → platform string.
  min_os : Map[String, String]
  guids : Array[GuidConstIr]
  property_keys : Array[PropertyKeyIr]
  struct_fields : Array[StructFieldIr]
  bitfields : Array[BitfieldIr]
}

///|
/// Whether `api` reports failures through `GetLastError`.
pub fn UnitIr::sets_last_error(self : UnitIr, api : String) -> Bool {
  self.last_error.contains(api)
}

///|
pub fn ty_void() -> TypeIr {
  { kind: "void", name: "", inner: None, }
}

///|
pub fn ty_simple(kind : String) -> TypeIr {
  { kind, name: "", inner: None, }
}

///|
pub fn ty_valuetype(name : String) -> TypeIr {
  { kind: "valuetype", name, inner: None, }
}

///|
pub fn ty_class(name : String) -> TypeIr {
  { kind: "class", name, inner: None, }
}

///|
pub fn ty_ptr(inner : TypeIr) -> TypeIr {
  { kind: "ptr", name: "", inner: Some(inner), }
}
