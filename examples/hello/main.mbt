///|
/// Smoke using **Typed** helpers where available (windows-rs `windows` style),
/// falling back to Sys only when needed.

#cfg(platform="windows")
fn smoke() -> Unit {
  @Errhandlingapi.set_error(12345678U)
  println("GetLastError=\{@Errhandlingapi.last_error()}")

  println("GetTickCount=\{@Sysinfoapi.tick_ms()}")
  println("Processors=\{@Sysinfoapi.number_of_processors()}")

  match @Libloaderapi.get_module(b"kernel32.dll\x00") {
    Err(e) => println("GetModuleHandleA err=\{e}")
    Ok(k32) => {
      println("GetModuleHandleA=\{k32}")
      match @Libloaderapi.get_proc(k32, b"GetTickCount\x00") {
        Err(e) => println("GetProcAddress err=\{e}")
        Ok(p) => println("GetProcAddress(GetTickCount)=\{p}")
      }
    }
  }

  match @Synchapi.create_manual_reset_event() {
    Err(e) => println("CreateEventA err=\{e}")
    Ok(ev) => {
      println("CreateEventA=\{ev}")
      match @Synchapi.set(ev) {
        Err(e) => println("SetEvent err=\{e}")
        Ok(_) => println("SetEvent=ok")
      }
      let wr = @Synchapi.wait(ev, 1000U)
      println("WaitForSingleObject=\{wr}")
      match @Handleapi.close(ev) {
        Err(e) => println("CloseHandle err=\{e}")
        Ok(_) => println("CloseHandle=ok")
      }
    }
  }

  @Synchapi.sleep_ms(1U)
  println("Sleep ok")
}

#cfg(not(platform="windows"))
fn smoke() -> Unit {
  let _ = @Sysinfoapi.WIN32_PACKAGE
  let _ = @Errhandlingapi.WIN32_PACKAGE
  let _ = @Synchapi.WIN32_PACKAGE
  let _ = @Libloaderapi.WIN32_PACKAGE
  let _ = @Handleapi.WIN32_PACKAGE
  println("hello: generate on Mac; run Typed smoke on Windows (MSVC + vcvars64)")
}

///|
fn main {
  smoke()
}
