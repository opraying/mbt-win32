///|
/// - **Overlay**: c-procedural
///
/// Typed helpers over Winhttp sys bindings (`winhttp.lib`).

///|
#cfg(not(platform="windows"))
fn[T] unsupported_platform() -> T raise @Win32Runtime.Win32Failure {
  @Win32Runtime.set_last_error(50U)
  @Win32Runtime.check_win32_bool(0)
  abort("unreachable")
}

///|
#cfg(platform="windows")
pub fn open_session(
  user_agent : String,
) -> UInt64 raise @Win32Runtime.Win32Failure {
  @Win32Runtime.with_wide_cstr(user_agent, fn(
    agent_ptr,
  ) raise @Win32Runtime.Win32Failure {
    let h = win_http_open(
      agent_ptr,
      WINHTTP_ACCESS_TYPE_DEFAULT_PROXY,
      @Win32Runtime.null_ptr(),
      @Win32Runtime.null_ptr(),
      0U,
    )
    @Win32Runtime.check_win32_handle(h)
  })
}

///|
#cfg(not(platform="windows"))
pub fn open_session(
  user_agent : String,
) -> UInt64 raise @Win32Runtime.Win32Failure {
  ignore(user_agent)
  let _ = WINHTTP_ACCESS_TYPE_DEFAULT_PROXY
  unsupported_platform()
}

///|
#cfg(platform="windows")
pub fn connect(
  session : UInt64,
  host : String,
  port : UInt16,
) -> UInt64 raise @Win32Runtime.Win32Failure {
  @Win32Runtime.with_wide_cstr(host, fn(
    host_ptr,
  ) raise @Win32Runtime.Win32Failure {
    let h = win_http_connect(session, host_ptr, port, 0U)
    @Win32Runtime.check_win32_handle(h)
  })
}

///|
#cfg(not(platform="windows"))
pub fn connect(
  session : UInt64,
  host : String,
  port : UInt16,
) -> UInt64 raise @Win32Runtime.Win32Failure {
  ignore(session)
  ignore(host)
  ignore(port)
  unsupported_platform()
}

///|
#cfg(platform="windows")
pub fn close_handle(h : UInt64) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_win32_bool(win_http_close_handle(h))
}

///|
#cfg(not(platform="windows"))
pub fn close_handle(h : UInt64) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(h)
  unsupported_platform()
}

// ---------------------------------------------------------------------------
// Wave 11: owned HINTERNET + one-shot synchronous HTTP client
// ---------------------------------------------------------------------------

///|
/// `WINHTTP_INTERNET_SCHEME_HTTPS` (`URL_COMPONENTS.nScheme`).
const INTERNET_SCHEME_HTTPS_RAW : Int32 = 2

///|
/// `ERROR_INSUFFICIENT_BUFFER`.
const ERROR_INSUFFICIENT_BUFFER_RAW : UInt32 = 122U

///|
/// Owned WinHTTP `HINTERNET` (session / connection / request), backed by an
/// `@Win32Runtime.OwnedHandle` of kind `WinHttp`: `close()` calls
/// `WinHttpCloseHandle` once (later calls are no-ops), and a handle that is
/// dropped unclosed is closed by the C finalizer. Prefer `with_internet` for
/// deterministic, scoped cleanup.
pub struct InternetHandle {
  priv handle : @Win32Runtime.OwnedHandle
}

///|
/// Take ownership of a raw `HINTERNET`, raising `Win32ErrorCode(GetLastError())`
/// when it is `NULL` (the failing WinHTTP call's error).
pub fn InternetHandle::from_raw_checked(
  raw : UInt64,
) -> InternetHandle raise @Win32Runtime.Win32Failure {
  let h = @Win32Runtime.check_win32_handle(raw)
  match @Win32Runtime.OwnedHandle::from_raw_kind(h, WinHttp) {
    Some(handle) => { handle, }
    None => @Win32Runtime.raise_win32_error(6U) // ERROR_INVALID_HANDLE
  }
}

///|
/// Borrow the raw `HINTERNET` (`0UL` once closed).
pub fn InternetHandle::raw(self : InternetHandle) -> UInt64 {
  self.handle.raw()
}

///|
/// Whether `close()` has not been called yet.
pub fn InternetHandle::is_open(self : InternetHandle) -> Bool {
  self.handle.is_valid()
}

///|
/// `WinHttpCloseHandle`. Idempotent.
pub fn InternetHandle::close(
  self : InternetHandle,
) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.unwrap_win32(self.handle.close())
}

///|
/// Number of `InternetHandle`s not yet closed (leak checks).
pub fn live_internet_handles() -> Int64 {
  @Win32Runtime.live_handles_of(WinHttp)
}

///|
/// Wrap `raw` (raising if `NULL`), run `f`, then close it. When `f` raises,
/// the handle is still closed and `f`'s error wins over a close error.
pub fn[T] with_internet(
  raw : UInt64,
  f : (InternetHandle) -> T raise @Win32Runtime.Win32Failure,
) -> T raise @Win32Runtime.Win32Failure {
  let h = InternetHandle::from_raw_checked(raw)
  errdefer (h.close() catch { _ => () })
  let r = f(h)
  h.close()
  r
}

///|
/// Result of `crack_url`.
pub(all) struct UrlParts {
  secure : Bool
  host : String
  port : UInt16
  /// Path plus query (`/a/b?c=d`); `/` when the URL has none.
  path : String
}

///|
/// Response of `http_request`.
pub(all) struct HttpResponse {
  status : Int32
  /// Response headers in wire order (status line excluded).
  headers : Array[(String, String)]
  body : Bytes
}

///|
fn ascii_lower(s : String) -> String {
  let sb = StringBuilder()
  for c in s {
    sb.write_char(c.to_ascii_lowercase())
  }
  sb.to_string()
}

///|
/// First header value whose name matches `name` case-insensitively.
pub fn HttpResponse::header(self : HttpResponse, name : String) -> String? {
  let want = ascii_lower(name)
  for kv in self.headers {
    if ascii_lower(kv.0) == want {
      return Some(kv.1)
    }
  }
  None
}

///|
/// Parse a `WINHTTP_QUERY_RAW_HEADERS_CRLF` block: the first line is the
/// status line (skipped), each further non-empty line is `Name: value`.
pub fn parse_raw_headers(raw : String) -> Array[(String, String)] {
  let out : Array[(String, String)] = []
  let mut first = true
  for line in raw.split("\r\n") {
    if first {
      first = false
      continue
    }
    if line.length() == 0 {
      continue
    }
    match line.find(":") {
      Some(i) =>
        out.push((line[:i].trim().to_owned(), line[i + 1:].trim().to_owned()))
      None => out.push((line.trim().to_owned(), ""))
    }
  }
  out
}

