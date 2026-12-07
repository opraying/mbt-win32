///|
/// - **Overlay**: raii-async
///
/// Typed helpers over Winuser sys bindings.
#deprecated("use `message_box`")
#cfg(platform="windows")
pub fn message_a(
  hwnd : UInt64,
  text_z : Bytes,
  caption_z : Bytes,
  u_type : UInt32,
) -> Int32 {
  defer @Win32Runtime.keep_alive(text_z)
  defer @Win32Runtime.keep_alive(caption_z)
  message_box_a(
    hwnd,
    @Win32Runtime.cstr_ptr(text_z),
    @Win32Runtime.cstr_ptr(caption_z),
    u_type,
  )
}

///|
#deprecated("use `message_box`")
#cfg(not(platform="windows"))
pub fn message_a(
  hwnd : UInt64,
  text_z : Bytes,
  caption_z : Bytes,
  u_type : UInt32,
) -> Int32 {
  ignore(hwnd)
  ignore(text_z)
  ignore(caption_z)
  ignore(u_type)
  0
}

///|
#deprecated("use `message_beep`")
#cfg(platform="windows")
pub fn beep(u_type : UInt32) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_win32_bool(message_beep_sys(u_type))
}

///|
#deprecated("use `message_beep`")
#cfg(not(platform="windows"))
pub fn beep(u_type : UInt32) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(u_type)
  @Win32Runtime.raise_not_implemented()
}

///|
#cfg(platform="windows")
pub fn desktop_window() -> UInt64 {
  get_desktop_window()
}

///|
#cfg(not(platform="windows"))
pub fn desktop_window() -> UInt64 {
  0UL
}

///|
#cfg(platform="windows")
pub fn foreground_window() -> UInt64 {
  get_foreground_window()
}

///|
#cfg(not(platform="windows"))
pub fn foreground_window() -> UInt64 {
  0UL
}

///|
#deprecated("use `set_foreground_window`")
#cfg(platform="windows")
pub fn set_foreground(hwnd : UInt64) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_win32_bool(set_foreground_window_sys(hwnd))
}

///|
#deprecated("use `set_foreground_window`")
#cfg(not(platform="windows"))
pub fn set_foreground(hwnd : UInt64) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(hwnd)
  @Win32Runtime.raise_not_implemented()
}

///|
#cfg(platform="windows")
pub fn is_window(hwnd : UInt64) -> Bool {
  @Win32Runtime.bool_from_win32(is_window_sys(hwnd))
}

///|
#cfg(not(platform="windows"))
pub fn is_window(hwnd : UInt64) -> Bool {
  ignore(hwnd)
  false
}

///|
#deprecated("use `is_window`")
pub fn window_is(hwnd : UInt64) -> Bool {
  is_window(hwnd)
}

///|
#cfg(platform="windows")
pub fn show(hwnd : UInt64, cmd_show : Int32) -> Bool {
  @Win32Runtime.bool_from_win32(show_window(hwnd, cmd_show))
}

///|
#cfg(not(platform="windows"))
pub fn show(hwnd : UInt64, cmd_show : Int32) -> Bool {
  ignore(hwnd)
  ignore(cmd_show)
  false
}

///|
#cfg(platform="windows")
pub fn system_metrics(index : Int32) -> Int32 {
  get_system_metrics(index)
}

///|
#cfg(not(platform="windows"))
pub fn system_metrics(index : Int32) -> Int32 {
  ignore(index)
  0
}

///|
#deprecated("use `set_cursor_pos`")
#cfg(platform="windows")
pub fn set_cursor(
  x : Int32,
  y : Int32,
) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_win32_bool(set_cursor_pos_sys(x, y))
}

///|
#deprecated("use `set_cursor_pos`")
#cfg(not(platform="windows"))
pub fn set_cursor(
  x : Int32,
  y : Int32,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(x)
  ignore(y)
  @Win32Runtime.raise_not_implemented()
}

///|
/// Private exact-ABI x64 externs for Kernel32/User32 APIs where 64-bit
/// handles/pointers/SIZE_T are required on Windows x64.
#cfg(platform="windows")
const GMEM_MOVEABLE : UInt32 = 0x0002U

///|
#cfg(platform="windows")
const DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2_RAW : UInt64 = 0xFFFF_FFFF_FFFF_FFFCUL

///|
#cfg(platform="windows")
extern "C" fn global_alloc_raw(u_flags : UInt32, dw_bytes : UInt64) -> UInt64 = "GlobalAlloc"

///|
#cfg(platform="windows")
extern "C" fn global_lock_raw(h_mem : UInt64) -> UInt64 = "GlobalLock"

///|
#cfg(platform="windows")
extern "C" fn global_unlock_raw(h_mem : UInt64) -> Int32 = "GlobalUnlock"

///|
#cfg(platform="windows")
extern "C" fn global_free_raw(h_mem : UInt64) -> UInt64 = "GlobalFree"

///|
#cfg(platform="windows")
extern "C" fn global_size_raw(h_mem : UInt64) -> UInt64 = "GlobalSize"

///|
#cfg(platform="windows")
extern "C" fn get_module_handle_w_raw(lp_module_name : UInt64) -> UInt64 = "GetModuleHandleW"

///|
#cfg(platform="windows")
extern "C" fn set_cursor_raw(h_cursor : UInt64) -> UInt64 = "SetCursor"

///|
#cfg(platform="windows")
#borrow(lp_point)
extern "C" fn client_to_screen_raw(
  hwnd : UInt64,
  lp_point : FixedArray[Byte],
) -> Int32 = "ClientToScreen"

///|
#cfg(platform="windows")
extern "C" fn enable_window_raw(hwnd : UInt64, b_enable : Int32) -> Int32 = "EnableWindow"

///|
#cfg(platform="windows")
extern "C" fn set_focus_raw(hwnd : UInt64) -> UInt64 = "SetFocus"

///|
#cfg(platform="windows")
extern "C" fn call_window_proc_w_raw(
  lp_prev_wnd_func : UInt64,
  h_wnd : UInt64,
  msg : UInt32,
  w_param : UInt64,
  l_param : Int64,
) -> Int64 = "CallWindowProcW"

///|
extern "C" fn win32_winuser_drag_accept_files_ffi(
  hwnd : UInt64,
  accept : Int32,
) -> Int32 = "win32_winuser_drag_accept_files"

///|
extern "C" fn win32_winuser_drag_query_count_ffi(hdrop : UInt64) -> UInt32 = "win32_winuser_drag_query_count"

///|
extern "C" fn win32_winuser_drag_query_file_len_ffi(
  hdrop : UInt64,
  index : UInt32,
) -> UInt32 = "win32_winuser_drag_query_file_len"

///|
#borrow(buf)
extern "C" fn win32_winuser_drag_query_file_copy_ffi(
  hdrop : UInt64,
  index : UInt32,
  buf : FixedArray[Byte],
  cch : UInt32,
) -> UInt32 = "win32_winuser_drag_query_file_copy"

///|
#borrow(out_xy)
extern "C" fn win32_winuser_drag_query_point_ffi(
  hdrop : UInt64,
  out_xy : FixedArray[Byte],
) -> Int32 = "win32_winuser_drag_query_point"

///|
extern "C" fn win32_winuser_drag_finish_ffi(hdrop : UInt64) -> Unit = "win32_winuser_drag_finish"

///|
#cfg(platform="windows")
fn fail_win32_code(err : UInt32) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.set_last_error(err)
  @Win32Runtime.check_win32_bool(0)
}

///|
/// Set the system clipboard to UTF-16LE Unicode text (`CF_UNICODETEXT`).
#cfg(platform="windows")
pub fn clipboard_set_text(
  text : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  let wide = @Win32Runtime.to_wide_cstr(text)
  let byte_len = wide.length().reinterpret_as_uint().to_uint64()
  @Win32Runtime.check_win32_bool(open_clipboard(0UL))
  if empty_clipboard() == 0 {
    let err = @Win32Runtime.get_last_error()
    let _ = close_clipboard()
    fail_win32_code(err)
    return
  }
  let hmem = global_alloc_raw(GMEM_MOVEABLE, byte_len)
  if hmem == 0UL {
    let err = @Win32Runtime.get_last_error()
    let _ = close_clipboard()
    fail_win32_code(err)
    return
  }
  let ptr = global_lock_raw(hmem)
  if ptr == 0UL {
    let err = @Win32Runtime.get_last_error()
    let _ = global_free_raw(hmem)
    let _ = close_clipboard()
    fail_win32_code(err)
    return
  }
  @Win32Runtime.ptr_write_bytes(ptr, wide)
  let _ = global_unlock_raw(hmem)
  let res = set_clipboard_data(CF_UNICODETEXT, hmem)
  if res == 0UL {
    let err = @Win32Runtime.get_last_error()
    let _ = global_free_raw(hmem)
    let _ = close_clipboard()
    fail_win32_code(err)
    return
  }
  let _ = close_clipboard()
}

///|
#cfg(not(platform="windows"))
pub fn clipboard_set_text(
  text : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(text)
  @Win32Runtime.check_hresult(0x80004001U.reinterpret_as_int())
}

///|
/// Read UTF-16LE Unicode text (`CF_UNICODETEXT`) from the system clipboard.
/// Returns `None` if no Unicode text is currently on the clipboard.
#cfg(platform="windows")
pub fn clipboard_get_text() -> String? raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_win32_bool(open_clipboard(0UL))
  let hmem = get_clipboard_data(CF_UNICODETEXT)
  if hmem == 0UL {
    let _ = close_clipboard()
    return None
  }
  let ptr = global_lock_raw(hmem)
  if ptr == 0UL {
    let err = @Win32Runtime.get_last_error()
    let _ = close_clipboard()
    fail_win32_code(err)
    return None
  }
  let text = @Win32Runtime.ptr_read_wide_cstr(ptr)
  let _ = global_unlock_raw(hmem)
  let _ = close_clipboard()
  Some(text)
}

///|
#cfg(not(platform="windows"))
pub fn clipboard_get_text() -> String? raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_hresult(0x80004001U.reinterpret_as_int())
  None
}

///|
/// Read UTF-16LE Unicode text (`CF_UNICODETEXT`) from the system clipboard.
/// Delegates to `clipboard_get_text()`.
pub fn clipboard_text() -> String? raise @Win32Runtime.Win32Failure {
  clipboard_get_text()
}

///|
/// `true` when `CF_UNICODETEXT` is currently available on the clipboard.
#cfg(platform="windows")
pub fn clipboard_has_text() -> Bool {
  is_clipboard_format_available(CF_UNICODETEXT) != 0
}

///|
#cfg(not(platform="windows"))
pub fn clipboard_has_text() -> Bool {
  false
}

///|
/// Open the system clipboard (`OpenClipboard(hwnd)`), run `f()`, and always
/// `CloseClipboard()` before returning or propagating an error.
#cfg(platform="windows")
pub fn[R] with_clipboard(
  hwnd~ : UInt64 = 0UL,
  f : () -> R raise @Win32Runtime.Win32Failure,
) -> R raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_win32_bool(open_clipboard(hwnd))
  defer ignore(close_clipboard())
  f()
}

///|
#cfg(not(platform="windows"))
pub fn[R] with_clipboard(
  hwnd~ : UInt64 = 0UL,
  f : () -> R raise @Win32Runtime.Win32Failure,
) -> R raise @Win32Runtime.Win32Failure {
  ignore(hwnd)
  ignore(f)
  raise @Win32Runtime.requires_windows("Winuser.with_clipboard", 17763)
}

///|
/// Clipboard format `CF_DIBV5` (`17`).
pub const CF_DIBV5 : UInt32 = 17U

///|
const BITMAPV5HEADER_SIZE : Int32 = 124

///|
const BI_RGB_RAW : UInt32 = 0U

///|
const BI_BITFIELDS_RAW : UInt32 = 3U

///|
const LCS_SRGB_RAW : UInt32 = 0x73524742U

///|
const LCS_GM_IMAGES_RAW : UInt32 = 4U

///|
fn encode_dibv5_from_rgba(
  rgba : Bytes,
  width : Int32,
  height : Int32,
) -> Bytes raise @Win32Runtime.Win32Failure {
  if width <= 0 || height <= 0 {
    @Win32Runtime.raise_win32_error(87U) // ERROR_INVALID_PARAMETER
  }
  let pixel_bytes_64 = width.to_int64() * height.to_int64() * 4L
  if pixel_bytes_64 <= 0L ||
    pixel_bytes_64 > 0x7FFF_FF00L ||
    rgba.length().to_int64() != pixel_bytes_64 {
    @Win32Runtime.raise_win32_error(87U) // ERROR_INVALID_PARAMETER
  }
  let pixel_bytes = pixel_bytes_64.to_int()
  let total = BITMAPV5HEADER_SIZE + pixel_bytes
  let buf = FixedArray::make(total, b'\x00')
  @Win32Runtime.write_u32_le(buf, 0, BITMAPV5HEADER_SIZE.reinterpret_as_uint())
  @Win32Runtime.write_i32_le(buf, 4, width)
  // Bottom-up DIB (positive height) for maximum Windows clipboard compatibility.
  @Win32Runtime.write_i32_le(buf, 8, height)
  @Win32Runtime.write_u16_le(buf, 12, 1U.to_uint16()) // bV5Planes
  @Win32Runtime.write_u16_le(buf, 14, 32U.to_uint16()) // bV5BitCount
  @Win32Runtime.write_u32_le(buf, 16, BI_BITFIELDS_RAW) // bV5Compression
  @Win32Runtime.write_u32_le(buf, 20, pixel_bytes.reinterpret_as_uint())
  @Win32Runtime.write_u32_le(buf, 40, 0x00FF0000U) // bV5RedMask
  @Win32Runtime.write_u32_le(buf, 44, 0x0000FF00U) // bV5GreenMask
  @Win32Runtime.write_u32_le(buf, 48, 0x000000FFU) // bV5BlueMask
  @Win32Runtime.write_u32_le(buf, 52, 0xFF000000U) // bV5AlphaMask
  @Win32Runtime.write_u32_le(buf, 56, LCS_SRGB_RAW) // bV5CSType
  @Win32Runtime.write_u32_le(buf, 108, LCS_GM_IMAGES_RAW) // bV5Intent
  let row_bytes = width * 4
  for dst_y in 0..<height {
    let src_y = height - 1 - dst_y
    let src_row = src_y * row_bytes
    let dst_row = BITMAPV5HEADER_SIZE + dst_y * row_bytes
    for x in 0..<width {
      let s = src_row + x * 4
      let d = dst_row + x * 4
      // RGBA -> BGRA (matches masks R=0x00FF0000 G=0x0000FF00 B=0x000000FF A=0xFF000000)
      buf[d] = rgba[s + 2]
      buf[d + 1] = rgba[s + 1]
      buf[d + 2] = rgba[s]
      buf[d + 3] = rgba[s + 3]
    }
  }
  Bytes::from_array(buf)
}

///|
fn extract_masked_channel(pixel : UInt32, mask : UInt32) -> Byte {
  if mask == 0U {
    return b'\x00'
  }
  let mut m = mask
  let mut shift = 0
  while (m & 1U) == 0U {
    m = m >> 1
    shift += 1
  }
  let mut bits = 0
  let mut m2 = m
  while (m2 & 1U) != 0U {
    m2 = m2 >> 1
    bits += 1
  }
  let raw = (pixel >> shift) & m
  if bits == 8 {
    raw.reinterpret_as_int().to_byte()
  } else if bits > 8 {
    (raw >> (bits - 8)).reinterpret_as_int().to_byte()
  } else if bits > 0 {
    let max_v = (1U << bits) - 1U
    (raw * 255U / max_v).reinterpret_as_int().to_byte()
  } else {
    b'\x00'
  }
}

