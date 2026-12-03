///|
test "wide_cstr roundtrip ascii, bmp, surrogate pairs" {
  let samples = [
    "", "hi", "C:\\Windows\\System32\\kernel32.dll", "中文测试", "🚀✨",
  ]
  for s in samples {
    let w = to_wide_cstr(s)
    // Must end with 0x0000 terminator
    assert_true(w.length() >= 2)
    assert_eq(w[w.length() - 2], b'\x00')
    assert_eq(w[w.length() - 1], b'\x00')
    assert_eq(from_wide_cstr(w), s)
  }
}

///|
test "to_wide_cstr exact UTF-16LE bytes for hi" {
  let w = to_wide_cstr("hi")
  assert_eq(w, b"\x68\x00\x69\x00\x00\x00")
}

///|
test "cstr roundtrip utf8" {
  let samples = ["", "kernel32.dll", "中文UTF8", "🔥"]
  for s in samples {
    let c = to_cstr(s)
    assert_true(c.length() >= 1)
    assert_eq(c[c.length() - 1], b'\x00')
    assert_eq(from_cstr(c), s)
  }
}

///|
test "with_wide_cstr and with_cstr read back via raw pointer" {
  let w_back = with_wide_cstr("hello_宽字符", addr => {
    assert_true(!ptr_is_null(addr))
    ptr_read_wide_cstr(addr)
  })
  assert_eq(w_back, "hello_宽字符")
  let c_back = with_cstr("hello_utf8", addr => {
    assert_true(!ptr_is_null(addr))
    ptr_read_cstr(addr)
  })
  assert_eq(c_back, "hello_utf8")
  assert_eq(ptr_read_wide_cstr(0UL), "")
  assert_eq(ptr_read_cstr(0UL), "")
}

///|
test "wide_buffer / from_wide_fixed / from_cstr_fixed decode caller buffers" {
  let buf = wide_buffer(8)
  assert_eq(buf.length(), 16)
  assert_eq(from_wide_fixed(buf), "")
  let w = to_wide_cstr("ab✓")
  for i in 0..<w.length() {
    buf[i] = w[i]
  }
  assert_eq(from_wide_fixed(buf), "ab✓")
  let n = FixedArray::make(8, b'\x00')
  n[0] = b'h'
  n[1] = b'i'
  assert_eq(from_cstr_fixed(n), "hi")
  assert_eq(fixed_bytes_ptr_opt(None), 0UL)
  assert_eq(fixed_bytes_ptr_opt(Some(n)) != 0UL, true)
  keep_alive_fixed_opt(Some(n))
}

///|
test "from_cstr_fixed zero-copy UTF-8 decoding edge cases" {
  // Empty and NUL-leading buffers
  assert_eq(from_cstr_fixed(FixedArray::make(0, b'\x00')), "")
  assert_eq(from_cstr_fixed(FixedArray::make(4, b'\x00')), "")
  // Stops at first NUL even if trailing bytes exist
  let utf8 = to_cstr("中文🚀!")
  let buf = FixedArray::make(utf8.length() + 4, b'X')
  for i in 0..<utf8.length() {
    buf[i] = utf8[i]
  }
  assert_eq(from_cstr_fixed(buf), "中文🚀!")
  // No NUL terminator: decodes full FixedArray length
  let exact = FixedArray::make(3, b'a')
  exact[1] = b'b'
  exact[2] = b'c'
  assert_eq(from_cstr_fixed(exact), "abc")
  // Invalid UTF-8 sequences replaced with U+FFFD
  let invalid = FixedArray::from_array([b'\xFF', b'\xC3', b'A', b'\x00'])
  assert_eq(from_cstr_fixed(invalid), "\u{FFFD}\u{FFFD}A")
}

///|
test "from_wide_bytes_view and from_wide_fixed_slice zero-copy decoding" {
  let wide = to_wide_cstr("xxHello✓🚀yy")
  // Skip "xx" (4 bytes) and trailing "yy\0" (6 bytes)
  let view = wide[4:wide.length() - 6]
  assert_eq(from_wide_bytes_view(view), "Hello✓🚀")
  // Odd trailing byte is ignored safely; empty / 1-byte view yields ""
  assert_eq(from_wide_bytes_view(wide[4:7]), "H")
  assert_eq(from_wide_bytes_view(wide[4:5]), "")
  assert_eq(from_wide_bytes_view(wide[4:4]), "")
  // from_wide_fixed_slice decodes exact code-unit prefix without Bytes copy
  let fixed = FixedArray::make(wide.length(), b'\x00')
  for i in 0..<wide.length() {
    fixed[i] = wide[i]
  }
  assert_eq(from_wide_fixed_slice(fixed, 7), "xxHello")
  assert_eq(from_wide_fixed_slice(fixed, 0), "")
}

///|
test "string_wide_ptr and with_wide_cstr are zero-copy NUL-terminated UTF-16LE" {
  let sb = StringBuilder()
  sb.write_string("dyn_")
  sb.write_string("中文🚀")
  let samples = [
    "",
    "abc",
    "C:\\Windows\\notepad.exe",
    "日本語✓",
    sb.to_string(),
  ]
  for s in samples {
    defer keep_alive_string(s)
    let p = string_wide_ptr(s)
    assert_true(!ptr_is_null(p))
    // Must be NUL-terminated at offset s.length() * 2 bytes
    assert_eq(ptr_read_u16(p + (s.length() * 2).to_uint64()), (0 : UInt16))
    assert_eq(ptr_read_wide_cstr(p), s)
    // with_wide_cstr must pass the exact same underlying UTF-16 address (0 copies)
    let got = with_wide_cstr(s, addr => {
      assert_eq(addr, p)
      ptr_read_wide_cstr(addr)
    })
    assert_eq(got, s)
  }
}
