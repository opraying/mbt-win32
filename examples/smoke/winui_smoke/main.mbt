///|
/// Typed Winuser window toolkit smoke (`WindowClass` / `Window` / timers /
/// message loop):
/// - `with_window_class` registers a class (scoped unregister)
/// - `Window::create` a hidden window with a non-ASCII String title, read back
/// - `send_message` / `post_message` + non-blocking `pump_messages`
/// - 10 ms `set_timer`; `run_message_loop` until the handler has seen 3
///   `WM_TIMER` and called `post_quit(7)`
/// - `close` / `unregister` (both idempotent), 0 live windows / classes /
///   WndProc registrations / handles.

///|
#cfg(platform="windows")
const WM_APP_ADD : UInt32 = 0x8001U // WM_APP + 1

///|
#cfg(platform="windows")
const TIMER_ID : UInt64 = 1UL

///|
#cfg(platform="windows")
const QUIT_CODE : Int32 = 7

///|
#cfg(platform="windows")
fn check(ok : Bool, what : String) -> Unit {
  if !ok {
    abort("winui_smoke FAILED: " + what)
  }
}

///|
#cfg(platform="windows")
fn run_smoke() -> Unit raise @Win32Runtime.Win32Failure {
  let ticks : Ref[Int32] = { val: 0, }
  let app_msgs : Ref[Int32] = { val: 0, }
  let saw_create : Ref[Bool] = { val: false, }
  let saw_destroy : Ref[Bool] = { val: false, }
  let on_tick_calls : Ref[Int32] = { val: 0, }
  let handler : @Win32Runtime.WndProc = fn(_h, msg, wp, lp) {
    if msg == @Winuser.WM_CREATE {
      saw_create.val = true
      0L
    } else if msg == @Winuser.WM_TIMER && wp == TIMER_ID {
      ticks.val += 1
      if ticks.val == 3 {
        @Winuser.post_quit(QUIT_CODE)
      }
      0L
    } else if msg == WM_APP_ADD {
      app_msgs.val += 1
      wp.reinterpret_as_int64() + lp.reinterpret_as_int64()
    } else if msg == @Winuser.WM_DESTROY {
      saw_destroy.val = true
      0L
    } else {
      @Win32Runtime.WNDPROC_DEFAULT
    }
  }
  let title = "mbt 窗口 ✓"
  let title2 = "第二 title ✓ 🚀"
  let summary = @Winuser.with_window_class("MbtWinUiSmokeClass", handler, fn(
    cls,
  ) raise @Win32Runtime.Win32Failure {
    check(cls.is_registered() && cls.atom().to_int() != 0, "class registered")
    check(@Winuser.live_window_classes() == 1, "live classes == 1")
    let win = @Winuser.Window::new(
      cls,
      title,
      rect=@Win32Runtime.Rect::new(100, 100, 420, 340),
    )
    check(win.is_alive() && @Winuser.live_windows() == 1, "live windows == 1")
    check(saw_create.val, "WM_CREATE seen by handler")
    check(
      @Win32Runtime.registered_wndproc_count() == 1,
      "one WndProc registration",
    )
    // String title round trip (UTF-16, incl. surrogate pair).
    let got = win.title()
    check(got == title, "title round trip: got len \{got.length()}")
    win.set_title(title2)
    check(win.title() == title2, "set_title round trip")
    let rc = win.client_rect()
    check(
      rc.width() > 0 && rc.height() > 0,
      "client rect \{rc.width()}x\{rc.height()}",
    )
    check(!win.show(cmd=@Winuser.SW_HIDE), "window was hidden")
    // Synchronous send.
    let sent = win.send_message(WM_APP_ADD, wparam=40UL, lparam=2L)
    check(sent == 42L, "send_message result \{sent}")
    // Asynchronous post + non-blocking pump.
    win.post_message(WM_APP_ADD, wparam=1UL, lparam=1L)
    check(app_msgs.val == 1, "post not yet dispatched")
    check(@Winuser.pump_messages() is None, "pump: no WM_QUIT")
    check(app_msgs.val == 2, "pump dispatched posted message")
    // Callback timer (id 2) fires through on_tick, not the handler.
    win.set_timer(2UL, 10U, on_tick=fn() { on_tick_calls.val += 1 })
    // Handler-driven timer: 3 WM_TIMER then post_quit(QUIT_CODE).
    win.set_timer(TIMER_ID, 10U)
    let code = @Winuser.run_message_loop()
    check(code == QUIT_CODE, "quit code \{code}")
    check(ticks.val == 3, "ticks \{ticks.val}")
    win.kill_timer(TIMER_ID)
    win.kill_timer(2UL)
    let hwnd = win.hwnd()
    win.close()
    check(saw_destroy.val, "WM_DESTROY seen")
    check(!win.is_alive() && !@Winuser.is_window(hwnd), "window destroyed")
    win.close() // idempotent
    check(@Winuser.live_windows() == 0, "live windows == 0")
    check(@Win32Runtime.registered_wndproc_count() == 0, "WndProc unregistered")
    // Operations on a closed window raise instead of silently succeeding.
    let after_close = try {
      win.set_title("x")
      false
    } catch {
      _ => true
    }
    check(after_close, "set_title after close raises")
    cls.unregister()
    cls.unregister() // idempotent
    check(!cls.is_registered(), "class unregistered")
    "ticks=\{ticks.val} on_tick=\{on_tick_calls.val} quit=\{code} sent=\{sent} title_units=\{got.length()} client=\{rc.width()}x\{rc.height()}"
  })
  check(@Winuser.live_window_classes() == 0, "live classes == 0")
  check(@Winuser.live_windows() == 0, "live windows == 0 (final)")
  check(@Win32Runtime.registered_wndproc_count() == 0, "wndproc leaks")
  let handles = @Win32Runtime.live_handles()
  check(handles == 0L, "live handles \{handles}")
  println("winui_smoke ok: \{summary} leaks=0")
}

///|
#cfg(not(platform="windows"))
fn run_smoke() -> Unit raise @Win32Runtime.Win32Failure {
  let _ = @Winuser.WM_TIMER
  let _ = @Winuser.SW_HIDE
  let _ = @Winuser.live_windows() + @Winuser.live_window_classes()
  // Host shims: GetMessageW reports WM_QUIT(0) immediately; register raises.
  let code = @Winuser.run_message_loop()
  let unsupported = try {
    let _ = @Winuser.WindowClass::register("MbtWinUiSmokeClass", fn(
      _h,
      _m,
      _w,
      _l,
    ) {
      @Win32Runtime.WNDPROC_DEFAULT
    })
    false
  } catch {
    _ => true
  }
  println(
    "winui_smoke: run on Windows (MSVC + vcvars64); host loop=\{code} register_unsupported=\{unsupported}",
  )
}

///|
fn main {
  run_smoke() catch {
    e => abort("winui_smoke FAILED: \{e}")
  }
}
