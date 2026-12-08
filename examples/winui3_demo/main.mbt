///|
/// Pure-MoonBit WinUI 3 Fluent 2 native controls demo.
///
/// Zero `.xaml` files, zero MSIX packaging, zero `Bootstrap.dll`:
/// launches via `@Microsoft_UI_Xaml.run_application(...)` and builds a native
/// Windows 11 Fluent 2 control tree purely from generated
/// `opraying/win32/Microsoft_UI_Xaml*` bindings.

///|
/// `SetWindowPos(hwnd, HWND_TOPMOST, x, y, w, h, SWP_SHOWWINDOW)` +
/// `UpdateWindow(hwnd)` so automated captures see the window at a fixed rect.
#cfg(platform="windows")
fn pin_window(
  hwnd : UInt64,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
) -> Unit {
  let hwnd_topmost = 0xFFFFFFFFFFFFFFFFUL // (HWND)-1
  let swp_showwindow = 0x0040U
  ignore(
    @Winuser.set_window_pos(hwnd, hwnd_topmost, x, y, w, h, swp_showwindow),
  )
  ignore(@Winuser.update_window(hwnd))
}

///|
#cfg(not(platform="windows"))
fn pin_window(
  hwnd : UInt64,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
) -> Unit {
  ignore(hwnd)
  ignore(x)
  ignore(y)
  ignore(w)
  ignore(h)
}

///|
/// Pin, show and focus the demo window; when `rect_file` is set, write its
/// `GetWindowRect` there as `left top right bottom` (capture harness input).
fn place_and_record(hwnd : UInt64, rect_file : String) -> Unit {
  pin_window(hwnd, 80, 60, 880, 660)
  ignore(@Winuser.show(hwnd, 5)) // SW_SHOW
  ignore(@Winuser.set_foreground_window(hwnd))
  if rect_file != "" {
    try {
      let r = @Winuser.window_rect(hwnd)
      let line = "\{r.left} \{r.top} \{r.right} \{r.bottom}\n"
      let bytes = Bytes::makei(line.length(), fn(idx) { line[idx].to_byte() })
      @Fileapi.write_file_bytes(rect_file, bytes)
    } catch {
      e => println("winui3_demo: cannot record window rect: \{e}")
    }
  }
}

///|
fn append_ui(
  children : @Win32Runtime.ComPtr,
  ctrl : @Win32Runtime.ComPtr,
) -> Unit raise @Win32Runtime.Win32Failure {
  let ui = @Microsoft_UI_Xaml.IUIElement::query(ctrl)
  @Microsoft_UI_Xaml.ivector_append(children, ui.as_com())
  ui.release()
}

