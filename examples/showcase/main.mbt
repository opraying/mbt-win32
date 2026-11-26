///|
/// mbt sysmon: a small live system-monitor window built only from the
/// Typed layers of this repo.
///
/// - Winuser toolkit: `WindowClass` / `Window`, a `SetTimer` tick, the
///   `GetMessageW` loop, `Window::paint` (BeginPaint/EndPaint),
///   `invalidate` / `update`, `set_bounds`, Per-Monitor-V2 DPI (`dpi`,
///   `WM_DPICHANGED` re-creates the fonts and applies the suggested rect).
/// - Wingdi double buffering: every frame is drawn into a `MemoryDC` (DIB
///   section) and presented with `MemoryDC::blit_to` (BitBlt) in `WM_PAINT`;
///   `WM_ERASEBKGND` is swallowed, `WM_SIZE` re-creates the back buffer and
///   re-lays out the UI.
/// - Data: CPU % from `Processthreadsapi.system_times` deltas (sparkline of
///   the last 60 samples), `Sysinfoapi.memory_status` (memory bar), the top 5
///   processes by working set (`Tlhelp32.list_processes` +
///   `Psapi.process_memory`), refreshed every 500 ms.
/// - Optional DWM immersive dark title bar (`Dwmapi.set_window_dark_mode`).
///
/// Modes:
/// - **Smoke (default)**, so `moon run examples/sysmon_app` works headless
///   over SSH (`scripts/win-remote.sh`): the window is shown off-screen
///   without activation, 5 timer ticks run at 50 ms; each tick samples,
///   renders into the MemoryDC, checks that the sparkline is drawn and its
///   pixels changed since the previous frame and that the top-5 list is
///   non-empty, forces a paint (`invalidate` + `update`); tick 3 resizes the
///   window (WM_SIZE re-layout). On a non-interactive window station (an
///   OpenSSH session: `@Winuser.desktop_is_interactive()` is false) Windows
///   neither generates WM_PAINT nor allows BitBlt onto a window DC, so the
///   paint is forced with `SendMessage(WM_PAINT)` (BeginPaint/EndPaint run)
///   and the present is verified by blitting into an offscreen probe DC and
///   comparing pixels. Then everything is destroyed and GDI /
///   window / class / WndProc / handle counters must be back to 0 (the GDI
///   baseline is taken after one warm-up frame, as in `gdi_smoke`).
///   Also forced by `--smoke` or env `SYSMON_SMOKE=1`.
/// - **Interactive**: `moon run examples/sysmon_app -- --interactive` opens
///   the real window; close it to exit.

///|
const TIMER_ID : UInt64 = 1UL

///|
const INTERVAL_MS : UInt32 = 500U

///|
const SMOKE_INTERVAL_MS : UInt32 = 50U

///|
const SMOKE_FRAMES : Int32 = 5

///|
const WS_EX_TOOLWINDOW : UInt32 = 0x00000080U

///|
const WS_EX_NOACTIVATE : UInt32 = 0x08000000U

///|
/// Application state shared by the WndProc and the timer tick.
struct App {
  smoke : Bool
  /// Interactive window station: WM_PAINT presents to the window DC.
  /// Headless (service / SSH): paints still run BeginPaint/EndPaint but the
  /// BitBlt present is verified into an offscreen probe DC instead.
  visible : Bool
  sampler : Sampler
  mut gfx : Gfx?
  mut back : @Wingdi.MemoryDC?
  mut win : @Winuser.Window?
  mut failure : String?
  mut frames : Int32
  mut paints : Int32
  mut presents : Int32
  mut relayouts : Int32
  mut spark_changes : Int32
  mut prev_spark : (Int32, Int32, Array[UInt32])?
  mut gdi_baseline : UInt32
  mut gdi_end : UInt32
}

///|
fn App::new(smoke : Bool, visible : Bool) -> App {
  {
    smoke,
    visible,
    sampler: Sampler::new(),
    gfx: None,
    back: None,
    win: None,
    failure: None,
    frames: 0,
    paints: 0,
    presents: 0,
    relayouts: 0,
    spark_changes: 0,
    prev_spark: None,
    gdi_baseline: 0U,
    gdi_end: 0U,
  }
}

///|
/// Record the first failure and leave the message loop (callbacks cannot
/// raise through the WndProc trampoline).
fn App::fail(self : App, what : String) -> Unit {
  if self.failure is None {
    self.failure = Some(what)
  }
  @Winuser.post_quit(1)
}

///|
fn App::dpi(self : App) -> UInt32 {
  match self.gfx {
    Some(g) => g.dpi
    None => 96U
  }
}

