///|
/// Smoke using **Typed** helpers where available (windows-rs `windows` style),
/// falling back to Sys only when needed.

#cfg(platform="windows")
fn smoke() -> Unit {
  @Errhandlingapi.set_error(12345678U)
  println("GetLastError=\{@Errhandlingapi.last_error()}")

  println("GetTickCount=\{@Sysinfoapi.tick_ms()}")
  println("Processors=\{@Sysinfoapi.number_of_processors()}")

  try {
    let k32 = @Libloaderapi.get_module_handle(module_name="kernel32.dll")
    println("GetModuleHandleW=\{k32}")
    let p = @Libloaderapi.get_proc_address(k32, "GetTickCount")
    println("GetProcAddress(GetTickCount)=\{p}")
  } catch {
    e => println("loader err=\{e}")
  }

  try {
    let ev = @Synchapi.create_event(true, false)
    println("CreateEventW=\{ev}")
    @Synchapi.set_event(ev)
    println("SetEvent=ok")
    let wr = @Synchapi.wait(ev, 1000U)
    println("WaitForSingleObject=\{wr}")
    @Handleapi.close_handle(ev)
    println("CloseHandle=ok")
  } catch {
    e => println("event API failed: \{e}")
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
