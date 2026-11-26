///|
#borrow(buf)
extern "C" fn crc32(crc : UInt32, buf : Bytes, len : UInt32) -> UInt32 = "crc32"

///|
pub fn a_crc() -> UInt32 {
  crc32(0U, b"hello", 5U)
}
