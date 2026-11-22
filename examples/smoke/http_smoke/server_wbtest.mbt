///|
test "find_header_end" {
  let a : Array[Byte] = []
  for b in b"GET / HTTP/1.1\r\nA: b\r\n\r\nxyz" {
    a.push(b)
  }
  assert_eq(find_header_end(a), Some(a.length() - 3))
  assert_eq(find_header_end([b'a', b'\r', b'\n']), None)
}

///|
test "parse_request_head + content_length" {
  let head = "POST /echo HTTP/1.1\r\nHost: x\r\ncontent-length: 65536\r\n\r\n"
  guard parse_request_head(head) is Some((verb, path, headers)) else {
    fail("parse failed")
  }
  assert_eq(verb, "POST")
  assert_eq(path, "/echo")
  assert_eq(content_length(headers), Some(65536))
  assert_eq(content_length([]), Some(0))
  assert_eq(content_length([("Content-Length", "1x")]), None)
  assert_eq(parse_request_head("garbage\r\n\r\n"), None)
}

///|
test "format_response + route" {
  let r = format_response(404, "Not Found", [("A", "b")], b"hi")
  let s = @Win32Runtime.from_cstr_slice(r, r.length())
  assert_eq(
    s,
    "HTTP/1.1 404 Not Found\r\nA: b\r\nContent-Length: 2\r\nConnection: close\r\n\r\nhi",
  )
  guard route({ verb: "GET", path: "/hang", headers: [], body: b"" }) is Hang else {
    fail("hang route")
  }
  guard route({ verb: "GET", path: "/nope", headers: [], body: b"" })
    is Respond(404, _, _, _) else {
    fail("404 route")
  }
}
