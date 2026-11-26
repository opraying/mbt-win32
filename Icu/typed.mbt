///|
/// Typed helpers over Icu sys bindings.
/// Character property queries → `Bool`; case/digit helpers pass through.
#cfg(platform="windows")
pub fn char_digit_value(c : Int32) -> Int32 {
  u_char_digit_value(c)
}

///|
#cfg(not(platform="windows"))
pub fn char_digit_value(c : Int32) -> Int32 {
  ignore(c)
  0
}

///|
#cfg(platform="windows")
pub fn char_type(c : Int32) -> Byte {
  u_char_type(c)
}

///|
#cfg(not(platform="windows"))
pub fn char_type(c : Int32) -> Byte {
  ignore(c)
  0
}

///|
#cfg(platform="windows")
pub fn fold_case(c : Int32, options : UInt32) -> Int32 {
  u_fold_case(c, options)
}

///|
#cfg(not(platform="windows"))
pub fn fold_case(c : Int32, options : UInt32) -> Int32 {
  ignore(c)
  ignore(options)
  0
}

///|
#cfg(platform="windows")
pub fn has_binary_property(c : Int32, which : Int32) -> Bool {
  u_has_binary_property(c, which).to_int() != 0
}

///|
#cfg(not(platform="windows"))
pub fn has_binary_property(c : Int32, which : Int32) -> Bool {
  ignore(c)
  ignore(which)
  false
}

///|
#cfg(platform="windows")
pub fn is_u_white_space(c : Int32) -> Bool {
  u_is_u_white_space(c).to_int() != 0
}

///|
#cfg(not(platform="windows"))
pub fn is_u_white_space(c : Int32) -> Bool {
  ignore(c)
  false
}

///|
#cfg(platform="windows")
pub fn is_alpha(c : Int32) -> Bool {
  u_isalpha(c).to_int() != 0
}

///|
#cfg(not(platform="windows"))
pub fn is_alpha(c : Int32) -> Bool {
  ignore(c)
  false
}

///|
#cfg(platform="windows")
pub fn is_digit(c : Int32) -> Bool {
  u_isdigit(c).to_int() != 0
}

///|
#cfg(not(platform="windows"))
pub fn is_digit(c : Int32) -> Bool {
  ignore(c)
  false
}

///|
#cfg(platform="windows")
pub fn strcmp(s1 : UInt64, s2 : UInt64) -> Int32 {
  u_strcmp(s1, s2)
}

///|
#cfg(not(platform="windows"))
pub fn strcmp(s1 : UInt64, s2 : UInt64) -> Int32 {
  ignore(s1)
  ignore(s2)
  0
}

///|
#cfg(platform="windows")
pub fn strlen(s : UInt64) -> Int32 {
  u_strlen(s)
}

///|
#cfg(not(platform="windows"))
pub fn strlen(s : UInt64) -> Int32 {
  ignore(s)
  0
}

///|
#cfg(platform="windows")
pub fn to_lower(c : Int32) -> Int32 {
  u_tolower(c)
}

///|
#cfg(not(platform="windows"))
pub fn to_lower(c : Int32) -> Int32 {
  ignore(c)
  0
}

///|
#cfg(platform="windows")
pub fn to_upper(c : Int32) -> Int32 {
  u_toupper(c)
}

///|
#cfg(not(platform="windows"))
pub fn to_upper(c : Int32) -> Int32 {
  ignore(c)
  0
}

///|
/// Deepen additions
#cfg(platform="windows")
pub fn try_u_isspace(c : Int32) -> Bool {
  u_isspace(c).to_int() != 0
}

///|
#cfg(not(platform="windows"))
pub fn try_u_isspace(c : Int32) -> Bool {
  ignore(c)
  false
}

///|
#cfg(platform="windows")
pub fn try_u_isblank(c : Int32) -> Bool {
  u_isblank(c).to_int() != 0
}

///|
#cfg(not(platform="windows"))
pub fn try_u_isblank(c : Int32) -> Bool {
  ignore(c)
  false
}

///|
#cfg(platform="windows")
pub fn try_u_ispunct(c : Int32) -> Bool {
  u_ispunct(c).to_int() != 0
}

