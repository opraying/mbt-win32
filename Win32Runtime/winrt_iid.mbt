///|
/// WinRT parameterized-interface IIDs (pure, host-testable).
///
/// A generic WinRT interface instance such as `IAsyncOperation<HSTRING>` has
/// no IID in metadata; its IID is derived from a type *signature* string:
///
///   iid = UUIDv5(namespace = {11f47ad5-7b73-42c0-abae-878b1e16adee},
///                name = UTF-8(signature))
///
/// i.e. SHA-1 over the 16 namespace bytes (RFC 4122 big-endian order) followed
/// by the UTF-8 signature, first 16 hash bytes read big-endian into the GUID
/// fields, version nibble set to 5 and variant bits to `10xx`.
/// Signature grammar (Windows Runtime type system spec, "Guid generation for
/// parameterized types"; same algorithm as windows-rs `windows-core`
/// `imp::sha1` + `GUID::from_signature` and C++/WinRT `guid_of`):
///
/// - `pinterface({generic-iid};arg1;arg2)` for parameterized interfaces /
///   delegates (generic iid = the `[Guid]` of e.g. `IAsyncOperation\`1`)
/// - `rc(Full.Class.Name;{default-interface-iid})` for runtime classes
/// - `{iid}` for non-generic interfaces, `delegate({iid})` for delegates
/// - `string`, `b1`, `i4`, `u4`, `i8`, `u8`, `f4`, `f8`, `g16`,
///   `cinterface(IInspectable)` for fundamental types.

///|
fn sha1_rotl(x : UInt32, n : Int32) -> UInt32 {
  (x << n) | (x >> (32 - n))
}

///|
/// SHA-1 (FIPS 180-4) digest of `data` (20 bytes). Only used for WinRT IID
/// derivation, not for security.
pub fn sha1(data : Bytes) -> Bytes {
  let len = data.length()
  let total = (len + 9 + 63) / 64 * 64
  let msg = FixedArray::make(total, b'\x00')
  for i in 0..<len {
    msg[i] = data[i]
  }
  msg[len] = b'\x80'
  let bitlen = len.to_uint64() * 8UL
  for i in 0..<8 {
    msg[total - 1 - i] = ((bitlen >> (i * 8)) & 0xFFUL).to_byte()
  }
  let h : FixedArray[UInt32] = [
    0x67452301U, 0xEFCDAB89U, 0x98BADCFEU, 0x10325476U, 0xC3D2E1F0U,
  ]
  let w : FixedArray[UInt32] = FixedArray::make(80, 0U)
  let mut off = 0
  while off < total {
    for t in 0..<16 {
      let p = off + t * 4
      w[t] = (msg[p].to_uint() << 24) |
        (msg[p + 1].to_uint() << 16) |
        (msg[p + 2].to_uint() << 8) |
        msg[p + 3].to_uint()
    }
    for t in 16..<80 {
      w[t] = sha1_rotl(w[t - 3] ^ w[t - 8] ^ w[t - 14] ^ w[t - 16], 1)
    }
    let mut a = h[0]
    let mut b = h[1]
    let mut c = h[2]
    let mut d = h[3]
    let mut e = h[4]
    for t in 0..<80 {
      let (f, k) = if t < 20 {
        ((b & c) | ((b ^ 0xFFFFFFFFU) & d), 0x5A827999U)
      } else if t < 40 {
        (b ^ c ^ d, 0x6ED9EBA1U)
      } else if t < 60 {
        ((b & c) | (b & d) | (c & d), 0x8F1BBCDCU)
      } else {
        (b ^ c ^ d, 0xCA62C1D6U)
      }
      let tmp = sha1_rotl(a, 5) + f + e + k + w[t]
      e = d
      d = c
      c = sha1_rotl(b, 30)
      b = a
      a = tmp
    }
    h[0] = h[0] + a
    h[1] = h[1] + b
    h[2] = h[2] + c
    h[3] = h[3] + d
    h[4] = h[4] + e
    off = off + 64
  }
  let out = FixedArray::make(20, b'\x00')
  for i in 0..<5 {
    out[i * 4] = (h[i] >> 24).to_byte()
    out[i * 4 + 1] = ((h[i] >> 16) & 0xFFU).to_byte()
    out[i * 4 + 2] = ((h[i] >> 8) & 0xFFU).to_byte()
    out[i * 4 + 3] = (h[i] & 0xFFU).to_byte()
  }
  Bytes::from_array(out)
}

///|
fn hex_digit(v : Int32) -> Char {
  let d = v & 0xF
  if d < 10 {
    (0x30 + d).unsafe_to_char()
  } else {
    (0x61 + d - 10).unsafe_to_char()
  }
}

