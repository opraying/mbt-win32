///|
/// Curated `strsafe.h` constants. `strsafe.rdl` has 0 extern fns (StringCch*
/// helpers are header inline). Expand as callers need.

///|
/// `HRESULT` — end of file reached
pub const STRSAFE_E_END_OF_FILE : Int32 = -2147024858

///|
pub const STRSAFE_E_INSUFFICIENT_BUFFER : Int32 = -2147024774

///|
pub const STRSAFE_E_INVALID_PARAMETER : Int32 = -2147024809

///|
pub const STRSAFE_FILL_BEHIND_NULL : Int32 = 512

///|
pub const STRSAFE_FILL_ON_FAILURE : Int32 = 1024

///|
pub const STRSAFE_IGNORE_NULLS : Int32 = 256

///|
pub const STRSAFE_MAX_CCH : Int32 = 2147483647

///|
pub const STRSAFE_MAX_LENGTH : Int32 = 2147483646

///|
pub const STRSAFE_NO_TRUNCATION : Int32 = 4096

///|
pub const STRSAFE_NULL_ON_FAILURE : Int32 = 2048

///|
pub const STRSAFE_USE_SECURE_CRT : Int32 = 0

///|
pub const STRSAFE_VALID_FLAGS : Int32 = 8191