///|
#cfg(not(platform="windows"))
pub fn try_u_ispunct(c : Int32) -> Bool {
  ignore(c)
  false
}

///|
#cfg(platform="windows")
pub fn try_u_isalnum(c : Int32) -> Bool {
  u_isalnum(c).to_int() != 0
}

///|
#cfg(not(platform="windows"))
pub fn try_u_isalnum(c : Int32) -> Bool {
  ignore(c)
  false
}

///|
#cfg(platform="windows")
pub fn try_u_isupper(c : Int32) -> Bool {
  u_isupper(c).to_int() != 0
}

///|
#cfg(not(platform="windows"))
pub fn try_u_isupper(c : Int32) -> Bool {
  ignore(c)
  false
}

///|
#cfg(platform="windows")
pub fn try_u_islower(c : Int32) -> Bool {
  u_islower(c).to_int() != 0
}

///|
#cfg(not(platform="windows"))
pub fn try_u_islower(c : Int32) -> Bool {
  ignore(c)
  false
}

///|
#cfg(platform="windows")
pub fn try_u_totitle(c : Int32) -> Int32 {
  u_totitle(c)
}

///|
#cfg(not(platform="windows"))
pub fn try_u_totitle(c : Int32) -> Int32 {
  ignore(c)
  0
}

///|
#cfg(platform="windows")
pub fn try_u_char_direction(c : Int32) -> Int32 {
  u_char_direction(c)
}

///|
#cfg(not(platform="windows"))
pub fn try_u_char_direction(c : Int32) -> Int32 {
  ignore(c)
  0
}

///|
#cfg(platform="windows")
pub fn try_u_char_mirror(c : Int32) -> Int32 {
  u_char_mirror(c)
}

///|
#cfg(not(platform="windows"))
pub fn try_u_char_mirror(c : Int32) -> Int32 {
  ignore(c)
  0
}

///|
#cfg(platform="windows")
pub fn try_u_get_combining_class(c : Int32) -> Byte {
  u_get_combining_class(c)
}

///|
#cfg(not(platform="windows"))
pub fn try_u_get_combining_class(c : Int32) -> Byte {
  ignore(c)
  0
}

///|
#cfg(platform="windows")
pub fn try_u_digit(ch : Int32, radix : Byte) -> Int32 {
  u_digit(ch, radix)
}

///|
#cfg(not(platform="windows"))
pub fn try_u_digit(ch : Int32, radix : Byte) -> Int32 {
  ignore(ch)
  ignore(radix)
  0
}

///|
#cfg(platform="windows")
pub fn try_u_for_digit(digit : Int32, radix : Byte) -> Int32 {
  u_for_digit(digit, radix)
}

///|
#cfg(not(platform="windows"))
pub fn try_u_for_digit(digit : Int32, radix : Byte) -> Int32 {
  ignore(digit)
  ignore(radix)
  0
}

///|
/// ICU break iterator types (`UBreakIteratorType`).
pub const UBRK_CHARACTER : Int32 = 0

///|
pub const UBRK_WORD : Int32 = 1

///|
pub const UBRK_LINE : Int32 = 2

///|
pub const UBRK_SENTENCE : Int32 = 3

///|
pub const UBRK_DONE : Int32 = -1

///|
/// ICU date/time format styles (`UDateFormatStyle`).
pub const UDAT_FULL : Int32 = 0

///|
pub const UDAT_LONG : Int32 = 1

///|
pub const UDAT_MEDIUM : Int32 = 2

///|
pub const UDAT_SHORT : Int32 = 3

///|
pub const UDAT_NONE : Int32 = -1

///|
pub const UDAT_PATTERN : Int32 = -2

///|
/// ICU plural rule types (`UPluralType`).
pub const UPLURAL_TYPE_CARDINAL : Int32 = 0

///|
pub const UPLURAL_TYPE_ORDINAL : Int32 = 1

///|
/// ICU collation results (`UCollationResult`).
pub const UCOL_LESS : Int32 = -1

///|
pub const UCOL_EQUAL : Int32 = 0

///|
pub const UCOL_GREATER : Int32 = 1

///|
const ICU_UNAVAILABLE : Int32 = -999

