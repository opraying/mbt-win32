///|
test "encode_loopback_sockaddr_in layout" {
  // 8080 = 0x1F90; in network byte order (big-endian) stored as little-endian u16 -> 0x901F
  let port_be = (0x901F).to_uint16()
  let addr = encode_loopback_sockaddr_in(port_be)
  assert_eq(addr.length(), SIZEOF_SOCKADDR)
  // sin_family = AF_INET (2) LE -> [0x02, 0x00]
  assert_eq(addr[0], b'\x02')
  assert_eq(addr[1], b'\x00')
  // sin_port = 0x1F90 BE -> [0x1f, 0x90]
  assert_eq(addr[2], b'\x1f')
  assert_eq(addr[3], b'\x90')
  // sin_addr = 127.0.0.1 -> [0x7f, 0x00, 0x00, 0x01]
  assert_eq(addr[4], b'\x7f')
  assert_eq(addr[5], b'\x00')
  assert_eq(addr[6], b'\x00')
  assert_eq(addr[7], b'\x01')
  // sin_zero = 8 zero bytes
  for i = 8; i < 16; i = i + 1 {
    assert_eq(addr[i], b'\x00')
  }
}