///|
fn decode_dibv5_to_rgba(dib : Bytes) -> (Int32, Int32, Bytes)? {
  if dib.length() < 40 {
    return None
  }
  let header_size = @Win32Runtime.read_u32_le(dib, 0).reinterpret_as_int()
  if header_size < 40 || header_size > dib.length() {
    return None
  }
  let width = @Win32Runtime.read_i32_le(dib, 4)
  let raw_height = @Win32Runtime.read_i32_le(dib, 8)
  if width <= 0 || raw_height == 0 || raw_height == -2147483648 {
    return None
  }
  let top_down = raw_height < 0
  let height = if top_down { -raw_height } else { raw_height }
  let planes = @Win32Runtime.read_u16_le(dib, 12).to_int()
  let bpp = @Win32Runtime.read_u16_le(dib, 14).to_int()
  let comp = @Win32Runtime.read_u32_le(dib, 16)
  if planes != 1 || (bpp != 32 && bpp != 24) {
    return None
  }
  if comp != BI_RGB_RAW && !(bpp == 32 && comp == BI_BITFIELDS_RAW) {
    return None
  }
  let clr_used = @Win32Runtime.read_u32_le(dib, 32).reinterpret_as_int()
  if clr_used < 0 || clr_used > 65536 {
    return None
  }
  let (extra_masks, r_mask, g_mask, b_mask, a_mask) = if bpp == 32 &&
    comp == BI_BITFIELDS_RAW {
    if header_size == 40 {
      if dib.length() < 52 {
        return None
      }
      (
        12,
        @Win32Runtime.read_u32_le(dib, 40),
        @Win32Runtime.read_u32_le(dib, 44),
        @Win32Runtime.read_u32_le(dib, 48),
        0U,
      )
    } else if header_size >= 56 {
      (
        0,
        @Win32Runtime.read_u32_le(dib, 40),
        @Win32Runtime.read_u32_le(dib, 44),
        @Win32Runtime.read_u32_le(dib, 48),
        @Win32Runtime.read_u32_le(dib, 52),
      )
    } else if header_size >= 52 {
      (
        0,
        @Win32Runtime.read_u32_le(dib, 40),
        @Win32Runtime.read_u32_le(dib, 44),
        @Win32Runtime.read_u32_le(dib, 48),
        0U,
      )
    } else {
      return None
    }
  } else {
    (0, 0x00FF0000U, 0x0000FF00U, 0x000000FFU, 0U)
  }
  let pixel_off = header_size + extra_masks + clr_used * 4
  let src_stride = (width.to_int64() * bpp.to_int64() + 31L) / 32L * 4L
  let need = pixel_off.to_int64() + src_stride * height.to_int64()
  let out_len_64 = width.to_int64() * height.to_int64() * 4L
  if need > dib.length().to_int64() || out_len_64 > 0x7FFF_FF00L {
    return None
  }
  let out = FixedArray::make(out_len_64.to_int(), b'\x00')
  let stride = src_stride.to_int()
  for y in 0..<height {
    let src_y = if top_down { y } else { height - 1 - y }
    let src_row = pixel_off + src_y * stride
    let dst_row = y * width * 4
    for x in 0..<width {
      let d = dst_row + x * 4
      if bpp == 24 {
        let s = src_row + x * 3
        out[d] = dib[s + 2]
        out[d + 1] = dib[s + 1]
        out[d + 2] = dib[s]
        out[d + 3] = b'\xFF'
      } else {
        let s = src_row + x * 4
        let px = @Win32Runtime.read_u32_le(dib, s)
        out[d] = extract_masked_channel(px, r_mask)
        out[d + 1] = extract_masked_channel(px, g_mask)
        out[d + 2] = extract_masked_channel(px, b_mask)
        out[d + 3] = if a_mask == 0U {
          b'\xFF'
        } else {
          extract_masked_channel(px, a_mask)
        }
      }
    }
  }
  Some((width, height, Bytes::from_array(out)))
}

///|
/// Set the system clipboard to an RGBA image (`CF_DIBV5` with `BI_BITFIELDS`
/// BGRA layout). `rgba` must contain `width * height * 4` bytes (top-down).
#cfg(platform="windows")
pub fn clipboard_set_rgba(
  rgba : Bytes,
  width : Int32,
  height : Int32,
) -> Unit raise @Win32Runtime.Win32Failure {
  let dib = encode_dibv5_from_rgba(rgba, width, height)
  let byte_len = dib.length().reinterpret_as_uint().to_uint64()
  @Win32Runtime.check_win32_bool(open_clipboard(0UL))
  if empty_clipboard() == 0 {
    let err = @Win32Runtime.get_last_error()
    let _ = close_clipboard()
    fail_win32_code(err)
    return
  }
  let hmem = global_alloc_raw(GMEM_MOVEABLE, byte_len)
  if hmem == 0UL {
    let err = @Win32Runtime.get_last_error()
    let _ = close_clipboard()
    fail_win32_code(err)
    return
  }
  let ptr = global_lock_raw(hmem)
  if ptr == 0UL {
    let err = @Win32Runtime.get_last_error()
    let _ = global_free_raw(hmem)
    let _ = close_clipboard()
    fail_win32_code(err)
    return
  }
  @Win32Runtime.ptr_write_bytes(ptr, dib)
  let _ = global_unlock_raw(hmem)
  let res = set_clipboard_data(CF_DIBV5, hmem)
  if res == 0UL {
    let err = @Win32Runtime.get_last_error()
    let _ = global_free_raw(hmem)
    let _ = close_clipboard()
    fail_win32_code(err)
    return
  }
  let _ = close_clipboard()
}

///|
#cfg(not(platform="windows"))
pub fn clipboard_set_rgba(
  rgba : Bytes,
  width : Int32,
  height : Int32,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(rgba)
  ignore(width)
  ignore(height)
  let _ = encode_dibv5_from_rgba
  raise @Win32Runtime.requires_windows("Winuser.clipboard_set_rgba", 17763)
}

///|
/// Read an RGBA image (`CF_DIBV5`) from the system clipboard.
/// Returns `Some((width, height, rgba_bytes))` (top-down RGBA) or `None` if no
/// compatible `CF_DIBV5` image is present.
#cfg(platform="windows")
pub fn clipboard_get_rgba() -> (Int32, Int32, Bytes)? raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_win32_bool(open_clipboard(0UL))
  let hmem = get_clipboard_data(CF_DIBV5)
  if hmem == 0UL {
    let _ = close_clipboard()
    return None
  }
  let sz = global_size_raw(hmem)
  if sz < 40UL || sz > 0x7FFF_FF00UL {
    let _ = close_clipboard()
    return None
  }
  let ptr = global_lock_raw(hmem)
  if ptr == 0UL {
    let err = @Win32Runtime.get_last_error()
    let _ = close_clipboard()
    fail_win32_code(err)
    return None
  }
  let dib = @Win32Runtime.ptr_read_bytes(ptr, sz.to_int())
  let _ = global_unlock_raw(hmem)
  let _ = close_clipboard()
  decode_dibv5_to_rgba(dib)
}

///|
#cfg(not(platform="windows"))
pub fn clipboard_get_rgba() -> (Int32, Int32, Bytes)? raise @Win32Runtime.Win32Failure {
  let _ = decode_dibv5_to_rgba
  raise @Win32Runtime.requires_windows("Winuser.clipboard_get_rgba", 17763)
}

///|
/// `true` when `CF_DIBV5` is currently available on the clipboard.
#cfg(platform="windows")
pub fn clipboard_has_rgba() -> Bool {
  is_clipboard_format_available(CF_DIBV5) != 0
}

///|
#cfg(not(platform="windows"))
pub fn clipboard_has_rgba() -> Bool {
  false
}

///|
/// Whether Windows app dark mode is enabled (`HKCU\...\Personalize\AppsUseLightTheme == 0`).
/// Returns `false` if the registry key is absent or off Windows.
pub fn system_is_dark_mode() -> Bool {
  @Win32Runtime.system_is_dark_mode()
}

///|
/// Whether reduced motion is enabled (`SPI_GETCLIENTAREAANIMATION == FALSE`).
/// Returns `false` off Windows.
pub fn is_reduce_motion_enabled() -> Bool {
  @Win32Runtime.is_reduce_motion_enabled()
}