///|
const ICU_BUFFER_OVERFLOW_ERROR : Int32 = 15

///|
extern "C" fn win32_icu_available_ffi() -> Int32 = "win32_icu_available"

///|
#borrow(locale, ec)
extern "C" fn win32_icu_ubrk_open_ffi(
  break_type : Int32,
  locale : Bytes,
  text_ptr : UInt64,
  text_len : Int32,
  ec : FixedArray[Int32],
) -> UInt64 = "win32_icu_ubrk_open"

///|
extern "C" fn win32_icu_ubrk_first_ffi(bi : UInt64) -> Int32 = "win32_icu_ubrk_first"

///|
extern "C" fn win32_icu_ubrk_next_ffi(bi : UInt64) -> Int32 = "win32_icu_ubrk_next"

///|
extern "C" fn win32_icu_ubrk_current_ffi(bi : UInt64) -> Int32 = "win32_icu_ubrk_current"

///|
extern "C" fn win32_icu_ubrk_get_rule_status_ffi(bi : UInt64) -> Int32 = "win32_icu_ubrk_get_rule_status"

///|
extern "C" fn win32_icu_ubrk_close_ffi(bi : UInt64) -> Unit = "win32_icu_ubrk_close"

///|
#borrow(skel, locale, ec)
extern "C" fn win32_icu_unumf_open_skel_ffi(
  skel : String,
  locale : Bytes,
  ec : FixedArray[Int32],
) -> UInt64 = "win32_icu_unumf_open_skel"

///|
#borrow(ec)
extern "C" fn win32_icu_unumf_open_result_ffi(ec : FixedArray[Int32]) -> UInt64 = "win32_icu_unumf_open_result"

///|
#borrow(ec)
extern "C" fn win32_icu_unumf_format_double_ffi(
  fmt : UInt64,
  value : Double,
  res : UInt64,
  ec : FixedArray[Int32],
) -> Unit = "win32_icu_unumf_format_double"

///|
#borrow(ec)
extern "C" fn win32_icu_unumf_format_int_ffi(
  fmt : UInt64,
  value : Int64,
  res : UInt64,
  ec : FixedArray[Int32],
) -> Unit = "win32_icu_unumf_format_int"

///|
#borrow(buf, ec)
extern "C" fn win32_icu_unumf_result_to_string_ffi(
  res : UInt64,
  buf : FixedArray[Byte],
  cap_units : Int32,
  ec : FixedArray[Int32],
) -> Int32 = "win32_icu_unumf_result_to_string"

///|
extern "C" fn win32_icu_unumf_close_result_ffi(res : UInt64) -> Unit = "win32_icu_unumf_close_result"

///|
extern "C" fn win32_icu_unumf_close_ffi(fmt : UInt64) -> Unit = "win32_icu_unumf_close"

///|
#borrow(locale, tz, pattern, ec)
extern "C" fn win32_icu_udat_open_ffi(
  time_style : Int32,
  date_style : Int32,
  locale : Bytes,
  tz : String,
  pattern : String,
  ec : FixedArray[Int32],
) -> UInt64 = "win32_icu_udat_open"

///|
#borrow(buf, ec)
extern "C" fn win32_icu_udat_format_ffi(
  fmt : UInt64,
  date_ms : Double,
  buf : FixedArray[Byte],
  cap_units : Int32,
  ec : FixedArray[Int32],
) -> Int32 = "win32_icu_udat_format"

///|
extern "C" fn win32_icu_udat_close_ffi(fmt : UInt64) -> Unit = "win32_icu_udat_close"

///|
#borrow(locale, ec)
extern "C" fn win32_icu_uplrules_open_type_ffi(
  locale : Bytes,
  plural_type : Int32,
  ec : FixedArray[Int32],
) -> UInt64 = "win32_icu_uplrules_open_type"

///|
#borrow(buf, ec)
extern "C" fn win32_icu_uplrules_select_ffi(
  rules : UInt64,
  num : Double,
  buf : FixedArray[Byte],
  cap_units : Int32,
  ec : FixedArray[Int32],
) -> Int32 = "win32_icu_uplrules_select"

