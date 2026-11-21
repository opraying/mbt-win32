///|
/// Offline, deterministic WinHTTP + Winsock2 networking smoke:
/// - Opens and closes a real WinHTTP session (`winhttp.lib`)
/// - Runs a Winsock2 IPv4 TCP loopback round-trip on an ephemeral port (`ws2_32.lib`)
/// - Cleans up all handles/sockets and Winsock state with 0 leaks.

///|
#cfg(platform="windows")
fn run_smoke() -> Unit {
  try {
    // 1. WinHTTP session open + close (proves winhttp.lib auto-link + runtime call)
    let session = @Winhttp.open_session("mbt-windows/1.0")
    @Winhttp.close_handle(session)

    // 2. Winsock2 TCP loopback round-trip on ephemeral port
    @Winsock2.wsa_init()
    let srv = @Winsock2.tcp_socket()
    @Winsock2.bind_loopback(srv, (0).to_uint16())
    @Winsock2.listen_socket(srv, 4)
    let port = @Winsock2.local_port(srv)
    if port.to_int() == 0 {
      abort("local_port returned 0")
    }

    let cli = @Winsock2.tcp_socket()
    @Winsock2.connect_loopback(cli, port)

    let payload = b"hello-win32-mbt"
    let sent = @Winsock2.send_bytes(cli, payload)
    if sent != payload.length() {
      abort("send_bytes sent \{sent}, expected \{payload.length()}")
    }

    let conn = @Winsock2.accept_socket(srv)
    let received = @Winsock2.recv_bytes(conn, 64)
    if received != payload {
      abort(
        "recv_bytes mismatch: got \{received.length()} bytes, expected \{payload.length()}",
      )
    }
    let echo = @Win32Runtime.from_cstr_slice(received, received.length())

    @Winsock2.close_socket(conn)
    @Winsock2.close_socket(cli)
    @Winsock2.close_socket(srv)
    @Winsock2.wsa_deinit()

    println("net_smoke ok: winhttp=ok tcp_port=\{port} echo=\{echo}")
  } catch {
    e => abort("net_smoke failed: \{e}")
  }
}

///|
#cfg(not(platform="windows"))
fn run_smoke() -> Unit {
  let _ = @Win32Runtime.null_ptr()
  let _ = @Winhttp.WIN32_PACKAGE
  let _ = @Winhttp.WINHTTP_ACCESS_TYPE_DEFAULT_PROXY
  let _ = @Winhttp.WINHTTP_FLAG_SECURE
  let _ = @Winhttp.WINHTTP_QUERY_STATUS_CODE
  let _ = @Winsock2.WIN32_PACKAGE
  let _ = @Winsock2.AF_INET
  let _ = @Winsock2.SOCK_STREAM
  let _ = @Winsock2.IPPROTO_TCP
  println(
    "net_smoke: run on Windows (MSVC + vcvars64) for WinHTTP + Winsock2 loopback",
  )
}

///|
fn main {
  run_smoke()
}
