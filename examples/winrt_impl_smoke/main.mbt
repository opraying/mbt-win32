///|
/// WinRT interfaces implemented in MoonBit (`[winrt] implement`,
/// `@Win32Runtime.ComObject`) plus the wave-8 namespaces.
///
/// Everywhere (the objects are plain COM, no WinRT activation needed):
/// - `IStringable::implement` / `IClosable::implement` called through the
///   generated client wrappers; `@WinRT.string_iterable` read back with
///   `string_iterable_to_array` (MoonBit iterators handed out by `First`)
/// - `QueryInterface` for an unrelated IID fails, a closed object answers
///   `RO_E_CLOSED`, live object / handler / GIL-source counters return to 0
///
/// On Windows 11 x64 + MSVC, additionally:
/// - Windows consumes MoonBit objects: Calendar(languages) iterates a MoonBit
///   `IIterable<String>` (`Calendar.Languages` echoes it back); a
///   PropertySet stores a MoonBit `IStringable` and hands the same object back
/// - Windows.Networking.Connectivity: host names, internet profile + typed
///   connectivity level / cost type
/// - Windows.System.MemoryManager usage + typed level (packaged processes;
///   unpackaged ones get 0xD0000225, reported as `memory=unpackaged`)
/// - Windows.UI.Notifications toast template content as a cross-namespace
///   `@Windows_Data_Xml_Dom.IXmlDocument`
/// - live COM / HSTRING / COM object counters all 0

///|
fn check_no_leaks(stage : String) -> Unit {
  let com = @Win32Runtime.live_com_ptrs()
  let hstr = @Win32Runtime.live_hstrings()
  let objs = @Win32Runtime.live_com_objects()
  let handlers = @Win32Runtime.live_com_object_handlers()
  let gil = @Win32Runtime.gil_sources()
  if com != 0L || hstr != 0 || objs != 0L || handlers != 0 || gil != 0L {
    abort(
      "\{stage}: leak live_com=\{com} live_hstr=\{hstr} com_objects=\{objs} handlers=\{handlers} gil_sources=\{gil}",
    )
  }
}

///|
/// MoonBit-implemented interfaces through the generated client wrappers.
fn implement_check() -> String raise @Win32Runtime.Win32Failure {
  let closes : Ref[Int] = { val: 0 }
  let s = @Windows_Foundation.IStringable::implement({
    to_string: () => "MoonBit object #\{closes.val}",
  })
  let c = @Windows_Foundation.IClosable::implement({
    close: () => closes.val += 1,
  })
  let sw = @Windows_Foundation.IStringable::query(s.com())
  let cw = @Windows_Foundation.IClosable::query(c.com())
  cw.close()
  cw.close()
  let text = sw.to_string()
  if text != "MoonBit object #2" {
    abort("IStringable mismatch: \{text}")
  }
  // An unrelated interface is refused.
  let refused = try {
    @Windows_Foundation.IClosable::query(s.com()).release()
    false
  } catch {
    @Win32Runtime.HResultError(0x80004002) => true
    _ => false
  }
  if !refused {
    abort("QueryInterface(IClosable) on an IStringable object succeeded")
  }
  // After close() the object refuses calls without entering MoonBit.
  s.close()
  let closed = try {
    ignore(sw.to_string())
    false
  } catch {
    @Win32Runtime.HResultError(0x80000013) => true
    _ => false
  }
  if !closed {
    abort("closed object still answered")
  }
  sw.release()
  cw.release()
  c.close()
  let langs = ["fr-FR", "de-DE", "ja-JP"]
  let it = @WinRT.string_iterable(langs)
  let back = @WinRT.string_iterable_to_array(it.com())
  it.close()
  if back != langs {
    abort("string_iterable round trip: \{back.join(",")}")
  }
  "stringable=\{text} closes=\{closes.val} iterable=\{back.length()}"
}