///|
extern "C" fn win32_icu_uplrules_close_ffi(rules : UInt64) -> Unit = "win32_icu_uplrules_close"

///|
#borrow(locale, ec)
extern "C" fn win32_icu_ucol_open_ffi(
  locale : Bytes,
  ec : FixedArray[Int32],
) -> UInt64 = "win32_icu_ucol_open"

///|
#borrow(a, b)
extern "C" fn win32_icu_ucol_strcoll_ffi(
  coll : UInt64,
  a : String,
  b : String,
) -> Int32 = "win32_icu_ucol_strcoll"

///|
extern "C" fn win32_icu_ucol_close_ffi(coll : UInt64) -> Unit = "win32_icu_ucol_close"

///|
fn check_icu_ec(ec : Int32) -> Unit raise @Win32Runtime.Win32Failure {
  if ec == ICU_UNAVAILABLE {
    @Win32Runtime.raise_not_implemented()
  }
  if ec > 0 {
    @Win32Runtime.raise_hresult(0x80004005U.reinterpret_as_int())
  }
}

///|
fn icu_read_utf16(
  fill : (FixedArray[Byte], Int32, FixedArray[Int32]) -> Int32,
) -> String raise @Win32Runtime.Win32Failure {
  let ec : FixedArray[Int32] = FixedArray::make(1, 0)
  let mut cap = 64
  for _attempt in 0..<4 {
    let buf = FixedArray::make(cap * 2, b'\x00')
    ec[0] = 0
    let n = fill(buf, cap, ec)
    if ec[0] == ICU_UNAVAILABLE {
      @Win32Runtime.raise_not_implemented()
    }
    if ec[0] == ICU_BUFFER_OVERFLOW_ERROR || n > cap {
      cap = if n > cap { n + 1 } else { cap * 2 }
      continue
    }
    check_icu_ec(ec[0])
    if n <= 0 {
      return ""
    }
    return @Win32Runtime.from_wide_slice(Bytes::from_array(buf), n)
  }
  @Win32Runtime.raise_hresult(0x80004005U.reinterpret_as_int())
}

///|
/// `true` when `System32/icu.dll` (or `icuuc.dll`) is available at runtime.
pub fn icu_available() -> Bool {
  win32_icu_available_ffi() != 0
}

///|
/// Open an ICU `UBreakIterator` (`ubrk_open`). Caller must keep `text_ptr`
/// valid until `ubrk_close`.
pub fn ubrk_open(
  break_type : Int32,
  locale : String,
  text_ptr : UInt64,
  text_len : Int32,
) -> UInt64 raise @Win32Runtime.Win32Failure {
  let ec : FixedArray[Int32] = FixedArray::make(1, 0)
  let loc = @Win32Runtime.to_cstr(locale)
  let bi = win32_icu_ubrk_open_ffi(break_type, loc, text_ptr, text_len, ec)
  check_icu_ec(ec[0])
  if bi == 0UL {
    @Win32Runtime.raise_not_implemented()
  }
  bi
}

///|
pub fn ubrk_first(bi : UInt64) -> Int32 {
  win32_icu_ubrk_first_ffi(bi)
}

///|
pub fn ubrk_next(bi : UInt64) -> Int32 {
  win32_icu_ubrk_next_ffi(bi)
}

///|
pub fn ubrk_current(bi : UInt64) -> Int32 {
  win32_icu_ubrk_current_ffi(bi)
}

///|
pub fn ubrk_get_rule_status(bi : UInt64) -> Int32 {
  win32_icu_ubrk_get_rule_status_ffi(bi)
}

///|
pub fn ubrk_close(bi : UInt64) -> Unit {
  win32_icu_ubrk_close_ffi(bi)
}

