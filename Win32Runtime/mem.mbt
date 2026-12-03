///|
/// Little-endian buffer codecs and raw pointer read/write primitives
/// (mirrors objc2 `Ptr` / `ptr_read_ptr` / `ptr_offset`).

///|
#borrow(b)
extern "C" fn win32_keep_alive_ffi(b : Bytes) -> Unit = "win32_keep_alive"

///|
#borrow(b)
extern "C" fn win32_fixed_bytes_ptr_ffi(b : FixedArray[Byte]) -> UInt64 = "win32_fixed_bytes_ptr"

///|
extern "C" fn win32_ptr_read_u8_ffi(addr : UInt64) -> UInt32 = "win32_ptr_read_u8"

///|
extern "C" fn win32_ptr_read_u16_ffi(addr : UInt64) -> UInt32 = "win32_ptr_read_u16"

///|
extern "C" fn win32_ptr_read_u32_ffi(addr : UInt64) -> UInt32 = "win32_ptr_read_u32"

///|
extern "C" fn win32_ptr_read_u64_ffi(addr : UInt64) -> UInt64 = "win32_ptr_read_u64"

///|
extern "C" fn win32_ptr_write_u8_ffi(addr : UInt64, v : UInt32) -> Unit = "win32_ptr_write_u8"

///|
extern "C" fn win32_ptr_write_u16_ffi(addr : UInt64, v : UInt32) -> Unit = "win32_ptr_write_u16"

///|
extern "C" fn win32_ptr_write_u32_ffi(addr : UInt64, v : UInt32) -> Unit = "win32_ptr_write_u32"

///|
extern "C" fn win32_ptr_write_u64_ffi(addr : UInt64, v : UInt64) -> Unit = "win32_ptr_write_u64"

///|
extern "C" fn win32_ptr_read_bytes_ffi(src : UInt64, len : Int32) -> Bytes = "win32_ptr_read_bytes"

///|
#borrow(src)
extern "C" fn win32_ptr_copy_from_bytes_ffi(
  dst : UInt64,
  src : Bytes,
  len : Int32,
) -> Unit = "win32_ptr_copy_from_bytes"

///|
#borrow(data)
extern "C" fn win32_ptr_copy_from_bytes_slice_ffi(
  dst : UInt64,
  data : Bytes,
  offset : Int32,
  len : Int32,
) -> Unit = "win32_ptr_copy_from_bytes_slice"

///|
#borrow(dst)
extern "C" fn win32_ptr_copy_to_bytes_slice_ffi(
  src : UInt64,
  dst : FixedArray[Byte],
  offset : Int32,
  len : Int32,
) -> Unit = "win32_ptr_copy_to_bytes_slice"

///|
/// Prevent the compiler from dropping `b` before this point.
/// Use after calling a Win32 API that consumed `bytes_ptr(b)` / `cstr_ptr(b)`.
pub fn keep_alive(b : Bytes) -> Unit {
  win32_keep_alive_ffi(b)
}

///|
#borrow(b)
extern "C" fn win32_keep_alive_fixed_ffi(b : FixedArray[Byte]) -> Unit = "win32_keep_alive"

///|
/// `keep_alive` for a mutable `FixedArray[Byte]` scratch buffer whose address
/// was passed with `fixed_bytes_ptr(b)` (no `Bytes::from_array` copy needed).
pub fn keep_alive_fixed(b : FixedArray[Byte]) -> Unit {
  win32_keep_alive_fixed_ffi(b)
}

///|
#borrow(s)
extern "C" fn win32_keep_alive_string_ffi(s : String) -> Unit = "win32_keep_alive_string"

///|
/// Prevent the compiler from dropping `s` before this point.
/// Guard raw borrows from `string_wide_ptr(s)` with `defer keep_alive_string(s)`.
pub fn keep_alive_string(s : String) -> Unit {
  win32_keep_alive_string_ffi(s)
}

///|
/// Raw payload address of a mutable `FixedArray[Byte]` buffer.
/// Caller must keep `b` alive across the Win32 call.
pub fn fixed_bytes_ptr(b : FixedArray[Byte]) -> UInt64 {
  win32_fixed_bytes_ptr_ffi(b)
}

///|
/// `addr == 0` (`NULL`).
pub fn ptr_is_null(addr : UInt64) -> Bool {
  addr == 0UL
}

///|
/// Byte-offset a raw address (returns `0UL` if `addr` is NULL).
pub fn ptr_offset(addr : UInt64, byte_offset : Int32) -> UInt64 {
  if addr == 0UL {
    0UL
  } else {
    (addr.reinterpret_as_int64() + byte_offset.to_int64()).reinterpret_as_uint64()
  }
}

///|
/// Read a `BYTE` at raw address `addr` (caller guarantees validity).
pub fn ptr_read_u8(addr : UInt64) -> Byte {
  (win32_ptr_read_u8_ffi(addr) & 0xFFU).reinterpret_as_int().to_byte()
}

///|
/// Read a little-endian `WORD` at raw address `addr`.
pub fn ptr_read_u16(addr : UInt64) -> UInt16 {
  (win32_ptr_read_u16_ffi(addr) & 0xFFFFU).reinterpret_as_int().to_uint16()
}

