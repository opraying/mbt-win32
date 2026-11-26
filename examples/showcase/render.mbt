///|
/// Theme colours (`COLORREF`s). Dark palette to match the DWM dark title bar.
let c_bg : UInt32 = @Wingdi.rgb(24, 26, 31)

///|
let c_panel : UInt32 = @Wingdi.rgb(38, 41, 49)

///|
let c_grid : UInt32 = @Wingdi.rgb(62, 66, 78)

///|
let c_text : UInt32 = @Wingdi.rgb(228, 231, 238)

///|
let c_dim : UInt32 = @Wingdi.rgb(140, 147, 162)

///|
let c_spark : UInt32 = @Wingdi.rgb(80, 200, 255)

///|
let c_mem : UInt32 = @Wingdi.rgb(110, 205, 130)

///|
/// DPI-dependent GDI resources (fonts, pens, brushes). Recreated on
/// `WM_DPICHANGED`; every object is closed by `close`.
struct Gfx {
  dpi : UInt32
  font : @Wingdi.GdiObject
  font_bold : @Wingdi.GdiObject
  font_small : @Wingdi.GdiObject
  bg : @Wingdi.GdiObject
  panel : @Wingdi.GdiObject
  mem : @Wingdi.GdiObject
  spark_pen : @Wingdi.GdiObject
  grid_pen : @Wingdi.GdiObject
}

///|
/// Scale a 96-DPI length to `dpi`.
fn scale(v : Int32, dpi : UInt32) -> Int32 {
  (v * dpi.reinterpret_as_int() + 48) / 96
}

///|
fn Gfx::new(dpi : UInt32) -> Gfx raise @Win32Runtime.Win32Failure {
  let face = "Segoe UI"
  let made : Array[@Wingdi.GdiObject] = []
  // Close what was already created if a later object fails.
  errdefer (for o in made {
    o.close() catch {
      _ => ()
    }
  })
  fn keep(o : @Wingdi.GdiObject) -> @Wingdi.GdiObject {
    made.push(o)
    o
  }

  let font = keep(@Wingdi.GdiObject::font(face, scale(15, dpi)))
  let font_bold = keep(
    @Wingdi.GdiObject::font(face, scale(20, dpi), weight=700),
  )
  let font_small = keep(@Wingdi.GdiObject::font(face, scale(12, dpi)))
  let bg = keep(@Wingdi.GdiObject::solid_brush(c_bg))
  let panel = keep(@Wingdi.GdiObject::solid_brush(c_panel))
  let mem = keep(@Wingdi.GdiObject::solid_brush(c_mem))
  let spark_pen = keep(
    @Wingdi.GdiObject::pen(@Wingdi.PS_SOLID, scale(2, dpi), c_spark),
  )
  let grid_pen = keep(@Wingdi.GdiObject::pen(@Wingdi.PS_SOLID, 1, c_grid))
  { dpi, font, font_bold, font_small, bg, panel, mem, spark_pen, grid_pen, }
}

///|
fn Gfx::close(self : Gfx) -> Unit raise @Win32Runtime.Win32Failure {
  self.font.close()
  self.font_bold.close()
  self.font_small.close()
  self.bg.close()
  self.panel.close()
  self.mem.close()
  self.spark_pen.close()
  self.grid_pen.close()
}

///|
/// Client-area layout for a `w` x `h` window at `dpi`.
struct Layout {
  header : @Win32Runtime.Rect
  spark : @Win32Runtime.Rect
  mem : @Win32Runtime.Rect
  table : @Win32Runtime.Rect
  row_h : Int32
}