///|
/// Lowercase hex of `b` (no separators).
pub fn hex_lower(b : Bytes) -> String {
  let sb = StringBuilder()
  for i in 0..<b.length() {
    let v = b[i].to_int()
    sb.write_char(hex_digit(v >> 4))
    sb.write_char(hex_digit(v))
  }
  sb.to_string()
}

///|
fn write_hex_u(sb : StringBuilder, v : UInt64, digits : Int32) -> Unit {
  let mut i = digits - 1
  while i >= 0 {
    sb.write_char(hex_digit(((v >> (i * 4)) & 0xFUL).to_int()))
    i = i - 1
  }
}

///|
/// Canonical lowercase form `xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx` (no braces).
pub fn Guid::to_string(self : Guid) -> String {
  let sb = StringBuilder()
  write_hex_u(sb, self.data1.to_uint64(), 8)
  sb.write_char('-')
  write_hex_u(sb, self.data2.to_uint64(), 4)
  sb.write_char('-')
  write_hex_u(sb, self.data3.to_uint64(), 4)
  sb.write_char('-')
  for i in 0..<8 {
    if i == 2 {
      sb.write_char('-')
    }
    let v = if i < self.data4.length() { self.data4[i].to_int() } else { 0 }
    sb.write_char(hex_digit(v >> 4))
    sb.write_char(hex_digit(v))
  }
  sb.to_string()
}

///|
fn hex_value(c : Char) -> Int32 {
  if c is ('0'..<='9') {
    c.to_int() - '0'.to_int()
  } else if c is ('a'..<='f') {
    c.to_int() - 'a'.to_int() + 10
  } else if c is ('A'..<='F') {
    c.to_int() - 'A'.to_int() + 10
  } else {
    -1
  }
}

///|
/// Parse `xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx` (case-insensitive, optional
/// surrounding `{}`). Returns `None` on malformed input.
pub fn Guid::parse(s : String) -> Guid? {
  let chars : Array[Char] = []
  for ch in s {
    chars.push(ch)
  }
  let mut start = 0
  let mut end = chars.length()
  if end >= 2 && chars[0] == '{' && chars[end - 1] == '}' {
    start = 1
    end = end - 1
  }
  if end - start != 36 {
    return None
  }
  let nibbles : Array[Int32] = []
  for i in start..<end {
    let pos = i - start
    if pos == 8 || pos == 13 || pos == 18 || pos == 23 {
      if chars[i] != '-' {
        return None
      }
      continue
    }
    let v = hex_value(chars[i])
    if v < 0 {
      return None
    }
    nibbles.push(v)
  }
  let bytes = FixedArray::make(16, b'\x00')
  for i in 0..<16 {
    bytes[i] = (nibbles[i * 2] * 16 + nibbles[i * 2 + 1]).to_byte()
  }
  Some(guid_from_be_bytes(Bytes::from_array(bytes)))
}

///|
/// Build a `Guid` from 16 bytes in RFC 4122 (big-endian field) order.
fn guid_from_be_bytes(b : Bytes) -> Guid {
  let d1 = (b[0].to_uint() << 24) |
    (b[1].to_uint() << 16) |
    (b[2].to_uint() << 8) |
    b[3].to_uint()
  let d2 = ((b[4].to_uint() << 8) | b[5].to_uint()).to_uint16()
  let d3 = ((b[6].to_uint() << 8) | b[7].to_uint()).to_uint16()
  Guid::new(d1, d2, d3, b[8], b[9], b[10], b[11], b[12], b[13], b[14], b[15])
}

///|
/// UTF-8 bytes of `s` without the trailing NUL.
fn utf8_bytes(s : String) -> Bytes {
  let z = to_cstr(s)
  Bytes::from_array(FixedArray::makei(z.length() - 1, i => z[i]))
}

///|
/// WinRT signature of a GUID / non-generic interface: `{xxxxxxxx-...}`.
pub fn winrt_sig_guid(g : Guid) -> String {
  "{" + g.to_string() + "}"
}

///|
/// WinRT signature of a parameterized interface or delegate instance:
/// `pinterface({generic-iid};arg1;...)`.
pub fn winrt_sig_pinterface(
  generic_iid : Guid,
  args : ArrayView[String],
) -> String {
  let sb = StringBuilder()
  sb.write_string("pinterface(")
  sb.write_string(winrt_sig_guid(generic_iid))
  for a in args {
    sb.write_char(';')
    sb.write_string(a)
  }
  sb.write_char(')')
  sb.to_string()
}