///|
/// Join headers into a CRLF-terminated `Name: value\r\n...` block.
pub fn format_header_block(headers : ArrayView[(String, String)]) -> String {
  let sb = StringBuilder()
  for kv in headers {
    sb.write_string(kv.0)
    sb.write_string(": ")
    sb.write_string(kv.1)
    sb.write_string("\r\n")
  }
  sb.to_string()
}

///|
fn is_loopback_host(host : String) -> Bool {
  let h = ascii_lower(host)
  h == "127.0.0.1" || h == "localhost" || h == "::1" || h == "[::1]"
}

///|
#cfg(platform="windows")
fn read_component(uc : Bytes, ptr_off : Int32, len_off : Int32) -> String {
  let p = @Win32Runtime.read_u64_le(uc, ptr_off)
  let n = @Win32Runtime.read_i32_le(uc, len_off)
  if p == 0UL || n <= 0 {
    return ""
  }
  @Win32Runtime.from_wide_slice(@Win32Runtime.ptr_read_bytes(p, n * 2), n)
}

///|
/// `WinHttpCrackUrl`: split an `http://` / `https://` URL. Raises
/// `ERROR_WINHTTP_INVALID_URL` / `ERROR_WINHTTP_UNRECOGNIZED_SCHEME`.
#cfg(platform="windows")
pub fn crack_url(url : String) -> UrlParts raise @Win32Runtime.Win32Failure {
  let wide = @Win32Runtime.to_wide_cstr(url)
  defer @Win32Runtime.keep_alive(wide)
  let arr = FixedArray::make(SIZEOF_URL_COMPONENTS, b'\x00')
  @Win32Runtime.write_u32_le(
    arr,
    OFF_URL_COMPONENTS_dwStructSize,
    SIZEOF_URL_COMPONENTS.reinterpret_as_uint(),
  )
  // Length -1 => return pointers into the caller's URL buffer.
  @Win32Runtime.write_u32_le(
    arr,
    OFF_URL_COMPONENTS_dwSchemeLength,
    0xFFFFFFFFU,
  )
  @Win32Runtime.write_u32_le(
    arr,
    OFF_URL_COMPONENTS_dwHostNameLength,
    0xFFFFFFFFU,
  )
  @Win32Runtime.write_u32_le(
    arr,
    OFF_URL_COMPONENTS_dwUrlPathLength,
    0xFFFFFFFFU,
  )
  @Win32Runtime.write_u32_le(
    arr,
    OFF_URL_COMPONENTS_dwExtraInfoLength,
    0xFFFFFFFFU,
  )
  let uc = Bytes::from_array(arr)
  @Win32Runtime.check_win32_bool(
    win_http_crack_url(@Win32Runtime.bytes_ptr(wide), 0U, 0U, uc),
  )
  let scheme = @Win32Runtime.read_i32_le(uc, OFF_URL_COMPONENTS_nScheme)
  let host = read_component(
    uc,
    OFF_URL_COMPONENTS_lpszHostName,
    OFF_URL_COMPONENTS_dwHostNameLength,
  )
  let path = read_component(
    uc,
    OFF_URL_COMPONENTS_lpszUrlPath,
    OFF_URL_COMPONENTS_dwUrlPathLength,
  )
  let extra = read_component(
    uc,
    OFF_URL_COMPONENTS_lpszExtraInfo,
    OFF_URL_COMPONENTS_dwExtraInfoLength,
  )
  {
    secure: scheme == INTERNET_SCHEME_HTTPS_RAW,
    host,
    port: @Win32Runtime.read_u16_le(uc, OFF_URL_COMPONENTS_nPort),
    path: if path == "" {
      "/" + extra
    } else {
      path + extra
    },
  }
}

///|
#cfg(not(platform="windows"))
pub fn crack_url(url : String) -> UrlParts raise @Win32Runtime.Win32Failure {
  ignore(url)
  let _ = INTERNET_SCHEME_HTTPS_RAW
  let _ = SIZEOF_URL_COMPONENTS
  unsupported_platform()
}

///|
#cfg(platform="windows")
fn query_status_code(req : UInt64) -> Int32 raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(4, b'\x00')
  defer @Win32Runtime.keep_alive(out)
  let len_arr = FixedArray::make(4, b'\x00')
  @Win32Runtime.write_u32_le(len_arr, 0, 4U)
  let len = Bytes::from_array(len_arr)
  let index = Bytes::make(4, b'\x00')
  @Win32Runtime.check_win32_bool(
    win_http_query_headers(
      req,
      WINHTTP_QUERY_STATUS_CODE | WINHTTP_QUERY_FLAG_NUMBER,
      @Win32Runtime.null_ptr(),
      @Win32Runtime.bytes_ptr(out),
      len,
      index,
    ),
  )
  @Win32Runtime.read_i32_le(out, 0)
}

///|
#cfg(platform="windows")
fn query_raw_headers(req : UInt64) -> String raise @Win32Runtime.Win32Failure {
  let len_arr = FixedArray::make(4, b'\x00')
  let len = Bytes::from_array(len_arr)
  let index = Bytes::make(4, b'\x00')
  // Size probe: fails with ERROR_INSUFFICIENT_BUFFER and reports bytes needed.
  let ok = win_http_query_headers(
    req,
    WINHTTP_QUERY_RAW_HEADERS_CRLF,
    @Win32Runtime.null_ptr(),
    @Win32Runtime.null_ptr(),
    len,
    index,
  )
  if ok != 0 {
    return ""
  }
  let err = @Win32Runtime.get_last_error()
  if err != ERROR_INSUFFICIENT_BUFFER_RAW {
    @Win32Runtime.raise_win32_error(err)
  }
  let need = @Win32Runtime.read_i32_le(len, 0)
  let buf = Bytes::make(need + 2, b'\x00')
  defer @Win32Runtime.keep_alive(buf)
  let len2_arr = FixedArray::make(4, b'\x00')
  @Win32Runtime.write_i32_le(len2_arr, 0, need + 2)
  let len2 = Bytes::from_array(len2_arr)
  let index2 = Bytes::make(4, b'\x00')
  @Win32Runtime.check_win32_bool(
    win_http_query_headers(
      req,
      WINHTTP_QUERY_RAW_HEADERS_CRLF,
      @Win32Runtime.null_ptr(),
      @Win32Runtime.bytes_ptr(buf),
      len2,
      index2,
    ),
  )
  // On success the length excludes the terminating NUL.
  let got = @Win32Runtime.read_i32_le(len2, 0)
  @Win32Runtime.from_wide_slice(buf, got / 2)
}