///|
/// Segment `text` into UTF-16 ranges `(start_utf16, len_utf16, rule_status)`
/// using ICU `ubrk_*` (`break_type`: `UBRK_CHARACTER=0`, `UBRK_WORD=1`,
/// `UBRK_LINE=2`, `UBRK_SENTENCE=3`).
pub fn segment_utf16(
  text : String,
  break_type~ : Int32 = 1,
  locale~ : String = "",
) -> Array[(Int32, Int32, Int32)] raise @Win32Runtime.Win32Failure {
  if !icu_available() {
    @Win32Runtime.raise_not_implemented()
  }
  if text.length() == 0 {
    return []
  }
  let wide = @Win32Runtime.to_wide_cstr(text)
  defer @Win32Runtime.keep_alive(wide)
  let bi = ubrk_open(
    break_type,
    locale,
    @Win32Runtime.bytes_ptr(wide),
    text.length(),
  )
  defer ubrk_close(bi)
  let out : Array[(Int32, Int32, Int32)] = []
  let mut prev = ubrk_first(bi)
  if prev < 0 {
    return out
  }
  while true {
    let cur = ubrk_next(bi)
    if cur == UBRK_DONE || cur < 0 {
      break
    }
    if cur > prev {
      out.push((prev, cur - prev, ubrk_get_rule_status(bi)))
    }
    prev = cur
  }
  out
}

///|
/// Open an ICU `UNumberFormatter` (`unumf_openForSkeletonAndLocale`).
pub fn unumf_open_for_skeleton_and_locale(
  skeleton : String,
  locale : String,
) -> UInt64 raise @Win32Runtime.Win32Failure {
  let ec : FixedArray[Int32] = FixedArray::make(1, 0)
  let loc = @Win32Runtime.to_cstr(locale)
  let fmt = win32_icu_unumf_open_skel_ffi(skeleton, loc, ec)
  check_icu_ec(ec[0])
  if fmt == 0UL {
    @Win32Runtime.raise_not_implemented()
  }
  fmt
}

///|
pub fn unumf_open_result() -> UInt64 raise @Win32Runtime.Win32Failure {
  let ec : FixedArray[Int32] = FixedArray::make(1, 0)
  let res = win32_icu_unumf_open_result_ffi(ec)
  check_icu_ec(ec[0])
  if res == 0UL {
    @Win32Runtime.raise_not_implemented()
  }
  res
}

///|
pub fn unumf_format_double(
  fmt : UInt64,
  value : Double,
  res : UInt64,
) -> Unit raise @Win32Runtime.Win32Failure {
  let ec : FixedArray[Int32] = FixedArray::make(1, 0)
  win32_icu_unumf_format_double_ffi(fmt, value, res, ec)
  check_icu_ec(ec[0])
}

///|
pub fn unumf_format_int(
  fmt : UInt64,
  value : Int64,
  res : UInt64,
) -> Unit raise @Win32Runtime.Win32Failure {
  let ec : FixedArray[Int32] = FixedArray::make(1, 0)
  win32_icu_unumf_format_int_ffi(fmt, value, res, ec)
  check_icu_ec(ec[0])
}

///|
pub fn unumf_result_to_string(
  res : UInt64,
) -> String raise @Win32Runtime.Win32Failure {
  icu_read_utf16(fn(buf, cap, ec) {
    win32_icu_unumf_result_to_string_ffi(res, buf, cap, ec)
  })
}

///|
pub fn unumf_close_result(res : UInt64) -> Unit {
  win32_icu_unumf_close_result_ffi(res)
}

///|
pub fn unumf_close(fmt : UInt64) -> Unit {
  win32_icu_unumf_close_ffi(fmt)
}

///|
/// One-shot `Intl.NumberFormat` helper over `unumf_*`.
pub fn format_number(
  value : Double,
  skeleton~ : String = "",
  locale~ : String = "",
) -> String raise @Win32Runtime.Win32Failure {
  let fmt = unumf_open_for_skeleton_and_locale(skeleton, locale)
  defer unumf_close(fmt)
  let res = unumf_open_result()
  defer unumf_close_result(res)
  unumf_format_double(fmt, value, res)
  unumf_result_to_string(res)
}

///|
/// Open an ICU `UDateFormat` (`udat_open`).
pub fn udat_open(
  time_style : Int32,
  date_style : Int32,
  locale : String,
  tz_id~ : String = "",
  pattern~ : String = "",
) -> UInt64 raise @Win32Runtime.Win32Failure {
  let ec : FixedArray[Int32] = FixedArray::make(1, 0)
  let loc = @Win32Runtime.to_cstr(locale)
  let fmt = win32_icu_udat_open_ffi(
    time_style, date_style, loc, tz_id, pattern, ec,
  )
  check_icu_ec(ec[0])
  if fmt == 0UL {
    @Win32Runtime.raise_not_implemented()
  }
  fmt
}

