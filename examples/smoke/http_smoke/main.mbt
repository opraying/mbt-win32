///|
/// End-to-end HTTP over loopback, no external network:
/// a MoonBit HTTP/1.1 server (Winsock2, `spawn_thread` worker) on
/// 127.0.0.1:<ephemeral> and the Typed WinHTTP client `@Winhttp.http_request`.
/// Covers GET + custom headers, a 64 KiB POST echo (ReadData loop), 404,
/// and a 300 ms client timeout (`ERROR_WINHTTP_TIMEOUT`), then asserts
/// 0 live handles / HINTERNETs / GIL sources.

///|
#cfg(platform="windows")
fn check(cond : Bool, what : String) -> Unit {
  if !cond {
    abort("http_smoke failed: \{what}")
  }
}

///|
#cfg(platform="windows")
fn run_smoke() -> Unit raise @Win32Runtime.Win32Failure {
  @Winsock2.wsa_init()
  let listener = @Winsock2.tcp_socket()
  @Winsock2.bind_loopback(listener, (0).to_uint16())
  @Winsock2.listen_socket(listener, 8)
  let port = @Winsock2.local_port(listener)
  check(port.to_int() != 0, "ephemeral port")
  let state : ServerState = { served: [], error: None, }
  let worker = @Win32Runtime.spawn_thread(fn() {
    serve(listener, 4, state) catch {
      e => {
        state.error = Some("\{e}")
        return 1U
      }
    }
    0U
  })
  let base = "http://127.0.0.1:\{port}"

  // 1. GET with a custom request header; custom response headers readable.
  let hello = @Winhttp.http_request("GET", base + "/hello", headers=[
    ("X-Mbt-Client", "http-smoke"),
  ])
  check(hello.status == 200, "GET /hello status \{hello.status}")
  check(hello.body == b"hello-mbt", "GET /hello body")
  check(hello.header("x-mbt-server") == Some("wave11"), "X-Mbt-Server header")
  check(
    hello.header("X-Echo-Client") == Some("http-smoke"),
    "request header round-trip",
  )

  // 2. 64 KiB POST echoed back byte-exact.
  let big = Bytes::makei(65536, fn(i) { ((i * 31 + 7) % 251).to_byte() })
  let echo = @Winhttp.http_request("POST", base + "/echo", body=big, headers=[
    ("Content-Type", "application/octet-stream"),
  ])
  check(echo.status == 200, "POST /echo status \{echo.status}")
  check(echo.body.length() == big.length(), "echo length \{echo.body.length()}")
  check(echo.body == big, "echo bytes")

  // 3. 404.
  let missing = @Winhttp.http_request("GET", base + "/missing")
  check(missing.status == 404, "GET /missing status \{missing.status}")
  check(missing.body == b"not found", "404 body")

  // 4. Server accepts but never replies -> client timeout.
  let mut timeout_code = 0U
  let _ = @Winhttp.http_request("GET", base + "/hang", timeout_ms=300) catch {
    @Win32Runtime.Win32ErrorCode(code) => {
      timeout_code = code
      hello
    }
    e => abort("http_smoke failed: unexpected timeout error \{e}")
  }
  check(
    timeout_code == @Winhttp.ERROR_WINHTTP_TIMEOUT,
    "timeout code \{timeout_code}",
  )

  // Join the worker (GIL released while waiting) and tear down.
  let waited = @Win32Runtime.wait_handle(worker, 10000U)
  check(waited == @Win32Runtime.WAIT_OBJECT_0_RAW, "worker join (\{waited})")
  let exit_code = @Win32Runtime.thread_exit_code(worker)
  let server_error = state.error.unwrap_or("")
  check(state.error is None, "server error \{server_error}")
  check(exit_code == 0U, "worker exit code \{exit_code}")
  let _ = worker.close()
  @Winsock2.close_socket(listener)
  @Winsock2.wsa_deinit()
  let served = state.served.join(", ")
  check(state.served.length() == 4, "served \{served}")
  let handles = @Win32Runtime.live_handles()
  let inet = @Winhttp.live_internet_handles()
  let sources = @Win32Runtime.gil_sources()
  check(handles == 0L, "live_handles \{handles}")
  check(inet == 0L, "live_internet_handles \{inet}")
  check(sources == 0L, "gil_sources \{sources}")
  println(
    "http_smoke ok: port=\{port} hello=\{hello.status} echo=\{echo.body.length()}B missing=\{missing.status} timeout=\{timeout_code} live_handles=\{handles} hinternet=\{inet} gil_sources=\{sources}",
  )
}

///|
#cfg(not(platform="windows"))
fn run_smoke() -> Unit raise @Win32Runtime.Win32Failure {
  let _ = @Winhttp.ERROR_WINHTTP_TIMEOUT
  let _ = @Winhttp.live_internet_handles()
  let _ = @Winsock2.INVALID_SOCKET
  // Host-side dry run of the server's pure pipeline (no sockets).
  let state : ServerState = { served: [], error: None, }
  let raw = "GET /hello HTTP/1.1\r\nX-Mbt-Client: host\r\n\r\n"
  let acc : Array[Byte] = []
  for c in raw {
    acc.push(c.to_int().to_byte())
  }
  guard find_header_end(acc) is Some(_) else { return }
  guard parse_request_head(raw) is Some((verb, path, headers)) else { return }
  guard content_length(headers) is Some(n) else { return }
  let req : HttpRequest = {
    verb,
    path,
    headers,
    body: Bytes::make(n, b'\x00'),
  }
  state.served.push("\{req.verb} \{req.path}")
  let bytes = match route(req) {
    Respond(status, reason, hs, body) =>
      format_response(status, reason, hs, body)
    Hang => b""
  }
  if bytes.length() == 0 {
    state.error = Some("no reply")
  }
  if state.error is Some(e) {
    @Winsock2.wsa_init()
    println(e)
  }
  println(
    "http_smoke: run on Windows (MSVC + vcvars64) for WinHTTP <-> Winsock2 loopback HTTP (host dry run: \{state.served.length()} request, \{bytes.length()}B reply)",
  )
}

///|
fn main {
  run_smoke() catch {
    e => abort("http_smoke failed: \{e}")
  }
}
