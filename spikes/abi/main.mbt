///|
#borrow(out)
extern "C" fn spike_fill_four(out : Bytes) -> Unit = "spike_fill_four"

///|
#borrow(src)
extern "C" fn spike_wide_len(src : Bytes) -> Int32 = "spike_wide_len"

///|
fn main {
  // out-struct: Bytes is uint8_t*, 16 bytes == 4 x i32
  let out = Bytes::make(16, 0)
  spike_fill_four(out)
  println("out bytes=\{out.length()}")

  // UTF-16LE "hi\0"
  let wide : Bytes = b"\x68\x00\x69\x00\x00\x00"
  println("wide len=\{spike_wide_len(wide)}")
  println("abi spike done")
}
