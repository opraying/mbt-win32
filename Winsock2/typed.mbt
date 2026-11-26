///|
/// Typed helpers over Winsock2 sys bindings (`ws2_32.lib`).
/// Note: Sys externs already claim `wsa_startup` / `wsa_cleanup`, so Typed
/// wrappers use `wsa_init` / `wsa_deinit` (plus `startup` / `cleanup`) to keep
/// zero Sys/Typed name collisions on Windows.

///|
/// Sentinel returned by `socket` / `accept` on failure (x64 `INVALID_SOCKET`).
pub const INVALID_SOCKET : UInt64 = 0xFFFF_FFFF_FFFF_FFFFUL

///|
fn[T] raise_wsa_error(code : UInt32) -> T raise @Win32Runtime.Win32Failure {
  @Win32Runtime.set_last_error(code)
  @Win32Runtime.check_win32_bool(0)
  abort("unreachable")
}

///|
/// Encode a 16-byte IPv4 `SOCKADDR_IN` for `127.0.0.1` given `port_be`
/// already in network byte order (big-endian `UInt16`, e.g. from `htons`).
fn encode_loopback_sockaddr_in(port_be : UInt16) -> Bytes {
  let arr = FixedArray::make(SIZEOF_SOCKADDR, b'\x00')
  @Win32Runtime.write_u16_le(arr, 0, AF_INET.reinterpret_as_int().to_uint16())
  @Win32Runtime.write_u16_le(arr, 2, port_be)
  // 127.0.0.1 in network byte order
  arr[4] = b'\x7f'
  arr[5] = b'\x00'
  arr[6] = b'\x00'
  arr[7] = b'\x01'
  Bytes::from_array(arr)
}

///|
/// Low-level `WSAStartup` wrapper returning `Result[Unit, Int32]`.
#cfg(platform="windows")
pub fn startup(version_requested : UInt16) -> Result[Unit, Int32] {
  let data = Bytes::make(SIZEOF_WSADATA, b'\x00')
  let rc = wsa_startup(version_requested, data)
  if rc == 0 {
    Ok(())
  } else {
    Err(rc)
  }
}

///|
#cfg(not(platform="windows"))
pub fn startup(version_requested : UInt16) -> Result[Unit, Int32] {
  ignore(version_requested)
  Ok(())
}

///|
/// Low-level `WSACleanup` wrapper returning `Result[Unit, Int32]`.
#cfg(platform="windows")
pub fn cleanup() -> Result[Unit, Int32] {
  let rc = wsa_cleanup()
  if rc == 0 {
    Ok(())
  } else {
    Err(rc)
  }
}

///|
#cfg(not(platform="windows"))
pub fn cleanup() -> Result[Unit, Int32] {
  Ok(())
}

///|
/// Initialize Winsock 2.2 (`MAKEWORD(2, 2) = 0x0202`).
#cfg(platform="windows")
pub fn wsa_init() -> Unit raise @Win32Runtime.Win32Failure {
  let data = Bytes::make(SIZEOF_WSADATA, b'\x00')
  let rc = wsa_startup((0x0202).to_uint16(), data)
  if rc != 0 {
    raise_wsa_error(rc.reinterpret_as_uint())
  }
}

///|
#cfg(not(platform="windows"))
pub fn wsa_init() -> Unit raise @Win32Runtime.Win32Failure {
  raise_wsa_error(50U)
}

///|
/// Shut down Winsock (`WSACleanup`).
#cfg(platform="windows")
pub fn wsa_deinit() -> Unit raise @Win32Runtime.Win32Failure {
  let rc = wsa_cleanup()
  if rc != 0 {
    raise_wsa_error(wsa_get_last_error().reinterpret_as_uint())
  }
}

///|
#cfg(not(platform="windows"))
pub fn wsa_deinit() -> Unit raise @Win32Runtime.Win32Failure {
  raise_wsa_error(50U)
}

