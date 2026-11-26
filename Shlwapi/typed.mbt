///|
/// Typed helpers over Shlwapi sys bindings.
#cfg(platform="windows")
pub fn file_exists_a(psz_path : Bytes) -> Bool {
  defer @Win32Runtime.keep_alive(psz_path)
  @Win32Runtime.bool_from_win32(
    path_file_exists_a(@Win32Runtime.cstr_ptr(psz_path)),
  )
}

///|
#cfg(not(platform="windows"))
pub fn file_exists_a(psz_path : Bytes) -> Bool {
  ignore(psz_path)
  false
}

///|
#cfg(platform="windows")
pub fn file_exists_w(psz_path : Bytes) -> Bool {
  defer @Win32Runtime.keep_alive(psz_path)
  @Win32Runtime.bool_from_win32(
    path_file_exists_w(@Win32Runtime.wide_cstr_ptr(psz_path)),
  )
}

///|
#cfg(not(platform="windows"))
pub fn file_exists_w(psz_path : Bytes) -> Bool {
  ignore(psz_path)
  false
}

///|
#cfg(platform="windows")
pub fn get_drive_number_a(psz_path : Bytes) -> Int32 {
  defer @Win32Runtime.keep_alive(psz_path)
  path_get_drive_number_a(@Win32Runtime.cstr_ptr(psz_path))
}

///|
#cfg(not(platform="windows"))
pub fn get_drive_number_a(psz_path : Bytes) -> Int32 {
  ignore(psz_path)
  -1
}

///|
#cfg(platform="windows")
pub fn get_drive_number_w(psz_path : Bytes) -> Int32 {
  defer @Win32Runtime.keep_alive(psz_path)
  path_get_drive_number_w(@Win32Runtime.wide_cstr_ptr(psz_path))
}

///|
#cfg(not(platform="windows"))
pub fn get_drive_number_w(psz_path : Bytes) -> Int32 {
  ignore(psz_path)
  -1
}

///|
#cfg(platform="windows")
pub fn is_relative_a(psz_path : Bytes) -> Bool {
  defer @Win32Runtime.keep_alive(psz_path)
  @Win32Runtime.bool_from_win32(
    path_is_relative_a(@Win32Runtime.cstr_ptr(psz_path)),
  )
}

///|
#cfg(not(platform="windows"))
pub fn is_relative_a(psz_path : Bytes) -> Bool {
  ignore(psz_path)
  false
}

///|
#cfg(platform="windows")
pub fn is_relative_w(psz_path : Bytes) -> Bool {
  defer @Win32Runtime.keep_alive(psz_path)
  @Win32Runtime.bool_from_win32(
    path_is_relative_w(@Win32Runtime.wide_cstr_ptr(psz_path)),
  )
}

///|
#cfg(not(platform="windows"))
pub fn is_relative_w(psz_path : Bytes) -> Bool {
  ignore(psz_path)
  false
}

///|
#cfg(platform="windows")
pub fn is_root_a(psz_path : Bytes) -> Bool {
  defer @Win32Runtime.keep_alive(psz_path)
  @Win32Runtime.bool_from_win32(
    path_is_root_a(@Win32Runtime.cstr_ptr(psz_path)),
  )
}

///|
#cfg(not(platform="windows"))
pub fn is_root_a(psz_path : Bytes) -> Bool {
  ignore(psz_path)
  false
}

///|
#cfg(platform="windows")
pub fn is_root_w(psz_path : Bytes) -> Bool {
  defer @Win32Runtime.keep_alive(psz_path)
  @Win32Runtime.bool_from_win32(
    path_is_root_w(@Win32Runtime.wide_cstr_ptr(psz_path)),
  )
}

///|
#cfg(not(platform="windows"))
pub fn is_root_w(psz_path : Bytes) -> Bool {
  ignore(psz_path)
  false
}

///|
#cfg(platform="windows")
pub fn is_unca(psz_path : Bytes) -> Bool {
  defer @Win32Runtime.keep_alive(psz_path)
  @Win32Runtime.bool_from_win32(path_is_unca(@Win32Runtime.cstr_ptr(psz_path)))
}

///|
#cfg(not(platform="windows"))
pub fn is_unca(psz_path : Bytes) -> Bool {
  ignore(psz_path)
  false
}

///|
#cfg(platform="windows")
pub fn is_uncw(psz_path : Bytes) -> Bool {
  defer @Win32Runtime.keep_alive(psz_path)
  @Win32Runtime.bool_from_win32(
    path_is_uncw(@Win32Runtime.wide_cstr_ptr(psz_path)),
  )
}

