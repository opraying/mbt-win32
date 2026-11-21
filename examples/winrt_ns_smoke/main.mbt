///|
/// Generated WinRT namespaces smoke test (wave 10): `Windows_Data_Xml_Dom`,
/// `Windows_Globalization`, `Windows_Networking`,
/// `Windows_Security_Cryptography`, `Windows_System_Profile` (all Sys =
/// winrt.generated.mbt from Windows.winmd) plus their small Typed helpers.
///
/// On Windows 11 x64 + MSVC:
/// - XML: LoadXml, CreateElement / SetAttribute / CreateTextNode / AppendChild,
///   GetXml, SelectNodes / SelectSingleNode (XPath), attribute map, reparse
/// - Calendar.SetToNow year >= 2024; Language("en-US") well-formed + display name;
///   ApplicationLanguages.Languages (unpackaged)
/// - HostName("localhost") canonical name / type / IsEqual
/// - CryptographicBuffer: random, hex / base64 / UTF-8 round-trips, byte arrays
/// - AnalyticsInfo.VersionInfo.DeviceFamily
/// - live COM / HSTRING / handles all 0
///
/// On other hosts: checks generated IIDs and constants.

///|
fn check_iids() -> Unit {
  let checks = [
    (
      @Windows_Data_Xml_Dom.IXmlNode::iid(),
      "1c741d59-2122-47d5-a856-83f3d4214875",
    ),
    (
      @Windows_Data_Xml_Dom.IXmlDocument::iid(),
      "f7f3a506-1e87-42d6-bcfb-b8c809fa5494",
    ),
    (
      @Windows_Globalization.ICalendar::iid(),
      "ca30221d-86d9-40fb-a26b-d44eb7cf08ea",
    ),
    (
      @Windows_Globalization.ILanguage::iid(),
      "ea79a752-f7c2-4265-b1bd-c4dec4e4f080",
    ),
    (
      @Windows_Networking.IHostName::iid(),
      "bf8ecaad-ed96-49a7-9084-d416cae88dcb",
    ),
    (
      @Windows_Security_Cryptography.IBuffer::iid(),
      "905a0fe0-bc53-11df-8c49-001e4fc686da",
    ),
  ]
  for c in checks {
    let (g, want) = c
    if g.to_string() != want {
      abort("IID mismatch: \{g.to_string()} != \{want}")
    }
  }
  if @Windows_Data_Xml_Dom.NODE_TYPE_ELEMENT_NODE != 1 ||
    @Windows_Globalization.DAY_OF_WEEK_SATURDAY != 6 ||
    @Windows_Networking.HOST_NAME_TYPE_DOMAIN_NAME != 0 ||
    @Windows_Security_Cryptography.BINARY_STRING_ENCODING_UTF8 != 0 ||
    @Windows_System_Profile.ANALYTICS_INFO_CLASS !=
    "Windows.System.Profile.AnalyticsInfo" {
    abort("generated constant mismatch")
  }
}

///|
fn check_no_leaks(stage : String) -> Unit {
  let com = @Win32Runtime.live_com_ptrs()
  let hstr = @Win32Runtime.live_hstrings()
  let handles = @Win32Runtime.live_handles()
  if com != 0L || hstr != 0 || handles != 0L {
    abort(
      "\{stage}: leak live_com=\{com} live_hstr=\{hstr} live_handles=\{handles}",
    )
  }
}

