// Typed helpers for Windows.Globalization (hand-written; Sys =
// winrt.generated.mbt).

///|
/// `new Language(tag)` through the activation factory (owned; release it).
pub fn language_create(
  tag : String,
) -> ILanguage raise @Win32Runtime.Win32Failure {
  let f = language_factory()
  defer f.release()
  f.create_language(tag)
}

///|
/// `Language.IsWellFormed(tag)`.
pub fn language_tag_is_well_formed(
  tag : String,
) -> Bool raise @Win32Runtime.Win32Failure {
  let s = language_statics()
  defer s.release()
  s.is_well_formed(tag)
}

///|
/// `ApplicationLanguages.Languages` (`IVectorView<String>`) as an array.
/// Works for unpackaged processes (falls back to the user language list).
pub fn application_languages_list() -> Array[String] raise @Win32Runtime.Win32Failure {
  let s = application_languages_statics()
  defer s.release()
  let raw = match s.languages() {
    Some(p) => p
    None => return []
  }
  defer ignore(raw.release())
  let view = @WinRT.StringVectorView::from_com(raw)
  defer view.release()
  view.to_array()
}