///|
#cfg(not(platform="windows"))
pub fn is_uncw(psz_path : Bytes) -> Bool {
  ignore(psz_path)
  false
}

///|
#cfg(platform="windows")
pub fn is_urla(psz_path : Bytes) -> Bool {
  defer @Win32Runtime.keep_alive(psz_path)
  @Win32Runtime.bool_from_win32(path_is_urla(@Win32Runtime.cstr_ptr(psz_path)))
}

///|
#cfg(not(platform="windows"))
pub fn is_urla(psz_path : Bytes) -> Bool {
  ignore(psz_path)
  false
}

///|
#cfg(platform="windows")
pub fn is_urlw(psz_path : Bytes) -> Bool {
  defer @Win32Runtime.keep_alive(psz_path)
  @Win32Runtime.bool_from_win32(
    path_is_urlw(@Win32Runtime.wide_cstr_ptr(psz_path)),
  )
}

///|
#cfg(not(platform="windows"))
pub fn is_urlw(psz_path : Bytes) -> Bool {
  ignore(psz_path)
  false
}

///|
/// Deepen additions
#cfg(platform="windows")
pub fn canonicalize_a(psz_buf : Bytes, psz_path : Bytes) -> Bool {
  defer @Win32Runtime.keep_alive(psz_buf)
  defer @Win32Runtime.keep_alive(psz_path)
  @Win32Runtime.bool_from_win32(
    path_canonicalize_a(
      @Win32Runtime.cstr_ptr(psz_buf),
      @Win32Runtime.cstr_ptr(psz_path),
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn canonicalize_a(psz_buf : Bytes, psz_path : Bytes) -> Bool {
  ignore(psz_buf)
  ignore(psz_path)
  false
}

///|
#cfg(platform="windows")
pub fn canonicalize_w(psz_buf : Bytes, psz_path : Bytes) -> Bool {
  defer @Win32Runtime.keep_alive(psz_buf)
  defer @Win32Runtime.keep_alive(psz_path)
  @Win32Runtime.bool_from_win32(
    path_canonicalize_w(
      @Win32Runtime.wide_cstr_ptr(psz_buf),
      @Win32Runtime.wide_cstr_ptr(psz_path),
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn canonicalize_w(psz_buf : Bytes, psz_path : Bytes) -> Bool {
  ignore(psz_buf)
  ignore(psz_path)
  false
}

///|
#cfg(platform="windows")
pub fn combine_a(psz_dest : Bytes, psz_dir : Bytes, psz_file : Bytes) -> UInt64 {
  defer @Win32Runtime.keep_alive(psz_dest)
  defer @Win32Runtime.keep_alive(psz_dir)
  defer @Win32Runtime.keep_alive(psz_file)
  path_combine_a(
    @Win32Runtime.cstr_ptr(psz_dest),
    @Win32Runtime.cstr_ptr(psz_dir),
    @Win32Runtime.cstr_ptr(psz_file),
  )
}

///|
#cfg(not(platform="windows"))
pub fn combine_a(psz_dest : Bytes, psz_dir : Bytes, psz_file : Bytes) -> UInt64 {
  ignore(psz_dest)
  ignore(psz_dir)
  ignore(psz_file)
  0UL
}

///|
#cfg(platform="windows")
pub fn combine_w(psz_dest : Bytes, psz_dir : Bytes, psz_file : Bytes) -> UInt64 {
  defer @Win32Runtime.keep_alive(psz_dest)
  defer @Win32Runtime.keep_alive(psz_dir)
  defer @Win32Runtime.keep_alive(psz_file)
  path_combine_w(
    @Win32Runtime.wide_cstr_ptr(psz_dest),
    @Win32Runtime.wide_cstr_ptr(psz_dir),
    @Win32Runtime.wide_cstr_ptr(psz_file),
  )
}

///|
#cfg(not(platform="windows"))
pub fn combine_w(psz_dest : Bytes, psz_dir : Bytes, psz_file : Bytes) -> UInt64 {
  ignore(psz_dest)
  ignore(psz_dir)
  ignore(psz_file)
  0UL
}

///|
#cfg(platform="windows")
pub fn append_a(psz_path : Bytes, psz_more : Bytes) -> Bool {
  defer @Win32Runtime.keep_alive(psz_path)
  defer @Win32Runtime.keep_alive(psz_more)
  @Win32Runtime.bool_from_win32(
    path_append_a(
      @Win32Runtime.cstr_ptr(psz_path),
      @Win32Runtime.cstr_ptr(psz_more),
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn append_a(psz_path : Bytes, psz_more : Bytes) -> Bool {
  ignore(psz_path)
  ignore(psz_more)
  false
}

///|
#cfg(platform="windows")
pub fn append_w(psz_path : Bytes, psz_more : Bytes) -> Bool {
  defer @Win32Runtime.keep_alive(psz_path)
  defer @Win32Runtime.keep_alive(psz_more)
  @Win32Runtime.bool_from_win32(
    path_append_w(
      @Win32Runtime.wide_cstr_ptr(psz_path),
      @Win32Runtime.wide_cstr_ptr(psz_more),
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn append_w(psz_path : Bytes, psz_more : Bytes) -> Bool {
  ignore(psz_path)
  ignore(psz_more)
  false
}

///|
#cfg(platform="windows")
pub fn remove_file_spec_a(psz_path : Bytes) -> Bool {
  defer @Win32Runtime.keep_alive(psz_path)
  @Win32Runtime.bool_from_win32(
    path_remove_file_spec_a(@Win32Runtime.cstr_ptr(psz_path)),
  )
}

///|
#cfg(not(platform="windows"))
pub fn remove_file_spec_a(psz_path : Bytes) -> Bool {
  ignore(psz_path)
  false
}

///|
#cfg(platform="windows")
pub fn remove_file_spec_w(psz_path : Bytes) -> Bool {
  defer @Win32Runtime.keep_alive(psz_path)
  @Win32Runtime.bool_from_win32(
    path_remove_file_spec_w(@Win32Runtime.wide_cstr_ptr(psz_path)),
  )
}

///|
#cfg(not(platform="windows"))
pub fn remove_file_spec_w(psz_path : Bytes) -> Bool {
  ignore(psz_path)
  false
}

///|
#cfg(platform="windows")
pub fn is_directory_a(psz_path : Bytes) -> Bool {
  defer @Win32Runtime.keep_alive(psz_path)
  @Win32Runtime.bool_from_win32(
    path_is_directory_a(@Win32Runtime.cstr_ptr(psz_path)),
  )
}

///|
#cfg(not(platform="windows"))
pub fn is_directory_a(psz_path : Bytes) -> Bool {
  ignore(psz_path)
  false
}

///|
#cfg(platform="windows")
pub fn is_directory_w(psz_path : Bytes) -> Bool {
  defer @Win32Runtime.keep_alive(psz_path)
  @Win32Runtime.bool_from_win32(
    path_is_directory_w(@Win32Runtime.wide_cstr_ptr(psz_path)),
  )
}

///|
#cfg(not(platform="windows"))
pub fn is_directory_w(psz_path : Bytes) -> Bool {
  ignore(psz_path)
  false
}

///| String helpers

///|
/// `PathCombineW(dir, file)` → combined `String` (`MAX_PATH` result buffer).
/// Raises `ERROR_INVALID_PARAMETER` (87) when the API returns NULL (e.g. result too long).
#cfg(platform="windows")
pub fn path_combine(
  dir : String,
  file : String,
) -> String raise @Win32Runtime.Win32Failure {
  let dest = Bytes::make(260 * 2, b'\x00')
  defer @Win32Runtime.keep_alive(dest)
  let r = @Win32Runtime.with_wide_cstr(dir, fn(d) {
    @Win32Runtime.with_wide_cstr(file, fn(f) {
      path_combine_w(@Win32Runtime.bytes_ptr(dest), d, f)
    })
  })
  if r == 0UL {
    @Win32Runtime.raise_win32_error(87U)
  }
  @Win32Runtime.from_wide_cstr(dest)
}

///|
#cfg(not(platform="windows"))
pub fn path_combine(
  dir : String,
  file : String,
) -> String raise @Win32Runtime.Win32Failure {
  ignore(dir)
  ignore(file)
  @Win32Runtime.raise_win32_error(50U)
}

///|
/// `PathFileExistsW(path)` for a MoonBit `String`.
#cfg(platform="windows")
pub fn path_exists(path : String) -> Bool {
  @Win32Runtime.bool_from_win32(
    @Win32Runtime.with_wide_cstr(path, fn(p) { path_file_exists_w(p) }),
  )
}

///|
#cfg(not(platform="windows"))
pub fn path_exists(path : String) -> Bool {
  ignore(path)
  false
}