///|
/// Read a little-endian `DWORD` at raw address `addr`.
pub fn ptr_read_u32(addr : UInt64) -> UInt32 {
  win32_ptr_read_u32_ffi(addr)
}

///|
/// Read a little-endian 64-bit value (e.g. a pointer) at raw address `addr`.
pub fn ptr_read_u64(addr : UInt64) -> UInt64 {
  win32_ptr_read_u64_ffi(addr)
}

///|
/// Write a `BYTE` at raw address `addr` (caller guarantees validity).
pub fn ptr_write_u8(addr : UInt64, v : Byte) -> Unit {
  win32_ptr_write_u8_ffi(addr, v.to_int().reinterpret_as_uint())
}

///|
/// Write a little-endian `WORD` at raw address `addr`.
pub fn ptr_write_u16(addr : UInt64, v : UInt16) -> Unit {
  win32_ptr_write_u16_ffi(addr, v.to_int().reinterpret_as_uint())
}

///|
/// Write a little-endian `DWORD` at raw address `addr`.
pub fn ptr_write_u32(addr : UInt64, v : UInt32) -> Unit {
  win32_ptr_write_u32_ffi(addr, v)
}

///|
/// Write a little-endian 64-bit value at raw address `addr`.
pub fn ptr_write_u64(addr : UInt64, v : UInt64) -> Unit {
  win32_ptr_write_u64_ffi(addr, v)
}

///|
/// Copy `len` bytes from raw address `src` into a fresh `Bytes` (single allocation).
/// Returns empty `Bytes` if `src == 0` or `len <= 0`.
pub fn ptr_read_bytes(src : UInt64, len : Int32) -> Bytes {
  if src == 0UL || len <= 0 {
    return b""
  }
  win32_ptr_read_bytes_ffi(src, len)
}

///|
/// Copy `src.length()` bytes from `src` to raw address `dst`.
pub fn ptr_write_bytes(dst : UInt64, src : Bytes) -> Unit {
  if dst == 0UL || src.length() == 0 {
    return
  }
  win32_ptr_copy_from_bytes_ffi(dst, src, src.length())
}

///|
/// Copy `src.length()` bytes from `src` (`BytesView`) to raw address `dst`
/// without allocating an intermediate `Bytes`.
pub fn ptr_write_bytes_view(dst : UInt64, src : BytesView) -> Unit {
  let len = src.length()
  if dst == 0UL || len <= 0 {
    return
  }
  win32_ptr_copy_from_bytes_slice_ffi(dst, src.data(), src.start_offset(), len)
}

///|
/// Copy `len` bytes directly from raw address `src` into `dst` at `offset`
/// without allocating an intermediate `Bytes`.
pub fn ptr_read_into_fixed(
  src : UInt64,
  dst : FixedArray[Byte],
  offset : Int32,
  len : Int32,
) -> Unit {
  if src == 0UL || offset < 0 || len <= 0 {
    return
  }
  win32_ptr_copy_to_bytes_slice_ffi(src, dst, offset, len)
}

///|
/// Read an unsigned 16-bit little-endian integer from `b` at `off`.
pub fn read_u16_le(b : Bytes, off : Int32) -> UInt16 {
  let b0 = b[off].to_int()
  let b1 = b[off + 1].to_int()
  (b0 | (b1 << 8)).to_uint16()
}

///|
/// Read a signed 16-bit little-endian integer (sign-extended to `Int32`).
pub fn read_i16_le(b : Bytes, off : Int32) -> Int32 {
  let u = read_u16_le(b, off).to_int()
  u << 16 >> 16
}

///|
/// Read a signed 32-bit little-endian integer from `b` at `off`.
pub fn read_i32_le(b : Bytes, off : Int32) -> Int32 {
  read_u32_le(b, off).reinterpret_as_int()
}

///|
/// Read a signed 64-bit little-endian integer from `b` at `off`.
pub fn read_i64_le(b : Bytes, off : Int32) -> Int64 {
  read_u64_le(b, off).reinterpret_as_int64()
}

///|
/// Read an unsigned 16-bit little-endian integer directly from a
/// `FixedArray[Byte]` without allocating an intermediate `Bytes`.
pub fn read_u16_le_fixed(b : FixedArray[Byte], off : Int32) -> UInt16 {
  let b0 = b[off].to_int()
  let b1 = b[off + 1].to_int()
  (b0 | (b1 << 8)).to_uint16()
}

///|
/// Read a signed 16-bit little-endian integer directly from a `FixedArray[Byte]`.
pub fn read_i16_le_fixed(b : FixedArray[Byte], off : Int32) -> Int32 {
  let u = read_u16_le_fixed(b, off).to_int()
  u << 16 >> 16
}

///|
/// Read an unsigned 32-bit little-endian integer directly from a `FixedArray[Byte]`.
pub fn read_u32_le_fixed(b : FixedArray[Byte], off : Int32) -> UInt32 {
  let b0 = b[off].to_int()
  let b1 = b[off + 1].to_int()
  let b2 = b[off + 2].to_int()
  let b3 = b[off + 3].to_int()
  ((b0 | (b1 << 8) | (b2 << 16) | (b3 << 24)) & 0xFFFFFFFF).reinterpret_as_uint()
}