///|
/// Re-render the back buffer from the current samples.
fn App::frame(self : App) -> Unit raise @Win32Runtime.Win32Failure {
  match (self.back, self.gfx) {
    (Some(b), Some(g)) => render(b, g, self.sampler)
    _ => ()
  }
}

///|
fn App::invalidate(self : App) -> Unit raise @Win32Runtime.Win32Failure {
  match self.win {
    Some(w) => if w.is_alive() { w.invalidate() }
    None => ()
  }
}

///|
/// WM_SIZE: re-create the back buffer at the new client size and re-layout.
fn App::resize(
  self : App,
  w : Int32,
  h : Int32,
) -> Unit raise @Win32Runtime.Win32Failure {
  if w <= 0 || h <= 0 {
    return // minimised
  }
  match self.back {
    Some(b) => {
      if b.width() == w && b.height() == h {
        return
      }
      self.back = None
      b.close()
    }
    None => ()
  }
  self.back = Some(@Wingdi.MemoryDC::new(w, h))
  self.relayouts += 1
  self.frame()
  self.invalidate()
}

///|
/// (Re-)create the DPI-dependent fonts / pens / brushes.
fn App::set_dpi(
  self : App,
  dpi : UInt32,
) -> Unit raise @Win32Runtime.Win32Failure {
  match self.gfx {
    Some(g) => {
      if g.dpi == dpi {
        return
      }
      self.gfx = None
      g.close()
    }
    None => ()
  }
  self.gfx = Some(Gfx::new(dpi))
  self.frame()
}

///|
/// Release every GDI resource the app owns.
fn App::release(self : App) -> Unit raise @Win32Runtime.Win32Failure {
  match self.back {
    Some(b) => {
      self.back = None
      b.close()
    }
    None => ()
  }
  match self.gfx {
    Some(g) => {
      self.gfx = None
      g.close()
    }
    None => ()
  }
}

///|
fn App::present(
  self : App,
  hdc : UInt64,
) -> Unit raise @Win32Runtime.Win32Failure {
  if !self.visible {
    return // no display surface behind a non-interactive window station
  }
  match self.back {
    Some(b) => {
      b.blit_to(hdc, 0, 0, b.width(), b.height())
      self.presents += 1
    }
    None => ()
  }
}

///|
/// Headless smoke: present the back buffer into an offscreen probe DC
/// with the same `blit_to` and check the copy matches.
fn App::present_probe(self : App) -> Unit raise @Win32Runtime.Win32Failure {
  let back = match self.back {
    Some(b) => b
    None => return
  }
  @Wingdi.with_memory_dc(back.width(), back.height(), probe => {
    back.blit_to(probe.hdc(), 0, 0, back.width(), back.height())
    let a = back.pixels()
    let b = probe.pixels()
    for i in 0..<a.length() {
      if (a[i] & 0x00FFFFFFU) != (b[i] & 0x00FFFFFFU) {
        return self.fail("present probe: pixel \{i} differs after blit_to")
      }
    }
  })
  self.presents += 1
}

///|
fn App::handler(self : App) -> @Win32Runtime.WndProc {
  fn(_h, msg, wp, lp) {
    if msg == @Winuser.WM_SIZE {
      let (w, h) = @Winuser.lparam_words(lp)
      self.resize(w, h) catch {
        e => self.fail("WM_SIZE: \{e}")
      }
      0L
    } else if msg == @Winuser.WM_PAINT {
      match self.win {
        Some(win) if win.is_alive() => {
          win.paint((hdc, _dirty) => self.present(hdc)) catch {
            e => self.fail("WM_PAINT: \{e}")
          }
          self.paints += 1
          0L
        }
        _ => @Win32Runtime.WNDPROC_DEFAULT
      }
    } else if msg == @Winuser.WM_ERASEBKGND && self.back is Some(_) {
      1L // the back buffer covers the whole client area: no flicker
    } else if msg == @Winuser.WM_DPICHANGED {
      let dpi = (wp & 0xFFFFUL).to_uint()
      // lParam: RECT* with the suggested new outer window rectangle.
      let rd = (i : Int32) => {
        @Win32Runtime.ptr_read_u32(@Win32Runtime.ptr_offset(lp, i * 4)).reinterpret_as_int()
      }
      let suggested = @Win32Runtime.Rect::new(rd(0), rd(1), rd(2), rd(3))
      try {
        self.set_dpi(dpi)
        match self.win {
          Some(win) => win.set_bounds(suggested)
          None => ()
        }
      } catch {
        e => self.fail("WM_DPICHANGED: \{e}")
      }
      0L
    } else if msg == @Winuser.WM_DESTROY {
      if !self.smoke {
        @Winuser.post_quit(0)
      }
      0L
    } else {
      @Win32Runtime.WNDPROC_DEFAULT
    }
  }
}