///|
#cfg(platform="windows")
fn read_body(req : UInt64) -> Bytes raise @Win32Runtime.Win32Failure {
  let acc : Array[Byte] = []
  let avail = Bytes::make(4, b'\x00')
  let nread = Bytes::make(4, b'\x00')
  while true {
    @Win32Runtime.check_win32_bool(win_http_query_data_available(req, avail))
    let n = @Win32Runtime.read_i32_le(avail, 0)
    if n <= 0 {
      break
    }
    let buf = FixedArray::make(n, b'\x00')
    @Win32Runtime.check_win32_bool(
      win_http_read_data(
        req,
        @Win32Runtime.fixed_bytes_ptr(buf),
        n.reinterpret_as_uint(),
        nread,
      ),
    )
    let got = @Win32Runtime.read_i32_le(nread, 0)
    if got <= 0 {
      break
    }
    for i in 0..<got {
      acc.push(buf[i])
    }
  }
  Bytes::makei(acc.length(), fn(i) { acc[i] })
}

///|
#cfg(platform="windows")
fn send_on_request(
  req : InternetHandle,
  headers : ArrayView[(String, String)],
  body : Bytes,
) -> HttpResponse raise @Win32Runtime.Win32Failure {
  let r = req.raw()
  if headers.length() > 0 {
    let block = format_header_block(headers)
    @Win32Runtime.with_wide_cstr(block, fn(p) raise @Win32Runtime.Win32Failure {
      @Win32Runtime.check_win32_bool(
        win_http_add_request_headers(
          r,
          p,
          0xFFFFFFFFU,
          WINHTTP_ADDREQ_FLAG_ADD | WINHTTP_ADDREQ_FLAG_REPLACE,
        ),
      )
    })
  }
  let n = body.length().reinterpret_as_uint()
  let body_ptr = if body.length() == 0 {
    @Win32Runtime.null_ptr()
  } else {
    @Win32Runtime.bytes_ptr(body)
  }
  let sent = win_http_send_request(
    r,
    @Win32Runtime.null_ptr(),
    0U,
    body_ptr,
    n,
    n,
    0UL,
  )
  @Win32Runtime.keep_alive(body)
  @Win32Runtime.check_win32_bool(sent)
  @Win32Runtime.check_win32_bool(
    win_http_receive_response(r, @Win32Runtime.null_ptr()),
  )
  let status = query_status_code(r)
  let headers = parse_raw_headers(query_raw_headers(r))
  let body = read_body(r)
  { status, headers, body, }
}

///|
/// One synchronous HTTP(S) request over WinHTTP. Every `HINTERNET`
/// (session, connection, request) is closed before returning, also on error.
/// `timeout_ms` applies to resolve / connect / send / receive
/// (`WinHttpSetTimeouts`); an expired timeout raises
/// `Win32ErrorCode(ERROR_WINHTTP_TIMEOUT)` (12002). Loopback hosts bypass
/// any configured proxy. Non-2xx statuses are returned, not raised.
#cfg(platform="windows")
fn http_request_with_proxy(
  verb : String,
  url : String,
  headers : ArrayView[(String, String)],
  body : Bytes,
  timeout_ms : Int32,
  user_agent : String,
  proxy_access : UInt32,
) -> HttpResponse raise @Win32Runtime.Win32Failure {
  let parts = crack_url(url)
  let access = if is_loopback_host(parts.host) {
    WINHTTP_ACCESS_TYPE_NO_PROXY
  } else {
    proxy_access
  }
  let session_raw = @Win32Runtime.with_wide_cstr(user_agent, fn(agent) {
    win_http_open(
      agent,
      access,
      @Win32Runtime.null_ptr(),
      @Win32Runtime.null_ptr(),
      0U,
    )
  })
  with_internet(session_raw, fn(session) raise @Win32Runtime.Win32Failure {
    @Win32Runtime.check_win32_bool(
      win_http_set_timeouts(
        session.raw(),
        timeout_ms,
        timeout_ms,
        timeout_ms,
        timeout_ms,
      ),
    )
    let conn_raw = @Win32Runtime.with_wide_cstr(parts.host, fn(h) {
      win_http_connect(session.raw(), h, parts.port, 0U)
    })
    with_internet(conn_raw, fn(conn) raise @Win32Runtime.Win32Failure {
      let flags = if parts.secure { WINHTTP_FLAG_SECURE } else { 0U }
      // NULL-terminated, empty accept-types array (no Accept header).
      let accept_types = Bytes::make(8, b'\x00')
      let req_raw = @Win32Runtime.with_wide_cstr(verb, fn(m) {
        @Win32Runtime.with_wide_cstr(parts.path, fn(p) {
          win_http_open_request(
            conn.raw(),
            m,
            p,
            @Win32Runtime.null_ptr(),
            @Win32Runtime.null_ptr(),
            accept_types,
            flags,
          )
        })
      })
      with_internet(req_raw, fn(req) raise @Win32Runtime.Win32Failure {
        send_on_request(req, headers, body)
      })
    })
  })
}

///|
/// One synchronous HTTP(S) request over WinHTTP. Every `HINTERNET`
/// (session, connection, request) is closed before returning, also on error.
/// `timeout_ms` applies to resolve / connect / send / receive
/// (`WinHttpSetTimeouts`); an expired timeout raises
/// `Win32ErrorCode(ERROR_WINHTTP_TIMEOUT)` (12002). Loopback hosts bypass
/// any configured proxy. Non-2xx statuses are returned, not raised.
#cfg(platform="windows")
pub fn http_request(
  verb : String,
  url : String,
  headers~ : ArrayView[(String, String)] = [],
  body~ : Bytes = b"",
  timeout_ms~ : Int32 = 30000,
  user_agent~ : String = "mbt-win32/1.0",
) -> HttpResponse raise @Win32Runtime.Win32Failure {
  http_request_with_proxy(
    verb,
    url,
    headers,
    body,
    timeout_ms,
    user_agent,
    WINHTTP_ACCESS_TYPE_DEFAULT_PROXY,
  )
}

///|
#cfg(not(platform="windows"))
pub fn http_request(
  verb : String,
  url : String,
  headers~ : ArrayView[(String, String)] = [],
  body~ : Bytes = b"",
  timeout_ms~ : Int32 = 30000,
  user_agent~ : String = "mbt-win32/1.0",
) -> HttpResponse raise @Win32Runtime.Win32Failure {
  ignore(verb)
  ignore(url)
  ignore(headers)
  ignore(body)
  ignore(timeout_ms)
  ignore(user_agent)
  let _ = is_loopback_host
  let _ = ERROR_INSUFFICIENT_BUFFER_RAW
  unsupported_platform()
}