///|
#cfg(platform="windows")
fn xml_check() -> String raise @Win32Runtime.Win32Failure {
  let doc = @Windows_Data_Xml_Dom.xml_document_parse(
    "<root version=\"1\"><item id=\"1\">alpha</item></root>",
  )
  defer doc.release()
  // Build <item id="2">beta</item> and append it to the root element.
  let elem = doc.create_element("item")
  elem.set_attribute("id", "2")
  let text = doc.create_text_node("beta")
  let elem_node = @Windows_Data_Xml_Dom.IXmlNode::query(elem.as_com())
  let text_node = @Windows_Data_Xml_Dom.IXmlNode::query(text.as_com())
  text.release()
  elem_node.append_child(text_node).release()
  text_node.release()
  let root = must(doc.document_element(), "document_element")
  let root_node = @Windows_Data_Xml_Dom.IXmlNode::query(root.as_com())
  root_node.append_child(elem_node).release()
  elem_node.release()
  let tag = root.tag_name()
  let version = root.get_attribute("version")
  let id2 = elem.get_attribute("id")
  elem.release()
  // Attribute map of the root.
  let attrs = must(root_node.attributes(), "attributes")
  let n_attrs = attrs.length()
  let vattr = attrs.get_named_item("version")
  let vname = vattr.node_name()
  vattr.release()
  attrs.release()
  root_node.release()
  root.release()
  if tag != "root" ||
    version != "1" ||
    id2 != "2" ||
    n_attrs != 1U ||
    vname != "version" {
    abort(
      "XML DOM mismatch: tag=\{tag} version=\{version} id=\{id2} attrs=\{n_attrs} \{vname}",
    )
  }
  // Serialize.
  let xml = @Windows_Data_Xml_Dom.xml_serialize(doc.as_com())
  let want = "<root version=\"1\"><item id=\"1\">alpha</item><item id=\"2\">beta</item></root>"
  if xml != want {
    abort("GetXml mismatch: \{xml}")
  }
  // XPath on a reparsed copy.
  let doc2 = @Windows_Data_Xml_Dom.xml_document_parse(xml)
  defer doc2.release()
  let items = @Windows_Data_Xml_Dom.xml_select_nodes(
    doc2.as_com(),
    "/root/item",
  )
  let n_items = items.length()
  let second = items.item(1U)
  let second_kind = second.node_type()
  second.release()
  items.release()
  let beta = match
    @Windows_Data_Xml_Dom.xml_select_single(
      doc2.as_com(),
      "/root/item[@id='2']",
    ) {
    Some(node) => {
      let t = @Windows_Data_Xml_Dom.xml_inner_text(node.as_com())
      node.release()
      t
    }
    None => abort("SelectSingleNode found nothing")
  }
  match @Windows_Data_Xml_Dom.xml_select_single(doc2.as_com(), "//missing") {
    Some(node) => {
      node.release()
      abort("SelectSingleNode(//missing) returned a node")
    }
    None => ()
  }
  let by_tag = doc2.get_elements_by_tag_name("item")
  let n_by_tag = by_tag.length()
  by_tag.release()
  if n_items != 2U ||
    second_kind != @Windows_Data_Xml_Dom.NODE_TYPE_ELEMENT_NODE ||
    beta != "beta" ||
    n_by_tag != 2U {
    abort(
      "XPath mismatch: items=\{n_items} kind=\{second_kind} beta=\{beta} by_tag=\{n_by_tag}",
    )
  }
  "xml_len=\{xml.length()} xpath_items=\{n_items}"
}

///|
#cfg(platform="windows")
fn globalization_check() -> String raise @Win32Runtime.Win32Failure {
  let cal = @Windows_Globalization.calendar_new()
  cal.set_to_now()
  let year = cal.year()
  let month = cal.month()
  let day = cal.day()
  let dow = cal.day_of_week()
  let system = cal.get_calendar_system()
  cal.release()
  if year < 2024 ||
    month < 1 ||
    month > 12 ||
    day < 1 ||
    day > 31 ||
    dow < @Windows_Globalization.DAY_OF_WEEK_SUNDAY ||
    dow > @Windows_Globalization.DAY_OF_WEEK_SATURDAY {
    abort("Calendar mismatch: \{year}-\{month}-\{day} dow=\{dow}")
  }
  let lang = @Windows_Globalization.language_create("en-US")
  let tag = lang.language_tag()
  let display = lang.display_name()
  lang.release()
  let ok = @Windows_Globalization.language_tag_is_well_formed("en-US")
  let bad = @Windows_Globalization.language_tag_is_well_formed("not a tag!")
  if tag != "en-US" || display == "" || !ok || bad {
    abort(
      "Language mismatch: tag=\{tag} display=\{display} ok=\{ok} bad=\{bad}",
    )
  }
  let langs = @Windows_Globalization.application_languages_list()
  if langs.length() == 0 {
    abort("ApplicationLanguages.Languages is empty")
  }
  "year=\{year} calendar=\{system} lang=\{tag}(\{display}) app_langs=\{langs.length()}"
}

///|
#cfg(platform="windows")
fn networking_check() -> String raise @Win32Runtime.Win32Failure {
  let f = @Windows_Networking.host_name_factory()
  let h = f.create_host_name("localhost")
  let h2 = f.create_host_name("LOCALHOST")
  let ip = f.create_host_name("127.0.0.1")
  f.release()
  let canonical = h.canonical_name()
  let kind = h.type_()
  let equal = h.is_equal(h2)
  let ip_kind = ip.type_()
  h.release()
  h2.release()
  ip.release()
  if canonical != "localhost" ||
    kind != @Windows_Networking.HOST_NAME_TYPE_DOMAIN_NAME ||
    !equal ||
    ip_kind != @Windows_Networking.HOST_NAME_TYPE_IPV4 {
    abort(
      "HostName mismatch: canonical=\{canonical} type=\{kind} equal=\{equal} ip_type=\{ip_kind}",
    )
  }
  "host=\{canonical}"
}