///|
pub fn udat_format(
  fmt : UInt64,
  date_ms : Double,
) -> String raise @Win32Runtime.Win32Failure {
  icu_read_utf16(fn(buf, cap, ec) {
    win32_icu_udat_format_ffi(fmt, date_ms, buf, cap, ec)
  })
}

///|
pub fn udat_close(fmt : UInt64) -> Unit {
  win32_icu_udat_close_ffi(fmt)
}

///|
/// One-shot `Intl.DateTimeFormat` helper over `udat_*` (`date_ms`: ms since Unix epoch).
pub fn format_date(
  date_ms : Double,
  date_style~ : Int32 = UDAT_MEDIUM,
  time_style~ : Int32 = UDAT_MEDIUM,
  locale~ : String = "",
  tz_id~ : String = "",
  pattern~ : String = "",
) -> String raise @Win32Runtime.Win32Failure {
  let fmt = udat_open(time_style, date_style, locale, tz_id~, pattern~)
  defer udat_close(fmt)
  udat_format(fmt, date_ms)
}

///|
/// Open an ICU `UPluralRules` (`uplrules_openForType`).
pub fn uplrules_open(
  locale : String,
  plural_type~ : Int32 = UPLURAL_TYPE_CARDINAL,
) -> UInt64 raise @Win32Runtime.Win32Failure {
  let ec : FixedArray[Int32] = FixedArray::make(1, 0)
  let loc = @Win32Runtime.to_cstr(locale)
  let rules = win32_icu_uplrules_open_type_ffi(loc, plural_type, ec)
  check_icu_ec(ec[0])
  if rules == 0UL {
    @Win32Runtime.raise_not_implemented()
  }
  rules
}

///|
pub fn uplrules_select(
  rules : UInt64,
  number : Double,
) -> String raise @Win32Runtime.Win32Failure {
  icu_read_utf16(fn(buf, cap, ec) {
    win32_icu_uplrules_select_ffi(rules, number, buf, cap, ec)
  })
}

///|
pub fn uplrules_close(rules : UInt64) -> Unit {
  win32_icu_uplrules_close_ffi(rules)
}

///|
/// One-shot `Intl.PluralRules` helper (`"zero"`, `"one"`, `"two"`, `"few"`, `"many"`, `"other"`).
pub fn plural_select(
  number : Double,
  locale~ : String = "",
  plural_type~ : Int32 = UPLURAL_TYPE_CARDINAL,
) -> String raise @Win32Runtime.Win32Failure {
  let rules = uplrules_open(locale, plural_type~)
  defer uplrules_close(rules)
  uplrules_select(rules, number)
}

///|
/// Open an ICU `UCollator` (`ucol_open`).
pub fn ucol_open(locale : String) -> UInt64 raise @Win32Runtime.Win32Failure {
  let ec : FixedArray[Int32] = FixedArray::make(1, 0)
  let loc = @Win32Runtime.to_cstr(locale)
  let coll = win32_icu_ucol_open_ffi(loc, ec)
  check_icu_ec(ec[0])
  if coll == 0UL {
    @Win32Runtime.raise_not_implemented()
  }
  coll
}

///|
pub fn ucol_strcoll(coll : UInt64, a : String, b : String) -> Int32 {
  win32_icu_ucol_strcoll_ffi(coll, a, b)
}

///|
pub fn ucol_close(coll : UInt64) -> Unit {
  win32_icu_ucol_close_ffi(coll)
}

///|
/// One-shot `Intl.Collator` comparison (`UCOL_LESS=-1`, `UCOL_EQUAL=0`, `UCOL_GREATER=1`).
pub fn collate_compare(
  a : String,
  b : String,
  locale~ : String = "",
) -> Int32 raise @Win32Runtime.Win32Failure {
  let coll = ucol_open(locale)
  defer ucol_close(coll)
  ucol_strcoll(coll, a, b)
}