///|
/// Opt the current process into Per-Monitor V2 DPI awareness.
#cfg(platform="windows")
pub fn set_process_dpi_awareness_per_monitor_v2() -> Bool {
  @Win32Runtime.bool_from_win32(
    set_process_dpi_awareness_context(
      DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2_RAW,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn set_process_dpi_awareness_per_monitor_v2() -> Bool {
  false
}

///|
/// Query the DPI for the given window handle.
#cfg(platform="windows")
pub fn dpi_for_window(hwnd : UInt64) -> UInt32 {
  get_dpi_for_window(hwnd)
}

///|
#cfg(not(platform="windows"))
pub fn dpi_for_window(hwnd : UInt64) -> UInt32 {
  ignore(hwnd)
  96U
}

///|
/// Query the bounding screen rectangle of a window.
#cfg(platform="windows")
pub fn window_rect(
  hwnd : UInt64,
) -> @Win32Runtime.Rect raise @Win32Runtime.Win32Failure {
  let buf = Bytes::make(16, b'\x00')
  @Win32Runtime.check_win32_bool(get_window_rect(hwnd, buf))
  match @Win32Runtime.Rect::from_bytes(buf) {
    Some(r) => r
    None => @Win32Runtime.Rect::new(0, 0, 0, 0)
  }
}

///|
#cfg(not(platform="windows"))
pub fn window_rect(
  hwnd : UInt64,
) -> @Win32Runtime.Rect raise @Win32Runtime.Win32Failure {
  ignore(hwnd)
  @Win32Runtime.check_hresult(0x80004001U.reinterpret_as_int())
  @Win32Runtime.Rect::new(0, 0, 0, 0)
}

///|
/// Query the client area rectangle of a window.
#cfg(platform="windows")
pub fn client_rect(
  hwnd : UInt64,
) -> @Win32Runtime.Rect raise @Win32Runtime.Win32Failure {
  let buf = Bytes::make(16, b'\x00')
  @Win32Runtime.check_win32_bool(get_client_rect(hwnd, buf))
  match @Win32Runtime.Rect::from_bytes(buf) {
    Some(r) => r
    None => @Win32Runtime.Rect::new(0, 0, 0, 0)
  }
}

///|
#cfg(not(platform="windows"))
pub fn client_rect(
  hwnd : UInt64,
) -> @Win32Runtime.Rect raise @Win32Runtime.Win32Failure {
  ignore(hwnd)
  @Win32Runtime.check_hresult(0x80004001U.reinterpret_as_int())
  @Win32Runtime.Rect::new(0, 0, 0, 0)
}

///|
/// Set a window's title text (UTF-16LE).
#cfg(platform="windows")
pub fn set_window_text(
  hwnd : UInt64,
  text : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.with_wide_cstr(text, fn(ptr) raise @Win32Runtime.Win32Failure {
    @Win32Runtime.check_win32_bool(set_window_text_w(hwnd, ptr))
  })
}

///|
#cfg(not(platform="windows"))
pub fn set_window_text(
  hwnd : UInt64,
  text : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(hwnd)
  ignore(text)
  @Win32Runtime.check_hresult(0x80004001U.reinterpret_as_int())
}

///|
/// Read a window's title text (UTF-16LE).
#cfg(platform="windows")
pub fn window_text(hwnd : UInt64) -> String {
  let len = get_window_text_length_w(hwnd)
  if len <= 0 {
    return ""
  }
  let buf = FixedArray::make((len + 1) * 2, b'\x00')
  let ptr = @Win32Runtime.fixed_bytes_ptr(buf)
  let copied = get_window_text_w(hwnd, ptr, len + 1)
  if copied <= 0 {
    return ""
  }
  let bytes = Bytes::from_array(buf)
  @Win32Runtime.from_wide_slice(bytes, copied)
}

///|
#cfg(not(platform="windows"))
pub fn window_text(hwnd : UInt64) -> String {
  ignore(hwnd)
  ""
}

///|
#deprecated("use `window_text`")
pub fn get_window_text(hwnd : UInt64) -> String {
  window_text(hwnd)
}

///|
/// Register a window class backed by `Win32Runtime.wndproc_addr()`, create a
/// hidden top-level overlapped window (`WS_OVERLAPPEDWINDOW`, not visible),
/// and register `handler` for its messages. Returns `(hwnd, class_atom)`.
#cfg(platform="windows")
pub fn create_message_window(
  class_name : String,
  title : String,
  handler : @Win32Runtime.WndProc,
) -> (UInt64, UInt16) raise @Win32Runtime.Win32Failure {
  let h_instance = get_module_handle_w_raw(0UL)
  let trampoline = @Win32Runtime.wndproc_addr()
  let class_w = @Win32Runtime.to_wide_cstr(class_name)
  let title_w = @Win32Runtime.to_wide_cstr(title)

  let wc_arr = FixedArray::make(SIZEOF_WNDCLASSEXW, b'\x00')
  @Win32Runtime.write_u32_le(
    wc_arr,
    OFF_WNDCLASSEXW_cbSize,
    SIZEOF_WNDCLASSEXW.reinterpret_as_uint(),
  )
  @Win32Runtime.write_u64_le(wc_arr, OFF_WNDCLASSEXW_lpfnWndProc, trampoline)
  @Win32Runtime.write_u64_le(wc_arr, OFF_WNDCLASSEXW_hInstance, h_instance)
  @Win32Runtime.write_u64_le(
    wc_arr,
    OFF_WNDCLASSEXW_lpszClassName,
    @Win32Runtime.bytes_ptr(class_w),
  )
  let wc = Bytes::from_array(wc_arr)

  let atom = register_class_ex_w(wc)
  @Win32Runtime.keep_alive(wc)
  @Win32Runtime.keep_alive(class_w)
  if atom.to_int() == 0 {
    @Win32Runtime.check_win32_bool(0)
    return (0UL, (0).to_uint16())
  }

  @Win32Runtime.set_default_wndproc(Some(handler))
  let hwnd = create_window_ex_w(
    0U,
    @Win32Runtime.bytes_ptr(class_w),
    @Win32Runtime.bytes_ptr(title_w),
    WS_OVERLAPPEDWINDOW,
    CW_USEDEFAULT,
    CW_USEDEFAULT,
    320,
    240,
    0UL,
    0UL,
    h_instance,
    0UL,
  )
  @Win32Runtime.keep_alive(class_w)
  @Win32Runtime.keep_alive(title_w)
  @Win32Runtime.set_default_wndproc(None)

  if hwnd == 0UL {
    let err = @Win32Runtime.get_last_error()
    let _ = unregister_class_w(@Win32Runtime.bytes_ptr(class_w), h_instance)
    @Win32Runtime.keep_alive(class_w)
    fail_win32_code(err)
    return (0UL, (0).to_uint16())
  }

  @Win32Runtime.register_wndproc(hwnd, handler)
  (hwnd, atom)
}

///|
#cfg(not(platform="windows"))
pub fn create_message_window(
  class_name : String,
  title : String,
  handler : @Win32Runtime.WndProc,
) -> (UInt64, UInt16) raise @Win32Runtime.Win32Failure {
  ignore(class_name)
  ignore(title)
  ignore(handler)
  @Win32Runtime.check_hresult(0x80004001U.reinterpret_as_int())
  (0UL, (0).to_uint16())
}

///|
/// Destroy a window created by `create_message_window`, unregister its WndProc
/// callback, and unregister its window class.
#cfg(platform="windows")
pub fn destroy_message_window(hwnd : UInt64, class_name : String) -> Unit {
  if hwnd != 0UL {
    let _ = destroy_window(hwnd)
    @Win32Runtime.unregister_wndproc(hwnd)
  }
  @Win32Runtime.set_default_wndproc(None)
  let h_instance = get_module_handle_w_raw(0UL)
  @Win32Runtime.with_wide_cstr(class_name, fn(ptr) {
    let _ = unregister_class_w(ptr, h_instance)
  })
}

///|
#cfg(not(platform="windows"))
pub fn destroy_message_window(hwnd : UInt64, class_name : String) -> Unit {
  ignore(hwnd)
  ignore(class_name)
}

///|
/// Enumerate all top-level windows (\`EnumWindows\`, includes hidden windows,
/// excludes message-only windows). \`f\` returns \`true\` to continue, \`false\`
/// to stop. Runs synchronously on the calling thread through the
/// \`Win32Runtime\` \`WNDENUMPROC\` trampoline; a \`Win32Failure\` raised by \`f\`
/// stops enumeration and is re-raised here. Returns \`true\` if the whole list
/// was visited. The callback registration is always removed.
#cfg(platform="windows")
pub fn enum_windows(
  f : @Win32Runtime.EnumProc,
) -> Bool raise @Win32Runtime.Win32Failure {
  @Win32Runtime.with_enum_proc(f, fn(addr, lp) {
    enum_windows_sys(addr, lp.reinterpret_as_int64())
  })
}

///|
#cfg(not(platform="windows"))
pub fn enum_windows(
  f : @Win32Runtime.EnumProc,
) -> Bool raise @Win32Runtime.Win32Failure {
  ignore(f)
  @Win32Runtime.check_hresult(0x80004001U.reinterpret_as_int())
  false
}

///|
/// Enumerate all descendant windows of \`parent\` (\`EnumChildWindows\`).
/// Same callback contract as \`enum_windows\`. \`EnumChildWindows\`' return
/// value carries no error information, so only failures raised by \`f\`
/// surface; returns \`true\` unless \`f\` stopped the enumeration.
#cfg(platform="windows")
pub fn enum_child_windows(
  parent : UInt64,
  f : @Win32Runtime.EnumProc,
) -> Bool raise @Win32Runtime.Win32Failure {
  @Win32Runtime.with_enum_proc(
    f,
    fn(addr, lp) {
      enum_child_windows_sys(parent, addr, lp.reinterpret_as_int64())
    },
    check_result=false,
  )
}

///|
#cfg(not(platform="windows"))
pub fn enum_child_windows(
  parent : UInt64,
  f : @Win32Runtime.EnumProc,
) -> Bool raise @Win32Runtime.Win32Failure {
  ignore(parent)
  ignore(f)
  @Win32Runtime.check_hresult(0x80004001U.reinterpret_as_int())
  false
}

///|
/// Collect the \`HWND\`s of all top-level windows (\`EnumWindows\`).
pub fn top_level_windows() -> Array[UInt64] raise @Win32Runtime.Win32Failure {
  let out : Array[UInt64] = []
  let _ = enum_windows(fn(h) {
    out.push(h)
    true
  })
  out
}

///|
/// Collect the \`HWND\`s of all descendant windows of \`parent\`.
pub fn child_windows(
  parent : UInt64,
) -> Array[UInt64] raise @Win32Runtime.Win32Failure {
  let out : Array[UInt64] = []
  let _ = enum_child_windows(parent, fn(h) {
    out.push(h)
    true
  })
  out
}

///|
// ---------------------------------------------------------------------------
// Typed window toolkit: WindowClass / Window / message loop / timers.
//
// Platform-neutral logic sits on top of small private `tk_*` shims; on
// non-Windows hosts the shims raise E_NOTIMPL (so `moon check` on macOS still
// type-checks the toolkit itself).
// ---------------------------------------------------------------------------

///|
const TK_WM_NCDESTROY : UInt32 = 0x0082U

///|
const TK_ERROR_INVALID_WINDOW_HANDLE : UInt32 = 1400U

///|
const TK_ERROR_CLASS_DOES_NOT_EXIST : UInt32 = 1411U

///|
#cfg(platform="windows")
const TK_PM_REMOVE : UInt32 = 0x0001U

///|
#cfg(platform="windows")
const TK_IDC_ARROW : UInt64 = 32512UL

///|
#cfg(platform="windows")
const TK_COLOR_WINDOW_BRUSH : UInt64 = 6UL // COLOR_WINDOW + 1

///|
#cfg(not(platform="windows"))
const TK_E_NOTIMPL : Int32 = -2147467263 // 0x80004001

///|
let live_window_count : Ref[Int32] = { val: 0, }

///|
let live_class_count : Ref[Int32] = { val: 0, }

///|
/// Number of `Window`s created by `Window::new` that are not yet destroyed
/// (leak checks).
pub fn live_windows() -> Int32 {
  live_window_count.val
}

///|
/// Number of `WindowClass`es registered by `WindowClass::register` and not yet
/// unregistered (leak checks).
pub fn live_window_classes() -> Int32 {
  live_class_count.val
}

///|
#cfg(platform="windows")
fn tk_module_handle() -> UInt64 {
  get_module_handle_w_raw(0UL)
}

///|
#cfg(not(platform="windows"))
fn tk_module_handle() -> UInt64 {
  0UL
}

///|
#cfg(platform="windows")
fn tk_arrow_cursor() -> UInt64 {
  load_cursor_w(0UL, TK_IDC_ARROW)
}

///|
#cfg(not(platform="windows"))
fn tk_arrow_cursor() -> UInt64 {
  0UL
}

///|
#cfg(platform="windows")
fn tk_background_brush() -> UInt64 {
  TK_COLOR_WINDOW_BRUSH
}

///|
#cfg(not(platform="windows"))
fn tk_background_brush() -> UInt64 {
  0UL
}

///|
#cfg(platform="windows")
fn tk_register_class(wc : Bytes) -> UInt16 raise @Win32Runtime.Win32Failure {
  let atom = register_class_ex_w(wc)
  if atom.to_int() == 0 {
    @Win32Runtime.raise_win32_error(@Win32Runtime.get_last_error())
  }
  atom
}

///|
#cfg(not(platform="windows"))
fn tk_register_class(wc : Bytes) -> UInt16 raise @Win32Runtime.Win32Failure {
  ignore(wc)
  @Win32Runtime.raise_hresult(TK_E_NOTIMPL)
}

///|
#cfg(platform="windows")
fn tk_unregister_class(
  name_w : Bytes,
  h_instance : UInt64,
) -> Unit raise @Win32Runtime.Win32Failure {
  defer @Win32Runtime.keep_alive(name_w)
  @Win32Runtime.check_win32_bool(
    unregister_class_w(@Win32Runtime.bytes_ptr(name_w), h_instance),
  )
}

///|
#cfg(not(platform="windows"))
fn tk_unregister_class(
  name_w : Bytes,
  h_instance : UInt64,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(name_w)
  ignore(h_instance)
  @Win32Runtime.raise_hresult(TK_E_NOTIMPL)
}

///|
#cfg(platform="windows")
fn tk_create_window(
  ex_style : UInt32,
  class_w : Bytes,
  title_w : Bytes,
  style : UInt32,
  rect : (Int32, Int32, Int32, Int32),
  parent : UInt64,
  h_instance : UInt64,
  menu~ : UInt64 = 0UL,
) -> UInt64 raise @Win32Runtime.Win32Failure {
  defer @Win32Runtime.keep_alive(class_w)
  defer @Win32Runtime.keep_alive(title_w)
  let (x, y, w, h) = rect
  let hwnd = create_window_ex_w(
    ex_style,
    @Win32Runtime.bytes_ptr(class_w),
    @Win32Runtime.bytes_ptr(title_w),
    style,
    x,
    y,
    w,
    h,
    parent,
    menu,
    h_instance,
    0UL,
  )
  if hwnd == 0UL {
    @Win32Runtime.raise_win32_error(@Win32Runtime.get_last_error())
  }
  hwnd
}

///|
#cfg(not(platform="windows"))
fn tk_create_window(
  ex_style : UInt32,
  class_w : Bytes,
  title_w : Bytes,
  style : UInt32,
  rect : (Int32, Int32, Int32, Int32),
  parent : UInt64,
  h_instance : UInt64,
  menu~ : UInt64 = 0UL,
) -> UInt64 raise @Win32Runtime.Win32Failure {
  ignore(ex_style)
  ignore(class_w)
  ignore(title_w)
  ignore(style)
  ignore(rect)
  ignore(parent)
  ignore(h_instance)
  ignore(menu)
  @Win32Runtime.raise_hresult(TK_E_NOTIMPL)
}

///|
#cfg(platform="windows")
fn tk_destroy_window(hwnd : UInt64) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_win32_bool(destroy_window(hwnd))
}

///|
#cfg(not(platform="windows"))
fn tk_destroy_window(hwnd : UInt64) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(hwnd)
  @Win32Runtime.raise_hresult(TK_E_NOTIMPL)
}

///|
/// `GetWindowTextW` with error detection (an empty title is not an error).
#cfg(platform="windows")
fn tk_get_title(hwnd : UInt64) -> String raise @Win32Runtime.Win32Failure {
  @Win32Runtime.set_last_error(0U)
  let len = get_window_text_length_w(hwnd)
  if len <= 0 {
    let err = @Win32Runtime.get_last_error()
    if err != 0U {
      @Win32Runtime.raise_win32_error(err)
    }
    return ""
  }
  let buf = FixedArray::make((len + 1) * 2, b'\x00')
  @Win32Runtime.set_last_error(0U)
  let copied = get_window_text_w(
    hwnd,
    @Win32Runtime.fixed_bytes_ptr(buf),
    len + 1,
  )
  if copied <= 0 {
    let err = @Win32Runtime.get_last_error()
    if err != 0U {
      @Win32Runtime.raise_win32_error(err)
    }
    return ""
  }
  @Win32Runtime.from_wide_slice(Bytes::from_array(buf), copied)
}

///|
#cfg(not(platform="windows"))
fn tk_get_title(hwnd : UInt64) -> String raise @Win32Runtime.Win32Failure {
  ignore(hwnd)
  @Win32Runtime.raise_hresult(TK_E_NOTIMPL)
}

///|
#cfg(platform="windows")
fn tk_post_message(
  hwnd : UInt64,
  msg : UInt32,
  wparam : UInt64,
  lparam : Int64,
) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_win32_bool(post_message_w(hwnd, msg, wparam, lparam))
}

///|
#cfg(not(platform="windows"))
fn tk_post_message(
  hwnd : UInt64,
  msg : UInt32,
  wparam : UInt64,
  lparam : Int64,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(hwnd)
  ignore(msg)
  ignore(wparam)
  ignore(lparam)
  @Win32Runtime.raise_hresult(TK_E_NOTIMPL)
}

///|
#cfg(platform="windows")
fn tk_send_message(
  hwnd : UInt64,
  msg : UInt32,
  wparam : UInt64,
  lparam : Int64,
) -> Int64 {
  send_message_w(hwnd, msg, wparam, lparam)
}

///|
#cfg(not(platform="windows"))
fn tk_send_message(
  hwnd : UInt64,
  msg : UInt32,
  wparam : UInt64,
  lparam : Int64,
) -> Int64 {
  ignore(hwnd)
  ignore(msg)
  ignore(wparam)
  ignore(lparam)
  0L
}

///|
#cfg(platform="windows")
fn tk_set_timer(
  hwnd : UInt64,
  id : UInt64,
  interval_ms : UInt32,
) -> Unit raise @Win32Runtime.Win32Failure {
  if set_timer(hwnd, id, interval_ms, 0UL) == 0UL {
    @Win32Runtime.raise_win32_error(@Win32Runtime.get_last_error())
  }
}

///|
#cfg(not(platform="windows"))
fn tk_set_timer(
  hwnd : UInt64,
  id : UInt64,
  interval_ms : UInt32,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(hwnd)
  ignore(id)
  ignore(interval_ms)
  @Win32Runtime.raise_hresult(TK_E_NOTIMPL)
}

///|
#cfg(platform="windows")
fn tk_kill_timer(
  hwnd : UInt64,
  id : UInt64,
) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_win32_bool(kill_timer(hwnd, id))
}

///|
#cfg(not(platform="windows"))
fn tk_kill_timer(
  hwnd : UInt64,
  id : UInt64,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(hwnd)
  ignore(id)
  @Win32Runtime.raise_hresult(TK_E_NOTIMPL)
}

///|
#cfg(platform="windows")
fn tk_peek_message(msg : Bytes) -> Bool {
  peek_message_w(msg, 0UL, 0U, 0U, TK_PM_REMOVE) != 0
}

///|
#cfg(not(platform="windows"))
fn tk_peek_message(msg : Bytes) -> Bool {
  ignore(msg)
  false
}

///|
#cfg(platform="windows")
fn tk_dispatch_message(msg : Bytes) -> Unit {
  let _ = translate_message(msg)
  let _ = dispatch_message_w(msg)
}

///|
#cfg(not(platform="windows"))
fn tk_dispatch_message(msg : Bytes) -> Unit {
  ignore(msg)
}

///|
/// `PostQuitMessage(exit_code)`: makes `run_message_loop` return `exit_code`
/// (and `pump_messages` return `Some(exit_code)`) once the queue drains.
#cfg(platform="windows")
pub fn post_quit(exit_code : Int32) -> Unit {
  post_quit_message(exit_code)
}

///|
#cfg(not(platform="windows"))
pub fn post_quit(exit_code : Int32) -> Unit {
  ignore(exit_code)
}

///|
/// `GetMessageW(msg, NULL, 0, 0)` with the GIL released (generated `[nogil]`
/// trampoline). Host: `0` (`WM_QUIT`) at once, like `get_message_nogil`.
#cfg(platform="windows")
fn tk_get_message(msg : Bytes) -> Int32 {
  get_message_w(msg, 0UL, 0U, 0U)
}

///|
#cfg(not(platform="windows"))
fn tk_get_message(msg : Bytes) -> Int32 {
  @Win32Runtime.get_message_nogil(msg, 0UL, 0U, 0U)
}

///|
#cfg(platform="windows")
const TK_HWND_MESSAGE : UInt64 = 0xFFFF_FFFF_FFFF_FFFDUL

///|
#cfg(platform="windows")
const TK_WM_APP_DISPATCH_MAIN : UInt32 = 0xC14EU

///|
let tk_class_seq : Ref[UInt64] = { val: 0UL, }

///|
fn tk_unique_class_name(prefix : String) -> String {
  tk_class_seq.val = tk_class_seq.val + 1UL
  let inst = @Win32Runtime.runtime_instance_id().to_string(radix=16)
  let seq = tk_class_seq.val.to_string(radix=16)
  "\{prefix}_\{inst}_\{seq}"
}

///|
#cfg(platform="windows")
fn[T] tk_with_main_dispatcher(
  f : () -> T raise @Win32Runtime.Win32Failure,
) -> T raise @Win32Runtime.Win32Failure {
  @Win32Runtime.mark_main_thread()
  let h_instance = tk_module_handle()
  let cname = tk_unique_class_name("MbtWin32MainDispatchClass")
  let name_w = @Win32Runtime.to_wide_cstr(cname)
  defer @Win32Runtime.keep_alive(name_w)
  let wc_arr = FixedArray::make(SIZEOF_WNDCLASSEXW, b'\x00')
  @Win32Runtime.write_u32_le(
    wc_arr,
    OFF_WNDCLASSEXW_cbSize,
    SIZEOF_WNDCLASSEXW.reinterpret_as_uint(),
  )
  @Win32Runtime.write_u64_le(
    wc_arr,
    OFF_WNDCLASSEXW_lpfnWndProc,
    @Win32Runtime.wndproc_addr(),
  )
  @Win32Runtime.write_u64_le(wc_arr, OFF_WNDCLASSEXW_hInstance, h_instance)
  @Win32Runtime.write_u64_le(
    wc_arr,
    OFF_WNDCLASSEXW_lpszClassName,
    @Win32Runtime.bytes_ptr(name_w),
  )
  let cls_ok = register_class_ex_w(Bytes::from_array(wc_arr)).to_int() != 0
  let title_w = @Win32Runtime.to_wide_cstr("")
  defer @Win32Runtime.keep_alive(title_w)
  let msg_hwnd = if cls_ok {
    create_window_ex_w(
      0U,
      @Win32Runtime.bytes_ptr(name_w),
      @Win32Runtime.bytes_ptr(title_w),
      0U,
      0,
      0,
      0,
      0,
      TK_HWND_MESSAGE,
      0UL,
      h_instance,
      0UL,
    )
  } else {
    0UL
  }
  if msg_hwnd != 0UL {
    @Win32Runtime.register_wndproc(msg_hwnd, fn(_h, msg, _wp, _lp) {
      if msg == TK_WM_APP_DISPATCH_MAIN {
        ignore(@Win32Runtime.drain_main_dispatches())
        0L
      } else {
        @Win32Runtime.WNDPROC_DEFAULT
      }
    })
    @Win32Runtime.set_main_dispatcher(
      Some(fn() {
        tk_post_message(msg_hwnd, TK_WM_APP_DISPATCH_MAIN, 0UL, 0L) catch {
          _ => ()
        }
      }),
    )
  }
  defer {
    @Win32Runtime.set_main_dispatcher(None)
    if msg_hwnd != 0UL {
      @Win32Runtime.unregister_wndproc(msg_hwnd)
      ignore(destroy_window(msg_hwnd))
    }
    if cls_ok {
      ignore(unregister_class_w(@Win32Runtime.bytes_ptr(name_w), h_instance))
    }
  }
  ignore(@Win32Runtime.drain_main_dispatches())
  f()
}

