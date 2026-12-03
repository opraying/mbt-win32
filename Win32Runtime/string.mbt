///|
/// UTF-16LE (`LPCWSTR`/`LPWSTR`) and NUL-terminated UTF-8 (`LPCSTR`/`LPSTR`)
/// string codecs + lifetime-safe scoped helpers.
///
/// MoonBit `String` is UTF-16 internally (`s[i]` yields a `UInt16` code unit),
/// so `to_wide_cstr` / `from_wide_slice` preserve BMP and surrogate pairs 1:1.

///|
extern "C" fn win32_ptr_cstr_len_ffi(addr : UInt64, max_len : Int32) -> Int32 = "win32_ptr_cstr_len"

///|
extern "C" fn win32_ptr_wcstr_len_ffi(
  addr : UInt64,
  max_units : Int32,
) -> Int32 = "win32_ptr_wcstr_len"

///|
#borrow(s)
extern "C" fn win32_string_to_wide_cstr_ffi(s : String) -> Bytes = "win32_string_to_wide_cstr"

///|
#borrow(b)
extern "C" fn win32_wide_slice_to_string_ffi(
  b : Bytes,
  code_units : Int32,
) -> String = "win32_wide_slice_to_string"

///|
#borrow(b)
extern "C" fn win32_wide_bytes_slice_to_string_ffi(
  b : Bytes,
  offset : Int32,
  byte_len : Int32,
) -> String = "win32_wide_bytes_slice_to_string"

///|
#borrow(b)
extern "C" fn win32_wide_fixed_slice_to_string_ffi(
  b : FixedArray[Byte],
  code_units : Int32,
) -> String = "win32_wide_slice_to_string"

///|
#borrow(b)
extern "C" fn win32_wide_cstr_to_string_ffi(b : Bytes) -> String = "win32_wide_cstr_to_string"

///|
extern "C" fn win32_ptr_read_wide_string_ffi(
  addr : UInt64,
  units : Int32,
) -> String = "win32_ptr_read_wide_string"

///|
#borrow(s)
extern "C" fn win32_string_wide_ptr_ffi(s : String) -> UInt64 = "win32_string_wide_ptr"

///|
/// Raw NUL-terminated UTF-16LE (`LPCWSTR`) payload address of a MoonBit `String`
/// with zero allocations and zero copies.
/// Caller must keep `s` alive with `defer keep_alive_string(s)` until the callee
/// finishes reading the pointer.
pub fn string_wide_ptr(s : String) -> UInt64 {
  win32_string_wide_ptr_ffi(s)
}

///|
/// Encode a MoonBit `String` as NUL-terminated UTF-16LE `Bytes` (for `*W` APIs).
/// Uses a single-allocation C `memcpy` directly from MoonBit's UTF-16LE string payload.
pub fn to_wide_cstr(s : String) -> Bytes {
  win32_string_to_wide_cstr_ffi(s)
}

///|
/// Decode `code_units` UTF-16LE code units from `b` into a MoonBit `String`.
/// Stops early if `b` is shorter than `code_units * 2`.
/// Uses a single-allocation C `memcpy` directly into MoonBit's UTF-16LE string payload.
pub fn from_wide_slice(b : Bytes, code_units : Int32) -> String {
  if code_units <= 0 {
    return ""
  }
  win32_wide_slice_to_string_ffi(b, code_units)
}

///|
/// Decode a UTF-16LE `BytesView` directly into a MoonBit `String` without
/// copying the slice into an intermediate `Bytes`. Trailing odd byte (if any)
/// is ignored.
pub fn from_wide_bytes_view(b : BytesView) -> String {
  let byte_len = b.length()
  if byte_len < 2 {
    return ""
  }
  win32_wide_bytes_slice_to_string_ffi(b.data(), b.start_offset(), byte_len)
}

///|
/// Decode `code_units` UTF-16LE code units directly from a `FixedArray[Byte]`
/// buffer without copying into an intermediate `Bytes`.
pub fn from_wide_fixed_slice(
  b : FixedArray[Byte],
  code_units : Int32,
) -> String {
  if code_units <= 0 {
    return ""
  }
  win32_wide_fixed_slice_to_string_ffi(b, code_units)
}

///|
/// Decode a NUL-terminated UTF-16LE `Bytes` buffer into a MoonBit `String`
/// (stops at the first `0x0000` or the end of `b`; single C scan + `memcpy`).
pub fn from_wide_cstr(b : Bytes) -> String {
  win32_wide_cstr_to_string_ffi(b)
}

