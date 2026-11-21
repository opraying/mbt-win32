// Typed helpers for Windows.Data.Xml.Dom (hand-written; Sys =
// winrt.generated.mbt).

///|
/// `new XmlDocument()` + `IXmlDocumentIO::LoadXml(xml)`: a parsed document
/// (owned; release it). A parse error raises the WinRT HRESULT.
pub fn xml_document_parse(
  xml : String,
) -> IXmlDocument raise @Win32Runtime.Win32Failure {
  let doc = xml_document_new()
  errdefer doc.release()
  let io = IXmlDocumentIO::query(doc.as_com())
  defer io.release()
  io.load_xml(xml)
  doc
}

///|
/// `IXmlNodeSerializer::GetXml` of any DOM object (document, element, node).
pub fn xml_serialize(
  obj : @Win32Runtime.ComPtr,
) -> String raise @Win32Runtime.Win32Failure {
  let s = IXmlNodeSerializer::query(obj)
  defer s.release()
  s.get_xml()
}

///|
/// `IXmlNodeSerializer::InnerText` of any DOM object.
pub fn xml_inner_text(
  obj : @Win32Runtime.ComPtr,
) -> String raise @Win32Runtime.Win32Failure {
  let s = IXmlNodeSerializer::query(obj)
  defer s.release()
  s.inner_text()
}

///|
/// `IXmlNodeSelector::SelectSingleNode(xpath)` on any DOM object; `None` when
/// nothing matches (the WinRT call succeeds with a null node).
pub fn xml_select_single(
  obj : @Win32Runtime.ComPtr,
  xpath : String,
) -> IXmlNode? raise @Win32Runtime.Win32Failure {
  let sel = IXmlNodeSelector::query(obj)
  defer sel.release()
  let h = @Win32Runtime.HString::from_string(xpath)
  defer h.delete()
  let out = FixedArray::make(8, b'\x00')
  let hr = sel
    .as_com()
    .call2(6, h.raw_ptr(), @Win32Runtime.fixed_bytes_ptr(out))
  @Win32Runtime.check_hresult(hr)
  let raw = @Win32Runtime.read_u64_le(Bytes::from_array(out), 0)
  @Win32Runtime.ComPtr::from_raw(raw).map(IXmlNode::from_com)
}

///|
/// `IXmlNodeSelector::SelectNodes(xpath)` on any DOM object.
pub fn xml_select_nodes(
  obj : @Win32Runtime.ComPtr,
  xpath : String,
) -> IXmlNodeList raise @Win32Runtime.Win32Failure {
  let sel = IXmlNodeSelector::query(obj)
  defer sel.release()
  sel.select_nodes(xpath)
}
