///|
/// Typed helpers over Winnls sys bindings.
#cfg(platform="windows")
pub fn acp() -> UInt32 {
  get_acp()
}

///|
#cfg(not(platform="windows"))
pub fn acp() -> UInt32 {
  0U
}

///|
#cfg(platform="windows")
pub fn oemcp() -> UInt32 {
  get_oemcp()
}

///|
#cfg(not(platform="windows"))
pub fn oemcp() -> UInt32 {
  0U
}

///|
#cfg(platform="windows")
pub fn system_default_lcid() -> UInt32 {
  get_system_default_lcid()
}

///|
#cfg(not(platform="windows"))
pub fn system_default_lcid() -> UInt32 {
  0U
}

///|
#cfg(platform="windows")
pub fn system_default_lang_id() -> UInt16 {
  get_system_default_lang_id()
}

///|
#cfg(not(platform="windows"))
pub fn system_default_lang_id() -> UInt16 {
  (0 : UInt16)
}

///|
#cfg(platform="windows")
pub fn system_default_ui_language() -> UInt16 {
  get_system_default_ui_language()
}

///|
#cfg(not(platform="windows"))
pub fn system_default_ui_language() -> UInt16 {
  (0 : UInt16)
}

///|
#cfg(platform="windows")
pub fn thread_locale() -> UInt32 {
  get_thread_locale()
}

///|
#cfg(not(platform="windows"))
pub fn thread_locale() -> UInt32 {
  0U
}

///|
#cfg(platform="windows")
pub fn thread_ui_language() -> UInt16 {
  get_thread_ui_language()
}

///|
#cfg(not(platform="windows"))
pub fn thread_ui_language() -> UInt16 {
  (0 : UInt16)
}

///|
#cfg(platform="windows")
pub fn user_default_lcid() -> UInt32 {
  get_user_default_lcid()
}

///|
#cfg(not(platform="windows"))
pub fn user_default_lcid() -> UInt32 {
  0U
}

///|
#cfg(platform="windows")
pub fn user_default_lang_id() -> UInt16 {
  get_user_default_lang_id()
}

///|
#cfg(not(platform="windows"))
pub fn user_default_lang_id() -> UInt16 {
  (0 : UInt16)
}

///|
#cfg(platform="windows")
pub fn user_default_ui_language() -> UInt16 {
  get_user_default_ui_language()
}

///|
#cfg(not(platform="windows"))
pub fn user_default_ui_language() -> UInt16 {
  (0 : UInt16)
}

///|
#cfg(platform="windows")
pub fn try_is_dbcs_lead_byte(test_char : Byte) -> Bool {
  @Win32Runtime.bool_from_win32(is_dbcs_lead_byte(test_char))
}

///|
#cfg(not(platform="windows"))
pub fn try_is_dbcs_lead_byte(test_char : Byte) -> Bool {
  ignore(test_char)
  false
}

///|
#cfg(platform="windows")
pub fn try_is_valid_code_page(code_page : UInt32) -> Bool {
  @Win32Runtime.bool_from_win32(is_valid_code_page(code_page))
}

///|
#cfg(not(platform="windows"))
pub fn try_is_valid_code_page(code_page : UInt32) -> Bool {
  ignore(code_page)
  false
}

///|
/// Query the current user's default locale name (`GetUserDefaultLocaleName`,
/// e.g. `"en-US"`). Raises `Win32Failure` on error or off Windows.
pub fn user_default_locale_name() -> String raise @Win32Runtime.Win32Failure {
  @Win32Runtime.user_default_locale_name()
}