///|
/// Encode a MoonBit `String` as NUL-terminated UTF-8 `Bytes` (for `*A` / UTF-8 APIs).
pub fn to_cstr(s : String) -> Bytes {
  let out : Array[Byte] = []
  for ch in s {
    let cp = ch.to_int()
    if cp < 0x80 {
      out.push(cp.to_byte())
    } else if cp < 0x800 {
      out.push((0xC0 | (cp >> 6)).to_byte())
      out.push((0x80 | (cp & 0x3F)).to_byte())
    } else if cp < 0x10000 {
      out.push((0xE0 | (cp >> 12)).to_byte())
      out.push((0x80 | ((cp >> 6) & 0x3F)).to_byte())
      out.push((0x80 | (cp & 0x3F)).to_byte())
    } else {
      out.push((0xF0 | (cp >> 18)).to_byte())
      out.push((0x80 | ((cp >> 12) & 0x3F)).to_byte())
      out.push((0x80 | ((cp >> 6) & 0x3F)).to_byte())
      out.push((0x80 | (cp & 0x3F)).to_byte())
    }
  }
  out.push(b'\x00')
  Bytes::from_array(out)
}

///|
#borrow(b)
extern "C" fn win32_wide_fixed_to_string_ffi(b : FixedArray[Byte]) -> String = "win32_wide_cstr_to_string"

///|
/// `from_wide_cstr` over a caller buffer filled by a wrapper's `[Out] PWSTR`
/// parameter (stops at the first `0x0000` or the end of `b`; no copy).
pub fn from_wide_fixed(b : FixedArray[Byte]) -> String {
  win32_wide_fixed_to_string_ffi(b)
}

///|
/// `from_cstr` (NUL-terminated UTF-8) over a caller buffer filled by a
/// wrapper's `[Out] PSTR` parameter (decodes directly without allocating an
/// intermediate `Bytes` copy).
pub fn from_cstr_fixed(b : FixedArray[Byte]) -> String {
  let mut n = 0
  while n < b.length() && b[n] != b'\x00' {
    n = n + 1
  }
  if n <= 0 {
    return ""
  }
  decode_utf8_lossy(n, i => b[i])
}

///|
/// Decode `len` UTF-8 bytes from `b` into a MoonBit `String`.
/// Invalid byte sequences are replaced with U+FFFD.
pub fn from_cstr_slice(b : Bytes, len : Int32) -> String {
  let n = if len < b.length() { len } else { b.length() }
  if n <= 0 {
    return ""
  }
  decode_utf8_lossy(n, i => b[i])
}

///|
fn decode_utf8_lossy(n : Int32, byte_at : (Int32) -> Byte) -> String {
  let sb = StringBuilder()
  let mut i = 0
  while i < n {
    let b0 = byte_at(i).to_int()
    if b0 < 0x80 {
      sb.write_char(Int32::unsafe_to_char(b0))
      i = i + 1
    } else if (b0 & 0xE0) == 0xC0 && i + 1 < n {
      let b1 = byte_at(i + 1).to_int()
      if (b1 & 0xC0) == 0x80 {
        let cp = ((b0 & 0x1F) << 6) | (b1 & 0x3F)
        sb.write_char(Int32::unsafe_to_char(cp))
        i = i + 2
      } else {
        sb.write_char('\u{FFFD}')
        i = i + 1
      }
    } else if (b0 & 0xF0) == 0xE0 && i + 2 < n {
      let b1 = byte_at(i + 1).to_int()
      let b2 = byte_at(i + 2).to_int()
      if (b1 & 0xC0) == 0x80 && (b2 & 0xC0) == 0x80 {
        let cp = ((b0 & 0x0F) << 12) | ((b1 & 0x3F) << 6) | (b2 & 0x3F)
        sb.write_char(Int32::unsafe_to_char(cp))
        i = i + 3
      } else {
        sb.write_char('\u{FFFD}')
        i = i + 1
      }
    } else if (b0 & 0xF8) == 0xF0 && i + 3 < n {
      let b1 = byte_at(i + 1).to_int()
      let b2 = byte_at(i + 2).to_int()
      let b3 = byte_at(i + 3).to_int()
      if (b1 & 0xC0) == 0x80 && (b2 & 0xC0) == 0x80 && (b3 & 0xC0) == 0x80 {
        let cp = ((b0 & 0x07) << 18) |
          ((b1 & 0x3F) << 12) |
          ((b2 & 0x3F) << 6) |
          (b3 & 0x3F)
        sb.write_char(Int32::unsafe_to_char(cp))
        i = i + 4
      } else {
        sb.write_char('\u{FFFD}')
        i = i + 1
      }
    } else {
      sb.write_char('\u{FFFD}')
      i = i + 1
    }
  }
  sb.to_string()
}

