///|
/// By-value struct ABI helpers (MSVC x64), used by generated Sys code.
///
/// * Structs of size 1/2/4/8 travel in one integer register as their raw
///   little-endian bytes (even when the fields are `FLOAT`s): `struct_arg`
///   packs a `Bytes` struct value into those bits, `struct_from_bits` unpacks
///   a returned register into `Bytes`.
/// * Other sizes are passed by a hidden pointer to a caller-owned copy
///   (`struct_copy`); the callee may modify that copy.
/// * By-value struct returns: COM methods always use a hidden return pointer
///   (2nd arg after `this`); flat functions use one (1st arg) unless the size
///   is 1/2/4/8. `struct_alloc` makes the zeroed buffer the callee fills.

///|
/// Pack the first `size` (≤ 8) bytes of `b` little-endian into register bits.
/// Missing bytes (when `b` is shorter than `size`) read as zero.
pub fn struct_arg(b : Bytes, size : Int32) -> UInt64 {
  let n = if size > 8 { 8 } else { size }
  let mut v = 0UL
  let mut i = 0
  while i < n {
    if i < b.length() {
      v = v | (b[i].to_uint64() << (8 * i))
    }
    i = i + 1
  }
  v
}

///|
/// `struct_arg` over a `FixedArray[Byte]` scratch buffer (no `Bytes` copy).
pub fn struct_arg_fixed(b : FixedArray[Byte], size : Int32) -> UInt64 {
  let n = if size > 8 { 8 } else { size }
  let mut v = 0UL
  for i in 0..<n {
    if i < b.length() {
      v = v | (b[i].to_uint64() << (8 * i))
    }
  }
  v
}

///|
/// Unpack `size` (≤ 8) little-endian bytes of a returned register into `Bytes`.
pub fn struct_from_bits(bits : UInt64, size : Int32) -> Bytes {
  let n = if size > 8 { 8 } else if size < 0 { 0 } else { size }
  let buf = FixedArray::make(n, b'\x00')
  let mut i = 0
  while i < n {
    buf[i] = ((bits >> (8 * i)) & 0xFFUL).to_byte()
    i = i + 1
  }
  Bytes::from_array(buf)
}

///|
/// Fresh zero-padded (or truncated) `size`-byte copy of `b`: the caller copy
/// a by-value struct argument larger than 8 bytes is passed through.
pub fn struct_copy(b : Bytes, size : Int32) -> Bytes {
  let n = if size < 0 { 0 } else { size }
  let buf = FixedArray::make(n, b'\x00')
  let mut i = 0
  while i < n && i < b.length() {
    buf[i] = b[i]
    i = i + 1
  }
  Bytes::from_array(buf)
}

///|
/// Zeroed `size`-byte buffer for a hidden struct return pointer.
pub fn struct_alloc(size : Int32) -> Bytes {
  Bytes::make(if size < 0 { 0 } else { size }, b'\x00')
}

///|
/// Read a little-endian `FLOAT` (e.g. a `D2D1_SIZE_F` field).
pub fn read_f32_le(b : Bytes, off : Int32) -> Float {
  Float::reinterpret_from_uint(read_u32_le(b, off))
}

///|
/// Read a little-endian `DOUBLE`.
pub fn read_f64_le(b : Bytes, off : Int32) -> Double {
  read_u64_le(b, off).reinterpret_as_double()
}

///|
/// Write a little-endian `FLOAT`.
pub fn write_f32_le(buf : FixedArray[Byte], off : Int32, v : Float) -> Unit {
  write_u32_le(buf, off, v.reinterpret_as_uint())
}

///|
/// Write a little-endian `DOUBLE`.
pub fn write_f64_le(buf : FixedArray[Byte], off : Int32, v : Double) -> Unit {
  write_u64_le(buf, off, v.reinterpret_as_uint64())
}

///|
/// `read_f32_le` over a `FixedArray[Byte]` scratch buffer (no `Bytes` copy).
pub fn read_f32_le_fixed(b : FixedArray[Byte], off : Int32) -> Float {
  Float::reinterpret_from_uint(read_u32_le_fixed(b, off))
}

///|
/// `read_f64_le` over a `FixedArray[Byte]` scratch buffer (no `Bytes` copy).
pub fn read_f64_le_fixed(b : FixedArray[Byte], off : Int32) -> Double {
  read_u64_le_fixed(b, off).reinterpret_as_double()
}