///|
/// Create an IPv4 TCP stream socket (`AF_INET`, `SOCK_STREAM`, `IPPROTO_TCP`).
#cfg(platform="windows")
pub fn tcp_socket() -> UInt64 raise @Win32Runtime.Win32Failure {
  let s = socket(AF_INET.reinterpret_as_int(), SOCK_STREAM, IPPROTO_TCP)
  if s == INVALID_SOCKET {
    raise_wsa_error(wsa_get_last_error().reinterpret_as_uint())
  }
  s
}

///|
#cfg(not(platform="windows"))
pub fn tcp_socket() -> UInt64 raise @Win32Runtime.Win32Failure {
  raise_wsa_error(50U)
}

///|
/// Close a Winsock socket (`closesocket`).
#cfg(platform="windows")
pub fn close_socket(s : UInt64) -> Unit raise @Win32Runtime.Win32Failure {
  let rc = closesocket(s)
  if rc == SOCKET_ERROR {
    raise_wsa_error(wsa_get_last_error().reinterpret_as_uint())
  }
}

///|
#cfg(not(platform="windows"))
pub fn close_socket(s : UInt64) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(s)
  raise_wsa_error(50U)
}

///|
/// Bind a socket to `127.0.0.1:<port>` (pass `0` for an ephemeral port).
#cfg(platform="windows")
pub fn bind_loopback(
  s : UInt64,
  port : UInt16,
) -> Unit raise @Win32Runtime.Win32Failure {
  let addr = encode_loopback_sockaddr_in(htons(port))
  let rc = bind(s, addr, SIZEOF_SOCKADDR)
  if rc == SOCKET_ERROR {
    raise_wsa_error(wsa_get_last_error().reinterpret_as_uint())
  }
}

///|
#cfg(not(platform="windows"))
pub fn bind_loopback(
  s : UInt64,
  port : UInt16,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(s)
  let _ = encode_loopback_sockaddr_in(port)
  raise_wsa_error(50U)
}

///|
/// Mark a bound socket as listening (`listen`).
#cfg(platform="windows")
pub fn listen_socket(
  s : UInt64,
  backlog : Int32,
) -> Unit raise @Win32Runtime.Win32Failure {
  let rc = listen(s, backlog)
  if rc == SOCKET_ERROR {
    raise_wsa_error(wsa_get_last_error().reinterpret_as_uint())
  }
}

///|
#cfg(not(platform="windows"))
pub fn listen_socket(
  s : UInt64,
  backlog : Int32,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(s)
  ignore(backlog)
  raise_wsa_error(50U)
}

///|
/// Accept an incoming connection on a listening socket (`accept`).
#cfg(platform="windows")
pub fn accept_socket(s : UInt64) -> UInt64 raise @Win32Runtime.Win32Failure {
  let addr = Bytes::make(SIZEOF_SOCKADDR, b'\x00')
  defer @Win32Runtime.keep_alive(addr)
  let len_arr = FixedArray::make(4, b'\x00')
  @Win32Runtime.write_i32_le(len_arr, 0, SIZEOF_SOCKADDR)
  let addrlen = Bytes::from_array(len_arr)
  defer @Win32Runtime.keep_alive(addrlen)
  let conn = accept(
    s,
    @Win32Runtime.bytes_ptr(addr),
    @Win32Runtime.bytes_ptr(addrlen),
  )
  if conn == INVALID_SOCKET {
    raise_wsa_error(wsa_get_last_error().reinterpret_as_uint())
  }
  conn
}

///|
#cfg(not(platform="windows"))
pub fn accept_socket(s : UInt64) -> UInt64 raise @Win32Runtime.Win32Failure {
  ignore(s)
  raise_wsa_error(50U)
}

///|
/// Connect a TCP socket to `127.0.0.1:<port>`.
#cfg(platform="windows")
pub fn connect_loopback(
  s : UInt64,
  port : UInt16,
) -> Unit raise @Win32Runtime.Win32Failure {
  let addr = encode_loopback_sockaddr_in(htons(port))
  let rc = connect(s, addr, SIZEOF_SOCKADDR)
  if rc == SOCKET_ERROR {
    raise_wsa_error(wsa_get_last_error().reinterpret_as_uint())
  }
}