///|
fn layout(w : Int32, h : Int32, dpi : UInt32) -> Layout {
  let pad = scale(12, dpi)
  let gap = scale(10, dpi)
  let header_h = scale(30, dpi)
  let mem_h = scale(24, dpi)
  let row_h = scale(21, dpi)
  let table_h = row_h * (TOP_N + 1)
  let header = @Win32Runtime.Rect::new(pad, pad, w - pad, pad + header_h)
  let spark_top = header.bottom + gap
  let spark_bottom = {
    let b = h - pad - table_h - gap - mem_h - gap
    let min_b = spark_top + scale(48, dpi)
    if b < min_b {
      min_b
    } else {
      b
    }
  }
  let spark = @Win32Runtime.Rect::new(pad, spark_top, w - pad, spark_bottom)
  let mem = @Win32Runtime.Rect::new(
    pad,
    spark.bottom + gap,
    w - pad,
    spark.bottom + gap + mem_h,
  )
  let table = @Win32Runtime.Rect::new(
    pad,
    mem.bottom + gap,
    w - pad,
    mem.bottom + gap + table_h,
  )
  { header, spark, mem, table, row_h, }
}

///|
fn text(
  dc : @Wingdi.MemoryDC,
  s : String,
  rc : @Win32Runtime.Rect,
  align : UInt32,
) -> Unit raise @Win32Runtime.Win32Failure {
  let fmt = align |
    @Winuser.DT_SINGLELINE |
    @Winuser.DT_VCENTER |
    @Winuser.DT_NOPREFIX |
    @Winuser.DT_END_ELLIPSIS
  dc.draw_text(s, rc, fmt) |> ignore
}

///|
fn inset(rc : @Win32Runtime.Rect, dx : Int32, dy : Int32) -> @Win32Runtime.Rect {
  @Win32Runtime.Rect::new(
    rc.left + dx,
    rc.top + dy,
    rc.right - dx,
    rc.bottom - dy,
  )
}

///|
/// `rc` narrowed horizontally to `left..right`.
fn span(
  rc : @Win32Runtime.Rect,
  left : Int32,
  right : Int32,
) -> @Win32Runtime.Rect {
  @Win32Runtime.Rect::new(left, rc.top, right, rc.bottom)
}

