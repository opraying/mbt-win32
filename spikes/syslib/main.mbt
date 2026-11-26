// C `char *` must NOT be declared as Bytes (Bytes has a MoonBit header).

///|
#external
type RawPtr

///|
extern "C" fn zlib_version() -> RawPtr = "zlibVersion"

///|
#borrow(buf)
extern "C" fn crc32(crc : UInt32, buf : Bytes, len : UInt32) -> UInt32 = "crc32"

// Helper in C reads the char* so MoonBit never interprets it.

///|
extern "C" fn objc2spike_version_len(p : RawPtr) -> Int32 = "spike_version_len"

///|
fn main {
  let p = zlib_version()
  println("zlibVersion length=\{objc2spike_version_len(p)}")
  println("crc32(hello)=\{crc32(0U, b"hello", 5U)}")
}