///|
#cfg(platform="windows")
fn crypto_check() -> String raise @Win32Runtime.Win32Failure {
  let enc = @Windows_Security_Cryptography.BINARY_STRING_ENCODING_UTF8
  let s = @Windows_Security_Cryptography.cryptographic_buffer_statics()
  defer s.release()
  let rnd = s.generate_random(16U)
  let rnd_len = rnd.length()
  let rnd_hex = s.encode_to_hex_string(rnd)
  rnd.release()
  ignore(s.generate_random_number())
  if rnd_len != 16U || rnd_hex.length() != 32 {
    abort("GenerateRandom mismatch: len=\{rnd_len} hex=\{rnd_hex}")
  }
  let plain = "hello mbt"
  let buf = s.convert_string_to_binary(plain, enc)
  let hex = s.encode_to_hex_string(buf)
  let b64 = s.encode_to_base64_string(buf)
  let from_hex = s.decode_from_hex_string(hex)
  let from_b64 = s.decode_from_base64_string(b64)
  let same = s.compare(buf, from_b64)
  let back_hex = s.convert_binary_to_string(enc, from_hex)
  let back_b64 = s.convert_binary_to_string(enc, from_b64)
  let bytes = s.copy_to_bytes(buf)
  buf.release()
  from_hex.release()
  from_b64.release()
  let rebuilt = s.create_from_bytes(bytes)
  let rebuilt_hex = s.encode_to_hex_string(rebuilt)
  rebuilt.release()
  if hex != "68656c6c6f206d6274" ||
    b64 != "aGVsbG8gbWJ0" ||
    !same ||
    back_hex != plain ||
    back_b64 != plain ||
    bytes != b"hello mbt" ||
    rebuilt_hex != hex {
    abort(
      "CryptographicBuffer mismatch: hex=\{hex} b64=\{b64} same=\{same} back=\{back_hex}/\{back_b64} rebuilt=\{rebuilt_hex}",
    )
  }
  "hex=\{hex} b64=\{b64}"
}

///|
#cfg(platform="windows")
fn profile_check() -> String raise @Win32Runtime.Win32Failure {
  let s = @Windows_System_Profile.analytics_info_statics()
  let v = must(s.version_info(), "version_info")
  s.release()
  let family = v.device_family()
  let version = v.device_family_version()
  v.release()
  if !family.has_prefix("Windows.") || version == "" {
    abort("AnalyticsVersionInfo mismatch: \{family} \{version}")
  }
  "family=\{family}"
}

///|
#cfg(platform="windows")
fn run_smoke() -> Unit {
  check_iids()
  @Roapi.ro_init_mta() catch {
    e => abort("ro_init_mta failed: \{e}")
  }
  let xml = xml_check() catch { e => abort("XML failed: \{e}") }
  let glob = globalization_check() catch {
    e => abort("Globalization failed: \{e}")
  }
  let net = networking_check() catch { e => abort("HostName failed: \{e}") }
  let crypto = crypto_check() catch {
    e => abort("CryptographicBuffer failed: \{e}")
  }
  let profile = profile_check() catch {
    e => abort("AnalyticsInfo failed: \{e}")
  }
  check_no_leaks("after WinRT calls")
  @Roapi.ro_uninit()
  println(
    "winrt_ns_smoke ok: \{xml} \{glob} \{net} \{crypto} \{profile} live_com=0 live_hstr=0 live_handles=0",
  )
}

///|
#cfg(not(platform="windows"))
fn run_smoke() -> Unit {
  check_iids()
  if @Roapi.RO_INIT_MULTITHREADED != 1 {
    abort("runtime constant mismatch")
  }
  check_no_leaks("host")
  println(
    "winrt_ns_smoke: run on Windows (MSVC + vcvars64); generated IIDs ok (\{@Windows_Data_Xml_Dom.WINRT_NAMESPACE}, \{@Windows_Globalization.WINRT_NAMESPACE}, \{@Windows_Networking.WINRT_NAMESPACE}, \{@Windows_Security_Cryptography.WINRT_NAMESPACE}, \{@Windows_System_Profile.WINRT_NAMESPACE})",
  )
}

///|
/// Unwrap a nullable WinRT interface result (generator returns `T?` for
/// interface getters / [out] params).
#cfg(platform="windows")
fn[T] must(x : T?, what : String) -> T {
  match x {
    Some(v) => v
    None => abort("\{what} returned null")
  }
}

///|
fn main {
  run_smoke()
}