///|
#cfg(not(platform="windows"))
fn[T] tk_with_main_dispatcher(
  f : () -> T raise @Win32Runtime.Win32Failure,
) -> T raise @Win32Runtime.Win32Failure {
  @Win32Runtime.mark_main_thread()
  ignore(@Win32Runtime.drain_main_dispatches())
  f()
}

///|
/// Run the calling thread's message loop (`GetMessageW` / `TranslateMessage` /
/// `DispatchMessageW`) until `WM_QUIT`; returns the quit exit code. The wait
/// releases the MoonBit GIL (`get_message_w` is `[nogil]`). Raises if
/// `GetMessageW` fails. Marks the calling thread as the main UI thread (`W6`).
pub fn run_message_loop() -> Int32 raise @Win32Runtime.Win32Failure {
  tk_with_main_dispatcher(() => {
    let msg = Bytes::make(SIZEOF_MSG, b'\x00')
    let mut exit_code : Int32? = None
    while exit_code is None {
      ignore(@Win32Runtime.drain_main_dispatches())
      let r = tk_get_message(msg)
      if r == 0 {
        exit_code = Some(
          @Win32Runtime.read_i64_le(msg, OFF_MSG_wParam).to_int(),
        )
      } else if r < 0 {
        @Win32Runtime.raise_win32_error(@Win32Runtime.get_last_error())
      } else {
        tk_dispatch_message(msg)
      }
    }
    exit_code.unwrap_or(0)
  })
}

///|
/// Non-blocking: dispatch every message currently queued for the calling
/// thread (`PeekMessageW(PM_REMOVE)`). Returns `Some(exit_code)` if `WM_QUIT`
/// was dequeued (remaining messages are left queued), else `None`.
pub fn pump_messages() -> Int32? {
  ignore(@Win32Runtime.drain_main_dispatches())
  let msg = Bytes::make(SIZEOF_MSG, b'\x00')
  while tk_peek_message(msg) {
    if @Win32Runtime.read_i32_le(msg, OFF_MSG_message).reinterpret_as_uint() ==
      WM_QUIT {
      return Some(@Win32Runtime.read_i64_le(msg, OFF_MSG_wParam).to_int())
    }
    tk_dispatch_message(msg)
    ignore(@Win32Runtime.drain_main_dispatches())
  }
  None
}

///|
/// Modal `MessageBoxW` (blocks until the user answers). Returns the button
/// id (`IDOK` = 1, ...). Raises on failure.
#cfg(platform="windows")
pub fn message_box(
  text : String,
  caption : String,
  style~ : UInt32 = MB_OK,
  owner~ : UInt64 = 0UL,
) -> Int32 raise @Win32Runtime.Win32Failure {
  let text_w = @Win32Runtime.to_wide_cstr(text)
  let caption_w = @Win32Runtime.to_wide_cstr(caption)
  defer @Win32Runtime.keep_alive(text_w)
  defer @Win32Runtime.keep_alive(caption_w)
  let r = message_box_w(
    owner,
    @Win32Runtime.bytes_ptr(text_w),
    @Win32Runtime.bytes_ptr(caption_w),
    style,
  )
  if r == 0 {
    @Win32Runtime.raise_win32_error(@Win32Runtime.get_last_error())
  }
  r
}

///|
#cfg(not(platform="windows"))
pub fn message_box(
  text : String,
  caption : String,
  style~ : UInt32 = MB_OK,
  owner~ : UInt64 = 0UL,
) -> Int32 raise @Win32Runtime.Win32Failure {
  ignore(text)
  ignore(caption)
  ignore(style)
  ignore(owner)
  @Win32Runtime.raise_hresult(TK_E_NOTIMPL)
}

///|
/// A registered window class whose `lpfnWndProc` is the Win32Runtime WNDPROC
/// trampoline. `unregister` is idempotent; prefer `with_window_class` for
/// scoped (RAII-style) registration.
pub struct WindowClass {
  priv name : String
  priv name_w : Bytes
  priv atom : UInt16
  priv h_instance : UInt64
  priv handler : @Win32Runtime.WndProc
  priv mut registered : Bool
}

///|
/// `RegisterClassExW` for `name` (arrow cursor, `COLOR_WINDOW` background,
/// class `style` bits). `handler` is the default message handler for windows
/// created from this class; return `@Win32Runtime.WNDPROC_DEFAULT` to fall
/// back to `DefWindowProcW`.
pub fn WindowClass::register(
  name : String,
  handler : @Win32Runtime.WndProc,
  style~ : UInt32 = 0U,
) -> WindowClass raise @Win32Runtime.Win32Failure {
  let h_instance = tk_module_handle()
  let name_w = @Win32Runtime.to_wide_cstr(name)
  defer @Win32Runtime.keep_alive(name_w)
  let wc_arr = FixedArray::make(SIZEOF_WNDCLASSEXW, b'\x00')
  @Win32Runtime.write_u32_le(
    wc_arr,
    OFF_WNDCLASSEXW_cbSize,
    SIZEOF_WNDCLASSEXW.reinterpret_as_uint(),
  )
  @Win32Runtime.write_u32_le(wc_arr, OFF_WNDCLASSEXW_style, style)
  @Win32Runtime.write_u64_le(
    wc_arr,
    OFF_WNDCLASSEXW_lpfnWndProc,
    @Win32Runtime.wndproc_addr(),
  )
  @Win32Runtime.write_u64_le(wc_arr, OFF_WNDCLASSEXW_hInstance, h_instance)
  @Win32Runtime.write_u64_le(wc_arr, OFF_WNDCLASSEXW_hCursor, tk_arrow_cursor())
  @Win32Runtime.write_u64_le(
    wc_arr,
    OFF_WNDCLASSEXW_hbrBackground,
    tk_background_brush(),
  )
  @Win32Runtime.write_u64_le(
    wc_arr,
    OFF_WNDCLASSEXW_lpszClassName,
    @Win32Runtime.bytes_ptr(name_w),
  )
  let atom = tk_register_class(Bytes::from_array(wc_arr))
  live_class_count.val += 1
  { name, name_w, atom, h_instance, handler, registered: true, }
}

///|
/// Class name as registered.
pub fn WindowClass::name(self : WindowClass) -> String {
  self.name
}

///|
/// Class atom returned by `RegisterClassExW`.
pub fn WindowClass::atom(self : WindowClass) -> UInt16 {
  self.atom
}

///|
pub fn WindowClass::is_registered(self : WindowClass) -> Bool {
  self.registered
}

///|
/// `UnregisterClassW`. Idempotent: a second call is a no-op. Raises (and
/// stays registered) if it fails, e.g. `ERROR_CLASS_HAS_WINDOWS` while
/// windows of the class are still alive.
pub fn WindowClass::unregister(
  self : WindowClass,
) -> Unit raise @Win32Runtime.Win32Failure {
  if !self.registered {
    return
  }
  tk_unregister_class(self.name_w, self.h_instance)
  self.registered = false
  live_class_count.val -= 1
}

///|
/// Scoped registration: register `name`, run `f`, then always unregister
/// (also when `f` raises; that error wins over an unregister failure).
pub fn[T] with_window_class(
  name : String,
  handler : @Win32Runtime.WndProc,
  f : (WindowClass) -> T raise @Win32Runtime.Win32Failure,
) -> T raise @Win32Runtime.Win32Failure {
  let cls = WindowClass::register(name, handler)
  errdefer (cls.unregister() catch { _ => () })
  let result = f(cls)
  cls.unregister()
  result
}

///|
/// An owned top-level (or child) window. `close` (`DestroyWindow`) is
/// idempotent; a window destroyed any other way (e.g. `DefWindowProcW` on
/// `WM_CLOSE`) is also tracked, so `is_alive` / `live_windows` stay exact.
pub struct Window {
  priv class_name : String
  priv mut hwnd : UInt64
  priv mut alive : Bool
  priv timers : Map[UInt64, () -> Unit]
  priv msg_hooks : Map[UInt32, Array[(Int32, (UInt64, UInt64) -> Int64?)]]
  priv commands : Map[Int32, () -> Unit]
  priv edit_changes : Map[Int32, () -> Unit]
  priv edit_focuses : Map[Int32, (Bool) -> Unit]
  priv edit_subclasses : Map[UInt64, UInt64]
  priv mut next_hook_id : Int32
  priv mut next_cmd_id : Int32
  priv mut next_child_y : Int32
  priv children : Array[UInt64]
  priv mut current_cursor : UInt64
  priv mut hide_cursor : Bool
  priv mut drop_listeners : Int32
  priv hotkeys : Map[Int32, (Int32, () -> Unit)]
}

///|
/// `CreateWindowExW` from `cls`. Defaults: `WS_OVERLAPPEDWINDOW` (hidden —
/// add `WS_VISIBLE` or call `show`), `CW_USEDEFAULT` position/size unless
/// `rect` (left/top/width/height taken from the `Rect`) is given. `handler`
/// overrides the class handler for this window. The handler also sees
/// `WM_CREATE` and friends fired during creation.
pub fn Window::new(
  cls : WindowClass,
  title : String,
  style~ : UInt32 = WS_OVERLAPPEDWINDOW,
  ex_style~ : UInt32 = 0U,
  rect? : @Win32Runtime.Rect,
  parent~ : UInt64 = 0UL,
  handler? : @Win32Runtime.WndProc,
) -> Window raise @Win32Runtime.Win32Failure {
  if !cls.registered {
    @Win32Runtime.raise_win32_error(TK_ERROR_CLASS_DOES_NOT_EXIST)
  }
  let user = match handler {
    Some(h) => h
    None => cls.handler
  }
  let win : Window = {
    class_name: cls.name,
    hwnd: 0UL,
    alive: false,
    timers: Map([]),
    msg_hooks: Map([]),
    commands: Map([]),
    edit_changes: Map([]),
    edit_focuses: Map([]),
    edit_subclasses: Map([]),
    next_hook_id: 1,
    next_cmd_id: 1001,
    next_child_y: 16,
    children: [],
    current_cursor: 0UL,
    hide_cursor: false,
    drop_listeners: 0,
    hotkeys: Map([]),
  }
  let proc : @Win32Runtime.WndProc = fn(h, msg, wp, lp) {
    win.dispatch(user, h, msg, wp, lp)
  }
  let geometry = match rect {
    Some(r) => (r.left, r.top, r.width(), r.height())
    None => (CW_USEDEFAULT, CW_USEDEFAULT, CW_USEDEFAULT, CW_USEDEFAULT)
  }
  let title_w = @Win32Runtime.to_wide_cstr(title)
  @Win32Runtime.set_default_wndproc(Some(proc))
  let hwnd = {
    defer @Win32Runtime.set_default_wndproc(None)
    tk_create_window(
      ex_style,
      cls.name_w,
      title_w,
      style,
      geometry,
      parent,
      cls.h_instance,
    )
  }
  win.hwnd = hwnd
  win.alive = true
  @Win32Runtime.register_wndproc(hwnd, proc)
  live_window_count.val += 1
  win
}

///|
#deprecated("use `Window::new`")
pub fn Window::create(
  cls : WindowClass,
  title : String,
  style~ : UInt32 = WS_OVERLAPPEDWINDOW,
  ex_style~ : UInt32 = 0U,
  rect? : @Win32Runtime.Rect,
  parent~ : UInt64 = 0UL,
  handler? : @Win32Runtime.WndProc,
) -> Window raise @Win32Runtime.Win32Failure {
  Window::new(cls, title, style~, ex_style~, rect?, parent~, handler?)
}

///|
fn Window::dispatch(
  self : Window,
  user : @Win32Runtime.WndProc,
  h : UInt64,
  msg : UInt32,
  wp : UInt64,
  lp : UInt64,
) -> Int64 {
  if self.hwnd == 0UL {
    self.hwnd = h
  }
  if msg == WM_TIMER {
    match self.timers.get(wp) {
      Some(tick) => {
        tick()
        return 0L
      }
      None => ()
    }
  }
  if msg == WM_COMMAND {
    let notif = ((wp >> 16) & 0xFFFFUL).to_int()
    let cmd_id = (wp & 0xFFFFUL).to_int()
    if notif == 0 {
      match self.commands.get(cmd_id) {
        Some(on_click) => {
          on_click()
          return 0L
        }
        None => ()
      }
    } else if notif == TK_EN_SETFOCUS {
      match self.edit_focuses.get(cmd_id) {
        Some(on_focus) => {
          on_focus(true)
          return 0L
        }
        None => ()
      }
    } else if notif == TK_EN_KILLFOCUS {
      match self.edit_focuses.get(cmd_id) {
        Some(on_focus) => {
          on_focus(false)
          return 0L
        }
        None => ()
      }
    } else if notif == TK_EN_CHANGE {
      match self.edit_changes.get(cmd_id) {
        Some(on_change) => {
          on_change()
          return 0L
        }
        None => ()
      }
    }
  }
  if msg == WM_HOTKEY {
    let hotkey_id = (wp & 0xFFFFFFFFUL).to_uint().reinterpret_as_int()
    match self.hotkeys.get(hotkey_id) {
      Some(pair) => {
        (pair.1)()
        return 0L
      }
      None => ()
    }
  }
  match self.msg_hooks.get(msg) {
    Some(hooks) =>
      for pair in hooks.copy() {
        match (pair.1)(wp, lp) {
          Some(res) => return res
          None => ()
        }
      }
    None => ()
  }
  if msg == WM_SETCURSOR && (lp & 0xFFFFUL) == TK_HTCLIENT {
    if self.hide_cursor {
      tk_set_cursor_handle(0UL)
      return 1L
    }
    if self.current_cursor != 0UL {
      tk_set_cursor_handle(self.current_cursor)
      return 1L
    }
  }
  let r = user(h, msg, wp, lp)
  if msg == TK_WM_NCDESTROY {
    self.mark_destroyed()
  }
  r
}

///|
fn Window::mark_destroyed(self : Window) -> Unit {
  if self.hwnd != 0UL {
    @Win32Runtime.unregister_wndproc(self.hwnd)
  }
  self.timers.clear()
  self.msg_hooks.clear()
  self.commands.clear()
  self.edit_changes.clear()
  self.edit_focuses.clear()
  for ch, _ in self.edit_subclasses {
    @Win32Runtime.unregister_wndproc(ch)
  }
  self.edit_subclasses.clear()
  self.children.clear()
  self.current_cursor = 0UL
  self.hide_cursor = false
  self.drop_listeners = 0
  for id, _ in self.hotkeys {
    tk_unregister_hot_key(self.hwnd, id)
  }
  self.hotkeys.clear()
  if self.alive {
    self.alive = false
    live_window_count.val -= 1
  }
}

///|
fn Window::live_hwnd(self : Window) -> UInt64 raise @Win32Runtime.Win32Failure {
  if !self.alive {
    @Win32Runtime.raise_win32_error(TK_ERROR_INVALID_WINDOW_HANDLE)
  }
  self.hwnd
}

///|
/// Raw `HWND` (still returned after destruction for diagnostics; check
/// `is_alive`).
pub fn Window::hwnd(self : Window) -> UInt64 {
  self.hwnd
}

///|
/// Name of the class the window was created from.
pub fn Window::class_name(self : Window) -> String {
  self.class_name
}

///|
pub fn Window::is_alive(self : Window) -> Bool {
  self.alive
}

///|
/// `DestroyWindow` (sends `WM_DESTROY` / `WM_NCDESTROY` to the handler).
/// Idempotent: no-op once the window is gone. Must run on the creating thread.
pub fn Window::close(self : Window) -> Unit raise @Win32Runtime.Win32Failure {
  if !self.alive {
    return
  }
  tk_destroy_window(self.hwnd)
  // WM_NCDESTROY normally already did this; keep the counters exact anyway.
  self.mark_destroyed()
}

///|
/// `SetWindowTextW` with a MoonBit `String` (full Unicode).
pub fn Window::set_title(
  self : Window,
  title : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  set_window_text(self.live_hwnd(), title)
}

///|
/// `GetWindowTextW` as a MoonBit `String`.
pub fn Window::title(self : Window) -> String raise @Win32Runtime.Win32Failure {
  tk_get_title(self.live_hwnd())
}

///|
#deprecated("use `Window::title`")
pub fn Window::get_title(
  self : Window,
) -> String raise @Win32Runtime.Win32Failure {
  self.title()
}

///|
/// `ShowWindow(cmd)` (default `SW_SHOW`); returns whether the window was
/// previously visible.
pub fn Window::show(
  self : Window,
  cmd~ : Int32 = SW_SHOW,
) -> Bool raise @Win32Runtime.Win32Failure {
  show(self.live_hwnd(), cmd)
}