///|
/// Ergonomic synchronous OS-TLS HTTP(S) request over WinHTTP using
/// `WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY` (bypassing proxy on loopback) and
/// `WINHTTP_FLAG_SECURE` for `https://`. Returns `(status, headers, body)`.
#cfg(platform="windows")
pub fn http_request_bytes(
  url : String,
  method_~ : String = "GET",
  headers~ : ArrayView[(String, String)] = [],
  body~ : Bytes? = None,
) -> (Int32, Array[(String, String)], Bytes) raise @Win32Runtime.Win32Failure {
  let payload = match body {
    Some(b) => b
    None => b""
  }
  let resp = http_request_with_proxy(
    method_,
    url,
    headers,
    payload,
    30000,
    "mbt-win32/1.0",
    WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY,
  )
  (resp.status, resp.headers, resp.body)
}

///|
#cfg(not(platform="windows"))
pub fn http_request_bytes(
  url : String,
  method_~ : String = "GET",
  headers~ : ArrayView[(String, String)] = [],
  body~ : Bytes? = None,
) -> (Int32, Array[(String, String)], Bytes) raise @Win32Runtime.Win32Failure {
  ignore(url)
  ignore(method_)
  ignore(headers)
  ignore(body)
  let _ = WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY
  raise @Win32Runtime.requires_windows("Winhttp.http_request_bytes", 17763)
}

// ---------------------------------------------------------------------------
// Wave 13: Streaming HTTP / SSE (`HttpStream`) & WinHttpWebSocket
// ---------------------------------------------------------------------------

///|
fn header_lookup(headers : Array[(String, String)], name : String) -> String? {
  let want = ascii_lower(name)
  for pair in headers {
    if ascii_lower(pair.0) == want {
      return Some(pair.1)
    }
  }
  None
}

///|
fn ascii_trim(s : String) -> String {
  s.trim(char_set=" \t\r\n").to_owned()
}

///|
fn string_to_utf8_bytes(s : String) -> Bytes {
  let cstr = @Win32Runtime.to_cstr(s)
  let n = if cstr.length() > 0 { cstr.length() - 1 } else { 0 }
  Bytes::makei(n, fn(i) { cstr[i] })
}

///|
fn truncate_utf8_bytes(s : String, max_bytes : Int32) -> Bytes {
  if max_bytes <= 0 {
    return b""
  }
  let out : Array[Byte] = []
  for ch in s {
    let cp = ch.to_int()
    if cp < 0x80 {
      if out.length() + 1 > max_bytes {
        break
      }
      out.push(cp.to_byte())
    } else if cp < 0x800 {
      if out.length() + 2 > max_bytes {
        break
      }
      out.push((0xC0 | (cp >> 6)).to_byte())
      out.push((0x80 | (cp & 0x3F)).to_byte())
    } else if cp < 0x10000 {
      if out.length() + 3 > max_bytes {
        break
      }
      out.push((0xE0 | (cp >> 12)).to_byte())
      out.push((0x80 | ((cp >> 6) & 0x3F)).to_byte())
      out.push((0x80 | (cp & 0x3F)).to_byte())
    } else {
      if out.length() + 4 > max_bytes {
        break
      }
      out.push((0xF0 | (cp >> 18)).to_byte())
      out.push((0x80 | ((cp >> 12) & 0x3F)).to_byte())
      out.push((0x80 | ((cp >> 6) & 0x3F)).to_byte())
      out.push((0x80 | (cp & 0x3F)).to_byte())
    }
  }
  Bytes::from_array(out)
}

///|
fn normalize_ws_close_code(code : Int32) -> UInt16 {
  if code == 1005 {
    1000U.to_uint16()
  } else if code < 0 || code > 65535 {
    1000U.to_uint16()
  } else {
    code.reinterpret_as_uint().to_uint16()
  }
}

///|
fn rewrite_ws_url(url : String) -> String raise @Win32Runtime.Win32Failure {
  let lower = ascii_lower(url)
  if lower.has_prefix("ws://") {
    "http://" + url[5:].to_owned()
  } else if lower.has_prefix("wss://") {
    "https://" + url[6:].to_owned()
  } else {
    @Win32Runtime.raise_win32_error(ERROR_WINHTTP_UNRECOGNIZED_SCHEME)
  }
}

///|
fn normalize_ws_protocols(protocols : ArrayView[String]) -> Array[String] {
  let out : Array[String] = []
  for p in protocols {
    let t = ascii_trim(p)
    if !t.is_empty() {
      out.push(t)
    }
  }
  out
}

///|
fn prepare_ws_headers(
  protocols : ArrayView[String],
  headers : ArrayView[(String, String)],
) -> (Array[(String, String)], Array[String]) {
  let req_protos = normalize_ws_protocols(protocols)
  let out_headers : Array[(String, String)] = []
  let header_protos : Array[String] = []
  for pair in headers {
    if ascii_lower(pair.0) == "sec-websocket-protocol" {
      if req_protos.is_empty() {
        for part in pair.1.split(",") {
          let t = ascii_trim(part.to_owned())
          if !t.is_empty() {
            header_protos.push(t)
          }
        }
        out_headers.push(pair)
      }
    } else {
      out_headers.push(pair)
    }
  }
  let expected = if !req_protos.is_empty() {
    out_headers.push(("Sec-WebSocket-Protocol", req_protos.join(", ")))
    req_protos
  } else {
    header_protos
  }
  (out_headers, expected)
}

///|
fn validate_negotiated_protocol(
  expected : Array[String],
  actual : String?,
) -> String? raise @Win32Runtime.Win32Failure {
  let trimmed = match actual {
    Some(s) => {
      let t = ascii_trim(s)
      if t.is_empty() {
        None
      } else {
        Some(t)
      }
    }
    None => None
  }
  if expected.is_empty() {
    return trimmed
  }
  match trimmed {
    Some(proto) => {
      for e in expected {
        if e == proto {
          return Some(proto)
        }
      }
      @Win32Runtime.raise_win32_error(ERROR_WINHTTP_INVALID_SERVER_RESPONSE)
    }
    None =>
      @Win32Runtime.raise_win32_error(ERROR_WINHTTP_INVALID_SERVER_RESPONSE)
  }
}

