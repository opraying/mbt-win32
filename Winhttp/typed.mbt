///|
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
  @Win32Runtime.with_wide_cstr(user_agent, fn(agent_ptr) raise @Win32Runtime.Win32Failure {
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
  @Win32Runtime.with_wide_cstr(host, fn(host_ptr) raise @Win32Runtime.Win32Failure {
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
const INTERNET_SCHEME_HTTPS_RAW : Int = 2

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
  errdefer {
    h.close() catch {
      _ => ()
    }
  }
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
  status : Int
  /// Response headers in wire order (status line excluded).
  headers : Array[(String, String)]
  body : Bytes
}

///|
fn ascii_lower(s : String) -> String {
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
        out.push(
          (line[:i].trim().to_owned(), line[i + 1:].trim().to_owned()),
        )
      None => out.push((line.trim().to_owned(), ""))
    }
  }
  out
}

///|
/// Join headers into a CRLF-terminated `Name: value\r\n...` block.
pub fn format_header_block(headers : Array[(String, String)]) -> String {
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
fn read_component(uc : Bytes, ptr_off : Int, len_off : Int) -> String {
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
  @Win32Runtime.write_u32_le(arr, OFF_URL_COMPONENTS_dwSchemeLength, 0xFFFFFFFFU)
  @Win32Runtime.write_u32_le(
    arr,
    OFF_URL_COMPONENTS_dwHostNameLength,
    0xFFFFFFFFU,
  )
  @Win32Runtime.write_u32_le(arr, OFF_URL_COMPONENTS_dwUrlPathLength, 0xFFFFFFFFU)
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
    uc, OFF_URL_COMPONENTS_lpszHostName, OFF_URL_COMPONENTS_dwHostNameLength,
  )
  let path = read_component(
    uc, OFF_URL_COMPONENTS_lpszUrlPath, OFF_URL_COMPONENTS_dwUrlPathLength,
  )
  let extra = read_component(
    uc, OFF_URL_COMPONENTS_lpszExtraInfo, OFF_URL_COMPONENTS_dwExtraInfoLength,
  )
  {
    secure: scheme == INTERNET_SCHEME_HTTPS_RAW,
    host,
    port: @Win32Runtime.read_u16_le(uc, OFF_URL_COMPONENTS_nPort),
    path: if path == "" { "/" + extra } else { path + extra },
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
fn query_status_code(req : UInt64) -> Int raise @Win32Runtime.Win32Failure {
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
      win_http_read_data(req, @Win32Runtime.fixed_bytes_ptr(buf), n.reinterpret_as_uint(), nread),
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
  headers : Array[(String, String)],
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
  { status, headers, body }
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
  headers : Array[(String, String)],
  body : Bytes,
  timeout_ms : Int,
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
  headers? : Array[(String, String)] = [],
  body? : Bytes = b"",
  timeout_ms? : Int = 30000,
  user_agent? : String = "mbt-win32/1.0",
) -> HttpResponse raise @Win32Runtime.Win32Failure {
  http_request_with_proxy(
    verb, url, headers, body, timeout_ms, user_agent, WINHTTP_ACCESS_TYPE_DEFAULT_PROXY,
  )
}

///|
#cfg(not(platform="windows"))
pub fn http_request(
  verb : String,
  url : String,
  headers? : Array[(String, String)] = [],
  body? : Bytes = b"",
  timeout_ms? : Int = 30000,
  user_agent? : String = "mbt-win32/1.0",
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
  method_? : String = "GET",
  headers? : Array[(String, String)] = [],
  body? : Bytes? = None,
) -> (Int, Array[(String, String)], Bytes) raise @Win32Runtime.Win32Failure {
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
  method_? : String = "GET",
  headers? : Array[(String, String)] = [],
  body? : Bytes? = None,
) -> (Int, Array[(String, String)], Bytes) raise @Win32Runtime.Win32Failure {
  ignore(url)
  ignore(method_)
  ignore(headers)
  ignore(body)
  let _ = WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY
  raise @Win32Runtime.requires_windows("Winhttp.http_request_bytes", 17763)
}