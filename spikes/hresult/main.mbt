///|
extern "C" fn spike_ok() -> Int32 = "spike_ok"

///|
extern "C" fn spike_false() -> Int32 = "spike_false"

///|
extern "C" fn spike_fail() -> Int32 = "spike_fail"

///|
extern "C" fn spike_call_failing() -> Int32 = "spike_call_failing"

///|
extern "C" fn spike_last_error() -> Int32 = "spike_last_error"

///|
fn succeeded(hr : Int32) -> Bool {
  hr >= 0
}

///|
fn main {
  println("S_OK>=\{succeeded(spike_ok())}")
  println("S_FALSE>=\{succeeded(spike_false())}")
  println("E_FAIL>=\{succeeded(spike_fail())}")
  let _ = spike_call_failing()
  println("last_error=\{spike_last_error()} (captured immediately)")
}