///|
/// WinRT signature of a runtime class: `rc(Full.Name;{default-iid})`.
pub fn winrt_sig_rc(class_name : String, default_iid : Guid) -> String {
  "rc(" + class_name + ";" + winrt_sig_guid(default_iid) + ")"
}

///|
/// WinRT signature of a non-generic delegate: `delegate({iid})`.
pub fn winrt_sig_delegate(iid : Guid) -> String {
  "delegate(" + winrt_sig_guid(iid) + ")"
}

///|
/// Signature of `HSTRING` / `String`.
pub const WINRT_SIG_STRING : String = "string"

///|
/// Signature of `Boolean`.
pub const WINRT_SIG_BOOL : String = "b1"

///|
/// Signature of `Int32`.
pub const WINRT_SIG_I32 : String = "i4"

///|
/// Signature of `UInt32`.
pub const WINRT_SIG_U32 : String = "u4"

///|
/// Signature of `Int64`.
pub const WINRT_SIG_I64 : String = "i8"

///|
/// Signature of `UInt64`.
pub const WINRT_SIG_U64 : String = "u8"

///|
/// Signature of `Double`.
pub const WINRT_SIG_F64 : String = "f8"

///|
/// Signature of `Guid`.
pub const WINRT_SIG_GUID : String = "g16"

///|
/// Signature of `IInspectable` / `Object`.
pub const WINRT_SIG_OBJECT : String = "cinterface(IInspectable)"

///|
let signature_iid_cache : Ref[Map[String, Guid]?] = { val: None, }

///|
/// IID of the parameterized instance described by `signature` (UUIDv5 over the
/// WinRT pinterface namespace). Memoized per signature for the process (the
/// SHA-1 costs ~4.5 µs; generated async wrappers ask for the same
/// parameterized handler IIDs on every call); `Guid` is immutable.
pub fn winrt_signature_iid(signature : String) -> Guid {
  let m = match signature_iid_cache.val {
    Some(existing) => existing
    None => {
      let created : Map[String, Guid] = Map([])
      signature_iid_cache.val = Some(created)
      created
    }
  }
  match m.get(signature) {
    Some(g) => g
    None => {
      let g = winrt_signature_iid_uncached(signature)
      m.set(signature, g)
      g
    }
  }
}

///|
fn winrt_signature_iid_uncached(signature : String) -> Guid {
  let ns : FixedArray[Byte] = [
    b'\x11', b'\xf4', b'\x7a', b'\xd5', b'\x7b', b'\x73', b'\x42', b'\xc0', b'\xab',
    b'\xae', b'\x87', b'\x8b', b'\x1e', b'\x16', b'\xad', b'\xee',
  ]
  let sig = utf8_bytes(signature)
  let input = FixedArray::make(16 + sig.length(), b'\x00')
  for i in 0..<16 {
    input[i] = ns[i]
  }
  for i in 0..<sig.length() {
    input[16 + i] = sig[i]
  }
  let h = sha1(Bytes::from_array(input))
  let b = FixedArray::makei(16, i => h[i])
  b[6] = ((b[6].to_int() & 0x0F) | 0x50).to_byte()
  b[8] = ((b[8].to_int() & 0x3F) | 0x80).to_byte()
  guid_from_be_bytes(Bytes::from_array(b))
}

///|
/// IID of `generic<args...>`, e.g.
/// `winrt_parameterized_iid(IAsyncOperation\`1, [WINRT_SIG_STRING])`.
let parameterized_iid_cache : Ref[
  Map[UInt32, Array[(Guid, Array[String], Guid)]]?,
] = { val: None, }

///|
pub fn winrt_parameterized_iid(
  generic_iid : Guid,
  args : ArrayView[String],
) -> Guid {
  // Memoized without building the signature string (formatting the generic
  // GUID dominates once the SHA-1 is cached): bucket by `data1`, compare
  // the GUID and the argument signatures.
  let cache = match parameterized_iid_cache.val {
    Some(existing) => existing
    None => {
      let created : Map[UInt32, Array[(Guid, Array[String], Guid)]] = Map([])
      parameterized_iid_cache.val = Some(created)
      created
    }
  }
  let bucket = match cache.get(generic_iid.data1) {
    Some(b) => b
    None => {
      let b = []
      cache.set(generic_iid.data1, b)
      b
    }
  }
  for e in bucket {
    if e.0 == generic_iid && e.1[:] == args {
      return e.2
    }
  }
  let g = winrt_signature_iid(winrt_sig_pinterface(generic_iid, args))
  bucket.push((generic_iid, args.to_owned(), g))
  g
}
