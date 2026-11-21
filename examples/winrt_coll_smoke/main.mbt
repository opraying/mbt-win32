///|
/// WinRT collections + events smoke test.
///
/// On Windows 11 x64 + MSVC:
/// - RoInitialize(MTA)
/// - StringMap (IMap<HSTRING, HSTRING>): Insert / replace / Lookup (hit and
///   E_BOUNDS miss) / Size / HasKey / IIterable<IKeyValuePair>
///   iteration / GetView / Remove / Clear
/// - QueryOptions.FileTypeFilter (IVector<HSTRING>): Append / InsertAt /
///   SetAt / IndexOf / GetAt / GetMany / ReplaceAll / RemoveAt /
///   RemoveAtEnd / Clear, IVectorView via GetView, IIterable<HSTRING> /
///   IIterator<HSTRING> walk (incl. GetMany)
/// - PropertySet (IMap<HSTRING, IInspectable>) with PropertyValue-boxed
///   Int32 / String / Double values; IObservableMap.MapChanged through a
///   native delegate dispatching into MoonBit: exact (change, key) sequence,
///   then remove_MapChanged and no further events
/// - live COM / HSTRING / delegates / handler slots / handles all 0
///
/// On other hosts: checks the computed pinterface IIDs and constants only.

///|
fn check_iids() -> Unit {
  let s = @Win32Runtime.WINRT_SIG_STRING
  let o = @Win32Runtime.WINRT_SIG_OBJECT
  let checks : Array[(String, @Win32Runtime.Guid, String)] = [
    (
      "IMap<String,String>",
      @WinRT.iid_imap(s, s),
      "f6d1f700-49c2-52ae-8154-826f9908773c",
    ),
    (
      "IMap<String,Object>",
      @WinRT.iid_imap(s, o),
      "1b0d3570-0877-5ec2-8a2c-3b9539506aca",
    ),
    (
      "IVector<String>",
      @WinRT.iid_ivector(s),
      "98b9acc1-4b56-532e-ac73-03d5291cca90",
    ),
    (
      "IIterable<String>",
      @WinRT.iid_iiterable(s),
      "e2fcc7c1-3bfc-5a0b-b2b0-72e769d1cb7e",
    ),
    (
      "MapChangedEventHandler<String,Object>",
      @WinRT.iid_map_changed_event_handler(s, o),
      "24f981e5-ddca-538d-aada-a59906084cf1",
    ),
  ]
  for c in checks {
    let got = c.1.to_string()
    if got != c.2 {
      abort("\{c.0} IID mismatch: \{got}")
    }
  }
}

///|
fn check_no_leaks(stage : String) -> Unit {
  let com = @Win32Runtime.live_com_ptrs()
  let hstr = @Win32Runtime.live_hstrings()
  let delegates = @WinRT.live_event_delegates()
  let slots = @WinRT.live_event_handlers()
  let handles = @Win32Runtime.live_handles()
  if com != 0L || hstr != 0 || delegates != 0L || slots != 0 || handles != 0L {
    abort(
      "\{stage}: leak live_com=\{com} live_hstr=\{hstr} live_delegates=\{delegates} live_slots=\{slots} live_handles=\{handles}",
    )
  }
}

///|
fn expect(cond : Bool, what : String) -> Unit {
  if !cond {
    abort("check failed: " + what)
  }
}

///|
#cfg(platform="windows")
fn string_map_roundtrip() -> String raise @Win32Runtime.Win32Failure {
  let m = @WinRT.StringMap::new()
  defer m.release()
  expect(!m.insert("zeta", "last"), "insert zeta new")
  expect(!m.insert("alpha", "first"), "insert alpha new")
  expect(!m.insert("mid", "日本🚀"), "insert mid new")
  expect(m.insert("alpha", "FIRST"), "insert alpha replaced")
  expect(m.size() == 3U, "size 3")
  expect(m.lookup("alpha") == Some("FIRST"), "lookup alpha")
  expect(m.lookup("mid") == Some("日本🚀"), "lookup mid (non-BMP)")
  expect(m.lookup("missing") is None, "lookup missing -> None")
  expect(m.has_key("zeta") && !m.has_key("nope"), "has_key")
  let keys = m.keys()
  keys.sort()
  let want_keys = ["alpha", "mid", "zeta"]
  want_keys.sort()
  expect(keys == want_keys, "keys in order: " + keys.join(","))
  let entries = m.entries()
  expect(entries.length() == 3 && entries.contains(("zeta", "last")), "entries")
  // Wave 5: idiomatic iteration (snapshot Iter / Iter2).
  let mut iter2_n = 0
  for k, v in m.iter2() {
    expect(m.lookup(k) == Some(v), "iter2 entry \{k}")
    iter2_n += 1
  }
  expect(iter2_n == 3 && m.iter().count() == 3, "StringMap iter/iter2")
  let v = m.view()
  let vsize = v.size()
  let vmid = v.lookup("mid")
  let ventries = v.entries()
  v.release()
  expect(
    vsize == 3U && vmid == Some("日本🚀") && ventries.length() == 3,
    "view",
  )
  expect(m.remove("zeta") && !m.remove("zeta"), "remove")
  m.clear()
  expect(m.size() == 0U && m.keys().length() == 0, "clear")
  "string_map_keys=\{keys.length()}"
}