///|
/// Render one full frame into the back buffer `dc` (`w` x `h` client area).
fn render(
  dc : @Wingdi.MemoryDC,
  g : Gfx,
  s : Sampler,
) -> Unit raise @Win32Runtime.Win32Failure {
  let w = dc.width()
  let h = dc.height()
  let lay = layout(w, h, g.dpi)
  let px = (v : Int32) => scale(v, g.dpi)
  dc.fill_rect(0, 0, w, h, g.bg)
  dc.set_bk_mode(@Wingdi.TRANSPARENT) |> ignore

  // Header: title left, live numbers right.
  dc.set_text_color(c_text) |> ignore
  dc.with_object(g.font_bold, () => {
    text(dc, "mbt sysmon", lay.header, @Winuser.DT_LEFT)
  })
  dc.with_object(g.font, () => {
    text(
      dc,
      "CPU \{fmt1(s.cpu())}%    Memory \{s.mem_load()}%",
      lay.header,
      @Winuser.DT_RIGHT,
    )
  })

  // CPU sparkline panel (newest sample at the right edge).
  let sp = lay.spark
  dc.fill_rect(sp.left, sp.top, sp.right, sp.bottom, g.panel)
  let inner = inset(sp, px(6), px(6))
  dc.with_object(g.grid_pen, () => {
    for q in 1..<4 {
      let y = inner.bottom - inner.height() * q / 4
      dc.move_to(inner.left, y)
      dc.line_to(inner.right, y)
    }
  })
  let n = s.history.length()
  if n > 0 {
    let step = inner.width().to_double() / (HISTORY - 1).to_double()
    let pt = (i : Int32) => {
      let v = s.history[i]
      let x = inner.right.to_double() - (n - 1 - i).to_double() * step
      let y = inner.bottom.to_double() - v / 100.0 * inner.height().to_double()
      (x.to_int(), y.to_int())
    }
    dc.with_object(g.spark_pen, () => {
      let (x0, y0) = pt(0)
      dc.move_to(x0, y0)
      if n == 1 {
        dc.line_to(x0 - px(2), y0)
      }
      for i in 1..<n {
        let (x, y) = pt(i)
        dc.line_to(x, y)
      }
    })
  }
  dc.set_text_color(c_dim) |> ignore
  dc.with_object(g.font_small, () => {
    let label = @Win32Runtime.Rect::new(
      inner.left,
      inner.top,
      inner.right,
      inner.top + px(16),
    )
    text(dc, "CPU, last \{HISTORY} samples", label, @Winuser.DT_LEFT)
    text(dc, "100%", label, @Winuser.DT_RIGHT)
  })

  // Memory bar.
  let mb = lay.mem
  dc.fill_rect(mb.left, mb.top, mb.right, mb.bottom, g.panel)
  let load = s.mem_load().reinterpret_as_int()
  let used_w = mb.width() * (if load > 100 { 100 } else { load }) / 100
  if used_w > 0 {
    dc.fill_rect(mb.left, mb.top, mb.left + used_w, mb.bottom, g.mem)
  }
  let mem_label = match s.mem {
    Some(m) =>
      "Memory \{load}%   \{fmt_bytes(m.total_phys - m.avail_phys)} / \{fmt_bytes(m.total_phys)}"
    None => "Memory"
  }
  dc.set_text_color(c_text) |> ignore
  dc.with_object(g.font, () => {
    text(dc, mem_label, inset(mb, px(8), 0), @Winuser.DT_LEFT)
  })

  // Top processes table.
  let tb = lay.table
  let col_ws = tb.right - px(8)
  let col_pid = tb.right - px(110)
  let col_name = tb.left + px(8)
  let row = (r : Int32) => {
    @Win32Runtime.Rect::new(
      tb.left,
      tb.top + r * lay.row_h,
      tb.right,
      tb.top + (r + 1) * lay.row_h,
    )
  }
  dc.set_text_color(c_dim) |> ignore
  dc.with_object(g.font_small, () => {
    let r = row(0)
    text(
      dc,
      "Top \{TOP_N} processes (working set)",
      span(r, col_name, col_pid - px(60)),
      @Winuser.DT_LEFT,
    )
    text(dc, "PID", span(r, r.left, col_pid), @Winuser.DT_RIGHT)
    text(dc, "Working set", span(r, r.left, col_ws), @Winuser.DT_RIGHT)
  })
  dc.set_text_color(c_text) |> ignore
  dc.with_object(g.font, () => {
    for i, p in s.top {
      let r = row(i + 1)
      if i % 2 == 0 {
        dc.fill_rect(r.left, r.top, r.right, r.bottom, g.panel)
      }
      text(dc, p.name, span(r, col_name, col_pid - px(60)), @Winuser.DT_LEFT)
      text(dc, "\{p.pid}", span(r, r.left, col_pid), @Winuser.DT_RIGHT)
      text(
        dc,
        fmt_bytes(p.working_set),
        span(r, r.left, col_ws),
        @Winuser.DT_RIGHT,
      )
    }
  })
}

///|
/// Pixels (`0x00RRGGBB`) of the sparkline panel, for frame-to-frame diffs.
fn spark_pixels(
  dc : @Wingdi.MemoryDC,
  dpi : UInt32,
) -> Array[UInt32] raise @Win32Runtime.Win32Failure {
  let w = dc.width()
  let sp = layout(w, dc.height(), dpi).spark
  let all = dc.pixels()
  let out : Array[UInt32] = []
  for y in sp.top..<sp.bottom {
    for x in sp.left..<sp.right {
      if x >= 0 && x < w && y >= 0 && y < dc.height() {
        out.push(all[y * w + x] & 0x00FFFFFFU)
      }
    }
  }
  out
}

///|
fn count_px(px : Array[UInt32], color : UInt32) -> Int32 {
  let want = @Wingdi.colorref_to_pixel(color) & 0x00FFFFFFU
  let mut n = 0
  for p in px {
    if p == want {
      n += 1
    }
  }
  n
}
