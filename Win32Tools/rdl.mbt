///|
/// Minimal parser for windows-rs `metadata/win32/*.rdl` extern decls.

///|
fn map_rdl_type(raw : String) -> TypeIr {
  let t = raw.trim().to_owned()
  if t == "()" || t == "void" {
    return ty_void()
  }
  if t.has_prefix("*mut ") {
    return ty_ptr(map_rdl_type(t[5:].to_owned()))
  }
  if t.has_prefix("*const ") {
    return ty_ptr(map_rdl_type(t[7:].to_owned()))
  }
  match t {
    "DWORD" | "UINT" | "ULONG" | "u32" => ty_simple("u4")
    "DWORD64" | "ULONGLONG" | "u64" | "usize" | "ULONG_PTR" | "UINT_PTR" =>
      ty_simple("u8")
    "BOOL" => ty_valuetype("BOOL")
    "HRESULT" => ty_simple("i4")
    "f64" => ty_simple("r8")
    "HANDLE" | "HMODULE" | "HINSTANCE" | "HWND" | "HGLOBAL" | "HLOCAL" |
    "FARPROC" | "PROC" => ty_simple("usize")
    "LPSYSTEM_INFO" | "PSYSTEM_INFO" => ty_ptr(ty_valuetype("SYSTEM_INFO"))
    "LPSYSTEMTIME" | "PSYSTEMTIME" => ty_ptr(ty_valuetype("SYSTEMTIME"))
    "LPFILETIME" | "PFILETIME" => ty_ptr(ty_valuetype("FILETIME"))
    "PULONGLONG" | "PDWORD64" => ty_ptr(ty_simple("u8"))
    "PDWORD" | "LPDWORD" => ty_ptr(ty_simple("u4"))
    "PBOOL" => ty_ptr(ty_valuetype("BOOL"))
    "LPCWSTR" | "LPWSTR" | "PCWSTR" | "PWSTR" => ty_ptr(ty_simple("u2"))
    "LPCSTR" | "LPSTR" | "PCSTR" | "PSTR" => ty_ptr(ty_simple("u1"))
    "PVOID" | "LPVOID" => ty_ptr(ty_simple("void"))
    _ => {
      if t.has_prefix("LP") || t.has_prefix("P") {
        ty_ptr(ty_simple("u1"))
      } else {
        ty_valuetype(t)
      }
    }
  }
}

///|
fn extract_library(attrs : String) -> String {
  match attrs.split_once("library(\"") {
    None => ""
    Some((_, rest)) =>
      match rest.split_once("\"") {
        None => ""
        Some((dll, _)) => dll.to_owned()
      }
  }
}

///|
fn parse_params(param_src : String) -> Array[ParamIr] {
  let out : Array[ParamIr] = []
  let s = param_src.trim().to_owned()
  if s.is_empty() {
    return out
  }
  let chars = s.to_array()
  let mut depth = 0
  let mut start = 0
  let n = chars.length()
  let mut i = 0
  while i <= n {
    let at_end = i == n
    let ch = if at_end { ',' } else { chars[i] }
    if !at_end && (ch == '[' || ch == '(') {
      depth = depth + 1
    } else if !at_end && (ch == ']' || ch == ')') {
      depth = depth - 1
    } else if (at_end || ch == ',') && depth == 0 {
      let piece = String::from_array(chars[start:i]).trim().to_owned()
      if !piece.is_empty() {
        let mut ty_part = piece
        while ty_part.has_prefix("#[") {
          match ty_part.split_once("]") {
            None => break
            Some((_, rest)) => ty_part = rest.trim().to_owned()
          }
        }
        match ty_part.split_once(":") {
          None => out.push(make_param("", map_rdl_type(ty_part)))
          Some((pname, ty)) =>
            out.push(make_param(pname.to_owned(), map_rdl_type(ty.to_owned())))
        }
      }
      start = i + 1
    }
    i = i + 1
  }
  out
}

///|
pub fn parse_rdl(text : String, source : String, allow : Array[String],
    sizes : Map[String, Int]) -> UnitIr {
  let allow_set : Map[String, Bool] = Map([])
  for a in allow {
    allow_set.set(a, true)
  }
  let methods : Array[MethodIr] = []
  let mut pending_attrs = ""
  let mut i = 0
  let arr : Array[String] = []
  for line in text.split("\n") {
    arr.push(line.to_owned())
  }
  while i < arr.length() {
    let line = arr[i].trim().to_owned()
    if line.has_prefix("#[") {
      pending_attrs = pending_attrs + line
      i = i + 1
      continue
    }
    if line.has_prefix("extern fn ") {
      let rest = line[10:].to_owned()
      let dll = extract_library(pending_attrs)
      pending_attrs = ""
      let mut name = ""
      let mut params_s = ""
      let mut ret_s = "void"
      match rest.split_once("(") {
        None => ()
        Some((nm, after)) => {
          name = nm.trim().to_owned()
          let mut body = after.to_owned()
          let mut depth = 1
          let mut j = 0
          let mut closed = false
          while !closed {
            let chars = body.to_array()
            while j < chars.length() {
              let c = chars[j]
              if c == '(' {
                depth = depth + 1
              } else if c == ')' {
                depth = depth - 1
                if depth == 0 {
                  params_s = String::from_array(chars[0:j])
                  let tail = String::from_array(chars[j + 1 :]).trim().to_owned()
                  if tail.has_prefix("->") {
                    ret_s = tail[2:]
                      .replace(old=";", new="")
                      .trim()
                      .to_owned()
                  }
                  closed = true
                  break
                }
              }
              j = j + 1
            }
            if closed {
              break
            }
            i = i + 1
            if i >= arr.length() {
              break
            }
            body = body + " " + arr[i].trim().to_owned()
            // continue scanning from current j into newly appended text —
            // rebuild: reset j to previous length boundary approximately
          }
        }
      }
      let take = allow.length() == 0 || allow_set.contains(name)
      if take && !name.is_empty() {
        methods.push(
          {
            name: name,
            dll: dll,
            ret: map_rdl_type(ret_s),
            ret_flags: 0,
            params: parse_params(params_s),
          },
        )
      }
    } else {
      pending_attrs = ""
    }
    i = i + 1
  }
  {
    schema: "mbtwin-ir5",
    source: source,
    methods: methods,
    struct_sizes: copy_struct_sizes(sizes),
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
}