///|
/// Cross-package Typed-layer smoke (windows-rs `windows` style).

#cfg(platform="windows")
fn smoke() -> Unit {
  println("tick=\{@Sysinfoapi.tick_ms()} processors=\{@Sysinfoapi.number_of_processors()}")
  match @Profileapi.performance_frequency() {
    Err(e) => println("qpc freq err=\{e}")
    Ok(f) => println("qpc freq=\{f}")
  }
  match @Synchapi.create_manual_reset_event() {
    Err(e) => println("event err=\{e}")
    Ok(ev) => {
      ignore(@Synchapi.set(ev))
      println("wait=\{@Synchapi.wait(ev, 0U)}")
      ignore(@Handleapi.close(ev))
    }
  }
}

#cfg(not(platform="windows"))
fn smoke() -> Unit {
  println("typed_smoke: run on Windows MSVC")
}

fn main { smoke() }
