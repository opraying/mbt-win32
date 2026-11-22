///|
test "parse_raw_headers skips status line and trims" {
  let raw = "HTTP/1.1 200 OK\r\nContent-Length: 9\r\nX-Mbt:  yes \r\nFlag\r\n\r\n"
  let h = parse_raw_headers(raw)
  assert_eq(h, [("Content-Length", "9"), ("X-Mbt", "yes"), ("Flag", "")])
  let resp = { status: 200, headers: h, body: b"" }
  assert_eq(resp.header("x-mbt"), Some("yes"))
  assert_eq(resp.header("CONTENT-length"), Some("9"))
  assert_eq(resp.header("missing"), None)
}

///|
test "format_header_block" {
  assert_eq(format_header_block([("A", "1"), ("B", "x y")]), "A: 1\r\nB: x y\r\n")
  assert_eq(format_header_block([]), "")
}

///|
test "is_loopback_host" {
  assert_true(is_loopback_host("127.0.0.1"))
  assert_true(is_loopback_host("LocalHost"))
  assert_true(!is_loopback_host("example.com"))
}

///|
/// A real `HINTERNET` session on Windows (WinHttpCloseHandle dereferences the
/// handle, so tests never feed it made-up values); a sentinel elsewhere.
#cfg(platform="windows")
fn test_session() -> UInt64 raise @Win32Runtime.Win32Failure {
  open_session("mbt-win32-test")
}

///|
#cfg(not(platform="windows"))
fn test_session() -> UInt64 {
  0x1234UL
}

///|
test "InternetHandle bookkeeping" {
  let before = live_internet_handles()
  let h = InternetHandle::from_raw_checked(test_session())
  assert_eq(live_internet_handles(), before + 1L)
  assert_true(h.is_open())
  h.close()
  h.close() // idempotent
  assert_true(!h.is_open())
  assert_eq(h.raw(), 0UL)
  assert_eq(live_internet_handles(), before)
}

///|
fn drop_unclosed_internet_handle() -> Unit raise {
  let h = InternetHandle::from_raw_checked(test_session())
  assert_true(h.is_open())
}

///|
test "InternetHandle finalizer closes a dropped handle" {
  let before = live_internet_handles()
  drop_unclosed_internet_handle()
  assert_eq(live_internet_handles(), before)
}

///|
#cfg(not(platform="windows"))
fn run_http_request_bytes_host_test() -> Unit raise {
  let ok = try {
    ignore(
      http_request_bytes(
        "https://example.com",
        method_="POST",
        headers=[("X-Test", "1")],
        body=Some(b"hi"),
      ),
    )
    false
  } catch {
    @Win32Runtime.RequiresWindows(_, _, _) as e =>
      e.is_unavailable() && e.domain() == "requires-windows"
    _ => false
  }
  assert_true(ok)
}

///|
#cfg(platform="windows"))
fn run_http_request_bytes_host_test() -> Unit raise {
  // Invalid scheme fails cleanly with ERROR_WINHTTP_UNRECOGNIZED_SCHEME (12006)
  // without opening any handle.
  let ok = try {
    ignore(http_request_bytes("ftp://127.0.0.1/x"))
    false
  } catch {
    @Win32Runtime.Win32ErrorCode(12006U) => true
    _ => false
  }
  assert_true(ok)
  assert_eq(live_internet_handles(), 0L)
}

///|
test "http_request_bytes contract" {
  run_http_request_bytes_host_test()
}
