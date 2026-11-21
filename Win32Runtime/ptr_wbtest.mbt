///|
/// Host-agnostic checks for pointer / HRESULT helpers (no Win32 link needed).

///|
test "null_ptr_is_zero" {
  assert_eq(null_ptr(), 0UL)
}

///|
test "bytes_ptr_cstr_ptr_wide_same_address" {
  let narrow = b"kernel32.dll\x00"
  let p_bytes = bytes_ptr(narrow)
  let p_cstr = cstr_ptr(narrow)
  assert_eq(p_bytes, p_cstr)
  // Non-empty live Bytes must not yield the NULL ABI sentinel.
  assert_eq(p_bytes != 0UL, true)

  // UTF-16LE "hi\0" — same address family as bytes_ptr.
  let wide = b"\x68\x00\x69\x00\x00\x00"
  assert_eq(wide.length(), 6)
  let p_wide = wide_cstr_ptr(wide)
  assert_eq(p_wide, bytes_ptr(wide))
  assert_eq(p_wide != 0UL, true)
}

///|
test "hresult_ok_and_succeeded" {
  // S_OK / S_FALSE
  assert_eq(hresult_ok(0), true)
  assert_eq(hresult_ok(1), true)
  assert_eq(succeeded(0), true)
  assert_eq(succeeded(1), true)
  // E_FAIL = 0x80004005 as Int32
  let e_fail : Int32 = -2147467259
  assert_eq(hresult_ok(e_fail), false)
  assert_eq(succeeded(e_fail), false)
  // Any negative HRESULT fails.
  assert_eq(hresult_ok(-1), false)
}

///|
test "read_u32_le_roundtrip_bytes" {
  let b = b"\x78\x56\x34\x12\x00\x00\x00\x00"
  assert_eq(read_u32_le(b, 0), 0x12345678U)
}
