///|
/// Named Win32 value structs (mirrors objc2 `Objc2Runtime/values.mbt`).
/// Each struct provides exact Win32 x64 little-endian buffer codecs (`to_bytes`
/// / `from_bytes`) and register pack/unpack where MSVC x64 passes by value.

///|
/// Win32 `POINT { LONG x; LONG y; }` (8 bytes).
#derive(Eq, Hash, Debug)
pub(all) struct Point {
  x : Int32
  y : Int32
}

///|
pub extend Point with Eq::{equal, not_equal}

///|
pub extend Point with Hash::{hash_combine, hash}

///|
pub extend Point with @debug.Debug::{to_repr}

///|
pub impl Show for Point with output(self, logger) {
  logger.write_string("Point(\{self.x}, \{self.y})")
}

///|
pub extend Point with Show::{output, to_string}

///|
pub fn Point::new(x : Int32, y : Int32) -> Point {
  { x, y }
}

///|
pub fn Point::pack(self : Point) -> Int64 {
  point_pack(self.x, self.y)
}

///|
pub fn Point::unpack(packed : Int64) -> Point {
  { x: point_x(packed), y: point_y(packed) }
}

///|
pub fn Point::to_bytes(self : Point) -> Bytes {
  let buf = FixedArray::make(8, b'\x00')
  write_i32_le(buf, 0, self.x)
  write_i32_le(buf, 4, self.y)
  Bytes::from_array(buf)
}

///|
pub fn Point::from_bytes(b : Bytes) -> Point? {
  if b.length() < 8 {
    return None
  }
  Some({ x: read_i32_le(b, 0), y: read_i32_le(b, 4) })
}

///|
/// Win32 `SIZE { LONG cx; LONG cy; }` (8 bytes).
#derive(Eq, Hash, Debug)
pub(all) struct Size {
  cx : Int32
  cy : Int32
}

///|
pub extend Size with Eq::{equal, not_equal}

///|
pub extend Size with Hash::{hash_combine, hash}

///|
pub extend Size with @debug.Debug::{to_repr}

///|
pub impl Show for Size with output(self, logger) {
  logger.write_string("Size(\{self.cx}x\{self.cy})")
}

///|
pub extend Size with Show::{output, to_string}

///|
pub fn Size::new(cx : Int32, cy : Int32) -> Size {
  { cx, cy }
}

///|
pub fn Size::pack(self : Size) -> Int64 {
  point_pack(self.cx, self.cy)
}

///|
pub fn Size::unpack(packed : Int64) -> Size {
  { cx: point_x(packed), cy: point_y(packed) }
}

///|
pub fn Size::to_bytes(self : Size) -> Bytes {
  let buf = FixedArray::make(8, b'\x00')
  write_i32_le(buf, 0, self.cx)
  write_i32_le(buf, 4, self.cy)
  Bytes::from_array(buf)
}

///|
pub fn Size::from_bytes(b : Bytes) -> Size? {
  if b.length() < 8 {
    return None
  }
  Some({ cx: read_i32_le(b, 0), cy: read_i32_le(b, 4) })
}

///|
/// Win32 `RECT { LONG left; LONG top; LONG right; LONG bottom; }` (16 bytes).
#derive(Eq, Hash, Debug)
pub(all) struct Rect {
  left : Int32
  top : Int32
  right : Int32
  bottom : Int32
}

///|
pub extend Rect with Eq::{equal, not_equal}

///|
pub extend Rect with Hash::{hash_combine, hash}

///|
pub extend Rect with @debug.Debug::{to_repr}

///|
pub impl Show for Rect with output(self, logger) {
  logger.write_string(
    "Rect(\{self.left}, \{self.top}, \{self.right}, \{self.bottom})",
  )
}

///|
pub extend Rect with Show::{output, to_string}

///|
pub fn Rect::new(
  left : Int32,
  top : Int32,
  right : Int32,
  bottom : Int32,
) -> Rect {
  { left, top, right, bottom }
}

///|
pub fn Rect::width(self : Rect) -> Int32 {
  self.right - self.left
}

///|
pub fn Rect::height(self : Rect) -> Int32 {
  self.bottom - self.top
}

///|
pub fn Rect::to_bytes(self : Rect) -> Bytes {
  let buf = FixedArray::make(16, b'\x00')
  write_i32_le(buf, 0, self.left)
  write_i32_le(buf, 4, self.top)
  write_i32_le(buf, 8, self.right)
  write_i32_le(buf, 12, self.bottom)
  Bytes::from_array(buf)
}

///|
pub fn Rect::from_bytes(b : Bytes) -> Rect? {
  if b.length() < 16 {
    return None
  }
  Some({
    left: read_i32_le(b, 0),
    top: read_i32_le(b, 4),
    right: read_i32_le(b, 8),
    bottom: read_i32_le(b, 12),
  })
}

