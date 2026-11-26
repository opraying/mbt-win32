///|
/// Win32 nullable pointer ABI: addresses are `UInt64`, `0` means NULL.
/// Use with generated params for PSTR/LPCWSTR/PVOID/LPSECURITY_ATTRIBUTES/…
///
/// # Pointer helpers
///
/// | Helper | Buffer contents | Typical Win32 type |
/// | --- | --- | --- |
/// | `null_ptr()` | — | optional NULL (`0`) |
/// | `bytes_ptr(b)` | any byte buffer | `PVOID` / out-struct / `PDWORD` scratch |
/// | `cstr_ptr(b)` | UTF-8 / ANSI bytes + trailing `0` byte | `LPCSTR` / `PSTR` |
/// | `wide_cstr_ptr(b)` | UTF-16LE code units + trailing `0x0000` | `LPCWSTR` / `PCWSTR` |
///
/// All non-null helpers return the **data address** of a live `Bytes` value.
/// The caller **must** keep that `Bytes` alive for the entire Win32 call that
/// consumes the address (and any async/out use that reads it later). Dropping
/// or letting the `Bytes` go out of scope makes the `UInt64` a dangling pointer.
///
/// `cstr_ptr` / `wide_cstr_ptr` do **not** append a terminator — include it in
/// the buffer (e.g. `b"kernel32.dll\x00"`, or UTF-16LE `b"\x68\x00\x69\x00\x00\x00"`
/// for `L"hi"`). Odd-length buffers for `wide_cstr_ptr` are invalid UTF-16; the
/// helper still returns the address (Win32 will mis-read).

///|
/// The `NULL` pointer argument (`0UL`).
pub fn null_ptr() -> UInt64 {
  0UL
}

///|
#borrow(b)
extern "C" fn win32_bytes_ptr(b : Bytes) -> UInt64 = "win32_bytes_ptr"

///|
/// Data pointer of a `Bytes` buffer (out-structs, `PDWORD` scratch, raw `PVOID`).
/// Caller must keep `b` alive across the Win32 call that consumes the address.
///
/// Same underlying address as `cstr_ptr` / `wide_cstr_ptr`; use those names when
/// the buffer is a C string so call sites document the encoding.
pub fn bytes_ptr(b : Bytes) -> UInt64 {
  win32_bytes_ptr(b)
}

///|
/// Pointer to a NUL-terminated **narrow** C string stored in `Bytes`.
///
/// Include a trailing `0` byte (e.g. `b"kernel32.dll\x00"`). Encoding is
/// whatever the `*A` API expects (usually the active ANSI/OEM code page, or
/// UTF-8 for well-behaved modern call sites). For UTF-16 `*W` APIs use
/// `wide_cstr_ptr`.
pub fn cstr_ptr(b : Bytes) -> UInt64 {
  win32_bytes_ptr(b)
}

///|
/// Pointer to a NUL-terminated **UTF-16LE** wide string stored in `Bytes`.
///
/// Layout: little-endian `u16` code units, then a `0x0000` terminator
/// (two zero bytes). Example for `L"hi"`: `b"\x68\x00\x69\x00\x00\x00"`.
/// Length in bytes is therefore always even. Used for `LPCWSTR` / `PCWSTR` /
/// `LPWSTR` parameters that the generator maps to `UInt64`.
pub fn wide_cstr_ptr(b : Bytes) -> UInt64 {
  win32_bytes_ptr(b)
}

///|
/// `wide_cstr_ptr` for an optional UTF-16 C string: `None` -> `NULL` (`0`).
pub fn wide_cstr_ptr_opt(b : Bytes?) -> UInt64 {
  match b {
    Some(x) => wide_cstr_ptr(x)
    None => 0UL
  }
}

///|
/// `bytes_ptr` for an optional caller buffer: `None` -> `NULL` (`0`).
pub fn bytes_ptr_opt(b : Bytes?) -> UInt64 {
  match b {
    Some(x) => bytes_ptr(x)
    None => 0UL
  }
}

///|
/// `cstr_ptr` for an optional narrow C string: `None` -> `NULL` (`0`).
pub fn cstr_ptr_opt(b : Bytes?) -> UInt64 {
  match b {
    Some(x) => cstr_ptr(x)
    None => 0UL
  }
}
