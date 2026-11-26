///|
#cfg(not(platform="windows"))
test "Fileapi flush_checked and close_find_checked host smoke" {
  flush_checked(0UL)
  close_find_checked(0UL)
}

///|
test "Fileapi decode_win32_find_entry decodes attributes, 64-bit size, and UTF-16LE name" {
  let buf = FixedArray::make(SIZEOF_WIN32_FIND_DATAW, b'\x00')
  @Win32Runtime.write_u32_le(
    buf,
    OFF_WIN32_FIND_DATAW_dwFileAttributes,
    FILE_ATTRIBUTE_DIRECTORY | 0x20U,
  )
  @Win32Runtime.write_u32_le(buf, OFF_WIN32_FIND_DATAW_nFileSizeHigh, 2U)
  @Win32Runtime.write_u32_le(
    buf,
    OFF_WIN32_FIND_DATAW_nFileSizeLow,
    0x12345678U,
  )
  let name_w = @Win32Runtime.to_wide_cstr("subdir")
  for i in 0..<name_w.length() {
    buf[OFF_WIN32_FIND_DATAW_cFileName + i] = name_w[i]
  }
  let entry = decode_win32_find_entry(Bytes::from_array(buf))
  assert_eq(entry.name, "subdir")
  assert_true(entry.is_dir)
  assert_eq(entry.attributes, FILE_ATTRIBUTE_DIRECTORY | 0x20U)
  assert_eq(entry.size, (2UL << 32) | 0x12345678UL)
  assert_eq(
    entry.to_string(),
    "DirEntry(name=subdir, is_dir=true, size=8895354488)",
  )
}

///|
#cfg(not(platform="windows"))
fn run_stage3_fileapi_platform_tests() -> Unit raise {
  let err_dir = try {
    ignore(read_dir("."))
    false
  } catch {
    @Win32Runtime.Win32ErrorCode(code) => code == 50U
    _ => false
  }
  assert_true(err_dir)
  let err_w = try {
    ignore(write_file_bytes_view("nonexistent.tmp", b"abc"[1:2]))
    false
  } catch {
    _ => true
  }
  assert_true(err_w)
}

///|
#cfg(platform="windows")
fn run_stage3_fileapi_platform_tests() -> Unit raise {
  let dir = "C:\\Windows\\Temp\\mbt_win32_stage3_fileapi"
  let _ = create_directory(dir) catch { _ => () }
  let file_path = dir + "\\sample.bin"
  let payload = b"XXhello-viewYY"
  write_file_bytes_view(file_path, payload[2:12])
  assert_eq(read_file_bytes(file_path), b"hello-view")
  let entries = read_dir(dir)
  assert_true(
    entries
    .iter()
    .any(fn(e) { e.name == "sample.bin" && !e.is_dir && e.size == 10UL }),
  )
  delete_file(file_path)
  remove_directory(dir)
}

///|
test "Fileapi write_file_bytes_view and read_dir" {
  run_stage3_fileapi_platform_tests()
}
