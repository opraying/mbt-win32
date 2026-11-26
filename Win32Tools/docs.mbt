///|
/// API documentation summaries (ALIGNMENT §6.1), from the sorted TSV tables
/// `scripts/fetch-api-docs.sh` writes (`win32-build.sh generate` fetches the
/// Win32 one; `fetch-winrt-winmd.sh` the WinRT one). Lookups happen only once
/// `enable_docs()` ran (the `generate` command), so unit tests and emit
/// helpers stay independent of `_cache/`.
pub const WIN32_DOCS_PATH : String = "_cache/win32-docs.tsv"

///|
pub const WINRT_DOCS_PATH : String = "_cache/winrt-docs.tsv"

///|
let docs_enabled : Ref[Bool] = { val: false, }

///|
/// Turn docs lookups on (main, `generate`).
pub fn enable_docs() -> Unit {
  docs_enabled.val = true
}

///|
/// Whether docs lookups are on.
pub fn docs_on() -> Bool {
  docs_enabled.val
}

///|
/// Fingerprint of a docs table for emit stamps (`""` when absent).
pub fn docs_fingerprint(path : String) -> String {
  win32_file_fingerprint(path)
}

///|
/// Whether a docs table exists (cheap `stat`; the table itself is only read
/// on the first lookup, so stamp-skipped generate runs never load it).
pub fn docs_table_present(path : String) -> Bool {
  win32_file_exists(path) != 0
}

///|
/// (summary, learn.microsoft.com link) of a Win32 API / struct / COM
/// interface (`IFoo`) / COM method (`IFoo.Method`); empty strings when unknown.
pub fn win32_doc(name : String) -> (String, String) {
  if !docs_enabled.val || name.is_empty() {
    return ("", "")
  }
  let rest = win32_docs_lookup(WIN32_DOCS_PATH, name)
  match rest.split_once("\t") {
    Some((s, l)) => (s.to_owned(), l.to_owned())
    None => (rest, "")
  }
}

///|
/// Win32 summary only (`""` when unknown).
pub fn win32_summary(name : String) -> String {
  win32_doc(name).0
}

///|
/// WinRT summary for an XML-doc key (`T:Ns.Type`, `M:Ns.Type.Method`,
/// `P:…`, `E:…`, `F:…`); `""` when unknown.
pub fn winrt_summary(key : String) -> String {
  if !docs_enabled.val {
    return ""
  }
  win32_docs_lookup(WINRT_DOCS_PATH, key)
}

///|
/// The runtime class an interface is most likely exclusive to:
/// `IStorageFileStatics2` → `StorageFile`, `IJsonValue` → `JsonValue`.
pub fn winrt_class_of_iface(name : String) -> String {
  guard name.has_prefix("I") && name.length() > 1 else { return name }
  let mut s = name.clamped_view(start=1).to_owned()
  let mut changed = true
  while changed {
    changed = false
    while s.length() > 1 {
      let last = s.get_char(s.length() - 1).unwrap_or('a')
      if last >= '0' && last <= '9' {
        s = s.clamped_view(end=s.length() - 1).to_owned()
        changed = true
      } else {
        break
      }
    }
    for suffix in ["Statics", "Factory", "Overrides", "Protected"] {
      if s.has_suffix(suffix) && s.length() > suffix.length() {
        s = s.clamped_view(end=s.length() - suffix.length()).to_owned()
        changed = true
      }
    }
  }
  s
}

///|
/// Summary of WinRT member `mname` (metadata ABI name: `CopyAsync`,
/// `get_Path`, `add_Changed`) of interface `ns.iface`: the interface's own
/// entry, then the runtime class it belongs to (`winrt_class_of_iface`).
pub fn winrt_member_summary(
  ns : String,
  iface : String,
  mname : String,
) -> String {
  if !docs_enabled.val {
    return ""
  }
  let (kind, name) = if mname.has_prefix("get_") || mname.has_prefix("put_") {
    ("P", mname.clamped_view(start=4).to_owned())
  } else if mname.has_prefix("add_") {
    ("E", mname.clamped_view(start=4).to_owned())
  } else if mname.has_prefix("remove_") {
    ("E", mname.clamped_view(start=7).to_owned())
  } else {
    ("M", mname)
  }
  for owner in [iface, winrt_class_of_iface(iface)] {
    let s = winrt_summary("\{kind}:\{ns}.\{owner}.\{name}")
    if !s.is_empty() {
      return s
    }
  }
  ""
}

///|
/// Summary of a WinRT type (interfaces fall back to their runtime class).
pub fn winrt_type_summary(ns : String, name : String) -> String {
  let s = winrt_summary("T:\{ns}.\{name}")
  if !s.is_empty() || !name.has_prefix("I") {
    return s
  }
  winrt_summary("T:\{ns}.\{winrt_class_of_iface(name)}")
}

///|
/// `/// <summary>\n` or `""`.
pub fn doc_line(summary : String) -> String {
  if summary.is_empty() {
    ""
  } else {
    "/// \{summary}\n"
  }
}

///|
/// learn.microsoft.com page of WinRT member `mname` of `full`
/// (`Windows.Storage.IStorageFile` + `CopyAsync` →
/// `…/uwp/api/windows.storage.istoragefile.copyasync`; generic arity
/// `\u{60}1` → `-1`; property / event accessors drop their prefix).
pub fn winrt_member_link(full : String, mname : String) -> String {
  let name = if mname.has_prefix("get_") ||
    mname.has_prefix("put_") ||
    mname.has_prefix("add_") {
    mname.clamped_view(start=4).to_owned()
  } else if mname.has_prefix("remove_") {
    mname.clamped_view(start=7).to_owned()
  } else {
    mname
  }
  let ty = full.to_lower().replace_all(old="\u{60}", new="-")
  "/// Docs: <https://learn.microsoft.com/uwp/api/\{ty}.\{name.to_lower()}>\n"
}