///|
/// `GetClientRect`.
pub fn Window::client_rect(
  self : Window,
) -> @Win32Runtime.Rect raise @Win32Runtime.Win32Failure {
  client_rect(self.live_hwnd())
}

///|
/// `PostMessageW` (asynchronous; handled by the message loop).
pub fn Window::post_message(
  self : Window,
  msg : UInt32,
  wparam~ : UInt64 = 0UL,
  lparam~ : Int64 = 0L,
) -> Unit raise @Win32Runtime.Win32Failure {
  tk_post_message(self.live_hwnd(), msg, wparam, lparam)
}

///|
/// `SendMessageW` (synchronous; returns the handler's `LRESULT`).
pub fn Window::send_message(
  self : Window,
  msg : UInt32,
  wparam~ : UInt64 = 0UL,
  lparam~ : Int64 = 0L,
) -> Int64 raise @Win32Runtime.Win32Failure {
  tk_send_message(self.live_hwnd(), msg, wparam, lparam)
}

///|
/// `SetTimer(hwnd, id, interval_ms)`: `WM_TIMER` (`wparam == id`) is posted
/// every `interval_ms`. With `on_tick`, the tick runs that callback (and is
/// not forwarded to the handler); otherwise the handler sees `WM_TIMER`.
/// Re-arming an existing `id` replaces it. Timers die with the window.
pub fn Window::set_timer(
  self : Window,
  id : UInt64,
  interval_ms : UInt32,
  on_tick? : () -> Unit,
) -> Unit raise @Win32Runtime.Win32Failure {
  tk_set_timer(self.live_hwnd(), id, interval_ms)
  match on_tick {
    Some(f) => self.timers[id] = f
    None => self.timers.remove(id)
  }
}

///|
/// `KillTimer(hwnd, id)`.
pub fn Window::kill_timer(
  self : Window,
  id : UInt64,
) -> Unit raise @Win32Runtime.Win32Failure {
  self.timers.remove(id)
  tk_kill_timer(self.live_hwnd(), id)
}
// ---------------------------------------------------------------------------
// GDI helpers that live in user32 (FillRect / FrameRect / DrawTextW /
// GetGuiResources). Platform-neutral logic over small private `gdi_*` shims;
// on non-Windows hosts the shims fail with ERROR_NOT_SUPPORTED (50).

///|
/// `GetCurrentProcess()` pseudo-handle (`(HANDLE)-1`); never closed.
const CURRENT_PROCESS_PSEUDO : UInt64 = 0xFFFFFFFFFFFFFFFFUL

///|
#cfg(platform="windows")
fn gdi_fill_rect(hdc : UInt64, rc : Bytes, brush : UInt64) -> Int32 {
  fill_rect(hdc, rc, brush)
}

///|
#cfg(not(platform="windows"))
fn gdi_fill_rect(hdc : UInt64, rc : Bytes, brush : UInt64) -> Int32 {
  ignore(hdc)
  ignore(rc)
  ignore(brush)
  @Win32Runtime.set_last_error(50U)
  0
}

///|
#cfg(platform="windows")
fn gdi_frame_rect(hdc : UInt64, rc : Bytes, brush : UInt64) -> Int32 {
  frame_rect(hdc, rc, brush)
}

///|
#cfg(not(platform="windows"))
fn gdi_frame_rect(hdc : UInt64, rc : Bytes, brush : UInt64) -> Int32 {
  ignore(hdc)
  ignore(rc)
  ignore(brush)
  @Win32Runtime.set_last_error(50U)
  0
}

///|
#cfg(platform="windows")
fn gdi_draw_text(
  hdc : UInt64,
  text : UInt64,
  len : Int32,
  rc : Bytes,
  format : UInt32,
) -> Int32 {
  draw_text_w(hdc, text, len, rc, format)
}

///|
#cfg(not(platform="windows"))
fn gdi_draw_text(
  hdc : UInt64,
  text : UInt64,
  len : Int32,
  rc : Bytes,
  format : UInt32,
) -> Int32 {
  ignore(hdc)
  ignore(text)
  ignore(len)
  ignore(rc)
  ignore(format)
  @Win32Runtime.set_last_error(50U)
  0
}

///|
#cfg(platform="windows")
fn gdi_gui_resources(process : UInt64, flags : UInt32) -> UInt32 {
  get_gui_resources(process, flags)
}

///|
#cfg(not(platform="windows"))
fn gdi_gui_resources(process : UInt64, flags : UInt32) -> UInt32 {
  ignore(process)
  ignore(flags)
  @Win32Runtime.set_last_error(50U)
  0U
}

///|
/// Raise the current last error, or `ERROR_GEN_FAILURE` (31) when the API
/// failed without setting one (many GDI / user32 drawing calls do not).
fn[T] raise_gdi_last_error() -> T raise @Win32Runtime.Win32Failure {
  let e = @Win32Runtime.get_last_error()
  @Win32Runtime.raise_win32_error(if e == 0U { 31U } else { e })
}

///|
/// `FillRect(hdc, rect, brush)`: fill `rect` (right/bottom exclusive) with
/// the raw `HBRUSH` `brush`.
pub fn fill_rect_with(
  hdc : UInt64,
  rect : @Win32Runtime.Rect,
  brush : UInt64,
) -> Unit raise @Win32Runtime.Win32Failure {
  let rc = rect.to_bytes()
  @Win32Runtime.set_last_error(0U)
  if gdi_fill_rect(hdc, rc, brush) == 0 {
    raise_gdi_last_error()
  }
}

///|
/// `FrameRect(hdc, rect, brush)`: draw a 1-px border around `rect`.
pub fn frame_rect_with(
  hdc : UInt64,
  rect : @Win32Runtime.Rect,
  brush : UInt64,
) -> Unit raise @Win32Runtime.Win32Failure {
  let rc = rect.to_bytes()
  @Win32Runtime.set_last_error(0U)
  if gdi_frame_rect(hdc, rc, brush) == 0 {
    raise_gdi_last_error()
  }
}

///|
/// `DrawTextW(hdc, text, -, rect, format)` with a MoonBit `String`.
/// Returns `(height, rect)`: the text height in logical units and the
/// (possibly updated, e.g. with `DT_CALCRECT`) rectangle.
pub fn draw_text_in(
  hdc : UInt64,
  text : String,
  rect : @Win32Runtime.Rect,
  format : UInt32,
) -> (Int32, @Win32Runtime.Rect) raise @Win32Runtime.Win32Failure {
  let rc = rect.to_bytes()
  let len = text.length()
  let height = @Win32Runtime.with_wide_cstr(text, fn(p) {
    @Win32Runtime.set_last_error(0U)
    gdi_draw_text(hdc, p, len, rc, format)
  })
  @Win32Runtime.keep_alive(rc)
  if height == 0 && len > 0 {
    raise_gdi_last_error()
  }
  let out = match @Win32Runtime.Rect::from_bytes(rc) {
    Some(r) => r
    None => rect
  }
  (height, out)
}

///|
/// `GetGuiResources(GetCurrentProcess(), flags)` (`GR_GDIOBJECTS`,
/// `GR_USEROBJECTS`, ...). Raises when the call fails.
pub fn gui_resources(flags : UInt32) -> UInt32 raise @Win32Runtime.Win32Failure {
  @Win32Runtime.set_last_error(0U)
  let n = gdi_gui_resources(CURRENT_PROCESS_PSEUDO, flags)
  if n == 0U && @Win32Runtime.get_last_error() != 0U {
    raise_gdi_last_error()
  }
  n
}

///|
/// Number of GDI objects currently owned by this process
/// (`GetGuiResources(GetCurrentProcess(), GR_GDIOBJECTS)`), for leak checks.
pub fn gdi_object_count() -> UInt32 raise @Win32Runtime.Win32Failure {
  gui_resources(GR_GDIOBJECTS)
}

///|
/// Number of USER objects currently owned by this process (`GR_USEROBJECTS`).
pub fn user_object_count() -> UInt32 raise @Win32Runtime.Win32Failure {
  gui_resources(GR_USEROBJECTS)
}

// ---------------------------------------------------------------------------
// Painting / geometry helpers for `Window` (BeginPaint / EndPaint,
// InvalidateRect, UpdateWindow, GetDC / ReleaseDC, SetWindowPos, DPI).

///|
const TK_SWP_NOZORDER : UInt32 = 0x0004U

///|
const TK_SWP_NOACTIVATE : UInt32 = 0x0010U

///|
#cfg(platform="windows")
fn tk_begin_paint(hwnd : UInt64, ps : Bytes) -> UInt64 {
  begin_paint(hwnd, ps)
}

///|
#cfg(not(platform="windows"))
fn tk_begin_paint(hwnd : UInt64, ps : Bytes) -> UInt64 {
  ignore(hwnd)
  ignore(ps)
  @Win32Runtime.set_last_error(50U)
  0UL
}

///|
#cfg(platform="windows")
fn tk_end_paint(hwnd : UInt64, ps : Bytes) -> Unit {
  let _ = end_paint(hwnd, ps)
}

///|
#cfg(not(platform="windows"))
fn tk_end_paint(hwnd : UInt64, ps : Bytes) -> Unit {
  ignore(hwnd)
  ignore(ps)
}

///|
#cfg(platform="windows")
fn tk_invalidate(hwnd : UInt64, erase : Bool) -> Int32 {
  invalidate_rect(hwnd, 0UL, if erase { 1 } else { 0 })
}

///|
#cfg(not(platform="windows"))
fn tk_invalidate(hwnd : UInt64, erase : Bool) -> Int32 {
  ignore(hwnd)
  ignore(erase)
  @Win32Runtime.set_last_error(50U)
  0
}

///|
#cfg(platform="windows")
fn tk_update_window(hwnd : UInt64) -> Int32 {
  update_window(hwnd)
}

///|
#cfg(not(platform="windows"))
fn tk_update_window(hwnd : UInt64) -> Int32 {
  ignore(hwnd)
  @Win32Runtime.set_last_error(50U)
  0
}

///|
#cfg(platform="windows")
fn tk_get_dc(hwnd : UInt64) -> UInt64 {
  get_dc(hwnd)
}

///|
#cfg(not(platform="windows"))
fn tk_get_dc(hwnd : UInt64) -> UInt64 {
  ignore(hwnd)
  @Win32Runtime.set_last_error(50U)
  0UL
}

///|
#cfg(platform="windows")
fn tk_release_dc(hwnd : UInt64, hdc : UInt64) -> Unit {
  let _ = release_dc(hwnd, hdc)
}

///|
#cfg(not(platform="windows"))
fn tk_release_dc(hwnd : UInt64, hdc : UInt64) -> Unit {
  ignore(hwnd)
  ignore(hdc)
}

///|
#cfg(platform="windows")
fn tk_set_window_pos(
  hwnd : UInt64,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  flags : UInt32,
) -> Int32 {
  set_window_pos(hwnd, 0UL, x, y, w, h, flags)
}

///|
#cfg(not(platform="windows"))
fn tk_set_window_pos(
  hwnd : UInt64,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  flags : UInt32,
) -> Int32 {
  ignore(hwnd)
  ignore(x)
  ignore(y)
  ignore(w)
  ignore(h)
  ignore(flags)
  @Win32Runtime.set_last_error(50U)
  0
}

///|
/// Handle `WM_PAINT`: `BeginPaint`, run `f(hdc, dirty_rect)`, then always
/// `EndPaint` (also when `f` raises). Call it only from the window's
/// `WM_PAINT` handler; return `0` from the handler afterwards. Raises if
/// `BeginPaint` returns no DC.
pub fn[T] Window::paint(
  self : Window,
  f : (UInt64, @Win32Runtime.Rect) -> T raise @Win32Runtime.Win32Failure,
) -> T raise @Win32Runtime.Win32Failure {
  let hwnd = self.live_hwnd()
  let ps = Bytes::make(SIZEOF_PAINTSTRUCT, b'\x00')
  @Win32Runtime.set_last_error(0U)
  let hdc = tk_begin_paint(hwnd, ps)
  if hdc == 0UL {
    raise_gdi_last_error()
  }
  defer {
    tk_end_paint(hwnd, ps)
    @Win32Runtime.keep_alive(ps)
  }
  let dirty = @Win32Runtime.Rect::new(
    @Win32Runtime.read_i32_le(ps, OFF_PAINTSTRUCT_rcPaint),
    @Win32Runtime.read_i32_le(ps, OFF_PAINTSTRUCT_rcPaint + 4),
    @Win32Runtime.read_i32_le(ps, OFF_PAINTSTRUCT_rcPaint + 8),
    @Win32Runtime.read_i32_le(ps, OFF_PAINTSTRUCT_rcPaint + 12),
  )
  f(hdc, dirty)
}

///|
/// `InvalidateRect(hwnd, NULL, erase)`: mark the whole client area dirty so
/// a `WM_PAINT` follows (pass `erase=true` to also get `WM_ERASEBKGND`).
pub fn Window::invalidate(
  self : Window,
  erase~ : Bool = false,
) -> Unit raise @Win32Runtime.Win32Failure {
  let hwnd = self.live_hwnd()
  @Win32Runtime.set_last_error(0U)
  if tk_invalidate(hwnd, erase) == 0 {
    raise_gdi_last_error()
  }
}

///|
/// `UpdateWindow`: synchronously send `WM_PAINT` if the update region is
/// not empty (no-op otherwise, e.g. for a hidden window).
pub fn Window::update(self : Window) -> Unit raise @Win32Runtime.Win32Failure {
  let hwnd = self.live_hwnd()
  @Win32Runtime.set_last_error(0U)
  if tk_update_window(hwnd) == 0 {
    raise_gdi_last_error()
  }
}

///|
/// Scoped client-area DC: `GetDC`, run `f(hdc)`, then always `ReleaseDC`.
/// Use for drawing outside `WM_PAINT` (prefer `paint` inside it).
pub fn[T] Window::with_dc(
  self : Window,
  f : (UInt64) -> T raise @Win32Runtime.Win32Failure,
) -> T raise @Win32Runtime.Win32Failure {
  let hwnd = self.live_hwnd()
  @Win32Runtime.set_last_error(0U)
  let hdc = tk_get_dc(hwnd)
  if hdc == 0UL {
    raise_gdi_last_error()
  }
  defer tk_release_dc(hwnd, hdc)
  f(hdc)
}

///|
/// `SetWindowPos(hwnd, -, left, top, width, height, NOZORDER|NOACTIVATE)`:
/// move/resize the window to the screen rectangle `rect` (outer bounds).
/// Sends `WM_SIZE` synchronously when the size changes.
pub fn Window::set_bounds(
  self : Window,
  rect : @Win32Runtime.Rect,
) -> Unit raise @Win32Runtime.Win32Failure {
  let hwnd = self.live_hwnd()
  @Win32Runtime.set_last_error(0U)
  if tk_set_window_pos(
      hwnd,
      rect.left,
      rect.top,
      rect.width(),
      rect.height(),
      TK_SWP_NOZORDER | TK_SWP_NOACTIVATE,
    ) ==
    0 {
    raise_gdi_last_error()
  }
}

///|
/// Outer screen rectangle (`GetWindowRect`).
pub fn Window::bounds(
  self : Window,
) -> @Win32Runtime.Rect raise @Win32Runtime.Win32Failure {
  window_rect(self.live_hwnd())
}

///|
/// `GetDpiForWindow` (96 = 100 %). Raises on a destroyed window.
pub fn Window::dpi(self : Window) -> UInt32 raise @Win32Runtime.Win32Failure {
  dpi_for_window(self.live_hwnd())
}

///|
/// Low / high 16-bit words of a message `LPARAM` (e.g. `WM_SIZE` client
/// width / height), zero-extended.
pub fn lparam_words(lp : UInt64) -> (Int32, Int32) {
  ((lp & 0xFFFFUL).to_int(), ((lp >> 16) & 0xFFFFUL).to_int())
}

///|
#cfg(platform="windows")
const TK_UOI_FLAGS : Int32 = 1

///|
const TK_WSF_VISIBLE : UInt32 = 0x0001U

