///|
#cfg(not(platform="windows"))
test "Consoleapi ConPTY and console text wrappers raise ERROR_NOT_SUPPORTED on host" {
  let pty_ok = try {
    ignore(PseudoConsole::create(cols=80, rows=24))
    false
  } catch {
    @Win32Runtime.RequiresWindows(api, build, _) =>
      api == "Consoleapi.PseudoConsole::create" && build == 17763
    _ => false
  }
  assert_true(pty_ok)

  let h = @Win32Runtime.OwnedHandle::from_raw(1UL).unwrap()
  defer ignore(h.take())
  let wr_err = try {
    ignore(write_console_text(h, "hello"))
    0U
  } catch {
    e => e.code()
  }
  assert_eq(wr_err, 50U)

  let rd_err = try {
    ignore(read_console_text(h))
    0U
  } catch {
    e => e.code()
  }
  assert_eq(rd_err, 50U)

  // Boundary guards: short out_hr_4b / out_err_4b (< 4B) and OOB offset/len
  let short_hr = FixedArray::make(2, b'\x00')
  let pty_h = win32_conpty_create_ffi(80, 24, short_hr)
  assert_eq(win32_conpty_hpcon_ffi(pty_h), 0L)
  let short_err = FixedArray::make(2, b'\x00')
  assert_eq(win32_conpty_write_ffi(pty_h, b"abc", -1, 2, short_err), -1)
  assert_eq(win32_conpty_write_ffi(pty_h, b"abc", 0, 100, short_err), -1)
  let rd_buf = FixedArray::make(4, b'\x00')
  assert_eq(win32_conpty_read_ffi(pty_h, rd_buf, -1, short_err), -1)
  assert_eq(win32_conpty_read_ffi(pty_h, rd_buf, 100, short_err), -1)
  win32_conpty_close_ffi(pty_h)
  win32_conpty_close_ffi(pty_h)
}

///|
#cfg(platform="windows")
test "Consoleapi PseudoConsole create, resize, write, and close on Windows" {
  let _ : (@Win32Runtime.OwnedHandle, String) -> UInt32 raise @Win32Runtime.Win32Failure = write_console_text
  let _ : (@Win32Runtime.OwnedHandle, UInt32, UInt64) -> String raise @Win32Runtime.Win32Failure = (
    h,
    max_chars,
    input_control,
  ) => read_console_text(h, max_chars~, input_control~)

  let bad_dims = try {
    ignore(PseudoConsole::create(cols=0, rows=24))
    0U
  } catch {
    e => e.code()
  }
  assert_eq(
    bad_dims,
    @Win32Runtime.hresult_from_win32(87U).reinterpret_as_uint(),
  ) // E_INVALIDARG / ERROR_INVALID_PARAMETER

  let pty = PseudoConsole::create(cols=80, rows=24)
  defer pty.close()
  assert_true(pty.hpcon() != 0L)
  pty.resize(cols=100, rows=30)
  let payload = b"__echo hi\r\n__"
  let written = pty.write(payload[2:11])
  assert_eq(written, 9)
  assert_eq(pty.write(b""[:]), 0)
  pty.close()
  assert_eq(pty.hpcon(), 0L)
  // Double-close must be idempotent.
  pty.close()

  let closed_resize = try {
    pty.resize(cols=80, rows=24)
    0U
  } catch {
    e => e.code()
  }
  assert_eq(
    closed_resize,
    @Win32Runtime.hresult_from_win32(6U).reinterpret_as_uint(),
  )

  let closed_write = try {
    ignore(pty.write(b"x"[:]))
    0U
  } catch {
    e => e.code()
  }
  assert_eq(closed_write, 6U)

  let out = FixedArray::make(64, b'\x00')
  let closed_read = try {
    ignore(pty.read(out))
    0U
  } catch {
    e => e.code()
  }
  assert_eq(closed_read, 6U)
}