///|
#cfg(platform="windows")
fn string_vector_roundtrip() -> String raise @Win32Runtime.Win32Failure {
  let vec = @WinRT.StringVector::new_file_type_filter()
  defer vec.release()
  expect(vec.size() == 0U, "fresh filter empty")
  vec.append_all([".txt", ".png", ".jpg"])
  vec.insert_at(0U, ".md")
  vec.set_at(2U, ".gif")
  expect(vec.to_array() == [".md", ".txt", ".gif", ".jpg"], "vector contents")
  expect(
    vec.iter().collect() == [".md", ".txt", ".gif", ".jpg"],
    "StringVector::iter",
  )
  // Generated IVector<HSTRING> wrapper: to_array()/iter() via Size + GetAt.
  let gen_vec = @Windows_Foundation_Collections.IVector_String::query(vec.com())
  let gen_items = gen_vec.iter().map(s => s.to_upper()).collect()
  gen_vec.release()
  expect(gen_items == [".MD", ".TXT", ".GIF", ".JPG"], "generated IVector iter")
  expect(vec.get_at(3U) == ".jpg", "get_at")
  expect(vec.index_of(".gif") == Some(2U), "index_of hit")
  expect(vec.index_of(".exe") is None, "index_of miss")
  // IIterable<HSTRING> / IIterator<HSTRING>
  let iterated = @WinRT.string_iterable_to_array(vec.com())
  expect(iterated == [".md", ".txt", ".gif", ".jpg"], "iterable walk")
  let it = @WinRT.StringIterator::first(vec.com())
  let first = it.next()
  let rest = it.get_many(10U)
  let after = it.next()
  it.release()
  expect(first == Some(".md"), "iterator next")
  expect(
    rest == [".txt", ".gif", ".jpg"],
    "iterator get_many: " + rest.join(","),
  )
  expect(after is None, "iterator exhausted")
  // IVectorView<HSTRING>
  let view = @WinRT.StringVector::view(vec)
  let vsize = view.size()
  let varr = view.to_array()
  let vidx = view.index_of(".txt")
  let viter = @WinRT.string_iterable_to_array(view.com())
  view.release()
  expect(vsize == 4U && varr == iterated && viter == iterated, "view")
  expect(vidx == Some(1U), "view index_of")
  vec.replace_all([".a", ".b", ".c"])
  vec.remove_at(1U)
  vec.remove_at_end()
  expect(vec.to_array() == [".a"], "replace_all/remove_at/remove_at_end")
  let oob = try {
    ignore(vec.get_at(5U))
    0
  } catch {
    HResultError(hr) => hr
    _ => 1
  }
  expect(oob == @WinRT.E_BOUNDS, "get_at out of range -> E_BOUNDS")
  vec.clear()
  expect(vec.size() == 0U, "clear")
  "vector_items=\{iterated.length()}"
}

