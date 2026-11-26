///|
test "parse_raw_headers skips status line and trims" {
  let raw = "HTTP/1.1 200 OK\r\nContent-Length: 9\r\nX-Mbt:  yes \r\nFlag\r\n\r\n"
  let h = parse_raw_headers(raw)
  assert_eq(h, [("Content-Length", "9"), ("X-Mbt", "yes"), ("Flag", "")])
  let resp = { status: 200, headers: h, body: b"", }
  assert_eq(resp.header("x-mbt"), Some("yes"))
  assert_eq(resp.header("CONTENT-length"), Some("9"))
  assert_eq(resp.header("missing"), None)
}

///|
test "format_header_block" {
  assert_eq(
    format_header_block([("A", "1"), ("B", "x y")]),
    "A: 1\r\nB: x y\r\n",
  )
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
#cfg(platform="windows")
fn run_http_request_bytes_host_test() -> Unit raise {
  // Invalid scheme fails cleanly with ERROR_WINHTTP_UNRECOGNIZED_SCHEME (12006)
  // without opening any handle.
  let ok = try {
    ignore(http_request_bytes("foo://127.0.0.1/x"))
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

///|
test "WebSocket URL rewriting, close code 1005->1000, and 123B UTF-8 reason truncation" {
  assert_eq(
    rewrite_ws_url("ws://localhost:8080/chat"),
    "http://localhost:8080/chat",
  )
  assert_eq(
    rewrite_ws_url("WSS://example.com/ws?a=1"),
    "https://example.com/ws?a=1",
  )
  let bad = try {
    ignore(rewrite_ws_url("https://example.com/ws"))
    false
  } catch {
    @Win32Runtime.Win32ErrorCode(12006U) => true
    _ => false
  }
  assert_true(bad)

  assert_eq(normalize_ws_close_code(1005), 1000U.to_uint16())
  assert_eq(normalize_ws_close_code(1000), 1000U.to_uint16())
  assert_eq(normalize_ws_close_code(1001), 1001U.to_uint16())
  assert_eq(normalize_ws_close_code(4000), 4000U.to_uint16())

  // ASCII truncation at 123 bytes
  let long_ascii = "a".repeat(200)
  let trunc_ascii = truncate_utf8_bytes(long_ascii, 123)
  assert_eq(trunc_ascii.length(), 123)

  // Multi-byte UTF-8 ("€" is 3 bytes): 42 * 3 = 126 > 123 => 41 * 3 = 123 bytes, no split codepoint
  let euros = "€".repeat(45)
  let trunc_euros = truncate_utf8_bytes(euros, 123)
  assert_eq(trunc_euros.length(), 123)
  // With 1-byte prefix "x" + 41 * "€" => 1 + 40*3 = 121 bytes (not 123 with partial byte)
  let offset_euros = "x" + "€".repeat(45)
  let trunc_offset = truncate_utf8_bytes(offset_euros, 123)
  assert_eq(trunc_offset.length(), 121)

  // Subprotocol header preparation & negotiation validation
  let (h1, exp1) = prepare_ws_headers([" chat ", "", "superchat"], [
    ("X-Custom", "1"),
    ("Sec-WebSocket-Protocol", "ignored"),
  ])
  assert_eq(exp1, ["chat", "superchat"])
  assert_eq(h1, [
    ("X-Custom", "1"),
    ("Sec-WebSocket-Protocol", "chat, superchat"),
  ])
  assert_eq(
    validate_negotiated_protocol(exp1, Some("superchat")),
    Some("superchat"),
  )
  let missing_proto = try {
    ignore(validate_negotiated_protocol(exp1, None))
    false
  } catch {
    @Win32Runtime.Win32ErrorCode(12152U) => true
    _ => false
  }
  assert_true(missing_proto)
  let mismatch_proto = try {
    ignore(validate_negotiated_protocol(exp1, Some("other")))
    false
  } catch {
    @Win32Runtime.Win32ErrorCode(12152U) => true
    _ => false
  }
  assert_true(mismatch_proto)
  assert_eq(validate_negotiated_protocol([], None), None)
}

///|
#cfg(not(platform="windows"))
test "Winhttp streaming HTTP & WebSocket host stubs raise RequiresWindows" {
  let check_req = fn(f : () -> Unit raise @Win32Runtime.Win32Failure) raise {
    let ok = try {
      f()
      false
    } catch {
      @Win32Runtime.RequiresWindows(_, _, _) as e =>
        e.is_unavailable() && e.domain() == "requires-windows"
      _ => false
    }
    assert_true(ok)
  }
  check_req(() => {
    ignore(open_http_stream("https://example.com/events", receive_timeout_ms=0))
  })
  check_req(() => {
    ignore(
      open_http_stream(
        "https://example.com/events",
        receive_timeout_ms=86400000,
      ),
    )
  })
  check_req(() => {
    ignore(connect_websocket("wss://example.com/ws", protocols=["v1"]))
  })
}

///|
#cfg(platform="windows")
test "Winhttp streaming & WebSocket error contracts on Windows" {
  let bad_http = try {
    ignore(open_http_stream("foo://127.0.0.1/events"))
    false
  } catch {
    @Win32Runtime.Win32ErrorCode(12006U) => true
    _ => false
  }
  assert_true(bad_http)
  let bad_ws = try {
    ignore(connect_websocket("http://127.0.0.1/ws"))
    false
  } catch {
    @Win32Runtime.Win32ErrorCode(12006U) => true
    _ => false
  }
  assert_true(bad_ws)
  assert_eq(live_internet_handles(), 0L)
}
