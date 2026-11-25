///|
/// - **Overlay**: raii-async
///
/// Windows ConPTY (`CreatePseudoConsole` / `ResizePseudoConsole` /
/// `ClosePseudoConsole`) typed RAII wrapper.

///|
type ConPtyHandle

///|
#borrow(out_hr_4b)
extern "C" fn win32_conpty_create_ffi(
  cols : Int32,
  rows : Int32,
  out_hr_4b : FixedArray[Byte],
) -> ConPtyHandle = "win32_conpty_create"

///|
#borrow(h, data, out_err_4b)
extern "C" fn win32_conpty_write_ffi(
  h : ConPtyHandle,
  data : Bytes,
  off : Int32,
  len : Int32,
  out_err_4b : FixedArray[Byte],
) -> Int32 = "win32_conpty_write"

///|
#borrow(h, buf, out_err_4b)
extern "C" fn win32_conpty_read_ffi(
  h : ConPtyHandle,
  buf : FixedArray[Byte],
  cap : Int32,
  out_err_4b : FixedArray[Byte],
) -> Int32 = "win32_conpty_read"

///|
#borrow(h)
extern "C" fn win32_conpty_resize_ffi(
  h : ConPtyHandle,
  cols : Int32,
  rows : Int32,
) -> Int32 = "win32_conpty_resize"

///|
#borrow(h)
extern "C" fn win32_conpty_hpcon_ffi(h : ConPtyHandle) -> Int64 = "win32_conpty_hpcon"

///|
#borrow(h)
extern "C" fn win32_conpty_close_ffi(h : ConPtyHandle) -> Unit = "win32_conpty_close"

///|
/// Managed Windows pseudo-console (`HPCON`) owning the parent write/read pipes.
/// `close()` is idempotent, and a dropped `PseudoConsole` is also cleaned up by
/// the Perceus finalizer.
pub struct PseudoConsole {
  priv handle : ConPtyHandle
}

///|
/// Create a new ConPTY session (`CreatePseudoConsole`) of size `cols x rows`.
/// Raises `RequiresWindows` on non-Windows hosts or `Win32Failure` on failure.
#cfg(platform="windows")
pub fn PseudoConsole::create(
  cols~ : Int,
  rows~ : Int,
) -> PseudoConsole raise @Win32Runtime.Win32Failure {
  let out_hr = FixedArray::make(4, b'\x00')
  let handle = win32_conpty_create_ffi(cols, rows, out_hr)
  let hr = @Win32Runtime.read_i32_le(Bytes::from_array(out_hr), 0)
  @Win32Runtime.check_hresult(hr)
  { handle, }
}

///|
#cfg(not(platform="windows"))
pub fn PseudoConsole::create(
  cols~ : Int,
  rows~ : Int,
) -> PseudoConsole raise @Win32Runtime.Win32Failure {
  ignore(cols)
  ignore(rows)
  if false {
    let h = win32_conpty_create_ffi(0, 0, FixedArray::make(4, b'\x00'))
    let _ = win32_conpty_write_ffi(
      h,
      b"",
      0,
      0,
      FixedArray::make(4, b'\x00'),
    )
    let _ = win32_conpty_read_ffi(
      h,
      FixedArray::make(0, b'\x00'),
      0,
      FixedArray::make(4, b'\x00'),
    )
    let _ = win32_conpty_resize_ffi(h, 0, 0)
    let _ = win32_conpty_hpcon_ffi(h)
    win32_conpty_close_ffi(h)
    ignore(PseudoConsole::{ handle: h })
  }
  raise @Win32Runtime.requires_windows("Consoleapi.PseudoConsole::create", 17763)
}

///|
/// Write bytes from `data` to the pseudo-console input pipe (`WriteFile`).
/// Returns the number of bytes written.
pub fn PseudoConsole::write(
  self : PseudoConsole,
  data : BytesView,
) -> Int raise @Win32Runtime.Win32Failure {
  let err_buf = FixedArray::make(4, b'\x00')
  defer @Win32Runtime.keep_alive(data.data())
  let n = win32_conpty_write_ffi(
    self.handle,
    data.data(),
    data.start_offset(),
    data.length(),
    err_buf,
  )
  if n < 0 {
    let err = @Win32Runtime.read_u32_le(Bytes::from_array(err_buf), 0)
    @Win32Runtime.raise_win32_error(err)
  }
  n
}

///|
/// Read output bytes emitted by the pseudo-console into `buf` (`ReadFile`).
/// Returns `0` on broken-pipe EOF.
pub fn PseudoConsole::read(
  self : PseudoConsole,
  buf : FixedArray[Byte],
) -> Int raise @Win32Runtime.Win32Failure {
  let err_buf = FixedArray::make(4, b'\x00')
  defer @Win32Runtime.keep_alive_fixed(buf)
  let n = win32_conpty_read_ffi(self.handle, buf, buf.length(), err_buf)
  if n < 0 {
    let err = @Win32Runtime.read_u32_le(Bytes::from_array(err_buf), 0)
    @Win32Runtime.raise_win32_error(err)
  }
  n
}

///|
/// Resize the pseudo-console (`ResizePseudoConsole`) to `cols x rows`.
pub fn PseudoConsole::resize(
  self : PseudoConsole,
  cols~ : Int,
  rows~ : Int,
) -> Unit raise @Win32Runtime.Win32Failure {
  let hr = win32_conpty_resize_ffi(self.handle, cols, rows)
  @Win32Runtime.check_hresult(hr)
}

///|
/// Return the underlying native `HPCON` value (`0L` after `close()`).
pub fn PseudoConsole::hpcon(self : PseudoConsole) -> Int64 {
  win32_conpty_hpcon_ffi(self.handle)
}

///|
/// Close the pseudo-console and its owned pipes (`ClosePseudoConsole`).
/// Safe to call multiple times.
pub fn PseudoConsole::close(self : PseudoConsole) -> Unit {
  win32_conpty_close_ffi(self.handle)
}