///|
#cfg(platform="windows")
fn property_set_events() -> String raise @Win32Runtime.Win32Failure {
  let ps = @WinRT.PropertySet::new()
  defer ps.release()
  let events : Array[@WinRT.MapChangedEvent] = []
  let reg = ps.add_map_changed(ev => events.push(ev))
  expect(@WinRT.live_event_delegates() == 1L, "one native delegate")
  expect(!ps.insert_int32("answer", 42), "insert answer")
  expect(!ps.insert_string("name", "mbt-win32 ✓"), "insert name")
  expect(!ps.insert_double("pi", 3.25), "insert pi")
  expect(ps.insert_int32("answer", 43), "replace answer")
  expect(ps.remove("name"), "remove name")
  expect(!ps.remove("name"), "remove name again")
  expect(ps.lookup_int32("answer") == Some(43), "lookup answer")
  expect(ps.lookup_double("pi") == Some(3.25), "lookup pi")
  expect(ps.lookup_string("name") is None, "lookup removed")
  // Boxed value inspection + type mismatch raises.
  let boxed = ps.lookup("answer").unwrap()
  let ty = @WinRT.property_value_type(boxed)
  ignore(boxed.release())
  expect(ty == @WinRT.PROPERTY_TYPE_INT32, "PropertyType Int32")
  ignore(ps.insert_string("label", "x"))
  let mismatch = try {
    ignore(ps.lookup_int32("label"))
    0
  } catch {
    HResultError(hr) => hr
    _ => 1
  }
  expect(mismatch < 0, "GetInt32 on a string raises")
  let keys = ps.keys()
  keys.sort()
  let want_keys = ["answer", "label", "pi"]
  want_keys.sort()
  expect(keys == want_keys, "keys " + keys.join(","))
  let view = ps.view()
  let vsize = view.size()
  let vhas = view.has_key("pi")
  let view_entries = view.entries()
  view.release()
  expect(vsize == 3U && vhas && view_entries.length() == 3, "inspectable view")
  let mut boxed_n = 0
  for k, v in ps.iter2() {
    match v {
      Some(obj) => {
        if k == "answer" {
          expect(@WinRT.property_value_get_int32(obj) == 43, "iter2 answer")
        }
        ignore(obj.release())
        boxed_n += 1
      }
      None => abort("PropertySet::iter2: null value for \{k}")
    }
  }
  expect(boxed_n == 3, "PropertySet::iter2")
  for e in view_entries {
    if e.1 is Some(obj) {
      ignore(obj.release())
    }
  }
  let expected : Array[(@WinRT.CollectionChange, String)] = [
    (ItemInserted, "answer"),
    (ItemInserted, "name"),
    (ItemInserted, "pi"),
    (ItemChanged, "answer"),
    (ItemRemoved, "name"),
    (ItemInserted, "label"),
  ]
  let got = events.map(e => (e.change, e.key))
  if got != expected {
    abort(
      "MapChanged sequence mismatch: " +
      events.map(e => e.change.name() + ":" + e.key).join(","),
    )
  }
  let fired = events.length()
  reg.remove()
  reg.remove() // idempotent
  expect(@WinRT.live_event_handlers() == 0, "handler slot freed")
  ignore(ps.insert_int32("late", 1))
  ps.clear()
  expect(events.length() == fired, "no events after remove_MapChanged")
  "map_changed=\{fired} (\{events.map(e => e.change.name() + ":" + e.key).join(",")})"
}

///|
#cfg(platform="windows")
fn run_smoke() -> Unit {
  check_iids()
  @Roapi.ro_init_mta() catch {
    e => abort("ro_init_mta failed: \{e}")
  }
  let m = string_map_roundtrip() catch { e => abort("StringMap failed: \{e}") }
  let v = string_vector_roundtrip() catch {
    e => abort("IVector<HSTRING> failed: \{e}")
  }
  let p = property_set_events() catch {
    e => abort("PropertySet/MapChanged failed: \{e}")
  }
  check_no_leaks("after WinRT collections")
  @Roapi.ro_uninit()
  println(
    "winrt_coll_smoke ok: \{m} \{v} \{p} live_com=0 live_hstr=0 live_delegates=0 live_slots=0 live_handles=0",
  )
}

///|
#cfg(not(platform="windows"))
fn run_smoke() -> Unit {
  check_iids()
  expect(
    @WinRT.STRING_MAP_CLASS == "Windows.Foundation.Collections.StringMap" &&
    @WinRT.PROPERTY_SET_CLASS == "Windows.Foundation.Collections.PropertySet" &&
    @WinRT.PROPERTY_VALUE_CLASS == "Windows.Foundation.PropertyValue" &&
    @WinRT.QUERY_OPTIONS_CLASS == "Windows.Storage.Search.QueryOptions",
    "class names",
  )
  expect(@WinRT.CollectionChange::from_int(3) == Some(ItemChanged), "enum")
  expect(@Roapi.RO_INIT_MULTITHREADED == 1, "RO_INIT_MULTITHREADED")
  check_no_leaks("host")
  println(
    "winrt_coll_smoke: run on Windows (MSVC + vcvars64); pinterface IIDs ok",
  )
}

///|
fn main {
  run_smoke()
}
