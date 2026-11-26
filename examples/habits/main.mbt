///|
/// Compile-checked API_CONSISTENCY §3 snippets ("Habits") for opraying/win32.

///|
/// §3.1 Create a window/view and show text.
fn habit_window_hello() -> Unit raise @Win32Runtime.Win32Failure {
  @Winuser.run_app("Hello", on_create=win => {
    ignore(win.add_label("Hello from MoonBit"))
    ignore(win.show())
  })
}

///|
/// §3.2 Fetch / HTTP GET (bytes).
fn habit_fetch(url : String) -> Bytes raise @Win32Runtime.Win32Failure {
  @Winhttp.http_request("GET", url, timeout_ms=10000).body
}

///|
/// §3.3 Run async with a timeout.
fn habit_async_timeout(url : String) -> Unit {
  @Win32Runtime.run_async(async fn() {
    match
      @Win32Runtime.with_timeout_ms(5000, () => {
        habit_fetch(url) catch {
          _ => b""
        }
      }) {
      Some(bytes) => println("got \{bytes.length()} bytes")
      None => println("timed out")
    }
  })
}

///|
/// §3.4 Handle a button click.
fn habit_button_click(
  win : @Winuser.Window,
) -> @Winuser.Control raise @Win32Runtime.Win32Failure {
  let count = Ref(0)
  let label = win.add_label("Count: 0")
  win.add_button("Increment", on_click=fn() {
    count.val += 1
    label.set_text("Count: \{count.val}") catch {
      _ => ()
    }
  })
}

///|
/// §3.5 Unsubscribe (`Subscription`) for Winuser messages and WinRT events.
fn habit_subscriptions(
  win : @Winuser.Window,
  observable : @Win32Runtime.ComPtr,
) -> Unit raise @Win32Runtime.Win32Failure {
  let msg_sub = win.on_message(@Winuser.WM_APP, fn(_wp, _lp) { Some(0L) })
  msg_sub.cancel()
  let ev_sub = @WinRT.observable_map_add_map_changed(
    observable,
    @Win32Runtime.WINRT_SIG_STRING,
    @Win32Runtime.WINRT_SIG_OBJECT,
    ev => println("\{ev.change.name()} \{ev.key}"),
  ).to_subscription()
  ev_sub.cancel()
}

///|
/// §3.6 Handle a failure (`Win32Failure`).
fn habit_handle_failure(e : @Win32Runtime.Win32Failure) -> String {
  if e.is_unavailable() {
    "unavailable (\{e.domain()})"
  } else if e.is_timeout() {
    "timeout (\{e.domain()})"
  } else if e.is_cancelled() {
    "cancelled (\{e.domain()})"
  } else {
    "error \{e.code()}: \{e.message()}"
  }
}

///|
fn main {
  let _ = habit_window_hello
  let _ = habit_button_click
  let _ = habit_subscriptions
  let _ = habit_async_timeout
  // Host-safe checks:
  let unavailable : @Win32Runtime.Win32Failure = @Win32Runtime.RequiresWindows(
    "Demo", 22621, 17763,
  )
  let _ = habit_handle_failure(unavailable)
  @Win32Runtime.run_async(async fn() {
    let r = @Win32Runtime.with_timeout_ms(50, async fn() {
      @Win32Runtime.sleep_ms(1)
      "ok"
    })
    if @env.args().contains("--run") {
      println("habits: \{r.unwrap_or("")}")
    }
  })
  println("habits: ok")
}
