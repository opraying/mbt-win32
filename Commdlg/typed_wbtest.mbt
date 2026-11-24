///|
test "Commdlg encode_ofn_filters produces double-NUL UTF-16LE buffer" {
  assert_true(encode_ofn_filters([]) is None)
  let buf = match encode_ofn_filters([("Text Files", "*.txt"), ("All", "*.*")]) {
    Some(b) => b
    None => fail("expected filter buffer")
  }
  // Ends with UTF-16LE double NUL (4 zero bytes).
  assert_true(buf.length() >= 4)
  let n = buf.length()
  assert_eq(buf[n - 4], b'\x00')
  assert_eq(buf[n - 3], b'\x00')
  assert_eq(buf[n - 2], b'\x00')
  assert_eq(buf[n - 1], b'\x00')
  let units = (n - 2) / 2
  let decoded = @Win32Runtime.from_wide_slice(buf, units)
  assert_eq(decoded, "Text Files\u{0}*.txt\u{0}All\u{0}*.*\u{0}")
}

///|
fn write_utf16le_into(dst : FixedArray[Byte], off : Int, s : String) -> Int {
  let w = @Win32Runtime.to_wide_cstr(s)
  for i in 0..<w.length() {
    dst[off + i] = w[i]
  }
  off + w.length()
}

///|
test "Commdlg parse_open_file_names handles empty, single, and multi-select" {
  let empty = FixedArray::make(16, b'\x00')
  assert_eq(parse_open_file_names(empty, false), [])
  assert_eq(parse_open_file_names(empty, true), [])

  let single = FixedArray::make(128, b'\x00')
  ignore(write_utf16le_into(single, 0, "C:\\work\\doc.txt"))
  assert_eq(parse_open_file_names(single, false), ["C:\\work\\doc.txt"])
  // Multi-select with a single entry puts the full file path in parts[0].
  assert_eq(parse_open_file_names(single, true), ["C:\\work\\doc.txt"])

  let multi = FixedArray::make(256, b'\x00')
  let mut p = write_utf16le_into(multi, 0, "C:\\work")
  p = write_utf16le_into(multi, p, "a.txt")
  ignore(write_utf16le_into(multi, p, "b.md"))
  assert_eq(
    parse_open_file_names(multi, true),
    ["C:\\work\\a.txt", "C:\\work\\b.md"],
  )

  let root = FixedArray::make(256, b'\x00')
  let mut q = write_utf16le_into(root, 0, "C:\\")
  q = write_utf16le_into(root, q, "boot.ini")
  ignore(write_utf16le_into(root, q, "notes.txt"))
  assert_eq(
    parse_open_file_names(root, true),
    ["C:\\boot.ini", "C:\\notes.txt"],
  )
}

///|
#cfg(not(platform="windows"))
fn check_commdlg_host_guard() -> Unit raise {
  let open_ok = try {
    ignore(open_file_dialog(title="Open"))
    false
  } catch {
    @Win32Runtime.RequiresWindows(_, _, _) => true
    _ => false
  }
  assert_true(open_ok)
  let save_ok = try {
    ignore(save_file_dialog(title="Save", default_name="out.txt"))
    false
  } catch {
    @Win32Runtime.RequiresWindows(_, _, _) => true
    _ => false
  }
  assert_true(save_ok)
}

///|
#cfg(platform="windows")
fn check_commdlg_host_guard() -> Unit {
  ()
}

///|
test "Commdlg dialog host guard" {
  check_commdlg_host_guard()
}
