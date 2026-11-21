///|
/// Offline GDI rendering-to-memory smoke (`gdi32.lib` + `user32.lib`):
/// - 128x64 32bpp top-down DIB in a memory DC (`@Wingdi.MemoryDC`)
/// - FillRect white, red Rectangle, green Ellipse, blue MoveToEx/LineTo
/// - TextOutW / GetTextExtentPoint32W / DrawTextW(DT_CALCRECT) with a String
/// - direct DIB pixel reads/writes and BitBlt between two memory DCs
/// - every GDI object closed: Typed counter 0, GetGuiResources(GR_GDIOBJECTS)
///   back to baseline, live_handles() == 0.

///|
#cfg(platform="windows")
fn hex(v : UInt32) -> String {
  let digits : Array[Char] = [
    '0', '1', '2', '3', '4', '5', '6', '7', '8', '9', 'A', 'B', 'C', 'D', 'E', 'F',
  ]
  let buf = StringBuilder()
  for i = 7; i >= 0; i = i - 1 {
    buf.write_char(digits[((v >> (i * 4)) & 0xFU).reinterpret_as_int()])
  }
  "0x" + buf.to_string()
}

///|
#cfg(platform="windows")
fn expect_pixel(
  dc : @Wingdi.MemoryDC,
  x : Int32,
  y : Int32,
  want : UInt32,
  what : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  let got = dc.read_pixel(x, y) & 0x00FFFFFFU
  if got != want {
    abort("\{what}: pixel(\{x},\{y}) = \{hex(got)}, want \{hex(want)}")
  }
}

///|
/// One full render pass; returns (text_w, text_h, changed_px, calc_w,
/// typed_peak, gdi_peak). Closes every object it creates.
#cfg(platform="windows")
fn scenario() -> (Int32, Int32, Int32, Int32, Int32, UInt32) raise @Win32Runtime.Win32Failure {
  let white = @Wingdi.rgb(255, 255, 255)
  let red = @Wingdi.rgb(255, 0, 0)
  let green = @Wingdi.rgb(0, 255, 0)
  let blue = @Wingdi.rgb(0, 0, 255)
  let text = "mbt GDI 文字"
  let dc = @Wingdi.MemoryDC::new(128, 64)

  // 1. Fill white.
  dc.clear(white)
  expect_pixel(dc, 0, 0, 0x00FFFFFFU, "clear")
  expect_pixel(dc, 127, 63, 0x00FFFFFFU, "clear")

  // 2. Red rectangle (red pen + red brush) -> centre is red in BGRA.
  let red_brush = @Wingdi.GdiObject::solid_brush(red)
  let red_pen = @Wingdi.GdiObject::pen(@Wingdi.PS_SOLID, 1, red)
  dc.with_object(red_pen, () => {
    dc.with_object(red_brush, () => dc.rectangle(10, 10, 40, 30))
  })
  expect_pixel(dc, 25, 20, @Wingdi.colorref_to_pixel(red), "rectangle")
  if (dc.read_pixel(25, 20) & 0x00FFFFFFU) != 0x00FF0000U {
    abort("rectangle centre is not BGRA red")
  }
  expect_pixel(dc, 5, 5, 0x00FFFFFFU, "outside rectangle")

  // 3. Green ellipse + blue line change pixels.
  let green_brush = @Wingdi.GdiObject::solid_brush(green)
  dc.with_object(green_brush, () => dc.ellipse(50, 4, 82, 36))
  expect_pixel(dc, 66, 20, 0x0000FF00U, "ellipse")
  expect_pixel(dc, 50, 4, 0x00FFFFFFU, "ellipse corner")
  let blue_pen = @Wingdi.GdiObject::pen(@Wingdi.PS_SOLID, 1, blue)
  dc.with_object(blue_pen, () => {
    dc.move_to(0, 61)
    dc.line_to(128, 61)
  })
  expect_pixel(dc, 64, 61, 0x000000FFU, "line")
  expect_pixel(dc, 64, 60, 0x00FFFFFFU, "above line")

  // 4. Text: GetTextExtentPoint32W width > 0 and TextOutW changes pixels.
  let font = @Wingdi.GdiObject::font("Microsoft YaHei", 14)
  let tx = 2
  let ty = 38
  let (tw, th, changed, calc_w) = dc.with_object(font, () => {
    let _ = dc.set_bk_mode(@Wingdi.TRANSPARENT)
    let _ = dc.set_text_color(@Wingdi.rgb(0, 0, 0))
    let (tw, th) = dc.text_extent(text)
    if tw <= 0 || th <= 0 {
      abort("text_extent returned \{tw}x\{th}")
    }
    let before = dc.pixels()
    dc.text_out(tx, ty, text)
    let after = dc.pixels()
    let mut changed = 0
    let y_end = if ty + th > 64 { 64 } else { ty + th }
    let x_end = if tx + tw > 128 { 128 } else { tx + tw }
    for y in ty..<y_end {
      for x in tx..<x_end {
        if before[y * 128 + x] != after[y * 128 + x] {
          changed += 1
        }
      }
    }
    let (_, calc) = dc.draw_text(
      text,
      @Win32Runtime.Rect::new(0, 0, 0, 0),
      @Winuser.DT_CALCRECT | @Winuser.DT_SINGLELINE | @Winuser.DT_NOPREFIX,
    )
    (tw, th, changed, calc.width())
  })
  if changed == 0 {
    abort("TextOutW changed no pixels inside its extent")
  }
  if calc_w <= 0 {
    abort("DrawTextW(DT_CALCRECT) width \{calc_w}")
  }

  // 5. BitBlt copy into a second memory DC matches the source pixels.
  let dc2 = @Wingdi.MemoryDC::new(128, 64)
  dc2.blit_from(0, 0, 128, 64, dc, 0, 0)
  let src_px = dc.pixels()
  let dst_px = dc2.pixels()
  for i in 0..<src_px.length() {
    if (src_px[i] & 0x00FFFFFFU) != (dst_px[i] & 0x00FFFFFFU) {
      abort(
        "BitBlt mismatch at index \{i}: \{hex(src_px[i])} vs \{hex(dst_px[i])}",
      )
    }
  }
  // Direct DIB write/read round-trip.
  dc2.write_pixel(1, 1, 0x00123456U)
  expect_pixel(dc2, 1, 1, 0x00123456U, "write_pixel")
  let peak_typed = @Wingdi.live_gdi_objects()
  let peak_gdi = @Winuser.gdi_object_count()

  // 6. Close everything.
  dc2.close()
  dc.close()
  dc.close() // idempotent
  font.close()
  blue_pen.close()
  green_brush.close()
  red_pen.close()
  red_brush.close()
  (tw, th, changed, calc_w, peak_typed, peak_gdi)
}