///|
#cfg(not(platform="windows"))
pub fn connect_loopback(
  s : UInt64,
  port : UInt16,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(s)
  ignore(port)
  raise_wsa_error(50U)
}

///|
/// Query the bound local port of an IPv4 socket (`getsockname` + `ntohs`).
#cfg(platform="windows")
pub fn local_port(s : UInt64) -> UInt16 raise @Win32Runtime.Win32Failure {
  let name = Bytes::make(SIZEOF_SOCKADDR, b'\x00')
  let len_arr = FixedArray::make(4, b'\x00')
  @Win32Runtime.write_i32_le(len_arr, 0, SIZEOF_SOCKADDR)
  let namelen = Bytes::from_array(len_arr)
  let rc = getsockname(s, name, namelen)
  if rc == SOCKET_ERROR {
    raise_wsa_error(wsa_get_last_error().reinterpret_as_uint())
  }
  ntohs(@Win32Runtime.read_u16_le(name, 2))
}

///|
#cfg(not(platform="windows"))
pub fn local_port(s : UInt64) -> UInt16 raise @Win32Runtime.Win32Failure {
  ignore(s)
  raise_wsa_error(50U)
}

///|
/// Send bytes on a connected socket (`send`). Returns the number of bytes sent.
#cfg(platform="windows")
pub fn send_bytes(
  s : UInt64,
  data : Bytes,
) -> Int32 raise @Win32Runtime.Win32Failure {
  if data.length() == 0 {
    return 0
  }
  let n = send(s, @Win32Runtime.bytes_ptr(data), data.length(), 0)
  @Win32Runtime.keep_alive(data)
  if n == SOCKET_ERROR {
    raise_wsa_error(wsa_get_last_error().reinterpret_as_uint())
  }
  n
}

///|
#cfg(not(platform="windows"))
pub fn send_bytes(
  s : UInt64,
  data : Bytes,
) -> Int32 raise @Win32Runtime.Win32Failure {
  ignore(s)
  ignore(data)
  raise_wsa_error(50U)
}

///|
/// Receive up to `max_len` bytes from a connected socket (`recv`).
#cfg(platform="windows")
pub fn recv_bytes(
  s : UInt64,
  max_len : Int32,
) -> Bytes raise @Win32Runtime.Win32Failure {
  if max_len <= 0 {
    return b""
  }
  let buf = FixedArray::make(max_len, b'\x00')
  let n = recv(s, @Win32Runtime.fixed_bytes_ptr(buf), max_len, 0)
  if n == SOCKET_ERROR {
    raise_wsa_error(wsa_get_last_error().reinterpret_as_uint())
  }
  if n <= 0 {
    return b""
  }
  Bytes::makei(n, fn(i) { buf[i] })
}

///|
#cfg(not(platform="windows"))
pub fn recv_bytes(
  s : UInt64,
  max_len : Int32,
) -> Bytes raise @Win32Runtime.Win32Failure {
  ignore(s)
  ignore(max_len)
  raise_wsa_error(50U)
}

///|
/// Send all of `data` on a connected socket, looping over partial `send`s.
#cfg(platform="windows")
pub fn send_all(
  s : UInt64,
  data : Bytes,
) -> Unit raise @Win32Runtime.Win32Failure {
  let total = data.length()
  let base = @Win32Runtime.bytes_ptr(data)
  let mut off = 0
  while off < total {
    let n = send(s, @Win32Runtime.ptr_offset(base, off), total - off, 0)
    if n == SOCKET_ERROR {
      @Win32Runtime.keep_alive(data)
      raise_wsa_error(wsa_get_last_error().reinterpret_as_uint())
    }
    off += n
  }
  @Win32Runtime.keep_alive(data)
}

///|
#cfg(not(platform="windows"))
pub fn send_all(
  s : UInt64,
  data : Bytes,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(s)
  ignore(data)
  raise_wsa_error(50U)
}