///|
#cfg(platform="windows")
fn set_request_disable_cookies(
  req : UInt64,
) -> Unit raise @Win32Runtime.Win32Failure {
  let val = FixedArray::make(4, b'\x00')
  @Win32Runtime.write_u32_le(val, 0, WINHTTP_DISABLE_COOKIES)
  let buf = Bytes::from_array(val)
  defer @Win32Runtime.keep_alive(buf)
  @Win32Runtime.check_win32_bool(
    win_http_set_option(
      req,
      WINHTTP_OPTION_DISABLE_FEATURE,
      @Win32Runtime.bytes_ptr(buf),
      4U,
    ),
  )
}

///|
#cfg(platform="windows")
fn send_request_headers_and_body(
  req : UInt64,
  headers : ArrayView[(String, String)],
  body : Bytes,
) -> Unit raise @Win32Runtime.Win32Failure {
  if headers.length() > 0 {
    let block = format_header_block(headers)
    @Win32Runtime.with_wide_cstr(block, fn(p) raise @Win32Runtime.Win32Failure {
      @Win32Runtime.check_win32_bool(
        win_http_add_request_headers(
          req,
          p,
          0xFFFFFFFFU,
          WINHTTP_ADDREQ_FLAG_ADD | WINHTTP_ADDREQ_FLAG_REPLACE,
        ),
      )
    })
  }
  let n = body.length().reinterpret_as_uint()
  let body_ptr = if body.length() == 0 {
    @Win32Runtime.null_ptr()
  } else {
    @Win32Runtime.bytes_ptr(body)
  }
  let sent = win_http_send_request(
    req,
    @Win32Runtime.null_ptr(),
    0U,
    body_ptr,
    n,
    n,
    0UL,
  )
  @Win32Runtime.keep_alive(body)
  @Win32Runtime.check_win32_bool(sent)
  @Win32Runtime.check_win32_bool(
    win_http_receive_response(req, @Win32Runtime.null_ptr()),
  )
}

///|
/// Streaming HTTP(S) response handle (suitable for SSE `text/event-stream` and
/// large chunked downloads). Call `read_chunk()` in a loop until empty `Bytes`,
/// then call `close()` (idempotent).
pub struct HttpStream {
  priv session : InternetHandle
  priv conn : InternetHandle
  priv req : InternetHandle
  priv status : Int32
  priv resp_headers : Array[(String, String)]
  priv eof : Ref[Bool]
  priv closed : Ref[Bool]
}

///|
/// Open a streaming HTTP(S) request over WinHTTP.
/// Timeouts are in milliseconds (`0` = infinite; default `receive_timeout_ms`
/// is `86400000` = 24 hours for long-lived SSE streams).
#cfg(platform="windows")
pub fn open_http_stream(
  url : String,
  method_~ : String = "GET",
  headers~ : ArrayView[(String, String)] = [],
  body~ : Bytes? = None,
  resolve_timeout_ms~ : Int32 = 30000,
  connect_timeout_ms~ : Int32 = 30000,
  send_timeout_ms~ : Int32 = 30000,
  receive_timeout_ms~ : Int32 = 86400000,
  user_agent~ : String = "mbt-win32/1.0",
) -> HttpStream raise @Win32Runtime.Win32Failure {
  let parts = crack_url(url)
  let access = if is_loopback_host(parts.host) {
    WINHTTP_ACCESS_TYPE_NO_PROXY
  } else {
    WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY
  }
  let session_raw = @Win32Runtime.with_wide_cstr(user_agent, fn(agent) {
    win_http_open(
      agent,
      access,
      @Win32Runtime.null_ptr(),
      @Win32Runtime.null_ptr(),
      0U,
    )
  })
  let session = InternetHandle::from_raw_checked(session_raw)
  errdefer (session.close() catch { _ => () })
  @Win32Runtime.check_win32_bool(
    win_http_set_timeouts(
      session.raw(),
      resolve_timeout_ms,
      connect_timeout_ms,
      send_timeout_ms,
      receive_timeout_ms,
    ),
  )
  let conn_raw = @Win32Runtime.with_wide_cstr(parts.host, fn(h) {
    win_http_connect(session.raw(), h, parts.port, 0U)
  })
  let conn = InternetHandle::from_raw_checked(conn_raw)
  errdefer (conn.close() catch { _ => () })
  let flags = if parts.secure { WINHTTP_FLAG_SECURE } else { 0U }
  let accept_types = Bytes::make(8, b'\x00')
  let req_raw = @Win32Runtime.with_wide_cstr(method_, fn(m) {
    @Win32Runtime.with_wide_cstr(parts.path, fn(p) {
      win_http_open_request(
        conn.raw(),
        m,
        p,
        @Win32Runtime.null_ptr(),
        @Win32Runtime.null_ptr(),
        accept_types,
        flags,
      )
    })
  })
  let req = InternetHandle::from_raw_checked(req_raw)
  errdefer (req.close() catch { _ => () })
  set_request_disable_cookies(req.raw())
  let payload = match body {
    Some(b) => b
    None => b""
  }
  send_request_headers_and_body(req.raw(), headers, payload)
  let status = query_status_code(req.raw())
  let resp_headers = parse_raw_headers(query_raw_headers(req.raw()))
  {
    session,
    conn,
    req,
    status,
    resp_headers,
    eof: { val: false, },
    closed: { val: false, },
  }
}

///|
#cfg(not(platform="windows"))
pub fn open_http_stream(
  url : String,
  method_~ : String = "GET",
  headers~ : ArrayView[(String, String)] = [],
  body~ : Bytes? = None,
  resolve_timeout_ms~ : Int32 = 30000,
  connect_timeout_ms~ : Int32 = 30000,
  send_timeout_ms~ : Int32 = 30000,
  receive_timeout_ms~ : Int32 = 86400000,
  user_agent~ : String = "mbt-win32/1.0",
) -> HttpStream raise @Win32Runtime.Win32Failure {
  ignore(url)
  ignore(method_)
  ignore(headers)
  ignore(body)
  ignore(resolve_timeout_ms)
  ignore(connect_timeout_ms)
  ignore(send_timeout_ms)
  ignore(receive_timeout_ms)
  ignore(user_agent)
  if false {
    let h = InternetHandle::from_raw_checked(0UL)
    return {
      session: h,
      conn: h,
      req: h,
      status: 0,
      resp_headers: [],
      eof: { val: false, },
      closed: { val: false, },
    }
  }
  raise @Win32Runtime.requires_windows("Winhttp.open_http_stream", 17763)
}

///|
/// HTTP status code (e.g. `200`).
pub fn HttpStream::status_code(self : HttpStream) -> Int32 {
  self.status
}

