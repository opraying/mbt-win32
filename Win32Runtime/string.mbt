///|
/// UTF-16LE (`LPCWSTR`/`LPWSTR`) and NUL-terminated UTF-8 (`LPCSTR`/`LPSTR`)
/// string codecs + lifetime-safe scoped helpers.
///
/// MoonBit `String` is UTF-16 internally (`s[i]` yields a `UInt16` code unit),
/// so `to_wide_cstr` / `from_wide_slice` preserve BMP and surrogate pairs 1:1.

///|
extern "C" fn win32_ptr_cstr_len_ffi(addr : UInt64, max_len : Int) -> Int = "win32_ptr_cstr_len"

///|
extern "C" fn win32_ptr_wcstr_len_ffi(addr : UInt64, max_units : Int) -> Int = "win32_ptr_wcstr_len"

///|
/// Encode a MoonBit `String` as NUL-terminated UTF-16LE `Bytes` (for `*W` APIs).
pub fn to_wide_cstr(s : String) -> Bytes {
  let n = s.length()
  let buf = FixedArray::make((n + 1) * 2, b'\x00')
  let mut i = 0
  while i < n {
    let u = s[i]
    buf[i * 2] = (u.to_int() & 0xFF).to_byte()
    buf[i * 2 + 1] = ((u.to_int() >> 8) & 0xFF).to_byte()
    i = i + 1
  }
  // Trailing 0x0000 already zero-initialized.
  Bytes::from_array(buf)
}

///|
/// Decode `code_units` UTF-16LE code units from `b` into a MoonBit `String`.
/// Stops early if `b` is shorter than `code_units * 2`.
pub fn from_wide_slice(b : Bytes, code_units : Int) -> String {
  let avail = b.length() / 2
  let n = if code_units < avail { code_units } else { avail }
  if n <= 0 {
    return ""
  }
  let sb = StringBuilder()
  let mut i = 0
  while i < n {
    let u = b[i * 2].to_int() | (b[i * 2 + 1].to_int() << 8)
    // Reconstruct supplementary code points from valid surrogate pairs.
    if u >= 0xD800 && u <= 0xDBFF && i + 1 < n {
      let lo = b[(i + 1) * 2].to_int() | (b[(i + 1) * 2 + 1].to_int() << 8)
      if lo >= 0xDC00 && lo <= 0xDFFF {
        let cp = 0x10000 + ((u - 0xD800) << 10) + (lo - 0xDC00)
        sb.write_char(Int::unsafe_to_char(cp))
        i = i + 2
        continue
      }
    }
    sb.write_char(Int::unsafe_to_char(u))
    i = i + 1
  }
  sb.to_string()
}

///|
/// Decode a NUL-terminated UTF-16LE `Bytes` buffer into a MoonBit `String`.
pub fn from_wide_cstr(b : Bytes) -> String {
  let max_units = b.length() / 2
  let mut n = 0
  while n < max_units {
    if b[n * 2] == b'\x00' && b[n * 2 + 1] == b'\x00' {
      break
    }
    n = n + 1
  }
  from_wide_slice(b, n)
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
/// Decode `len` UTF-8 bytes from `b` into a MoonBit `String`.
/// Invalid byte sequences are replaced with U+FFFD.
pub fn from_cstr_slice(b : Bytes, len : Int) -> String {
  let n = if len < b.length() { len } else { b.length() }
  if n <= 0 {
    return ""
  }
  let sb = StringBuilder()
  let mut i = 0
  while i < n {
    let b0 = b[i].to_int()
    if b0 < 0x80 {
      sb.write_char(Int::unsafe_to_char(b0))
      i = i + 1
    } else if (b0 & 0xE0) == 0xC0 && i + 1 < n {
      let b1 = b[i + 1].to_int()
      if (b1 & 0xC0) == 0x80 {
        let cp = ((b0 & 0x1F) << 6) | (b1 & 0x3F)
        sb.write_char(Int::unsafe_to_char(cp))
        i = i + 2
      } else {
        sb.write_char('\u{FFFD}')
        i = i + 1
      }
    } else if (b0 & 0xF0) == 0xE0 && i + 2 < n {
      let b1 = b[i + 1].to_int()
      let b2 = b[i + 2].to_int()
      if (b1 & 0xC0) == 0x80 && (b2 & 0xC0) == 0x80 {
        let cp = ((b0 & 0x0F) << 12) | ((b1 & 0x3F) << 6) | (b2 & 0x3F)
        sb.write_char(Int::unsafe_to_char(cp))
        i = i + 3
      } else {
        sb.write_char('\u{FFFD}')
        i = i + 1
      }
    } else if (b0 & 0xF8) == 0xF0 && i + 3 < n {
      let b1 = b[i + 1].to_int()
      let b2 = b[i + 2].to_int()
      let b3 = b[i + 3].to_int()
      if (b1 & 0xC0) == 0x80 && (b2 & 0xC0) == 0x80 && (b3 & 0xC0) == 0x80 {
        let cp = ((b0 & 0x07) << 18) |
          ((b1 & 0x3F) << 12) |
          ((b2 & 0x3F) << 6) |
          (b3 & 0x3F)
        sb.write_char(Int::unsafe_to_char(cp))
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
/// Run `f` with a NUL-terminated UTF-16LE `LPCWSTR` address, keeping the
/// underlying `Bytes` buffer alive until `f` returns (even if `f` raises).
pub fn[T] with_wide_cstr(s : String, f : (UInt64) -> T raise?) -> T raise? {
  let buf = to_wide_cstr(s)
  defer keep_alive(buf)
  f(wide_cstr_ptr(buf))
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
pub fn ptr_read_wide_cstr(addr : UInt64, max_units? : Int = 65536) -> String {
  if addr == 0UL || max_units <= 0 {
    return ""
  }
  let units = win32_ptr_wcstr_len_ffi(addr, max_units)
  if units <= 0 {
    return ""
  }
  let raw = ptr_read_bytes(addr, units * 2)
  from_wide_slice(raw, units)
}

///|
/// Read a NUL-terminated UTF-8 string from a raw `LPCSTR` address.
pub fn ptr_read_cstr(addr : UInt64, max_bytes? : Int = 65536) -> String {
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