///|
#cfg(platform="windows")
fn tk_window_station_flags() -> UInt32 raise @Win32Runtime.Win32Failure {
  let winsta = get_process_window_station()
  if winsta == 0UL {
    @Win32Runtime.raise_win32_error(@Win32Runtime.get_last_error())
  }
  // USEROBJECTFLAGS { BOOL fInherit; BOOL fReserved; DWORD dwFlags; }
  let buf = Bytes::make(12, b'\x00')
  let ok = get_user_object_information_w(
    winsta,
    TK_UOI_FLAGS,
    @Win32Runtime.bytes_ptr(buf),
    12U,
    0UL,
  )
  @Win32Runtime.keep_alive(buf)
  @Win32Runtime.check_win32_bool(ok)
  @Win32Runtime.read_u32_le(buf, 8)
}

///|
#cfg(not(platform="windows"))
fn tk_window_station_flags() -> UInt32 raise @Win32Runtime.Win32Failure {
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}

///|
/// Whether the process's window station is interactive (`WSF_VISIBLE`:
/// `GetProcessWindowStation` + `GetUserObjectInformationW(UOI_FLAGS)`).
/// `false` e.g. for services and OpenSSH sessions: windows can be created
/// and receive messages there, but drawing onto a window DC fails
/// (`ERROR_INVALID_HANDLE`) and `WM_PAINT` is never generated.
pub fn desktop_is_interactive() -> Bool raise @Win32Runtime.Win32Failure {
  (tk_window_station_flags() & TK_WSF_VISIBLE) != 0U
}

// ---------------------------------------------------------------------------
// App entry, child controls, and message subscriptions (W7)
// ---------------------------------------------------------------------------

///|
const TK_BS_PUSHBUTTON : UInt32 = 0x0000U

///|
const TK_ES_AUTOHSCROLL : UInt32 = 0x0080U

///|
/// Edit control style: multiline edit (`ES_MULTILINE`).
pub const ES_MULTILINE : UInt32 = 0x0004U

///|
/// Edit control style: password masking (`ES_PASSWORD`).
pub const ES_PASSWORD : UInt32 = 0x0020U

///|
/// Edit control style: automatic vertical scrolling (`ES_AUTOVSCROLL`).
pub const ES_AUTOVSCROLL : UInt32 = 0x0040U

///|
/// Edit control style: read-only (`ES_READONLY`).
pub const ES_READONLY : UInt32 = 0x0800U

///|
/// Edit control style: insert carriage return on Enter in multiline edits (`ES_WANTRETURN`).
pub const ES_WANTRETURN : UInt32 = 0x1000U

///|
/// Edit control message: get current selection range `(start, end)` (`EM_GETSEL`).
pub const EM_GETSEL : UInt32 = 0x00B0U

///|
/// Edit control message: set selection range `(start, end)` (`EM_SETSEL`).
pub const EM_SETSEL : UInt32 = 0x00B1U

///|
const TK_EN_SETFOCUS : Int32 = 0x0100

///|
const TK_EN_KILLFOCUS : Int32 = 0x0200

///|
const TK_EN_CHANGE : Int32 = 0x0300

///|
const TK_VK_RETURN : UInt64 = 0x0DUL

///|
#cfg(platform="windows")
const TK_GWLP_WNDPROC : Int32 = -4

///|
const TK_WM_SETTINGCHANGE : UInt32 = 0x001AU

///|
const TK_WM_THEMECHANGED : UInt32 = 0x031AU

///|
#cfg(platform="windows")
fn tk_add_clipboard_format_listener(hwnd : UInt64) -> Bool {
  add_clipboard_format_listener(hwnd) != 0
}

///|
#cfg(not(platform="windows"))
fn tk_add_clipboard_format_listener(hwnd : UInt64) -> Bool {
  ignore(hwnd)
  false
}

///|
#cfg(platform="windows")
fn tk_remove_clipboard_format_listener(hwnd : UInt64) -> Unit {
  ignore(remove_clipboard_format_listener(hwnd))
}

///|
#cfg(not(platform="windows"))
fn tk_remove_clipboard_format_listener(hwnd : UInt64) -> Unit {
  ignore(hwnd)
}

///|
#cfg(platform="windows")
fn tk_register_hot_key(
  hwnd : UInt64,
  id : Int32,
  modifiers : UInt32,
  vk : UInt32,
) -> Bool {
  register_hot_key_sys(hwnd, id, modifiers, vk) != 0
}

///|
#cfg(not(platform="windows"))
fn tk_register_hot_key(
  hwnd : UInt64,
  id : Int32,
  modifiers : UInt32,
  vk : UInt32,
) -> Bool {
  ignore(hwnd)
  ignore(id)
  ignore(modifiers)
  ignore(vk)
  false
}

///|
#cfg(platform="windows")
fn tk_unregister_hot_key(hwnd : UInt64, id : Int32) -> Unit {
  ignore(unregister_hot_key_sys(hwnd, id))
}

///|
#cfg(not(platform="windows"))
fn tk_unregister_hot_key(hwnd : UInt64, id : Int32) -> Unit {
  ignore(hwnd)
  ignore(id)
}

///|
#cfg(platform="windows")
fn tk_move_window(
  hwnd : UInt64,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
) -> Unit {
  if hwnd != 0UL {
    ignore(move_window(hwnd, x, y, w, h, 1))
  }
}

