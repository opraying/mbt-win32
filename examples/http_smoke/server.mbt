///|
/// Minimal HTTP/1.1 loopback server for `http_smoke`: one request per
/// connection, `Content-Length` bodies only, always `Connection: close`.
/// The blocking Winsock calls (`accept` / `recv` / `send`) are `[nogil]`,
/// so this runs on a `spawn_thread` worker while the main thread is parked
/// inside WinHTTP's (also `[nogil]`) send / receive calls.

///|
struct HttpRequest {
  verb : String
  path : String
  headers : Array[(String, String)]
  body : Bytes
}

///|
enum Reply {
  Respond(Int, String, Array[(String, String)], Bytes)
  /// Read the request, never answer; wait for the client to hang up.
  Hang
}

///|
/// Index just past the first `\r\n\r\n`, if present.
fn find_header_end(buf : Array[Byte]) -> Int? {
  for i = 3; i < buf.length(); i = i + 1 {
    if buf[i - 3] == b'\r' &&
      buf[i - 2] == b'\n' &&
      buf[i - 1] == b'\r' &&
      buf[i] == b'\n' {
      return Some(i + 1)
    }
  }
  None
}

///|
fn lower_ascii(s : String) -> String {
  let sb = StringBuilder()
  for c in s {
    if c >= 'A' && c <= 'Z' {
      sb.write_char((c.to_int() + 32).unsafe_to_char())
    } else {
      sb.write_char(c)
    }
  }
  sb.to_string()
}

///|
fn header_value(headers : Array[(String, String)], name : String) -> String? {
  let want = lower_ascii(name)
  for kv in headers {
    if lower_ascii(kv.0) == want {
      return Some(kv.1)
    }
  }
  None
}

///|
/// Parse `"VERB /path HTTP/1.1\r\nName: value\r\n...\r\n\r\n"`.
fn parse_request_head(
  head : String,
) -> (String, String, Array[(String, String)])? {
  let headers : Array[(String, String)] = []
  let mut verb = ""
  let mut path = ""
  let mut first = true
  for line in head.split("\r\n") {
    if first {
      first = false
      let parts = line.split(" ").collect()
      if parts.length() != 3 {
        return None
      }
      verb = parts[0].to_owned()
      path = parts[1].to_owned()
      continue
    }
    if line.length() == 0 {
      continue
    }
    match line.find(":") {
      Some(i) =>
        headers.push((line[:i].trim().to_owned(), line[i + 1:].trim().to_owned()))
      None => return None
    }
  }
  if verb == "" {
    None
  } else {
    Some((verb, path, headers))
  }
}

///|
/// Decimal `Content-Length` (0 when absent; `None` when malformed).
fn content_length(headers : Array[(String, String)]) -> Int? {
  match header_value(headers, "Content-Length") {
    None => Some(0)
    Some(v) => {
      if v.length() == 0 {
        return None
      }
      let mut n = 0
      for c in v {
        if c < '0' || c > '9' {
          return None
        }
        n = n * 10 + (c.to_int() - '0'.to_int())
      }
      Some(n)
    }
  }
}

///|
fn push_ascii(out : Array[Byte], s : String) -> Unit {
  for c in s {
    out.push(c.to_int().to_byte())
  }
}

///|
/// Serialize a response with `Content-Length` and `Connection: close`.
fn format_response(
  status : Int,
  reason : String,
  headers : Array[(String, String)],
  body : Bytes,
) -> Bytes {
  let out : Array[Byte] = []
  push_ascii(out, "HTTP/1.1 \{status} \{reason}\r\n")
  for kv in headers {
    push_ascii(out, "\{kv.0}: \{kv.1}\r\n")
  }
  push_ascii(out, "Content-Length: \{body.length()}\r\nConnection: close\r\n\r\n")
  for b in body {
    out.push(b)
  }
  Bytes::makei(out.length(), fn(i) { out[i] })
}

///|
/// Routing table of the smoke server.
fn route(req : HttpRequest) -> Reply {
  match (req.verb, req.path) {
    ("GET", "/hello") => {
      let client = header_value(req.headers, "X-Mbt-Client").unwrap_or("-")
      Respond(
        200,
        "OK",
        [
          ("Content-Type", "text/plain"),
          ("X-Mbt-Server", "wave11"),
          ("X-Echo-Client", client),
        ],
        b"hello-mbt",
      )
    }
    ("POST", "/echo") =>
      Respond(
        200,
        "OK",
        [("Content-Type", "application/octet-stream")],
        req.body,
      )
    ("GET", "/hang") => Hang
    _ => Respond(404, "Not Found", [("Content-Type", "text/plain")], b"not found")
  }
}

///|
/// Shared server state (serialized by the GIL).
struct ServerState {
  served : Array[String]
  mut error : String?
}

///|
#cfg(platform="windows")
fn fail_protocol() -> Unit raise @Win32Runtime.Win32Failure {
  // ERROR_INVALID_DATA
  @Win32Runtime.raise_win32_error(13U)
}

///|
#cfg(platform="windows")
fn read_request(conn : UInt64) -> HttpRequest raise @Win32Runtime.Win32Failure {
  let acc : Array[Byte] = []
  let mut head_end = -1
  while head_end < 0 {
    let chunk = @Winsock2.recv_bytes(conn, 16384)
    if chunk.length() == 0 {
      fail_protocol()
    }
    for b in chunk {
      acc.push(b)
    }
    if find_header_end(acc) is Some(e) {
      head_end = e
    }
  }
  let head_bytes = Bytes::makei(head_end, fn(i) { acc[i] })
  let head = @Win32Runtime.from_cstr_slice(head_bytes, head_end)
  guard parse_request_head(head) is Some((verb, path, headers)) else {
    fail_protocol()
    abort("unreachable")
  }
  guard content_length(headers) is Some(need) else {
    fail_protocol()
    abort("unreachable")
  }
  while acc.length() - head_end < need {
    let chunk = @Winsock2.recv_bytes(conn, 65536)
    if chunk.length() == 0 {
      fail_protocol()
    }
    for b in chunk {
      acc.push(b)
    }
  }
  let body = Bytes::makei(need, fn(i) { acc[head_end + i] })
  { verb, path, headers, body }
}

///|
#cfg(platform="windows")
fn serve_connection(
  conn : UInt64,
  state : ServerState,
) -> Unit raise @Win32Runtime.Win32Failure {
  let req = read_request(conn)
  state.served.push("\{req.verb} \{req.path}")
  match route(req) {
    Respond(status, reason, headers, body) =>
      @Winsock2.send_all(conn, format_response(status, reason, headers, body))
    Hang =>
      // Drain until the client gives up (EOF or reset after its timeout).
      while true {
        let chunk = @Winsock2.recv_bytes(conn, 4096) catch { _ => break }
        if chunk.length() == 0 {
          break
        }
      }
  }
}

///|
/// Accept and serve `count` connections sequentially on `listener`.
#cfg(platform="windows")
fn serve(
  listener : UInt64,
  count : Int,
  state : ServerState,
) -> Unit raise @Win32Runtime.Win32Failure {
  for _ in 0..<count {
    let conn = @Winsock2.accept_socket(listener)
    errdefer {
      @Winsock2.close_socket(conn) catch {
        _ => ()
      }
    }
    serve_connection(conn, state)
    @Winsock2.close_socket(conn)
  }
}