///|
#cfg(platform="windows")
fn run_smoke() -> Unit {
  try {
    // Warm-up pass: GDI lazily creates per-process objects on first use and
    // caches deleted solid pens/brushes for reuse, so the steady-state
    // baseline is taken after one full pass; the second pass must return
    // to it exactly.
    let _ = scenario()
    if @Wingdi.live_gdi_objects() != 0 {
      abort("warm-up pass leaked typed GDI objects")
    }
    let gdi_baseline = @Winuser.gdi_object_count()
    let (tw, th, changed, calc_w, peak_typed, peak_gdi) = scenario()
    let live = @Wingdi.live_gdi_objects()
    if live != 0 {
      abort("live_gdi_objects = \{live} after close")
    }
    let gdi_after = @Winuser.gdi_object_count()
    if gdi_after != gdi_baseline {
      abort(
        "GDI object count \{gdi_after} != baseline \{gdi_baseline} (peak \{peak_gdi})",
      )
    }
    let handles = @Win32Runtime.live_handles()
    if handles != 0L {
      abort("live_handles = \{handles}")
    }
    let red = @Wingdi.colorref_to_pixel(@Wingdi.rgb(255, 0, 0))
    println(
      "gdi_smoke ok: dib=128x64 red=\{hex(red)} text=\{tw}x\{th} changed=\{changed} calc_w=\{calc_w} blt=match typed_peak=\{peak_typed} gdi=\{gdi_baseline}->\{peak_gdi}->\{gdi_after} handles=\{handles}",
    )
  } catch {
    e => abort("gdi_smoke failed: \{e}")
  }
}

///|
#cfg(not(platform="windows"))
fn run_smoke() -> Unit {
  let _ = @Win32Runtime.null_ptr()
  let _ = @Wingdi.WIN32_PACKAGE
  let _ = @Wingdi.PS_SOLID
  let _ = @Wingdi.TRANSPARENT
  let _ = @Wingdi.SRCCOPY
  let _ = @Wingdi.live_gdi_objects()
  let _ = @Wingdi.rgb(255, 0, 0)
  let _ = @Winuser.GR_GDIOBJECTS
  let _ = @Winuser.DT_CALCRECT
  // Typed calls raise ERROR_NOT_SUPPORTED off Windows.
  let unsupported = try {
    let _ = @Wingdi.MemoryDC::new(1, 1)
    false
  } catch {
    _ => true
  }
  println(
    "gdi_smoke: run on Windows (MSVC + vcvars64) for GDI memory-DC rendering (host stub unsupported=\{unsupported})",
  )
}

///|
fn main {
  run_smoke()
}
