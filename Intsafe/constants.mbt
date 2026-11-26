///|
/// Curated `intsafe.h` constants. `intsafe.rdl` has 0 extern fns (arithmetic
/// helpers are header inline). Pointer-sized values are **x64**.

///|
pub const BYTE_ERROR : Int32 = 255

///|
pub const BYTE_MAX : Int32 = 255

///|
pub const DWORD_ERROR : UInt32 = 4294967295U

///|
pub const INT16_ERROR : Int32 = -1

///|
pub const INT16_MAX : Int32 = 32767

///|
pub const INT16_MIN : Int32 = -32768

///|
pub const INT32_ERROR : Int32 = -1

///|
pub const INT32_MAX : Int32 = 2147483647

///|
pub const INT32_MIN : Int32 = -2147483648

///|
pub const INT8_ERROR : Int32 = -1

///|
pub const INT8_MAX : Int32 = 127

///|
pub const INT8_MIN : Int32 = -128

///|
pub const INT_ERROR : Int32 = -1

///|
pub const INTSAFE_E_ARITHMETIC_OVERFLOW : Int32 = -2147024362

///|
/// x64 `UINT_PTR` / `SIZE_T` max
pub const UINT_PTR_MAX : UInt64 = 18446744073709551615UL

///|
pub const SIZE_T_MAX : UInt64 = 18446744073709551615UL

///|
pub const DWORD64_MAX : UInt64 = 18446744073709551615UL