///|
/// Value of the `Content-Type` response header, if present.
pub fn HttpStream::content_type(self : HttpStream) -> String? {
  header_lookup(self.resp_headers, "content-type")
}

///|
/// Response headers as `(name, value)` pairs.
pub fn HttpStream::headers(self : HttpStream) -> Array[(String, String)] {
  self.resp_headers.copy()
}

///|
/// Case-insensitive lookup of a response header.
pub fn HttpStream::header(self : HttpStream, name : String) -> String? {
  header_lookup(self.resp_headers, name)
}

///|
/// Whether the stream is still open (`close()` has not been called).
pub fn HttpStream::is_open(self : HttpStream) -> Bool {
  !self.closed.val && self.req.is_open()
}

///|
/// Read the next chunk of response body bytes (up to `max_bytes`).
/// Returns empty `Bytes` (`b""`) at EOF.
#cfg(platform="windows")
pub fn HttpStream::read_chunk(
  self : HttpStream,
  max_bytes~ : Int32 = 65536,
) -> Bytes raise @Win32Runtime.Win32Failure {
  if max_bytes <= 0 {
    @Win32Runtime.raise_win32_error(87U) // ERROR_INVALID_PARAMETER
  }
  if self.closed.val || !self.req.is_open() {
    @Win32Runtime.raise_win32_error(6U) // ERROR_INVALID_HANDLE
  }
  if self.eof.val {
    return b""
  }
  let r = self.req.raw()
  let avail_buf = Bytes::make(4, b'\x00')
  @Win32Runtime.check_win32_bool(win_http_query_data_available(r, avail_buf))
  let avail = @Win32Runtime.read_i32_le(avail_buf, 0)
  if avail <= 0 {
    self.eof.val = true
    return b""
  }
  let to_read = if avail < max_bytes { avail } else { max_bytes }
  let buf = FixedArray::make(to_read, b'\x00')
  defer @Win32Runtime.keep_alive_fixed(buf)
  let nread = Bytes::make(4, b'\x00')
  @Win32Runtime.check_win32_bool(
    win_http_read_data(
      r,
      @Win32Runtime.fixed_bytes_ptr(buf),
      to_read.reinterpret_as_uint(),
      nread,
    ),
  )
  let got = @Win32Runtime.read_i32_le(nread, 0)
  if got <= 0 {
    self.eof.val = true
    return b""
  }
  Bytes::makei(got, fn(i) { buf[i] })
}

///|
#cfg(not(platform="windows"))
pub fn HttpStream::read_chunk(
  self : HttpStream,
  max_bytes~ : Int32 = 65536,
) -> Bytes raise @Win32Runtime.Win32Failure {
  ignore(self)
  ignore(max_bytes)
  raise @Win32Runtime.requires_windows("Winhttp.HttpStream::read_chunk", 17763)
}

///|
/// Close the underlying WinHTTP handles (`req`, `conn`, `session`). Idempotent.
#cfg(platform="windows")
pub fn HttpStream::close(
  self : HttpStream,
) -> Unit raise @Win32Runtime.Win32Failure {
  if self.closed.val {
    return
  }
  self.closed.val = true
  self.eof.val = true
  let mut first_err : @Win32Runtime.Win32Failure? = None
  self.req.close() catch {
    e => if first_err is None { first_err = Some(e) }
  }
  self.conn.close() catch {
    e => if first_err is None { first_err = Some(e) }
  }
  self.session.close() catch {
    e => if first_err is None { first_err = Some(e) }
  }
  match first_err {
    Some(e) => raise e
    None => ()
  }
}

///|
#cfg(not(platform="windows"))
pub fn HttpStream::close(
  self : HttpStream,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore((self.session, self.conn, self.req, self.eof, self.closed))
  raise @Win32Runtime.requires_windows("Winhttp.HttpStream::close", 17763)
}

///|
/// Decoded WebSocket message returned by `WinHttpWebSocket::receive()`.
#derive(Eq)
pub(all) enum WsMessage {
  Text(String)
  Binary(Bytes)
}

///|
pub extend WsMessage with Eq::{equal, not_equal}

///|
/// WinHTTP WebSocket connection (`WinHttpWebSocketCompleteUpgrade` +
/// `WinHttpWebSocketSend` / `WinHttpWebSocketReceive` / `WinHttpWebSocketClose`).
pub struct WinHttpWebSocket {
  priv session : InternetHandle
  priv conn : InternetHandle
  priv ws : InternetHandle
  priv negotiated_protocol : String?
  priv peer_closed : Ref[Bool]
  priv peer_close_code : Ref[Int32?]
  priv closed : Ref[Bool]
}

///|
/// Connect to a `ws://` or `wss://` endpoint over WinHTTP, optionally
/// negotiating one of `protocols` (`Sec-WebSocket-Protocol`).
#cfg(platform="windows")
pub fn connect_websocket(
  url : String,
  protocols~ : ArrayView[String] = [],
  headers~ : ArrayView[(String, String)] = [],
  timeout_ms~ : Int32 = 30000,
  user_agent~ : String = "mbt-win32/1.0",
) -> WinHttpWebSocket raise @Win32Runtime.Win32Failure {
  let http_url = rewrite_ws_url(url)
  let parts = crack_url(http_url)
  let (req_headers, expected_protocols) = prepare_ws_headers(protocols, headers)
  let access = if is_loopback_host(parts.host) {
    WINHTTP_ACCESS_TYPE_NO_PROXY
  } else {
    WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY
  }
  let session_raw = @Win32Runtime.with_wide_cstr(user_agent, fn(agent) {
    win_http_open(
      agent,
      access,
      @Win32Runtime.null_ptr(),
      @Win32Runtime.null_ptr(),
      0U,
    )
  })
  let session = InternetHandle::from_raw_checked(session_raw)
  errdefer (session.close() catch { _ => () })
  @Win32Runtime.check_win32_bool(
    win_http_set_timeouts(
      session.raw(),
      timeout_ms,
      timeout_ms,
      timeout_ms,
      timeout_ms,
    ),
  )
  let conn_raw = @Win32Runtime.with_wide_cstr(parts.host, fn(h) {
    win_http_connect(session.raw(), h, parts.port, 0U)
  })
  let conn = InternetHandle::from_raw_checked(conn_raw)
  errdefer (conn.close() catch { _ => () })
  let flags = if parts.secure { WINHTTP_FLAG_SECURE } else { 0U }
  let accept_types = Bytes::make(8, b'\x00')
  let req_raw = @Win32Runtime.with_wide_cstr("GET", fn(m) {
    @Win32Runtime.with_wide_cstr(parts.path, fn(p) {
      win_http_open_request(
        conn.raw(),
        m,
        p,
        @Win32Runtime.null_ptr(),
        @Win32Runtime.null_ptr(),
        accept_types,
        flags,
      )
    })
  })
  let req = InternetHandle::from_raw_checked(req_raw)
  errdefer (req.close() catch { _ => () })
  set_request_disable_cookies(req.raw())
  @Win32Runtime.check_win32_bool(
    win_http_set_option(
      req.raw(),
      WINHTTP_OPTION_UPGRADE_TO_WEB_SOCKET,
      @Win32Runtime.null_ptr(),
      0U,
    ),
  )
  send_request_headers_and_body(req.raw(), req_headers, b"")
  let status = query_status_code(req.raw())
  if status != 101 {
    @Win32Runtime.raise_win32_error(ERROR_WINHTTP_INVALID_SERVER_RESPONSE)
  }
  let resp_headers = parse_raw_headers(query_raw_headers(req.raw()))
  let negotiated_protocol = validate_negotiated_protocol(
    expected_protocols,
    header_lookup(resp_headers, "sec-websocket-protocol"),
  )
  let ws_raw = win_http_web_socket_complete_upgrade(req.raw(), 0UL)
  let ws = InternetHandle::from_raw_checked(ws_raw)
  req.close() catch {
    _ => ()
  }
  {
    session,
    conn,
    ws,
    negotiated_protocol,
    peer_closed: { val: false, },
    peer_close_code: { val: None, },
    closed: { val: false, },
  }
}