///|
/// Timer tick: sample, render, present.
fn App::tick(self : App) -> Unit raise @Win32Runtime.Win32Failure {
  self.sampler.sample()
  self.frame()
  self.frames += 1
  if self.smoke {
    self.smoke_tick()
  } else {
    self.invalidate()
  }
}

///|
fn diff_count(a : Array[UInt32], b : Array[UInt32]) -> Int32 {
  let mut n = 0
  for i in 0..<a.length() {
    if i >= b.length() || a[i] != b[i] {
      n += 1
    }
  }
  n
}

///|
/// Smoke checks for one frame, the forced paint, the tick-3 resize, and the
/// final tick.
fn App::smoke_tick(self : App) -> Unit raise @Win32Runtime.Win32Failure {
  let (back, gfx, win) = match (self.back, self.gfx, self.win) {
    (Some(b), Some(g), Some(w)) => (b, g, w)
    _ => return self.fail("tick \{self.frames}: window/back buffer missing")
  }
  let px = spark_pixels(back, gfx.dpi)
  let ink = count_px(px, c_spark)
  if ink == 0 {
    return self.fail("tick \{self.frames}: no sparkline pixels drawn")
  }
  match self.prev_spark {
    Some((w, h, old)) if w == back.width() && h == back.height() => {
      if diff_count(old, px) == 0 {
        return self.fail(
          "tick \{self.frames}: sparkline pixels unchanged since last frame",
        )
      }
      self.spark_changes += 1
    }
    _ => ()
  }
  if self.sampler.top.is_empty() {
    return self.fail("tick \{self.frames}: top-\{TOP_N} list is empty")
  }
  if self.frames == 3 {
    // Exercise WM_SIZE re-layout (set_bounds sends WM_SIZE synchronously).
    let b = win.bounds()
    win.set_bounds(
      @Win32Runtime.Rect::new(
        b.left,
        b.top,
        b.right + scale(80, gfx.dpi),
        b.bottom + scale(60, gfx.dpi),
      ),
    )
  }
  // Force a paint: invalidate + UpdateWindow sends WM_PAINT when the
  // window has a visible update region; on a non-interactive desktop (SSH
  // session) there is none, so send WM_PAINT directly (BeginPaint still
  // returns the window DC and the BitBlt present runs).
  let paints = self.paints
  win.invalidate()
  win.update()
  if self.paints == paints {
    win.send_message(@Winuser.WM_PAINT) |> ignore
  }
  if self.paints == paints {
    return self.fail("tick \{self.frames}: WM_PAINT was not handled")
  }
  if !self.visible {
    self.present_probe()
  }
  match self.back {
    Some(b) =>
      self.prev_spark = Some(
        (b.width(), b.height(), spark_pixels(b, self.dpi())),
      )
    None => ()
  }
  if self.frames >= SMOKE_FRAMES {
    win.kill_timer(TIMER_ID)
    self.gdi_end = @Winuser.gdi_object_count()
    @Winuser.post_quit(0)
  }
}

///|
/// Smoke unless `--interactive` is given (and neither `--smoke` nor
/// `SYSMON_SMOKE=1` forces smoke).
fn wants_interactive() -> Bool {
  let args = @Shellapi.command_line_args() catch { _ => [] }
  let env_smoke = (@Processenv.env_get("SYSMON_SMOKE") catch { _ => None }) ==
    Some("1")
  args.contains("--interactive") && !args.contains("--smoke") && !env_smoke
}

