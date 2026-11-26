///|
/// MSVC x64 by-value ABI helpers for small console / GDI structs.
///
/// On Windows x64, POD structs of size 1/2/4/8 are passed and returned in a
/// single integer register as if they were that integer. We mirror that in
/// MoonBit FFI with `Int32` / `Int64` and pack fields in **little-endian
/// memory order** (same bit pattern as the in-memory struct).
///
/// | Struct | Fields | MoonBit |
/// | --- | --- | --- |
/// | `COORD` | `SHORT X, Y` | `Int32` — low16=X, high16=Y |
/// | `SMALL_RECT` | `SHORT L,T,R,B` | `Int64` — 4×i16 LE |
/// | `POINT` | `LONG x, y` | `Int64` — low32=x, high32=y |
///
/// Pointer-to-struct params stay `#borrow Bytes` + `SIZEOF_*` (unchanged).

///|
/// Sign-extend the low 16 bits of `v` as a Win32 `SHORT`.
fn i16_lo(v : Int32) -> Int32 {
  v << 16 >> 16
}

///|
/// Pack a `COORD` (`X`, `Y` as `SHORT`) into the MSVC x64 by-value `Int32`.
///
/// Each coordinate is truncated to 16 bits. Negative values work via two's
/// complement (e.g. `coord_pack(-1, 2)` → low16=`0xFFFF`).
pub fn coord_pack(x : Int32, y : Int32) -> Int32 {
  let xu = x.reinterpret_as_uint() & 0xFFFFU
  let yu = y.reinterpret_as_uint() & 0xFFFFU
  (xu | (yu << 16)).reinterpret_as_int()
}

///|
/// Unpack `COORD.X` (sign-extended `SHORT`) from a packed by-value `Int32`.
pub fn coord_x(c : Int32) -> Int32 {
  i16_lo(c)
}

///|
/// Unpack `COORD.Y` (sign-extended `SHORT`) from a packed by-value `Int32`.
pub fn coord_y(c : Int32) -> Int32 {
  c >> 16
}

///|
/// Unpack both fields: `(X, Y)`.
pub fn coord_unpack(c : Int32) -> (Int32, Int32) {
  (coord_x(c), coord_y(c))
}

///|
/// Pack `SMALL_RECT { Left, Top, Right, Bottom }` into by-value `Int64`.
pub fn small_rect_pack(
  left : Int32,
  top : Int32,
  right : Int32,
  bottom : Int32,
) -> Int64 {
  let l = (left.reinterpret_as_uint() & 0xFFFFU).to_uint64()
  let t = (top.reinterpret_as_uint() & 0xFFFFU).to_uint64()
  let r = (right.reinterpret_as_uint() & 0xFFFFU).to_uint64()
  let b = (bottom.reinterpret_as_uint() & 0xFFFFU).to_uint64()
  (l | (t << 16) | (r << 32) | (b << 48)).reinterpret_as_int64()
}

///|
/// Pack `POINT { LONG x, LONG y }` into by-value `Int64` (low32=x, high32=y).
pub fn point_pack(x : Int32, y : Int32) -> Int64 {
  let xu = x.reinterpret_as_uint().to_uint64()
  let yu = y.reinterpret_as_uint().to_uint64()
  (xu | (yu << 32)).reinterpret_as_int64()
}

///|
/// Unpack `POINT.x` from a packed by-value `Int64`.
pub fn point_x(p : Int64) -> Int32 {
  (p.reinterpret_as_uint64() & 0xFFFFFFFFUL).to_uint().reinterpret_as_int()
}

///|
/// Unpack `POINT.y` from a packed by-value `Int64`.
pub fn point_y(p : Int64) -> Int32 {
  ((p.reinterpret_as_uint64() >> 32) & 0xFFFFFFFFUL)
  .to_uint()
  .reinterpret_as_int()
}