///|
#cfg(not(platform="windows"))
fn tk_move_window(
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
#cfg(platform="windows")
fn tk_enable_window(hwnd : UInt64, enabled : Bool) -> Unit {
  if hwnd != 0UL {
    ignore(enable_window_raw(hwnd, if enabled { 1 } else { 0 }))
  }
}

///|
#cfg(not(platform="windows"))
fn tk_enable_window(hwnd : UInt64, enabled : Bool) -> Unit {
  ignore(hwnd)
  ignore(enabled)
}

///|
#cfg(platform="windows")
fn tk_set_focus(hwnd : UInt64) -> Unit {
  if hwnd != 0UL {
    ignore(set_focus_raw(hwnd))
  }
}

///|
#cfg(not(platform="windows"))
fn tk_set_focus(hwnd : UInt64) -> Unit {
  ignore(hwnd)
}

///|
#cfg(platform="windows")
fn tk_destroy_control(hwnd : UInt64) -> Unit {
  if hwnd != 0UL {
    ignore(destroy_window(hwnd))
  }
}

///|
#cfg(not(platform="windows"))
fn tk_destroy_control(hwnd : UInt64) -> Unit {
  ignore(hwnd)
}

///|
#cfg(platform="windows")
fn tk_edit_get_sel(hwnd : UInt64) -> (Int32, Int32) {
  if hwnd == 0UL {
    return (0, 0)
  }
  let start_buf = FixedArray::make(4, b'\x00')
  let end_buf = FixedArray::make(4, b'\x00')
  defer @Win32Runtime.keep_alive_fixed(start_buf)
  defer @Win32Runtime.keep_alive_fixed(end_buf)
  let wp = @Win32Runtime.fixed_bytes_ptr(start_buf)
  let lp = @Win32Runtime.fixed_bytes_ptr(end_buf).reinterpret_as_int64()
  ignore(tk_send_message(hwnd, EM_GETSEL, wp, lp))
  (
    @Win32Runtime.read_i32_le_fixed(start_buf, 0),
    @Win32Runtime.read_i32_le_fixed(end_buf, 0),
  )
}

///|
#cfg(not(platform="windows"))
fn tk_edit_get_sel(hwnd : UInt64) -> (Int32, Int32) {
  ignore(hwnd)
  (0, 0)
}

///|
#cfg(platform="windows")
fn tk_edit_set_sel(hwnd : UInt64, start : Int32, end : Int32) -> Unit {
  if hwnd != 0UL {
    ignore(
      tk_send_message(
        hwnd,
        EM_SETSEL,
        start.to_int64().reinterpret_as_uint64(),
        end.to_int64(),
      ),
    )
  }
}

///|
#cfg(not(platform="windows"))
fn tk_edit_set_sel(hwnd : UInt64, start : Int32, end : Int32) -> Unit {
  ignore(hwnd)
  ignore(start)
  ignore(end)
}

///|
fn make_edit_submit_wndproc(
  orig_proc : UInt64,
  on_submit : () -> Unit,
  call_prev : (UInt64, UInt64, UInt32, UInt64, UInt64) -> Int64,
  on_destroy : (UInt64) -> Unit,
) -> @Win32Runtime.WndProc {
  fn(h, msg, wp, lp) {
    if msg == WM_KEYDOWN && wp == TK_VK_RETURN {
      on_submit()
      return 0L
    }
    if msg == WM_CHAR && wp == TK_VK_RETURN {
      return 0L
    }
    if msg == TK_WM_NCDESTROY {
      on_destroy(h)
      return call_prev(orig_proc, h, msg, wp, lp)
    }
    call_prev(orig_proc, h, msg, wp, lp)
  }
}

///|
#cfg(platform="windows")
fn tk_subclass_edit_submit(
  hwnd : UInt64,
  on_submit : () -> Unit,
  on_destroy : (UInt64) -> Unit,
) -> UInt64 {
  if hwnd == 0UL {
    return 0UL
  }
  let orig_cell : Ref[UInt64] = { val: 0UL, }
  let proc = make_edit_submit_wndproc(
    0UL,
    on_submit,
    fn(_orig, h, msg, wp, lp) {
      let prev = orig_cell.val
      if prev != 0UL {
        call_window_proc_w_raw(prev, h, msg, wp, lp.reinterpret_as_int64())
      } else {
        @Win32Runtime.WNDPROC_DEFAULT
      }
    },
    fn(h) {
      @Win32Runtime.unregister_wndproc(h)
      let prev = orig_cell.val
      if prev != 0UL {
        ignore(
          set_window_long_ptr_w(h, TK_GWLP_WNDPROC, prev.reinterpret_as_int64()),
        )
      }
      on_destroy(h)
    },
  )
  @Win32Runtime.register_wndproc(hwnd, proc)
  let prev = set_window_long_ptr_w(
    hwnd,
    TK_GWLP_WNDPROC,
    @Win32Runtime.wndproc_addr().reinterpret_as_int64(),
  ).reinterpret_as_uint64()
  orig_cell.val = prev
  prev
}

///|
#cfg(not(platform="windows"))
fn tk_subclass_edit_submit(
  hwnd : UInt64,
  on_submit : () -> Unit,
  on_destroy : (UInt64) -> Unit,
) -> UInt64 {
  ignore(hwnd)
  ignore(on_submit)
  ignore(on_destroy)
  let _ = make_edit_submit_wndproc
  0UL
}

///|
#cfg(platform="windows")
fn tk_unsubclass_edit(hwnd : UInt64, orig_proc : UInt64) -> Unit {
  if hwnd != 0UL {
    @Win32Runtime.unregister_wndproc(hwnd)
    if orig_proc != 0UL {
      ignore(
        set_window_long_ptr_w(
          hwnd,
          TK_GWLP_WNDPROC,
          orig_proc.reinterpret_as_int64(),
        ),
      )
    }
  }
}

///|
#cfg(not(platform="windows"))
fn tk_unsubclass_edit(hwnd : UInt64, orig_proc : UInt64) -> Unit {
  ignore(hwnd)
  ignore(orig_proc)
}

///|
/// Child Win32 control (`STATIC` label, `BUTTON` control, or `EDIT` text
/// control) created via `Window::add_label` / `Window::add_button` /
/// `Window::add_edit`.
pub struct Control {
  priv hwnd : UInt64
  priv parent : Window
  priv cmd_id : Int32
  priv mut closed : Bool
}

///|
/// Underlying child `HWND`.
pub fn Control::hwnd(self : Control) -> UInt64 {
  self.hwnd
}

///|
/// Read the control's text (`GetWindowTextW`).
pub fn Control::text(self : Control) -> String raise @Win32Runtime.Win32Failure {
  tk_get_title(self.hwnd)
}

///|
/// Update the control's text (`SetWindowTextW`).
pub fn Control::set_text(
  self : Control,
  text : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  set_window_text(self.hwnd, text)
}

///|
/// Move and resize the control within its parent client area (`MoveWindow`).
pub fn Control::set_bounds(
  self : Control,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
) -> Unit {
  if !self.closed {
    tk_move_window(self.hwnd, x, y, w, h)
  }
}

///|
/// Show (`SW_SHOW`) or hide (`SW_HIDE`) the control (`ShowWindow`).
pub fn Control::set_visible(self : Control, visible : Bool) -> Unit {
  if !self.closed && self.hwnd != 0UL {
    ignore(show(self.hwnd, if visible { SW_SHOW } else { SW_HIDE }))
  }
}

///|
/// Enable or disable user input on the control (`EnableWindow`).
pub fn Control::set_enabled(self : Control, enabled : Bool) -> Unit {
  if !self.closed {
    tk_enable_window(self.hwnd, enabled)
  }
}

///|
/// Give keyboard focus to the control (`SetFocus`).
pub fn Control::set_focus(self : Control) -> Unit {
  if !self.closed {
    tk_set_focus(self.hwnd)
  }
}

///|
/// Destroy the control (`DestroyWindow`) and detach any registered callbacks.
/// Idempotent.
pub fn Control::close(self : Control) -> Unit {
  if self.closed {
    return
  }
  self.closed = true
  if self.cmd_id > 0 {
    self.parent.commands.remove(self.cmd_id)
    self.parent.edit_changes.remove(self.cmd_id)
    self.parent.edit_focuses.remove(self.cmd_id)
  }
  match self.parent.edit_subclasses.get(self.hwnd) {
    Some(orig_proc) => {
      self.parent.edit_subclasses.remove(self.hwnd)
      tk_unsubclass_edit(self.hwnd, orig_proc)
    }
    None => ()
  }
  if self.hwnd != 0UL {
    let idx = self.parent.children.search(self.hwnd)
    match idx {
      Some(i) => ignore(self.parent.children.remove(i))
      None => ()
    }
  }
  tk_destroy_control(self.hwnd)
}

///|
/// Read the current character selection range `(start, end)` (`EM_GETSEL`).
pub fn Control::selection(self : Control) -> (Int32, Int32) {
  if self.closed {
    return (0, 0)
  }
  tk_edit_get_sel(self.hwnd)
}

///|
/// Set the character selection range `(start, end)` (`EM_SETSEL`).
/// Pass `(0, -1)` to select all, or `(-1, 0)` to clear selection.
pub fn Control::set_selection(
  self : Control,
  start : Int32,
  end : Int32,
) -> Unit {
  if !self.closed {
    tk_edit_set_sel(self.hwnd, start, end)
  }
}

///|
/// Programmatically invoke this button's click (`WM_COMMAND` `BN_CLICKED`).
pub fn Control::click(self : Control) -> Unit raise @Win32Runtime.Win32Failure {
  if self.cmd_id > 0 {
    ignore(
      self.parent.send_message(
        WM_COMMAND,
        wparam=self.cmd_id.to_uint64(),
        lparam=self.hwnd.reinterpret_as_int64(),
      ),
    )
  }
}

///|
/// Subscribe to `msg` on this window; cancel the returned `Subscription` to
/// remove the hook (idempotent). Returning `Some(res)` intercepts the message;
/// `None` forwards to subsequent hooks / the window handler.
pub fn Window::on_message(
  self : Window,
  msg : UInt32,
  handler : (UInt64, UInt64) -> Int64?,
) -> @Win32Runtime.Subscription {
  let id = self.next_hook_id
  self.next_hook_id = id + 1
  let list = match self.msg_hooks.get(msg) {
    Some(l) => l
    None => {
      let l : Array[(Int32, (UInt64, UInt64) -> Int64?)] = []
      self.msg_hooks.set(msg, l)
      l
    }
  }
  list.push((id, handler))
  @Win32Runtime.Subscription::new(fn() {
    match self.msg_hooks.get(msg) {
      Some(arr) => {
        let kept = arr.filter(p => p.0 != id)
        if kept.is_empty() {
          self.msg_hooks.remove(msg)
        } else {
          self.msg_hooks.set(msg, kept)
        }
      }
      None => ()
    }
  })
}

///|
fn Window::add_child(
  self : Window,
  class_name : String,
  text : String,
  style : UInt32,
  rect : @Win32Runtime.Rect?,
  cmd_id : Int32,
) -> UInt64 raise @Win32Runtime.Win32Failure {
  let parent = self.live_hwnd()
  let r = match rect {
    Some(rc) => rc
    None => {
      let y = self.next_child_y
      self.next_child_y = y + 36
      @Win32Runtime.Rect::new(16, y, 280, 28)
    }
  }
  let cls_w = @Win32Runtime.to_wide_cstr(class_name)
  let txt_w = @Win32Runtime.to_wide_cstr(text)
  let child = tk_create_window(
    0U,
    cls_w,
    txt_w,
    WS_CHILD | WS_VISIBLE | style,
    (r.left, r.top, r.width(), r.height()),
    parent,
    tk_module_handle(),
    menu=cmd_id.to_uint64(),
  )
  self.children.push(child)
  child
}

///|
fn edit_style_flags(
  multiline : Bool,
  secure : Bool,
  read_only : Bool,
  border : Bool,
) -> UInt32 {
  let mut style = WS_TABSTOP
  if border {
    style = style | WS_BORDER
  }
  if multiline {
    style = style | ES_MULTILINE | ES_AUTOVSCROLL | ES_WANTRETURN
  } else {
    style = style | TK_ES_AUTOHSCROLL
  }
  if secure {
    style = style | ES_PASSWORD
  }
  if read_only {
    style = style | ES_READONLY
  }
  style
}

///|
/// Add a `STATIC` label child control to `self`.
pub fn Window::add_label(
  self : Window,
  text : String,
  rect? : @Win32Runtime.Rect,
) -> Control raise @Win32Runtime.Win32Failure {
  let hwnd = self.add_child("STATIC", text, 0U, rect, 0)
  { hwnd, parent: self, cmd_id: 0, closed: false, }
}

///|
/// Add a `BUTTON` child control to `self`, routing `WM_COMMAND` (`BN_CLICKED`)
/// to `on_click`.
pub fn Window::add_button(
  self : Window,
  text : String,
  on_click~ : () -> Unit,
  rect? : @Win32Runtime.Rect,
) -> Control raise @Win32Runtime.Win32Failure {
  let cmd_id = self.next_cmd_id
  self.next_cmd_id = cmd_id + 1
  self.commands.set(cmd_id, on_click)
  let hwnd = self.add_child("BUTTON", text, TK_BS_PUSHBUTTON, rect, cmd_id)
  { hwnd, parent: self, cmd_id, closed: false, }
}

///|
/// Add an `EDIT` text control to `self`, routing `WM_COMMAND` (`EN_CHANGE`) to
/// `on_change` with the updated text, `EN_SETFOCUS` / `EN_KILLFOCUS` to
/// `on_focus_change`, and single-line Enter (`VK_RETURN`) to `on_submit`.
pub fn Window::add_edit(
  self : Window,
  text~ : String = "",
  on_change? : (String) -> Unit,
  rect? : @Win32Runtime.Rect,
  multiline~ : Bool = false,
  secure~ : Bool = false,
  read_only~ : Bool = false,
  border~ : Bool = true,
  on_submit? : () -> Unit,
  on_focus_change? : (Bool) -> Unit,
) -> Control raise @Win32Runtime.Win32Failure {
  let cmd_id = self.next_cmd_id
  self.next_cmd_id = cmd_id + 1
  let style = edit_style_flags(multiline, secure, read_only, border)
  let hwnd = self.add_child("EDIT", text, style, rect, cmd_id)
  let ctrl : Control = { hwnd, parent: self, cmd_id, closed: false, }
  match on_change {
    Some(cb) =>
      self.edit_changes.set(cmd_id, fn() {
        let s = ctrl.text() catch { _ => "" }
        cb(s)
      })
    None => ()
  }
  match on_focus_change {
    Some(cb) => self.edit_focuses.set(cmd_id, cb)
    None => ()
  }
  if !multiline {
    match on_submit {
      Some(cb) => {
        let orig = tk_subclass_edit_submit(hwnd, cb, fn(h) {
          self.edit_subclasses.remove(h)
        })
        if orig != 0UL {
          self.edit_subclasses.set(hwnd, orig)
        }
      }
      None => ()
    }
  }
  ctrl
}

///|
/// Subscribe to `WM_CLOSE`. Returning `true` from `handler` keeps the window
/// open (handles `WM_CLOSE` with `0`); returning `false` lets default close
/// proceed.
pub fn Window::on_close(
  self : Window,
  handler : () -> Bool,
) -> @Win32Runtime.Subscription {
  self.on_message(WM_CLOSE, fn(_wp, _lp) {
    if handler() {
      Some(0L)
    } else {
      None
    }
  })
}

///|
/// Subscribe to `WM_SIZE` with `(width, height)` of the client area.
pub fn Window::on_resize(
  self : Window,
  handler : (Int32, Int32) -> Unit,
) -> @Win32Runtime.Subscription {
  self.on_message(WM_SIZE, fn(_wp, lp) {
    let w = (lp & 0xFFFFUL).to_int()
    let h = ((lp >> 16) & 0xFFFFUL).to_int()
    handler(w, h)
    None
  })
}

///|
/// Subscribe to `WM_DPICHANGED` with `(new_dpi, suggested_rect)`.
pub fn Window::on_dpi_changed(
  self : Window,
  handler : (Int32, @Win32Runtime.Rect) -> Unit,
) -> @Win32Runtime.Subscription {
  self.on_message(WM_DPICHANGED, fn(wp, lp) {
    let dpi = (wp & 0xFFFFUL).to_int()
    let rect = if lp == 0UL {
      @Win32Runtime.Rect::new(0, 0, 0, 0)
    } else {
      match
        @Win32Runtime.Rect::from_bytes(@Win32Runtime.ptr_read_bytes(lp, 16)) {
        Some(r) => r
        None => @Win32Runtime.Rect::new(0, 0, 0, 0)
      }
    }
    handler(dpi, rect)
    None
  })
}

///|
/// Subscribe to `WM_KEYDOWN` with `(virtual_key, lparam_flags)`. Return `true`
/// if handled (`Some(0L)`), `false` to pass to subsequent handlers.
pub fn Window::on_key_down(
  self : Window,
  handler : (UInt32, UInt64) -> Bool,
) -> @Win32Runtime.Subscription {
  self.on_message(WM_KEYDOWN, fn(wp, lp) {
    let vk = (wp & 0xFFFFFFFFUL).to_uint()
    if handler(vk, lp) {
      Some(0L)
    } else {
      None
    }
  })
}

///|
/// Subscribe to `WM_KEYUP` with `(virtual_key, lparam_flags)`. Return `true`
/// if handled (`Some(0L)`), `false` to pass to subsequent handlers.
pub fn Window::on_key_up(
  self : Window,
  handler : (UInt32, UInt64) -> Bool,
) -> @Win32Runtime.Subscription {
  self.on_message(WM_KEYUP, fn(wp, lp) {
    let vk = (wp & 0xFFFFFFFFUL).to_uint()
    if handler(vk, lp) {
      Some(0L)
    } else {
      None
    }
  })
}

///|
/// Mouse button identifier for `Window::on_mouse_down` / `Window::on_mouse_up`: left button (`0`).
pub const MOUSE_BUTTON_LEFT : Int32 = 0

///|
/// Mouse button identifier for `Window::on_mouse_down` / `Window::on_mouse_up`: right button (`1`).
pub const MOUSE_BUTTON_RIGHT : Int32 = 1

///|
/// Mouse button identifier for `Window::on_mouse_down` / `Window::on_mouse_up`: middle button (`2`).
pub const MOUSE_BUTTON_MIDDLE : Int32 = 2

///|
fn decode_lparam_xy(lp : UInt64) -> (Int32, Int32) {
  let raw_x = (lp & 0xFFFFUL).to_int()
  let x = raw_x << 16 >> 16
  let raw_y = ((lp >> 16) & 0xFFFFUL).to_int()
  let y = raw_y << 16 >> 16
  (x, y)
}

///|
fn Window::on_mouse_buttons(
  self : Window,
  msgs : Array[(UInt32, Int32)],
  handler : (Int32, Int32, Int32) -> Bool,
) -> @Win32Runtime.Subscription {
  let subs : Array[@Win32Runtime.Subscription] = []
  for pair in msgs {
    let msg = pair.0
    let button = pair.1
    subs.push(
      self.on_message(msg, fn(_wp, lp) {
        let (x, y) = decode_lparam_xy(lp)
        if handler(button, x, y) {
          Some(0L)
        } else {
          None
        }
      }),
    )
  }
  @Win32Runtime.Subscription::combine(subs)
}

///|
/// Subscribe to `WM_CHAR` with `(char_code, lparam_flags)`. Return `true`
/// if handled (`Some(0L)`), `false` to pass to subsequent handlers.
pub fn Window::on_char(
  self : Window,
  handler : (UInt32, UInt64) -> Bool,
) -> @Win32Runtime.Subscription {
  self.on_message(WM_CHAR, fn(wp, lp) {
    let ch = (wp & 0xFFFFFFFFUL).to_uint()
    if handler(ch, lp) {
      Some(0L)
    } else {
      None
    }
  })
}

///|
/// Subscribe to `WM_LBUTTONDOWN` / `WM_RBUTTONDOWN` / `WM_MBUTTONDOWN` with
/// `(button, client_x, client_y)` where `button` is `MOUSE_BUTTON_LEFT` (`0`),
/// `MOUSE_BUTTON_RIGHT` (`1`), or `MOUSE_BUTTON_MIDDLE` (`2`). Return `true`
/// if handled (`Some(0L)`), `false` to pass to subsequent handlers.
pub fn Window::on_mouse_down(
  self : Window,
  handler : (Int32, Int32, Int32) -> Bool,
) -> @Win32Runtime.Subscription {
  self.on_mouse_buttons(
    [
      (WM_LBUTTONDOWN, MOUSE_BUTTON_LEFT),
      (WM_RBUTTONDOWN, MOUSE_BUTTON_RIGHT),
      (WM_MBUTTONDOWN, MOUSE_BUTTON_MIDDLE),
    ],
    handler,
  )
}

///|
/// Subscribe to `WM_LBUTTONUP` / `WM_RBUTTONUP` / `WM_MBUTTONUP` with
/// `(button, client_x, client_y)` where `button` is `MOUSE_BUTTON_LEFT` (`0`),
/// `MOUSE_BUTTON_RIGHT` (`1`), or `MOUSE_BUTTON_MIDDLE` (`2`). Return `true`
/// if handled (`Some(0L)`), `false` to pass to subsequent handlers.
pub fn Window::on_mouse_up(
  self : Window,
  handler : (Int32, Int32, Int32) -> Bool,
) -> @Win32Runtime.Subscription {
  self.on_mouse_buttons(
    [
      (WM_LBUTTONUP, MOUSE_BUTTON_LEFT),
      (WM_RBUTTONUP, MOUSE_BUTTON_RIGHT),
      (WM_MBUTTONUP, MOUSE_BUTTON_MIDDLE),
    ],
    handler,
  )
}

///|
/// Subscribe to `WM_MOUSEMOVE` with `(client_x, client_y)`.
pub fn Window::on_mouse_move(
  self : Window,
  handler : (Int32, Int32) -> Unit,
) -> @Win32Runtime.Subscription {
  self.on_message(WM_MOUSEMOVE, fn(_wp, lp) {
    let (x, y) = decode_lparam_xy(lp)
    handler(x, y)
    None
  })
}

///|
/// Subscribe to `WM_MOUSEWHEEL` with `(wheel_delta, screen_x, screen_y)`.
pub fn Window::on_mouse_wheel(
  self : Window,
  handler : (Int32, Int32, Int32) -> Unit,
) -> @Win32Runtime.Subscription {
  self.on_message(WM_MOUSEWHEEL, fn(wp, lp) {
    let raw_delta = ((wp >> 16) & 0xFFFFUL).to_int()
    let delta = raw_delta << 16 >> 16
    let (x, y) = decode_lparam_xy(lp)
    handler(delta, x, y)
    None
  })
}

///|
/// Subscribe to system clipboard updates (`AddClipboardFormatListener` +
/// `WM_CLIPBOARDUPDATE`); `cancel()` detaches the hook and calls
/// `RemoveClipboardFormatListener`.
pub fn Window::on_clipboard_update(
  self : Window,
  handler : () -> Unit,
) -> @Win32Runtime.Subscription {
  let registered = if self.alive {
    tk_add_clipboard_format_listener(self.hwnd)
  } else {
    false
  }
  let msg_sub = self.on_message(WM_CLIPBOARDUPDATE, fn(_wp, _lp) {
    handler()
    Some(0L)
  })
  @Win32Runtime.Subscription::with_active(
    fn() {
      msg_sub.cancel()
      if registered && self.alive {
        tk_remove_clipboard_format_listener(self.hwnd)
      }
    },
    fn() { msg_sub.is_active() && self.alive },
  )
}

///|
/// Subscribe to system setting / theme changes (`WM_SETTINGCHANGE` and
/// `WM_THEMECHANGED`).
pub fn Window::on_setting_change(
  self : Window,
  handler : () -> Unit,
) -> @Win32Runtime.Subscription {
  let s1 = self.on_message(TK_WM_SETTINGCHANGE, fn(_wp, _lp) {
    handler()
    None
  })
  let s2 = self.on_message(TK_WM_THEMECHANGED, fn(_wp, _lp) {
    handler()
    None
  })
  @Win32Runtime.Subscription::combine([s1, s2])
}

///|
/// Subscribe to ~60 Hz display frame ticks (`on_timeout(16, ..., once=false)`),
/// delivering monotonic timestamps in milliseconds. Automatically becomes
/// inactive and cancels when the window is destroyed.
pub fn Window::on_display_frame(
  self : Window,
  handler : (Double) -> Unit,
) -> @Win32Runtime.Subscription {
  if !self.alive {
    return @Win32Runtime.Subscription::empty()
  }
  let timer_sub : Ref[@Win32Runtime.Subscription] = {
    val: @Win32Runtime.Subscription::empty(),
  }
  let sub = @Win32Runtime.on_timeout(
    16,
    fn() {
      if !self.alive {
        timer_sub.val.cancel()
        return
      }
      handler(@Win32Runtime.monotonic_ms())
    },
    once=false,
  )
  timer_sub.val = sub
  @Win32Runtime.Subscription::with_active(fn() { sub.cancel() }, fn() {
    sub.is_active() && self.alive
  })
}

///|
/// Register a window class, create a window titled `title`, call `on_create`,
/// and run the Win32 message loop until the window is destroyed or `post_quit`
/// is called (`W7`).
pub fn run_app(
  title : String,
  on_create~ : (Window) -> Unit raise @Win32Runtime.Win32Failure,
  on_message? : @Win32Runtime.WndProc,
  rect? : @Win32Runtime.Rect,
) -> Unit raise @Win32Runtime.Win32Failure {
  let cls_name = tk_unique_class_name("MbtWin32AppClass")
  let proc : @Win32Runtime.WndProc = fn(h, msg, wp, lp) {
    let res = match on_message {
      Some(cb) => cb(h, msg, wp, lp)
      None => @Win32Runtime.WNDPROC_DEFAULT
    }
    if msg == WM_DESTROY {
      post_quit(0)
      if res == @Win32Runtime.WNDPROC_DEFAULT {
        return 0L
      }
    }
    res
  }
  with_window_class(cls_name, proc, cls => {
    let win = Window::new(
      cls,
      title,
      rect=rect.unwrap_or(
        @Win32Runtime.Rect::new(CW_USEDEFAULT, CW_USEDEFAULT, 420, 240),
      ),
    )
    defer (if win.is_alive() { win.close() catch { _ => () } })
    on_create(win)
    ignore(run_message_loop())
  })
}

// ---------------------------------------------------------------------------
// Wave 12: Desktop Shell (file drop, standard cursors, popup context menus)
// ---------------------------------------------------------------------------

///|
const TK_WM_DROPFILES : UInt32 = 0x0233U

///|
const TK_HTCLIENT : UInt64 = 1UL

///|
#cfg(platform="windows")
const TK_MF_STRING : UInt32 = 0x0000U

///|
#cfg(platform="windows")
const TK_MF_SEPARATOR : UInt32 = 0x0800U

///|
#cfg(platform="windows")
const TK_MF_POPUP : UInt32 = 0x0010U

///|
#cfg(platform="windows")
const TK_MF_GRAYED : UInt32 = 0x0001U

///|
#cfg(platform="windows")
const TK_MF_DISABLED : UInt32 = 0x0002U

///|
#cfg(platform="windows")
const TK_MF_CHECKED : UInt32 = 0x0008U

///|
const MAX_POPUP_MENU_DEPTH : Int32 = 8

///|
/// `RegisterHotKey` modifier: Alt (`MOD_ALT`).
pub const MOD_ALT : UInt32 = 0x0001U

///|
/// `RegisterHotKey` modifier: Control (`MOD_CONTROL`).
pub const MOD_CONTROL : UInt32 = 0x0002U

///|
/// `RegisterHotKey` modifier: Shift (`MOD_SHIFT`).
pub const MOD_SHIFT : UInt32 = 0x0004U

///|
/// `RegisterHotKey` modifier: Windows key (`MOD_WIN`).
pub const MOD_WIN : UInt32 = 0x0008U

///|
/// `RegisterHotKey` modifier: do not repeat while held (`MOD_NOREPEAT`).
pub const MOD_NOREPEAT : UInt32 = 0x4000U

///|
#cfg(platform="windows")
const TK_TPM_LEFTALIGN : UInt32 = 0x0000U

///|
#cfg(platform="windows")
const TK_TPM_RIGHTBUTTON : UInt32 = 0x0002U

///|
#cfg(platform="windows")
const TK_TPM_RETURNCMD : UInt32 = 0x0100U

///|
#cfg(platform="windows")
fn tk_set_cursor_handle(hcursor : UInt64) -> Unit {
  ignore(set_cursor_raw(hcursor))
}

///|
#cfg(not(platform="windows"))
fn tk_set_cursor_handle(hcursor : UInt64) -> Unit {
  ignore(hcursor)
}

///|
fn standard_cursor_idc(name : String) -> UInt64? {
  match name {
    "auto" | "default" => Some(32512UL) // IDC_ARROW
    "move" => Some(32646UL) // IDC_SIZEALL
    "wait" => Some(32514UL) // IDC_WAIT
    "progress" => Some(32650UL) // IDC_APPSTARTING
    "help" => Some(32651UL) // IDC_HELP
    "pointer" => Some(32649UL) // IDC_HAND
    "text" => Some(32513UL) // IDC_IBEAM
    "not-allowed" => Some(32648UL) // IDC_NO
    "grab" => Some(32649UL) // IDC_HAND
    "grabbing" => Some(32646UL) // IDC_SIZEALL
    "ew-resize" | "col-resize" => Some(32644UL) // IDC_SIZEWE
    "ns-resize" | "row-resize" => Some(32645UL) // IDC_SIZENS
    "crosshair" | "zoom-in" | "zoom-out" => Some(32515UL) // IDC_CROSS
    "nesw-resize" => Some(32643UL) // IDC_SIZENESW
    "nwse-resize" => Some(32642UL) // IDC_SIZENWSE
    _ => None
  }
}

///|
/// Subscribe to Explorer file drops on this window (`DragAcceptFiles` +
/// `WM_DROPFILES` + `DragQueryFileW` + `DragQueryPoint` + `DragFinish` via
/// dynamic `shell32.dll` lookup). Delivers `(paths, client_x, client_y)`.
/// Cancelling the returned `Subscription` detaches the hook and disables
/// `DragAcceptFiles` once no drop listeners remain.
pub fn Window::on_file_drop(
  self : Window,
  handler : (Array[String], Int32, Int32) -> Unit,
) -> @Win32Runtime.Subscription {
  if self.alive {
    if self.drop_listeners == 0 {
      ignore(win32_winuser_drag_accept_files_ffi(self.hwnd, 1))
    }
    self.drop_listeners += 1
  }
  let msg_sub = self.on_message(TK_WM_DROPFILES, fn(wp, _lp) {
    if wp != 0UL {
      defer win32_winuser_drag_finish_ffi(wp)
      let count = win32_winuser_drag_query_count_ffi(wp).reinterpret_as_int()
      let paths : Array[String] = []
      for i in 0..<count {
        let idx = i.reinterpret_as_uint()
        let cch = win32_winuser_drag_query_file_len_ffi(wp, idx).reinterpret_as_int()
        if cch > 0 {
          let buf = FixedArray::make((cch + 1) * 2, b'\x00')
          let got = win32_winuser_drag_query_file_copy_ffi(
            wp,
            idx,
            buf,
            (cch + 1).reinterpret_as_uint(),
          )
          if got > 0U {
            paths.push(@Win32Runtime.from_wide_fixed(buf))
          }
        }
      }
      let pt = FixedArray::make(8, b'\x00')
      ignore(win32_winuser_drag_query_point_ffi(wp, pt))
      let x = @Win32Runtime.read_i32_le_fixed(pt, 0)
      let y = @Win32Runtime.read_i32_le_fixed(pt, 4)
      handler(paths, x, y)
    } else {
      handler([], 0, 0)
    }
    Some(0L)
  })
  let cleaned : Ref[Bool] = { val: false, }
  @Win32Runtime.Subscription::with_active(
    fn() {
      if cleaned.val {
        return
      }
      cleaned.val = true
      msg_sub.cancel()
      if self.drop_listeners > 0 {
        self.drop_listeners -= 1
      }
      if self.drop_listeners == 0 && self.alive {
        ignore(win32_winuser_drag_accept_files_ffi(self.hwnd, 0))
      }
    },
    fn() { msg_sub.is_active() && self.alive },
  )
}

///|
/// Set the active cursor for this window's client area (`LoadCursorW` +
/// `SetCursor` + `WM_SETCURSOR` handling). Supports all 21 Holt/CSS cursor
/// names: `"auto"`, `"default"`, `"move"`, `"wait"`, `"progress"`, `"help"`,
/// `"pointer"`, `"text"`, `"not-allowed"`, `"grab"`, `"grabbing"`,
/// `"ew-resize"`, `"col-resize"`, `"ns-resize"`, `"row-resize"`,
/// `"crosshair"`, `"zoom-in"`, `"zoom-out"`, `"nesw-resize"`, `"nwse-resize"`,
/// and `"none"`. Raises `ERROR_INVALID_PARAMETER` (87) for unknown names.
#cfg(platform="windows")
pub fn Window::set_standard_cursor(
  self : Window,
  name : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(self.live_hwnd())
  if name == "none" {
    self.hide_cursor = true
    self.current_cursor = 0UL
    tk_set_cursor_handle(0UL)
    return
  }
  let idc = match standard_cursor_idc(name) {
    Some(id) => id
    None => @Win32Runtime.raise_win32_error(87U) // ERROR_INVALID_PARAMETER
  }
  let hcursor = @Win32Runtime.check_win32_handle(load_cursor_w(0UL, idc))
  self.hide_cursor = false
  self.current_cursor = hcursor
  tk_set_cursor_handle(hcursor)
}

///|
#cfg(not(platform="windows"))
pub fn Window::set_standard_cursor(
  self : Window,
  name : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(self)
  ignore(name)
  let _ = standard_cursor_idc
  raise @Win32Runtime.requires_windows(
    "Winuser.Window::set_standard_cursor", 17763,
  )
}

///|
/// Show a synchronous popup context menu (`CreatePopupMenu` + `AppendMenuW` +
/// `TrackPopupMenuEx`) at client-area coordinates `(x, y)` (converted via
/// `ClientToScreen`), invoking the selected item's callback. A label of `"-"`
/// inserts a menu separator (`MF_SEPARATOR`).
#cfg(platform="windows")
pub fn Window::popup_context_menu(
  self : Window,
  items : ArrayView[(String, () -> Unit)],
  x : Int32,
  y : Int32,
) -> Unit raise @Win32Runtime.Win32Failure {
  let hwnd = self.live_hwnd()
  let hmenu = @Win32Runtime.check_win32_handle(create_popup_menu())
  defer ignore(destroy_menu(hmenu))
  let callbacks : Array[(Int32, () -> Unit)] = []
  let mut next_id = 1
  for item in items {
    let (label, cb) = item
    if label == "-" {
      @Win32Runtime.check_win32_bool(
        append_menu_w(hmenu, TK_MF_SEPARATOR, 0UL, 0UL),
      )
    } else {
      let id = next_id
      next_id += 1
      @Win32Runtime.with_wide_cstr(label, fn(
        p,
      ) raise @Win32Runtime.Win32Failure {
        @Win32Runtime.check_win32_bool(
          append_menu_w(hmenu, TK_MF_STRING, id.to_uint64(), p),
        )
      })
      callbacks.push((id, cb))
    }
  }
  let pt = FixedArray::make(8, b'\x00')
  @Win32Runtime.write_i32_le(pt, 0, x)
  @Win32Runtime.write_i32_le(pt, 4, y)
  @Win32Runtime.check_win32_bool(client_to_screen_raw(hwnd, pt))
  let sx = @Win32Runtime.read_i32_le_fixed(pt, 0)
  let sy = @Win32Runtime.read_i32_le_fixed(pt, 4)
  ignore(set_foreground_window_sys(hwnd))
  let chosen = track_popup_menu_ex(
    hmenu,
    TK_TPM_LEFTALIGN | TK_TPM_RIGHTBUTTON | TK_TPM_RETURNCMD,
    sx,
    sy,
    hwnd,
    0UL,
  )
  for pair in callbacks {
    if pair.0 == chosen {
      (pair.1)()
      break
    }
  }
}

///|
#cfg(not(platform="windows"))
pub fn Window::popup_context_menu(
  self : Window,
  items : ArrayView[(String, () -> Unit)],
  x : Int32,
  y : Int32,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(self)
  ignore(items)
  ignore(x)
  ignore(y)
  raise @Win32Runtime.requires_windows(
    "Winuser.Window::popup_context_menu", 17763,
  )
}

///|
/// Rich menu item for `Window::popup_menu_tree`.
#derive(Eq)
pub(all) enum PopupMenuItem {
  Item(
    label~ : String,
    id~ : String,
    enabled~ : Bool,
    checked~ : Bool,
    shortcut~ : String,
  )
  Separator
  Submenu(label~ : String, items~ : Array[PopupMenuItem], enabled~ : Bool)
}

///|
pub extend PopupMenuItem with Eq::{equal, not_equal}

///|
/// Construct a `PopupMenuItem::Item` with default `enabled=true`,
/// `checked=false`, and `shortcut=""`.
pub fn PopupMenuItem::item(
  label : String,
  id : String,
  enabled~ : Bool = true,
  checked~ : Bool = false,
  shortcut~ : String = "",
) -> PopupMenuItem {
  Item(label~, id~, enabled~, checked~, shortcut~)
}

///|
/// Construct a `PopupMenuItem::Submenu` with default `enabled=true`.
pub fn PopupMenuItem::submenu(
  label : String,
  items : ArrayView[PopupMenuItem],
  enabled~ : Bool = true,
) -> PopupMenuItem {
  Submenu(label~, items=items.to_owned(), enabled~)
}

///|
fn format_menu_item_text(label : String, shortcut : String) -> String {
  if shortcut.is_empty() {
    label
  } else {
    "\{label}\t\{shortcut}"
  }
}

///|
#cfg(platform="windows")
fn populate_popup_menu(
  hmenu : UInt64,
  items : ArrayView[PopupMenuItem],
  depth : Int32,
  next_id : Ref[Int32],
  id_map : Map[Int32, String],
) -> Unit raise @Win32Runtime.Win32Failure {
  for item in items {
    match item {
      Separator =>
        @Win32Runtime.check_win32_bool(
          append_menu_w(hmenu, TK_MF_SEPARATOR, 0UL, 0UL),
        )
      Item(label~, id~, enabled~, checked~, shortcut~) => {
        let cmd_id = next_id.val
        next_id.val = cmd_id + 1
        id_map.set(cmd_id, id)
        let mut flags = TK_MF_STRING
        if !enabled {
          flags = flags | TK_MF_GRAYED | TK_MF_DISABLED
        }
        if checked {
          flags = flags | TK_MF_CHECKED
        }
        let text = format_menu_item_text(label, shortcut)
        @Win32Runtime.with_wide_cstr(text, fn(
          p,
        ) raise @Win32Runtime.Win32Failure {
          @Win32Runtime.check_win32_bool(
            append_menu_w(hmenu, flags, cmd_id.to_uint64(), p),
          )
        })
      }
      Submenu(label~, items=sub_items, enabled~) =>
        if depth < MAX_POPUP_MENU_DEPTH {
          let sub_hmenu = @Win32Runtime.check_win32_handle(create_popup_menu())
          errdefer ignore(destroy_menu(sub_hmenu))
          populate_popup_menu(sub_hmenu, sub_items, depth + 1, next_id, id_map)
          let mut flags = TK_MF_POPUP | TK_MF_STRING
          if !enabled {
            flags = flags | TK_MF_GRAYED | TK_MF_DISABLED
          }
          @Win32Runtime.with_wide_cstr(label, fn(
            p,
          ) raise @Win32Runtime.Win32Failure {
            @Win32Runtime.check_win32_bool(
              append_menu_w(hmenu, flags, sub_hmenu, p),
            )
          })
        }
    }
  }
}

///|
/// Show a rich hierarchical popup context menu (`CreatePopupMenu` +
/// `AppendMenuW` + `TrackPopupMenuEx`) at client-area coordinates `(x, y)`
/// (converted via `ClientToScreen`). Supports nested submenus up to depth 8,
/// separators, disabled/checked states, and keyboard shortcut labels.
/// Returns `Some(id)` for the chosen leaf `Item`, or `None` if dismissed.
#cfg(platform="windows")
pub fn Window::popup_menu_tree(
  self : Window,
  items : ArrayView[PopupMenuItem],
  x : Int32,
  y : Int32,
) -> String? raise @Win32Runtime.Win32Failure {
  let hwnd = self.live_hwnd()
  let hmenu = @Win32Runtime.check_win32_handle(create_popup_menu())
  defer ignore(destroy_menu(hmenu))
  let id_map : Map[Int32, String] = Map([])
  let next_id : Ref[Int32] = { val: 1, }
  populate_popup_menu(hmenu, items, 0, next_id, id_map)
  let pt = FixedArray::make(8, b'\x00')
  @Win32Runtime.write_i32_le(pt, 0, x)
  @Win32Runtime.write_i32_le(pt, 4, y)
  @Win32Runtime.check_win32_bool(client_to_screen_raw(hwnd, pt))
  let sx = @Win32Runtime.read_i32_le_fixed(pt, 0)
  let sy = @Win32Runtime.read_i32_le_fixed(pt, 4)
  ignore(set_foreground_window_sys(hwnd))
  let chosen = track_popup_menu_ex(
    hmenu,
    TK_TPM_LEFTALIGN | TK_TPM_RIGHTBUTTON | TK_TPM_RETURNCMD,
    sx,
    sy,
    hwnd,
    0UL,
  )
  if chosen <= 0 {
    None
  } else {
    id_map.get(chosen)
  }
}

///|
#cfg(not(platform="windows"))
pub fn Window::popup_menu_tree(
  self : Window,
  items : ArrayView[PopupMenuItem],
  x : Int32,
  y : Int32,
) -> String? raise @Win32Runtime.Win32Failure {
  ignore(self)
  ignore(items)
  ignore(x)
  ignore(y)
  let _ = MAX_POPUP_MENU_DEPTH
  let _ = format_menu_item_text
  raise @Win32Runtime.requires_windows("Winuser.Window::popup_menu_tree", 17763)
}

///|
/// Register a system-wide global hotkey (`RegisterHotKey`) routed to `handler`
/// on `WM_HOTKEY` (`wparam == id`). Cancelling the returned `Subscription`
/// unregisters the hotkey (`UnregisterHotKey`) and removes the route.
pub fn Window::register_hotkey(
  self : Window,
  id : Int32,
  modifiers : UInt32,
  vk : UInt32,
  handler : () -> Unit,
) -> @Win32Runtime.Subscription {
  if !self.alive {
    return @Win32Runtime.Subscription::empty()
  }
  let sub_id = self.next_hook_id
  self.next_hook_id = sub_id + 1
  let registered = tk_register_hot_key(self.hwnd, id, modifiers, vk)
  self.hotkeys.set(id, (sub_id, handler))
  let cleaned : Ref[Bool] = { val: false, }
  @Win32Runtime.Subscription::with_active(
    fn() {
      if cleaned.val {
        return
      }
      cleaned.val = true
      match self.hotkeys.get(id) {
        Some(pair) if pair.0 == sub_id => {
          self.hotkeys.remove(id)
          if registered && self.alive {
            tk_unregister_hot_key(self.hwnd, id)
          }
        }
        _ => ()
      }
    },
    fn() {
      if cleaned.val || !self.alive {
        return false
      }
      match self.hotkeys.get(id) {
        Some(pair) => pair.0 == sub_id
        None => false
      }
    },
  )
}
