///|
/// Counter app (`W7`): `@Winuser.run_app`, `Window::add_label`,
/// `Window::add_button`, `Control::set_text`.
/// Pass `--smoke` (or `WIN32_SMOKE=1`) to click twice, assert `Count: 2`, and exit.
fn main {
  let smoke = @env.args().contains("--smoke") ||
    @env.get_env_var("WIN32_SMOKE") == Some("1")
  let count = Ref(0)
  @Winuser.run_app("Counter", on_create=win => {
    let label = win.add_label("Count: 0")
    let button = win.add_button("Increment", on_click=fn() {
      count.val += 1
      try label.set_text("Count: \{count.val}") catch {
        _ => ()
      }
    })
    if smoke {
      button.click()
      button.click()
      if count.val != 2 || label.text() != "Count: 2" {
        abort("counter smoke mismatch: count=\{count.val}")
      }
      println("counter: ok (Count: \{count.val})")
      win.close()
    } else {
      ignore(win.show())
    }
  }) catch {
    e =>
      if smoke && e.is_unavailable() {
        println("counter: host skip (\{e})")
      } else {
        abort("\{e}")
      }
  }
}