///|
/// Create the window, run the loop, tear everything down. Returns the
/// summary line.
fn run(smoke : Bool) -> String raise @Win32Runtime.Win32Failure {
  let _ = @Winuser.set_process_dpi_awareness_per_monitor_v2()
  let visible = @Winuser.desktop_is_interactive()
  let app = App::new(smoke, visible)
  app.sampler.sample() // CPU time baseline
  let code = @Winuser.with_window_class("MbtSysmonApp", app.handler(), cls => {
    let win = if smoke {
      @Winuser.Window::new(
        cls,
        "mbt sysmon",
        ex_style=WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE,
        rect=@Win32Runtime.Rect::new(-4000, -4000, -3440, -3540),
      )
    } else {
      @Winuser.Window::new(cls, "mbt sysmon")
    }
    app.win = Some(win)
    defer {
      win.close() catch {
        e => app.fail("DestroyWindow: \{e}")
      }
      app.release() catch {
        e => app.fail("GDI release: \{e}")
      }
    }
    let dpi = win.dpi()
    app.set_dpi(dpi)
    let b = win.bounds()
    win.set_bounds(
      @Win32Runtime.Rect::new(
        b.left,
        b.top,
        b.left + scale(560, dpi),
        b.top + scale(470, dpi),
      ),
    )
    // Optional: dark title bar (needs DWM; ignore where unsupported).
    @Dwmapi.set_window_dark_mode(win.hwnd(), true) catch {
      _ => ()
    }
    let cr = win.client_rect()
    app.resize(cr.width(), cr.height())
    // Warm-up frame (first real CPU sample).
    app.sampler.sample()
    app.frame()
    win.show(
      cmd=if smoke { @Winuser.SW_SHOWNOACTIVATE } else { @Winuser.SW_SHOW },
    )
    |> ignore
    win.update()
    if smoke {
      app.gdi_baseline = @Winuser.gdi_object_count()
      app.prev_spark = match app.back {
        Some(bb) => Some((bb.width(), bb.height(), spark_pixels(bb, app.dpi())))
        None => None
      }
    }
    win.set_timer(
      TIMER_ID,
      if smoke {
        SMOKE_INTERVAL_MS
      } else {
        INTERVAL_MS
      },
      on_tick=() => app.tick() catch { e => app.fail("tick: \{e}") },
    )
    @Winuser.run_message_loop()
  })
  match app.failure {
    Some(f) => abort("sysmon_app FAILED: \{f}")
    None => ()
  }
  if code != 0 {
    abort("sysmon_app FAILED: message loop exit code \{code}")
  }
  // Leak checks: GDI (typed), windows, classes, WndProc registrations, handles.
  let gdi_live = @Wingdi.live_gdi_objects()
  let wins = @Winuser.live_windows()
  let classes = @Winuser.live_window_classes()
  let procs = @Win32Runtime.registered_wndproc_count()
  let handles = @Win32Runtime.live_handles()
  if gdi_live != 0 || wins != 0 || classes != 0 || procs != 0 || handles != 0L {
    abort(
      "sysmon_app FAILED: leaks gdi=\{gdi_live} windows=\{wins} classes=\{classes} wndprocs=\{procs} handles=\{handles}",
    )
  }
  if !smoke {
    return "sysmon_app: closed cleanly after \{app.frames} frames leaks=0"
  }
  if app.frames != SMOKE_FRAMES || app.spark_changes != SMOKE_FRAMES {
    abort(
      "sysmon_app FAILED: frames=\{app.frames} spark_changes=\{app.spark_changes}",
    )
  }
  if app.paints < SMOKE_FRAMES || app.presents < SMOKE_FRAMES {
    abort("sysmon_app FAILED: paints=\{app.paints} presents=\{app.presents}")
  }
  if app.gdi_end != app.gdi_baseline {
    abort(
      "sysmon_app FAILED: GDI objects \{app.gdi_baseline} -> \{app.gdi_end} across frames",
    )
  }
  let top = match app.sampler.top.get(0) {
    Some(p) => p.name
    None => abort("sysmon_app FAILED: empty top list")
  }
  println(
    "sysmon_app detail: desktop=\{if visible { "interactive" } else { "headless" }} paints=\{app.paints} presents=\{app.presents} relayouts=\{app.relayouts} dpi=\{app.dpi()} samples=\{app.sampler.samples} top5=\{app.sampler.top.length()}",
  )
  "sysmon_app ok: frames=\{app.frames} cpu=\{fmt1(app.sampler.cpu())}% mem=\{app.sampler.mem_load()}% top=\{top} gdi=\{app.gdi_baseline}->\{app.gdi_end} leaks=0"
}

///|
#cfg(platform="windows")
fn main {
  let smoke = !wants_interactive()
  let line = run(smoke) catch { e => abort("sysmon_app FAILED: \{e}") }
  println(line)
}

///|
#cfg(not(platform="windows"))
fn main {
  // Host: every Typed call raises ERROR_NOT_SUPPORTED; the app logic still
  // type-checks here and runs for real on Windows.
  let smoke = !wants_interactive()
  let unsupported = try {
    let _ = run(smoke)
    false
  } catch {
    _ => true
  }
  println(
    "sysmon_app: run on Windows (MSVC + vcvars64) for the live system monitor (host smoke=\{smoke} unsupported=\{unsupported})",
  )
}
