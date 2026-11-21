///|
/// Typed helpers over Icu sys bindings.
/// Character property queries → `Bool`; case/digit helpers pass through.

#cfg(platform="windows")
pub fn char_digit_value(c : Int32) -> Int32 {
  u_char_digit_value(c)
}

#cfg(not(platform="windows"))
pub fn char_digit_value(c : Int32) -> Int32 {
  ignore(c)
  0
}

#cfg(platform="windows")
pub fn char_type(c : Int32) -> Byte {
  u_char_type(c)
}

#cfg(not(platform="windows"))
pub fn char_type(c : Int32) -> Byte {
  ignore(c)
  0
}

#cfg(platform="windows")
pub fn fold_case(c : Int32, options : UInt32) -> Int32 {
  u_fold_case(c, options)
}

#cfg(not(platform="windows"))
pub fn fold_case(c : Int32, options : UInt32) -> Int32 {
  ignore(c)
  ignore(options)
  0
}

#cfg(platform="windows")
pub fn has_binary_property(c : Int32, which : Int32) -> Bool {
  u_has_binary_property(c, which).to_int() != 0
}

#cfg(not(platform="windows"))
pub fn has_binary_property(c : Int32, which : Int32) -> Bool {
  ignore(c)
  ignore(which)
  false
}

#cfg(platform="windows")
pub fn is_u_white_space(c : Int32) -> Bool {
  u_is_u_white_space(c).to_int() != 0
}

#cfg(not(platform="windows"))
pub fn is_u_white_space(c : Int32) -> Bool {
  ignore(c)
  false
}

#cfg(platform="windows")
pub fn is_alpha(c : Int32) -> Bool {
  u_isalpha(c).to_int() != 0
}

#cfg(not(platform="windows"))
pub fn is_alpha(c : Int32) -> Bool {
  ignore(c)
  false
}

#cfg(platform="windows")
pub fn is_digit(c : Int32) -> Bool {
  u_isdigit(c).to_int() != 0
}

#cfg(not(platform="windows"))
pub fn is_digit(c : Int32) -> Bool {
  ignore(c)
  false
}

#cfg(platform="windows")
pub fn strcmp(s1 : UInt64, s2 : UInt64) -> Int32 {
  u_strcmp(s1, s2)
}

#cfg(not(platform="windows"))
pub fn strcmp(s1 : UInt64, s2 : UInt64) -> Int32 {
  ignore(s1)
  ignore(s2)
  0
}

#cfg(platform="windows")
pub fn strlen(s : UInt64) -> Int32 {
  u_strlen(s)
}

#cfg(not(platform="windows"))
pub fn strlen(s : UInt64) -> Int32 {
  ignore(s)
  0
}

#cfg(platform="windows")
pub fn to_lower(c : Int32) -> Int32 {
  u_tolower(c)
}

#cfg(not(platform="windows"))
pub fn to_lower(c : Int32) -> Int32 {
  ignore(c)
  0
}

#cfg(platform="windows")
pub fn to_upper(c : Int32) -> Int32 {
  u_toupper(c)
}

#cfg(not(platform="windows"))
pub fn to_upper(c : Int32) -> Int32 {
  ignore(c)
  0
}

///| Deepen additions

#cfg(platform="windows")
pub fn try_u_isspace(c : Int32) -> Bool {
  u_isspace(c).to_int() != 0
}

#cfg(not(platform="windows"))
pub fn try_u_isspace(c : Int32) -> Bool {
  ignore(c)
  false
}

#cfg(platform="windows")
pub fn try_u_isblank(c : Int32) -> Bool {
  u_isblank(c).to_int() != 0
}

#cfg(not(platform="windows"))
pub fn try_u_isblank(c : Int32) -> Bool {
  ignore(c)
  false
}

#cfg(platform="windows")
pub fn try_u_ispunct(c : Int32) -> Bool {
  u_ispunct(c).to_int() != 0
}

#cfg(not(platform="windows"))
pub fn try_u_ispunct(c : Int32) -> Bool {
  ignore(c)
  false
}

#cfg(platform="windows")
pub fn try_u_isalnum(c : Int32) -> Bool {
  u_isalnum(c).to_int() != 0
}

#cfg(not(platform="windows"))
pub fn try_u_isalnum(c : Int32) -> Bool {
  ignore(c)
  false
}

#cfg(platform="windows")
pub fn try_u_isupper(c : Int32) -> Bool {
  u_isupper(c).to_int() != 0
}

#cfg(not(platform="windows"))
pub fn try_u_isupper(c : Int32) -> Bool {
  ignore(c)
  false
}

#cfg(platform="windows")
pub fn try_u_islower(c : Int32) -> Bool {
  u_islower(c).to_int() != 0
}

#cfg(not(platform="windows"))
pub fn try_u_islower(c : Int32) -> Bool {
  ignore(c)
  false
}

#cfg(platform="windows")
pub fn try_u_totitle(c : Int32) -> Int32 {
  u_totitle(c)
}

#cfg(not(platform="windows"))
pub fn try_u_totitle(c : Int32) -> Int32 {
  ignore(c)
  0
}

#cfg(platform="windows")
pub fn try_u_char_direction(c : Int32) -> Int32 {
  u_char_direction(c)
}

#cfg(not(platform="windows"))
pub fn try_u_char_direction(c : Int32) -> Int32 {
  ignore(c)
  0
}

#cfg(platform="windows")
pub fn try_u_char_mirror(c : Int32) -> Int32 {
  u_char_mirror(c)
}

#cfg(not(platform="windows"))
pub fn try_u_char_mirror(c : Int32) -> Int32 {
  ignore(c)
  0
}

#cfg(platform="windows")
pub fn try_u_get_combining_class(c : Int32) -> Byte {
  u_get_combining_class(c)
}

#cfg(not(platform="windows"))
pub fn try_u_get_combining_class(c : Int32) -> Byte {
  ignore(c)
  0
}

#cfg(platform="windows")
pub fn try_u_digit(ch : Int32, radix : Byte) -> Int32 {
  u_digit(ch, radix)
}

#cfg(not(platform="windows"))
pub fn try_u_digit(ch : Int32, radix : Byte) -> Int32 {
  ignore(ch)
  ignore(radix)
  0
}

#cfg(platform="windows")
pub fn try_u_for_digit(digit : Int32, radix : Byte) -> Int32 {
  u_for_digit(digit, radix)
}

#cfg(not(platform="windows"))
pub fn try_u_for_digit(digit : Int32, radix : Byte) -> Int32 {
  ignore(digit)
  ignore(radix)
  0
}
