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
test "InternetHandle bookkeeping" {
  let before = live_internet_handles()
  let h = InternetHandle::from_raw_checked(0x1234UL)
  assert_eq(live_internet_handles(), before + 1L)
  assert_true(h.is_open())
  // Bookkeeping happens even when the close call itself fails (the fake
  // handle makes WinHttpCloseHandle fail on Windows; a no-op on other hosts).
  h.close() catch {
    _ => ()
  }
  h.close()
  assert_true(!h.is_open())
  assert_eq(live_internet_handles(), before)
}
///|
fn drop_unclosed_internet_handle() -> Unit raise {
  let h = InternetHandle::from_raw_checked(0x5678UL)
  assert_true(h.is_open())
}

///|
test "InternetHandle finalizer closes a dropped handle" {
  let before = live_internet_handles()
  drop_unclosed_internet_handle()
  assert_eq(live_internet_handles(), before)
}