///|
/// Read a signed 32-bit little-endian integer directly from a `FixedArray[Byte]`.
pub fn read_i32_le_fixed(b : FixedArray[Byte], off : Int32) -> Int32 {
  read_u32_le_fixed(b, off).reinterpret_as_int()
}

///|
/// Read an unsigned 64-bit little-endian integer directly from a `FixedArray[Byte]`.
pub fn read_u64_le_fixed(b : FixedArray[Byte], off : Int32) -> UInt64 {
  let lo = read_u32_le_fixed(b, off).to_uint64()
  let hi = read_u32_le_fixed(b, off + 4).to_uint64()
  lo | (hi << 32)
}

///|
/// Read a signed 64-bit little-endian integer directly from a `FixedArray[Byte]`.
pub fn read_i64_le_fixed(b : FixedArray[Byte], off : Int32) -> Int64 {
  read_u64_le_fixed(b, off).reinterpret_as_int64()
}

///|
/// Write `v` as 16-bit little-endian into `buf` at `off`.
pub fn write_u16_le(buf : FixedArray[Byte], off : Int32, v : UInt16) -> Unit {
  let x = v.to_int()
  buf[off] = (x & 0xFF).to_byte()
  buf[off + 1] = ((x >> 8) & 0xFF).to_byte()
}

///|
/// Write the low 16 bits of `v` as a little-endian signed 16-bit integer.
pub fn write_i16_le(buf : FixedArray[Byte], off : Int32, v : Int32) -> Unit {
  let x = v & 0xFFFF
  buf[off] = (x & 0xFF).to_byte()
  buf[off + 1] = ((x >> 8) & 0xFF).to_byte()
}

///|
/// Write `v` as 32-bit little-endian into `buf` at `off`.
pub fn write_u32_le(buf : FixedArray[Byte], off : Int32, v : UInt32) -> Unit {
  let x = v.reinterpret_as_int()
  buf[off] = (x & 0xFF).to_byte()
  buf[off + 1] = ((x >> 8) & 0xFF).to_byte()
  buf[off + 2] = ((x >> 16) & 0xFF).to_byte()
  buf[off + 3] = ((x >> 24) & 0xFF).to_byte()
}

///|
/// Write signed `v` as 32-bit little-endian into `buf` at `off`.
pub fn write_i32_le(buf : FixedArray[Byte], off : Int32, v : Int32) -> Unit {
  write_u32_le(buf, off, v.reinterpret_as_uint())
}

///|
/// Write `v` as 64-bit little-endian into `buf` at `off`.
pub fn write_u64_le(buf : FixedArray[Byte], off : Int32, v : UInt64) -> Unit {
  write_u32_le(buf, off, (v & 0xFFFFFFFFUL).to_uint())
  write_u32_le(buf, off + 4, ((v >> 32) & 0xFFFFFFFFUL).to_uint())
}

///|
extern "C" fn win32_process_rss_kb_ffi() -> Int64 = "win32_process_rss_kb"

///|
extern "C" fn win32_test_now_ns_ffi() -> Int64 = "win32_test_now_ns"

///|
/// Current process resident memory (WorkingSetSize on Windows, Mach resident
/// size on macOS, /proc/self/statm on Linux) in KiB.
pub fn process_rss_kb() -> Int64 {
  win32_process_rss_kb_ffi()
}

///|
/// Monotonic timestamp in nanoseconds (for benchmarks and stress tests).
pub fn monotonic_now_ns() -> Int64 {
  win32_test_now_ns_ffi()
}

///|
/// Write signed `v` as 64-bit little-endian into `buf` at `off`.
pub fn write_i64_le(buf : FixedArray[Byte], off : Int32, v : Int64) -> Unit {
  write_u64_le(buf, off, v.reinterpret_as_uint64())
}

///|
/// `keep_alive` for an optional buffer (no-op for `None`).
pub fn keep_alive_opt(b : Bytes?) -> Unit {
  if b is Some(x) {
    keep_alive(x)
  }
}

///|
/// `keep_alive_fixed` for an optional caller buffer.
pub fn keep_alive_fixed_opt(b : FixedArray[Byte]?) -> Unit {
  match b {
    Some(x) => keep_alive_fixed(x)
    None => ()
  }
}

///|
/// `fixed_bytes_ptr` for an optional caller buffer: `None` -> `NULL` (`0`).
pub fn fixed_bytes_ptr_opt(b : FixedArray[Byte]?) -> UInt64 {
  match b {
    Some(x) => fixed_bytes_ptr(x)
    None => 0UL
  }
}

///|
/// A zeroed caller buffer for `units` UTF-16 code units (e.g. `MAX_PATH`), to
/// pass to a wrapper's `[Out] PWSTR` parameter; decode with `from_wide_fixed`.
pub fn wide_buffer(units : Int32) -> FixedArray[Byte] {
  FixedArray::make((if units < 0 { 0 } else { units }) * 2, b'\x00')
}
