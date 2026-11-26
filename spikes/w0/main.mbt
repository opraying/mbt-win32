///|
#cfg(platform="windows")
extern "C" fn get_tick_count() -> UInt32 = "GetTickCount"

///|
#cfg(platform="windows")
fn tick_ms() -> UInt32 {
  get_tick_count()
}

///|
#cfg(not(platform="windows"))
fn tick_ms() -> UInt32 {
  0
}

///|
fn main {
  println("tick=\{tick_ms()}")
}