///|
#cfg(not(platform="windows"))
pub fn connect_websocket(
  url : String,
  protocols~ : ArrayView[String] = [],
  headers~ : ArrayView[(String, String)] = [],
  timeout_ms~ : Int32 = 30000,
  user_agent~ : String = "mbt-win32/1.0",
) -> WinHttpWebSocket raise @Win32Runtime.Win32Failure {
  ignore(url)
  ignore(protocols)
  ignore(headers)
  ignore(timeout_ms)
  ignore(user_agent)
  let _ = string_to_utf8_bytes
  let _ = truncate_utf8_bytes
  let _ = normalize_ws_close_code
  let _ = rewrite_ws_url
  let _ = prepare_ws_headers
  let _ = validate_negotiated_protocol
  if false {
    let h = InternetHandle::from_raw_checked(0UL)
    return {
      session: h,
      conn: h,
      ws: h,
      negotiated_protocol: None,
      peer_closed: { val: false, },
      peer_close_code: { val: None, },
      closed: { val: false, },
    }
  }
  raise @Win32Runtime.requires_windows("Winhttp.connect_websocket", 17763)
}

///|
/// Negotiated `Sec-WebSocket-Protocol` subprotocol, if any.
pub fn WinHttpWebSocket::protocol(self : WinHttpWebSocket) -> String? {
  self.negotiated_protocol
}

///|
/// Close status code received from the peer (`None` if not yet closed by peer).
pub fn WinHttpWebSocket::close_status(self : WinHttpWebSocket) -> Int32? {
  self.peer_close_code.val
}

///|
/// Whether the WebSocket handle is still open (`close()` has not been called).
pub fn WinHttpWebSocket::is_open(self : WinHttpWebSocket) -> Bool {
  !self.closed.val && self.ws.is_open()
}

///|
/// Send a UTF-8 text message (`WINHTTP_WEB_SOCKET_UTF8_MESSAGE_BUFFER_TYPE`).
#cfg(platform="windows")
pub fn WinHttpWebSocket::send_text(
  self : WinHttpWebSocket,
  text : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  if self.closed.val || !self.ws.is_open() {
    @Win32Runtime.raise_win32_error(6U) // ERROR_INVALID_HANDLE
  }
  let payload = string_to_utf8_bytes(text)
  defer @Win32Runtime.keep_alive(payload)
  let ptr = if payload.length() == 0 {
    @Win32Runtime.null_ptr()
  } else {
    @Win32Runtime.bytes_ptr(payload)
  }
  let err = win_http_web_socket_send(
    self.ws.raw(),
    WINHTTP_WEB_SOCKET_UTF8_MESSAGE_BUFFER_TYPE,
    ptr,
    payload.length().reinterpret_as_uint(),
  )
  @Win32Runtime.check_win32_error(err)
}

///|
#cfg(not(platform="windows"))
pub fn WinHttpWebSocket::send_text(
  self : WinHttpWebSocket,
  text : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(self)
  ignore(text)
  raise @Win32Runtime.requires_windows(
    "Winhttp.WinHttpWebSocket::send_text", 17763,
  )
}

///|
/// Send a binary message (`WINHTTP_WEB_SOCKET_BINARY_MESSAGE_BUFFER_TYPE`).
#cfg(platform="windows")
pub fn WinHttpWebSocket::send_bytes(
  self : WinHttpWebSocket,
  data : Bytes,
) -> Unit raise @Win32Runtime.Win32Failure {
  if self.closed.val || !self.ws.is_open() {
    @Win32Runtime.raise_win32_error(6U) // ERROR_INVALID_HANDLE
  }
  defer @Win32Runtime.keep_alive(data)
  let ptr = if data.length() == 0 {
    @Win32Runtime.null_ptr()
  } else {
    @Win32Runtime.bytes_ptr(data)
  }
  let err = win_http_web_socket_send(
    self.ws.raw(),
    WINHTTP_WEB_SOCKET_BINARY_MESSAGE_BUFFER_TYPE,
    ptr,
    data.length().reinterpret_as_uint(),
  )
  @Win32Runtime.check_win32_error(err)
}

///|
#cfg(not(platform="windows"))
pub fn WinHttpWebSocket::send_bytes(
  self : WinHttpWebSocket,
  data : Bytes,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(self)
  ignore(data)
  raise @Win32Runtime.requires_windows(
    "Winhttp.WinHttpWebSocket::send_bytes", 17763,
  )
}