///|
/// Decode a NUL-terminated UTF-8 `Bytes` buffer into a MoonBit `String`.
pub fn from_cstr(b : Bytes) -> String {
  let mut n = 0
  while n < b.length() && b[n] != b'\x00' {
    n = n + 1
  }
  from_cstr_slice(b, n)
}

///|
/// Run `f` with a zero-copy NUL-terminated UTF-16LE `LPCWSTR` address pointing
/// directly at `s`'s UTF-16 payload, keeping `s` alive until `f` returns (even
/// if `f` raises).
pub fn[T] with_wide_cstr(s : String, f : (UInt64) -> T raise?) -> T raise? {
  defer keep_alive_string(s)
  f(string_wide_ptr(s))
}

///|
/// Run `f` with a NUL-terminated UTF-8 `LPCSTR` address, keeping the
/// underlying `Bytes` buffer alive until `f` returns (even if `f` raises).
pub fn[T] with_cstr(s : String, f : (UInt64) -> T raise?) -> T raise? {
  let buf = to_cstr(s)
  defer keep_alive(buf)
  f(cstr_ptr(buf))
}

///|
/// Read a NUL-terminated UTF-16LE string from a raw `LPCWSTR` address.
pub fn ptr_read_wide_cstr(addr : UInt64, max_units~ : Int32 = 65536) -> String {
  if addr == 0UL || max_units <= 0 {
    return ""
  }
  let units = win32_ptr_wcstr_len_ffi(addr, max_units)
  if units <= 0 {
    return ""
  }
  win32_ptr_read_wide_string_ffi(addr, units)
}

///|
/// Read a NUL-terminated UTF-8 string from a raw `LPCSTR` address.
pub fn ptr_read_cstr(addr : UInt64, max_bytes~ : Int32 = 65536) -> String {
  if addr == 0UL || max_bytes <= 0 {
    return ""
  }
  let len = win32_ptr_cstr_len_ffi(addr, max_bytes)
  if len <= 0 {
    return ""
  }
  let raw = ptr_read_bytes(addr, len)
  from_cstr_slice(raw, len)
}

///|
#borrow(buf)
extern "C" fn win32_user_default_locale_name_ffi(
  buf : FixedArray[Byte],
  buf_units : Int32,
) -> Int32 = "win32_user_default_locale_name"

///|
extern "C" fn win32_system_is_dark_mode_ffi() -> Int32 = "win32_system_is_dark_mode"

///|
extern "C" fn win32_is_reduce_motion_enabled_ffi() -> Int32 = "win32_is_reduce_motion_enabled"

///|
extern "C" fn win32_now_ns_ffi() -> Int64 = "win32_test_now_ns"

///|
/// Query the current user's default locale name (`GetUserDefaultLocaleName`,
/// e.g. `"en-US"`). Raises `Win32Failure` on error or off Windows.
pub fn user_default_locale_name() -> String raise Win32Failure {
  let cap = 85 // LOCALE_NAME_MAX_LENGTH
  let buf = FixedArray::make(cap * 2, b'\x00')
  let n = win32_user_default_locale_name_ffi(buf, cap)
  if n < 0 {
    raise_not_implemented()
  }
  if n == 0 {
    raise Win32ErrorCode(get_last_error())
  }
  from_wide_fixed(buf)
}

///|
/// Whether Windows app dark mode is enabled (`AppsUseLightTheme == 0`).
/// Returns `false` if the registry value is absent or off Windows.
pub fn system_is_dark_mode() -> Bool {
  win32_system_is_dark_mode_ffi() != 0
}

///|
/// Whether client-area animations are disabled (`SPI_GETCLIENTAREAANIMATION == FALSE`).
/// Returns `false` off Windows.
pub fn is_reduce_motion_enabled() -> Bool {
  win32_is_reduce_motion_enabled_ffi() != 0
}

///|
/// Monotonic clock timestamp in milliseconds (`QueryPerformanceCounter` on Windows,
/// `CLOCK_MONOTONIC` on POSIX).
pub fn monotonic_ms() -> Double {
  win32_now_ns_ffi().to_double() / 1_000_000.0
}