///|
fn build_fluent_demo(
  pv : @Windows_Foundation.IPropertyValueStatics,
) -> @Microsoft_UI_Xaml.IUIElement raise @Win32Runtime.Win32Failure {
  let sp_raw = @Roapi.ro_activate_instance(
    "Microsoft.UI.Xaml.Controls.StackPanel",
  )
  let sp = @Microsoft_UI_Xaml_Controls.IStackPanel::query(sp_raw)
  sp.set_padding({ left: 36.0, top: 28.0, right: 36.0, bottom: 28.0, })
  sp.set_spacing(16.0)
  let panel = @Microsoft_UI_Xaml_Controls.IPanel::query(sp_raw)
  let children = match panel.children() {
    Some(c) => c
    None => @Win32Runtime.raise_hresult(-2147467261)
  }

  let title_raw = @Roapi.ro_activate_instance(
    "Microsoft.UI.Xaml.Controls.TextBlock",
  )
  let title = @Microsoft_UI_Xaml_Controls.ITextBlock::query(title_raw)
  title.set_text("MoonBit WinUI 3 Native Controls (Windows 11 Fluent 2)")
  title.set_font_size(22.0)
  append_ui(children, title_raw)

  let sub_raw = @Roapi.ro_activate_instance(
    "Microsoft.UI.Xaml.Controls.TextBlock",
  )
  let sub = @Microsoft_UI_Xaml_Controls.ITextBlock::query(sub_raw)
  sub.set_text(
    "100% pure MoonBit WinRT COM — zero .xaml files, zero MSIX, zero Bootstrap DLL",
  )
  sub.set_font_size(13.0)
  append_ui(children, sub_raw)

  let btn_raw = @Roapi.ro_activate_instance("Microsoft.UI.Xaml.Controls.Button")
  let btn = @Microsoft_UI_Xaml_Controls.IContentControl::query(btn_raw)
  btn.set_content(pv.create_string("Native WinUI 3 Fluent Button"))
  append_ui(children, btn_raw)

  let ts_raw = @Roapi.ro_activate_instance(
    "Microsoft.UI.Xaml.Controls.ToggleSwitch",
  )
  let ts = @Microsoft_UI_Xaml_Controls.IToggleSwitch::query(ts_raw)
  ts.set_header(pv.create_string("Fluent ToggleSwitch"))
  ts.set_is_on(true)
  append_ui(children, ts_raw)

  let cb_raw = @Roapi.ro_activate_instance(
    "Microsoft.UI.Xaml.Controls.CheckBox",
  )
  let cb = @Microsoft_UI_Xaml_Controls.IContentControl::query(cb_raw)
  cb.set_content(pv.create_string("Native WinUI 3 CheckBox"))
  append_ui(children, cb_raw)

  let rb_raw = @Roapi.ro_activate_instance(
    "Microsoft.UI.Xaml.Controls.RadioButton",
  )
  let rb = @Microsoft_UI_Xaml_Controls.IContentControl::query(rb_raw)
  rb.set_content(pv.create_string("Native WinUI 3 RadioButton"))
  append_ui(children, rb_raw)

  let box_raw = @Roapi.ro_activate_instance(
    "Microsoft.UI.Xaml.Controls.TextBox",
  )
  let box = @Microsoft_UI_Xaml_Controls.ITextBox::query(box_raw)
  box.set_header(pv.create_string("Search Notes"))
  box.set_placeholder_text("Search trip notes...")
  append_ui(children, box_raw)

  let sl_raw = @Roapi.ro_activate_instance("Microsoft.UI.Xaml.Controls.Slider")
  let sl = @Microsoft_UI_Xaml_Controls.ISlider::query(sl_raw)
  sl.set_header(pv.create_string("Native WinUI 3 Fluent Slider"))
  append_ui(children, sl_raw)

  @Microsoft_UI_Xaml.IUIElement::query(sp_raw)
}

///|
fn main {
  let args = @env.args()
  let mut rect_file = ""
  let mut quit_ms = 0
  let mut i = 1
  while i < args.length() {
    if args[i] == "--rect-file" && i + 1 < args.length() {
      rect_file = args[i + 1]
      i += 2
    } else if args[i] == "--quit-ms" && i + 1 < args.length() {
      quit_ms = 4500
      i += 2
    } else {
      i += 1
    }
  }

  let win_holder : Ref[@Microsoft_UI_Xaml.IWindow?] = { val: None, }
  @Microsoft_UI_Xaml.run_application(fn(app) {
    try {
      let pv_factory = @Roapi.ro_get_activation_factory(
        "Windows.Foundation.PropertyValue",
        @Windows_Foundation.IPropertyValueStatics::iid(),
      )
      let pv = @Windows_Foundation.IPropertyValueStatics::query(pv_factory)
      let win_raw = @Roapi.ro_activate_instance("Microsoft.UI.Xaml.Window")
      let win = @Microsoft_UI_Xaml.IWindow::query(win_raw)
      win.set_title("MoonBit WinUI 3 Fluent 2 Demo")
      win.set_content(build_fluent_demo(pv))
      win.activate()
      let hwnd = win.hwnd()
      if hwnd != 0UL {
        place_and_record(hwnd, rect_file)
      }
      if quit_ms > 0 {
        // `SetTimer(NULL, ...)` on this (UI) thread: `Application.Exit()`, then
        // leave the message loop.
        ignore(
          @Win32Runtime.on_timeout(quit_ms, fn() {
            app.exit() catch {
              _ => ()
            }
            @Winuser.post_quit(0)
          }),
        )
      }
      win_holder.val = Some(win)
    } catch {
      e => println("winui3_demo on_launched error: \{e}")
    }
  }) catch {
    @Win32Runtime.Win32Failure::RequiresWindows(api, _, _) =>
      println("winui3_demo: host skip (\{api} requires Windows 11+)")
    e => println("winui3_demo failed: \{e}")
  }
}