///|
/// Win32 `FILETIME { DWORD dwLowDateTime; DWORD dwHighDateTime; }` (8 bytes).
#derive(Eq, Hash, Debug)
pub(all) struct FileTime {
  low : UInt32
  high : UInt32
}

///|
pub extend FileTime with Eq::{equal, not_equal}

///|
pub extend FileTime with Hash::{hash_combine, hash}

///|
pub extend FileTime with @debug.Debug::{to_repr}

///|
pub impl Show for FileTime with output(self, logger) {
  logger.write_string("FileTime(\{self.to_u64()})")
}

///|
pub extend FileTime with Show::{output, to_string}

///|
pub fn FileTime::to_u64(self : FileTime) -> UInt64 {
  self.low.to_uint64() | (self.high.to_uint64() << 32)
}

///|
pub fn FileTime::from_u64(v : UInt64) -> FileTime {
  {
    low: (v & 0xFFFFFFFFUL).to_uint(),
    high: ((v >> 32) & 0xFFFFFFFFUL).to_uint(),
  }
}

///|
pub fn FileTime::to_bytes(self : FileTime) -> Bytes {
  let buf = FixedArray::make(8, b'\x00')
  write_u32_le(buf, 0, self.low)
  write_u32_le(buf, 4, self.high)
  Bytes::from_array(buf)
}

///|
pub fn FileTime::from_bytes(b : Bytes) -> FileTime? {
  if b.length() < 8 {
    return None
  }
  Some({ low: read_u32_le(b, 0), high: read_u32_le(b, 4) })
}

///|
/// Win32 `SYSTEMTIME` (16 bytes: 8× `WORD`).
#derive(Eq, Hash, Debug)
pub(all) struct SystemTime {
  year : UInt16
  month : UInt16
  day_of_week : UInt16
  day : UInt16
  hour : UInt16
  minute : UInt16
  second : UInt16
  milliseconds : UInt16
}

///|
pub extend SystemTime with Eq::{equal, not_equal}

///|
pub extend SystemTime with Hash::{hash_combine, hash}

///|
pub extend SystemTime with @debug.Debug::{to_repr}

///|
pub impl Show for SystemTime with output(self, logger) {
  logger.write_string(
    "SystemTime(\{self.year}-\{self.month}-\{self.day} \{self.hour}:\{self.minute}:\{self.second}.\{self.milliseconds})",
  )
}

///|
pub extend SystemTime with Show::{output, to_string}

///|
pub fn SystemTime::to_bytes(self : SystemTime) -> Bytes {
  let buf = FixedArray::make(16, b'\x00')
  write_u16_le(buf, 0, self.year)
  write_u16_le(buf, 2, self.month)
  write_u16_le(buf, 4, self.day_of_week)
  write_u16_le(buf, 6, self.day)
  write_u16_le(buf, 8, self.hour)
  write_u16_le(buf, 10, self.minute)
  write_u16_le(buf, 12, self.second)
  write_u16_le(buf, 14, self.milliseconds)
  Bytes::from_array(buf)
}

///|
pub fn SystemTime::from_bytes(b : Bytes) -> SystemTime? {
  if b.length() < 16 {
    return None
  }
  Some({
    year: read_u16_le(b, 0),
    month: read_u16_le(b, 2),
    day_of_week: read_u16_le(b, 4),
    day: read_u16_le(b, 6),
    hour: read_u16_le(b, 8),
    minute: read_u16_le(b, 10),
    second: read_u16_le(b, 12),
    milliseconds: read_u16_le(b, 14),
  })
}

///|
/// Win32 `LUID { DWORD LowPart; LONG HighPart; }` (8 bytes).
#derive(Eq, Hash, Debug)
pub(all) struct Luid {
  low_part : UInt32
  high_part : Int32
}

///|
pub extend Luid with Eq::{equal, not_equal}

///|
pub extend Luid with Hash::{hash_combine, hash}

///|
pub extend Luid with @debug.Debug::{to_repr}

///|
pub impl Show for Luid with output(self, logger) {
  logger.write_string("Luid(\{self.high_part}:\{self.low_part})")
}

///|
pub extend Luid with Show::{output, to_string}

///|
pub fn Luid::to_bytes(self : Luid) -> Bytes {
  let buf = FixedArray::make(8, b'\x00')
  write_u32_le(buf, 0, self.low_part)
  write_i32_le(buf, 4, self.high_part)
  Bytes::from_array(buf)
}

///|
pub fn Luid::from_bytes(b : Bytes) -> Luid? {
  if b.length() < 8 {
    return None
  }
  Some({ low_part: read_u32_le(b, 0), high_part: read_i32_le(b, 4) })
}
