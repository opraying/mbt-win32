///|
/// Cross-package Typed-layer smoke (windows-rs `windows` style).
#cfg(platform="windows")
fn smoke() -> Unit {
  println(
    "tick=\{@Sysinfoapi.tick_ms()} processors=\{@Sysinfoapi.number_of_processors()}",
  )
  let freq = @Profileapi.query_performance_frequency() catch {
    e => {
      println("qpc freq err=\{e}")
      0L
    }
  }
  println("qpc freq=\{freq}")
  try {
    let ev = @Synchapi.create_event(true, false)
    @Synchapi.set_event(ev)
    println("wait=\{@Synchapi.wait(ev.raw(), 0U)}")
    @Handleapi.close_handle(ev)
  } catch {
    e => println("event err=\{e}")
  }
}

///|
#cfg(not(platform="windows"))
fn smoke() -> Unit {
  println("typed_smoke: run on Windows MSVC")
}

///|
fn main {
  smoke()
}