///|
/// Receive the next complete WebSocket message (reassembling fragments).
/// Returns `None` when the server closes the WebSocket connection.
#cfg(platform="windows")
pub fn WinHttpWebSocket::receive(
  self : WinHttpWebSocket,
) -> WsMessage? raise @Win32Runtime.Win32Failure {
  if self.peer_closed.val {
    return None
  }
  if self.closed.val || !self.ws.is_open() {
    @Win32Runtime.raise_win32_error(6U) // ERROR_INVALID_HANDLE
  }
  let acc : Array[Byte] = []
  let chunk = FixedArray::make(65536, b'\x00')
  defer @Win32Runtime.keep_alive_fixed(chunk)
  let nread = Bytes::make(4, b'\x00')
  let buf_type = Bytes::make(4, b'\x00')
  while true {
    let err = win_http_web_socket_receive(
      self.ws.raw(),
      @Win32Runtime.fixed_bytes_ptr(chunk),
      65536U,
      nread,
      buf_type,
    )
    @Win32Runtime.check_win32_error(err)
    let got = @Win32Runtime.read_i32_le(nread, 0)
    let btype = @Win32Runtime.read_i32_le(buf_type, 0)
    if btype == WINHTTP_WEB_SOCKET_CLOSE_BUFFER_TYPE {
      let status_buf = FixedArray::make(2, b'\x00')
      let consumed = Bytes::make(4, b'\x00')
      let qerr = win_http_web_socket_query_close_status(
        self.ws.raw(),
        @Win32Runtime.fixed_bytes_ptr(status_buf),
        @Win32Runtime.null_ptr(),
        0U,
        consumed,
      )
      @Win32Runtime.keep_alive_fixed(status_buf)
      if qerr == 0U {
        self.peer_close_code.val = Some(
          @Win32Runtime.read_u16_le_fixed(status_buf, 0).to_int(),
        )
      }
      self.peer_closed.val = true
      return None
    }
    for i in 0..<got {
      acc.push(chunk[i])
    }
    if btype == WINHTTP_WEB_SOCKET_BINARY_MESSAGE_BUFFER_TYPE {
      return Some(Binary(Bytes::from_array(acc)))
    }
    if btype == WINHTTP_WEB_SOCKET_UTF8_MESSAGE_BUFFER_TYPE {
      let bytes = Bytes::from_array(acc)
      return Some(Text(@Win32Runtime.from_cstr_slice(bytes, bytes.length())))
    }
    if btype != WINHTTP_WEB_SOCKET_BINARY_FRAGMENT_BUFFER_TYPE &&
      btype != WINHTTP_WEB_SOCKET_UTF8_FRAGMENT_BUFFER_TYPE {
      @Win32Runtime.raise_win32_error(ERROR_WINHTTP_INVALID_SERVER_RESPONSE)
    }
  }
  None
}

///|
#cfg(not(platform="windows"))
pub fn WinHttpWebSocket::receive(
  self : WinHttpWebSocket,
) -> WsMessage? raise @Win32Runtime.Win32Failure {
  ignore(self)
  raise @Win32Runtime.requires_windows(
    "Winhttp.WinHttpWebSocket::receive", 17763,
  )
}

///|
/// Send a WebSocket close frame (`code = 1005` is mapped to `1000`, and
/// `reason` is UTF-8 truncated to `<= 123` bytes) and close all underlying
/// handles. Idempotent.
#cfg(platform="windows")
pub fn WinHttpWebSocket::close(
  self : WinHttpWebSocket,
  code~ : Int32 = 1000,
  reason~ : String = "",
) -> Unit raise @Win32Runtime.Win32Failure {
  if self.closed.val {
    return
  }
  self.closed.val = true
  let close_code = normalize_ws_close_code(code)
  let max_len = WINHTTP_WEB_SOCKET_MAX_CLOSE_REASON_LENGTH.reinterpret_as_int()
  let reason_bytes = truncate_utf8_bytes(reason, max_len)
  let reason_ptr = if reason_bytes.length() == 0 {
    @Win32Runtime.null_ptr()
  } else {
    @Win32Runtime.bytes_ptr(reason_bytes)
  }
  let close_err = if self.ws.is_open() {
    win_http_web_socket_close(
      self.ws.raw(),
      close_code,
      reason_ptr,
      reason_bytes.length().reinterpret_as_uint(),
    )
  } else {
    0U
  }
  @Win32Runtime.keep_alive(reason_bytes)
  let mut first_err : @Win32Runtime.Win32Failure? = if close_err != 0U &&
    !self.peer_closed.val {
    Some(@Win32Runtime.Win32ErrorCode(close_err))
  } else {
    None
  }
  self.ws.close() catch {
    e => if first_err is None { first_err = Some(e) }
  }
  self.conn.close() catch {
    e => if first_err is None { first_err = Some(e) }
  }
  self.session.close() catch {
    e => if first_err is None { first_err = Some(e) }
  }
  match first_err {
    Some(e) => raise e
    None => ()
  }
}

///|
#cfg(not(platform="windows"))
pub fn WinHttpWebSocket::close(
  self : WinHttpWebSocket,
  code~ : Int32 = 1000,
  reason~ : String = "",
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore((self.session, self.conn, self.ws, self.peer_closed, self.closed))
  ignore(code)
  ignore(reason)
  raise @Win32Runtime.requires_windows("Winhttp.WinHttpWebSocket::close", 17763)
}

///|
/// Half-close the WebSocket send channel (`WinHttpWebSocketShutdown`), leaving
/// the receive channel open. Maps `1005 -> 1000` and truncates UTF-8 `reason`
/// to `<= 123` bytes.
#cfg(platform="windows")
pub fn WinHttpWebSocket::shutdown(
  self : WinHttpWebSocket,
  code~ : Int32 = 1000,
  reason~ : String = "",
) -> Unit raise @Win32Runtime.Win32Failure {
  if self.closed.val || !self.ws.is_open() {
    @Win32Runtime.raise_win32_error(6U) // ERROR_INVALID_HANDLE
  }
  let close_code = normalize_ws_close_code(code)
  let max_len = WINHTTP_WEB_SOCKET_MAX_CLOSE_REASON_LENGTH.reinterpret_as_int()
  let reason_bytes = truncate_utf8_bytes(reason, max_len)
  defer @Win32Runtime.keep_alive(reason_bytes)
  let reason_ptr = if reason_bytes.length() == 0 {
    @Win32Runtime.null_ptr()
  } else {
    @Win32Runtime.bytes_ptr(reason_bytes)
  }
  let err = win_http_web_socket_shutdown(
    self.ws.raw(),
    close_code,
    reason_ptr,
    reason_bytes.length().reinterpret_as_uint(),
  )
  @Win32Runtime.check_win32_error(err)
}

///|
#cfg(not(platform="windows"))
pub fn WinHttpWebSocket::shutdown(
  self : WinHttpWebSocket,
  code~ : Int32 = 1000,
  reason~ : String = "",
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(self)
  ignore(code)
  ignore(reason)
  raise @Win32Runtime.requires_windows(
    "Winhttp.WinHttpWebSocket::shutdown", 17763,
  )
}