///|
/// Windows consuming MoonBit objects.
#cfg(platform="windows")
fn consume_check() -> String raise @Win32Runtime.Win32Failure {
  let langs = ["fr-FR", "de-DE"]
  let it = @WinRT.string_iterable(langs)
  defer it.close()
  let f = @Windows_Globalization.calendar_factory()
  defer f.release()
  let cal = f.create_calendar_default_calendar_and_clock(it.com())
  defer cal.release()
  let echoed = match cal.languages() {
    Some(v) => {
      defer ignore(v.release())
      @WinRT.string_iterable_to_array(v)
    }
    None => []
  }
  if echoed != langs {
    abort("Calendar.Languages = \{echoed.join(",")}")
  }
  let year = cal.year()
  let base = (
    @Win32Runtime.live_com_objects(),
    @Win32Runtime.live_com_object_handlers(),
  )
  let obj = @Windows_Foundation.IStringable::implement({
    to_string: () => "stored in a PropertySet",
  })
  let set = @WinRT.PropertySet::new()
  // Hand our reference over: the set's reference alone keeps the object (and
  // its closures) alive until the set lets go.
  let p = obj.into_com()
  ignore(set.insert("mbt", p))
  ignore(p.release())
  let held = (
    @Win32Runtime.live_com_objects(),
    @Win32Runtime.live_com_object_handlers(),
  )
  let stored = match set.lookup("mbt") {
    Some(p) => {
      let sw = @Windows_Foundation.IStringable::query(p)
      ignore(p.release())
      defer sw.release()
      sw.to_string()
    }
    None => abort("PropertySet lost the MoonBit object")
  }
  set.release()
  let after = (
    @Win32Runtime.live_com_objects(),
    @Win32Runtime.live_com_object_handlers(),
  )
  if held != (base.0 + 1L, base.1 + 1) ||
    stored != "stored in a PropertySet" ||
    after != base {
    abort(
      "PropertySet ownership: held=\{held.0}/\{held.1} stored=\{stored} after=\{after.0}/\{after.1}",
    )
  }
  "calendar=\{echoed.join("+")}/\{year} propertyset=ok"
}

///|
#cfg(platform="windows")
fn connectivity_check() -> String raise @Win32Runtime.Win32Failure {
  let ni = @Windows_Networking_Connectivity.network_information_statics()
  defer ni.release()
  let hosts = ni.get_host_names()
  defer hosts.release()
  let n_hosts = hosts.size()
  for h in hosts.to_array() {
    h.release()
  }
  let internet = try {
    let p = ni.get_internet_connection_profile()
    defer p.release()
    let level = p.get_network_connectivity_level()
    let cost = p.get_connection_cost()
    defer cost.release()
    "\{level.name()}/\{cost.network_cost_type().name()}"
  } catch {
    @Win32Runtime.HResultError(0x80004003) => "none"
    e => raise e
  }
  "hosts=\{n_hosts} internet=\{internet}"
}

///|
#cfg(platform="windows")
fn memory_check() -> String raise @Win32Runtime.Win32Failure {
  let mm = @Windows_System.memory_manager_statics()
  defer mm.release()
  // AppMemoryUsage needs package identity: unpackaged processes (this
  // smoke) get STATUS_NOT_FOUND as an HRESULT (0xD0000225).
  try {
    let usage = mm.app_memory_usage()
    let level = mm.app_memory_usage_level()
    if usage == 0UL {
      abort("MemoryManager.AppMemoryUsage = 0")
    }
    "memory=\{usage / 1024UL}KiB/\{level.name()}"
  } catch {
    @Win32Runtime.HResultError(0xD0000225) => "memory=unpackaged"
    e => raise e
  }
}

///|
#cfg(platform="windows")
fn toast_check() -> String raise @Win32Runtime.Win32Failure {
  let tm = @Windows_UI_Notifications.toast_notification_manager_statics()
  defer tm.release()
  let doc = tm.get_template_content(ToastText01)
  defer doc.release()
  let xml = @Windows_Data_Xml_Dom.xml_serialize(doc.as_com())
  if !xml.contains("<toast>") || !xml.contains("ToastText01") {
    abort("toast template: \{xml}")
  }
  "toast=\{xml.length()}ch"
}

///|
#cfg(platform="windows")
fn namespaces_check() -> String {
  let net = connectivity_check() catch {
    e => abort("Networking.Connectivity failed: \{e}")
  }
  let mem = memory_check() catch { e => abort("MemoryManager failed: \{e}") }
  let toast = toast_check() catch {
    e => abort("ToastNotificationManager failed: \{e}")
  }
  "\{net} \{mem} \{toast}"
}

///|
#cfg(platform="windows")
fn run_smoke() -> Unit {
  let impl_ = implement_check() catch {
    e => abort("implement failed: \{e}")
  }
  check_no_leaks("after MoonBit objects")
  @Roapi.ro_init_mta() catch {
    e => abort("ro_init_mta failed: \{e}")
  }
  let consume = consume_check() catch {
    e => abort("Windows consuming MoonBit objects failed: \{e}")
  }
  let ns = namespaces_check()
  check_no_leaks("after WinRT calls")
  @Roapi.ro_uninit()
  println(
    "winrt_impl_smoke ok: \{impl_} \{consume} \{ns} live_com=0 live_hstr=0 com_objects=0 handlers=0",
  )
}

///|
#cfg(not(platform="windows"))
fn run_smoke() -> Unit {
  let impl_ = implement_check() catch {
    e => abort("implement failed: \{e}")
  }
  check_no_leaks("host")
  println(
    "winrt_impl_smoke (host): \{impl_}; run on Windows for Calendar / PropertySet / \{@Windows_Networking_Connectivity.WINRT_NAMESPACE} / \{@Windows_System.WINRT_NAMESPACE} / \{@Windows_UI_Notifications.WINRT_NAMESPACE}",
  )
}

///|
fn main {
  run_smoke()
}