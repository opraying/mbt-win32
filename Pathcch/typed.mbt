///|
/// Typed helpers over Pathcch sys bindings.
/// Mutating APIs take a UTF-16LE `Bytes` buffer (capacity = `length/2` chars)
/// plus NUL-terminated wide inputs; HRESULT → `result_from_hresult`.
#cfg(platform="windows")
fn wide_cch(path_buf : Bytes) -> UInt64 {
  (path_buf.length() / 2).reinterpret_as_uint().to_uint64()
}

///|
#cfg(platform="windows")
#deprecated("use `path_cch_is_root`")
pub fn is_root(path_w_z : Bytes) -> Bool {
  defer @Win32Runtime.keep_alive(path_w_z)
  @Win32Runtime.bool_from_win32(
    path_cch_is_root_sys(@Win32Runtime.wide_cstr_ptr(path_w_z)),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `path_cch_is_root`")
pub fn is_root(path_w_z : Bytes) -> Bool {
  ignore(path_w_z)
  false
}

///|
#cfg(platform="windows")
#deprecated("use `path_cch_append`")
pub fn append(path_buf : Bytes, more_w_z : Bytes) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(path_buf)
  defer @Win32Runtime.keep_alive(more_w_z)
  @Win32Runtime.result_from_hresult(
    path_cch_append_sys(
      @Win32Runtime.wide_cstr_ptr(path_buf),
      wide_cch(path_buf),
      @Win32Runtime.wide_cstr_ptr(more_w_z),
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `path_cch_append`")
pub fn append(path_buf : Bytes, more_w_z : Bytes) -> Result[Unit, Int32] {
  ignore(path_buf)
  ignore(more_w_z)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `path_cch_add_backslash`")
pub fn add_backslash(path_buf : Bytes) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(path_buf)
  @Win32Runtime.result_from_hresult(
    path_cch_add_backslash_sys(
      @Win32Runtime.wide_cstr_ptr(path_buf),
      wide_cch(path_buf),
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `path_cch_add_backslash`")
pub fn add_backslash(path_buf : Bytes) -> Result[Unit, Int32] {
  ignore(path_buf)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `path_cch_remove_backslash`")
pub fn remove_backslash(path_buf : Bytes) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(path_buf)
  @Win32Runtime.result_from_hresult(
    path_cch_remove_backslash_sys(
      @Win32Runtime.wide_cstr_ptr(path_buf),
      wide_cch(path_buf),
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `path_cch_remove_backslash`")
pub fn remove_backslash(path_buf : Bytes) -> Result[Unit, Int32] {
  ignore(path_buf)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `path_cch_canonicalize`")
pub fn canonicalize(
  path_out : Bytes,
  path_in_w_z : Bytes,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(path_out)
  defer @Win32Runtime.keep_alive(path_in_w_z)
  @Win32Runtime.result_from_hresult(
    path_cch_canonicalize_sys(
      @Win32Runtime.wide_cstr_ptr(path_out),
      wide_cch(path_out),
      @Win32Runtime.wide_cstr_ptr(path_in_w_z),
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `path_cch_canonicalize`")
pub fn canonicalize(
  path_out : Bytes,
  path_in_w_z : Bytes,
) -> Result[Unit, Int32] {
  ignore(path_out)
  ignore(path_in_w_z)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `path_cch_combine`")
pub fn combine(
  path_out : Bytes,
  path_in_w_z : Bytes,
  more_w_z : Bytes,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(path_out)
  defer @Win32Runtime.keep_alive(path_in_w_z)
  defer @Win32Runtime.keep_alive(more_w_z)
  @Win32Runtime.result_from_hresult(
    path_cch_combine_sys(
      @Win32Runtime.wide_cstr_ptr(path_out),
      wide_cch(path_out),
      @Win32Runtime.wide_cstr_ptr(path_in_w_z),
      @Win32Runtime.wide_cstr_ptr(more_w_z),
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `path_cch_combine`")
pub fn combine(
  path_out : Bytes,
  path_in_w_z : Bytes,
  more_w_z : Bytes,
) -> Result[Unit, Int32] {
  ignore(path_out)
  ignore(path_in_w_z)
  ignore(more_w_z)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `path_cch_add_extension`")
pub fn add_extension(path_buf : Bytes, ext_w_z : Bytes) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(path_buf)
  defer @Win32Runtime.keep_alive(ext_w_z)
  @Win32Runtime.result_from_hresult(
    path_cch_add_extension_sys(
      @Win32Runtime.wide_cstr_ptr(path_buf),
      wide_cch(path_buf),
      @Win32Runtime.wide_cstr_ptr(ext_w_z),
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `path_cch_add_extension`")
pub fn add_extension(path_buf : Bytes, ext_w_z : Bytes) -> Result[Unit, Int32] {
  ignore(path_buf)
  ignore(ext_w_z)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `path_cch_remove_extension`")
pub fn remove_extension(path_buf : Bytes) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(path_buf)
  @Win32Runtime.result_from_hresult(
    path_cch_remove_extension_sys(
      @Win32Runtime.wide_cstr_ptr(path_buf),
      wide_cch(path_buf),
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `path_cch_remove_extension`")
pub fn remove_extension(path_buf : Bytes) -> Result[Unit, Int32] {
  ignore(path_buf)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `path_cch_strip_prefix`")
pub fn strip_prefix(path_buf : Bytes) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(path_buf)
  @Win32Runtime.result_from_hresult(
    path_cch_strip_prefix_sys(
      @Win32Runtime.wide_cstr_ptr(path_buf),
      wide_cch(path_buf),
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `path_cch_strip_prefix`")
pub fn strip_prefix(path_buf : Bytes) -> Result[Unit, Int32] {
  ignore(path_buf)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `path_cch_strip_to_root`")
pub fn strip_to_root(path_buf : Bytes) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(path_buf)
  @Win32Runtime.result_from_hresult(
    path_cch_strip_to_root_sys(
      @Win32Runtime.wide_cstr_ptr(path_buf),
      wide_cch(path_buf),
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `path_cch_strip_to_root`")
pub fn strip_to_root(path_buf : Bytes) -> Result[Unit, Int32] {
  ignore(path_buf)
  Ok(())
}

///|
/// Deepen additions
#cfg(platform="windows")
#deprecated("use `path_cch_append_ex`")
pub fn append_ex(
  path_buf : Bytes,
  more_w_z : Bytes,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(path_buf)
  defer @Win32Runtime.keep_alive(more_w_z)
  @Win32Runtime.result_from_hresult(
    path_cch_append_ex_sys(
      @Win32Runtime.wide_cstr_ptr(path_buf),
      wide_cch(path_buf),
      @Win32Runtime.wide_cstr_ptr(more_w_z),
      dw_flags,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `path_cch_append_ex`")
pub fn append_ex(
  path_buf : Bytes,
  more_w_z : Bytes,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  ignore(path_buf)
  ignore(more_w_z)
  ignore(dw_flags)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `path_cch_canonicalize_ex`")
pub fn canonicalize_ex(
  path_out : Bytes,
  path_in_w_z : Bytes,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(path_out)
  defer @Win32Runtime.keep_alive(path_in_w_z)
  @Win32Runtime.result_from_hresult(
    path_cch_canonicalize_ex_sys(
      @Win32Runtime.wide_cstr_ptr(path_out),
      wide_cch(path_out),
      @Win32Runtime.wide_cstr_ptr(path_in_w_z),
      dw_flags,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `path_cch_canonicalize_ex`")
pub fn canonicalize_ex(
  path_out : Bytes,
  path_in_w_z : Bytes,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  ignore(path_out)
  ignore(path_in_w_z)
  ignore(dw_flags)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `path_cch_combine_ex`")
pub fn combine_ex(
  path_out : Bytes,
  path_in_w_z : Bytes,
  more_w_z : Bytes,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(path_out)
  defer @Win32Runtime.keep_alive(path_in_w_z)
  defer @Win32Runtime.keep_alive(more_w_z)
  @Win32Runtime.result_from_hresult(
    path_cch_combine_ex_sys(
      @Win32Runtime.wide_cstr_ptr(path_out),
      wide_cch(path_out),
      @Win32Runtime.wide_cstr_ptr(path_in_w_z),
      @Win32Runtime.wide_cstr_ptr(more_w_z),
      dw_flags,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `path_cch_combine_ex`")
pub fn combine_ex(
  path_out : Bytes,
  path_in_w_z : Bytes,
  more_w_z : Bytes,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  ignore(path_out)
  ignore(path_in_w_z)
  ignore(more_w_z)
  ignore(dw_flags)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `path_cch_remove_file_spec`")
pub fn remove_file_spec(path_buf : Bytes) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(path_buf)
  @Win32Runtime.result_from_hresult(
    path_cch_remove_file_spec_sys(
      @Win32Runtime.wide_cstr_ptr(path_buf),
      wide_cch(path_buf),
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `path_cch_remove_file_spec`")
pub fn remove_file_spec(path_buf : Bytes) -> Result[Unit, Int32] {
  ignore(path_buf)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `path_cch_rename_extension`")
pub fn rename_extension(
  path_buf : Bytes,
  ext_w_z : Bytes,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(path_buf)
  defer @Win32Runtime.keep_alive(ext_w_z)
  @Win32Runtime.result_from_hresult(
    path_cch_rename_extension_sys(
      @Win32Runtime.wide_cstr_ptr(path_buf),
      wide_cch(path_buf),
      @Win32Runtime.wide_cstr_ptr(ext_w_z),
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `path_cch_rename_extension`")
pub fn rename_extension(
  path_buf : Bytes,
  ext_w_z : Bytes,
) -> Result[Unit, Int32] {
  ignore(path_buf)
  ignore(ext_w_z)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `path_cch_skip_root`")
pub fn skip_root(
  path_w_z : Bytes,
  ppsz_root_end : Bytes,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(path_w_z)
  @Win32Runtime.result_from_hresult(
    path_cch_skip_root_sys(@Win32Runtime.wide_cstr_ptr(path_w_z), ppsz_root_end),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `path_cch_skip_root`")
pub fn skip_root(
  path_w_z : Bytes,
  ppsz_root_end : Bytes,
) -> Result[Unit, Int32] {
  ignore(path_w_z)
  ignore(ppsz_root_end)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `path_cch_find_extension`")
pub fn find_extension(
  path_w_z : Bytes,
  ppsz_ext : Bytes,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(path_w_z)
  @Win32Runtime.result_from_hresult(
    path_cch_find_extension_sys(
      @Win32Runtime.wide_cstr_ptr(path_w_z),
      wide_cch(path_w_z),
      ppsz_ext,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `path_cch_find_extension`")
pub fn find_extension(
  path_w_z : Bytes,
  ppsz_ext : Bytes,
) -> Result[Unit, Int32] {
  ignore(path_w_z)
  ignore(ppsz_ext)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `path_is_unc_ex`")
pub fn is_unc_ex(path_w_z : Bytes, ppsz_server : UInt64) -> Bool {
  defer @Win32Runtime.keep_alive(path_w_z)
  @Win32Runtime.bool_from_win32(
    path_is_unc_ex_sys(@Win32Runtime.wide_cstr_ptr(path_w_z), ppsz_server),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `path_is_unc_ex`")
pub fn is_unc_ex(path_w_z : Bytes, ppsz_server : UInt64) -> Bool {
  ignore(path_w_z)
  ignore(ppsz_server)
  false
}

///|
#cfg(platform="windows")
#deprecated("use `path_alloc_canonicalize`")
pub fn alloc_canonicalize(
  path_in_w_z : Bytes,
  dw_flags : UInt32,
  ppsz_path_out : Bytes,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(path_in_w_z)
  @Win32Runtime.result_from_hresult(
    path_alloc_canonicalize_sys(
      @Win32Runtime.wide_cstr_ptr(path_in_w_z),
      dw_flags,
      ppsz_path_out,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `path_alloc_canonicalize`")
pub fn alloc_canonicalize(
  path_in_w_z : Bytes,
  dw_flags : UInt32,
  ppsz_path_out : Bytes,
) -> Result[Unit, Int32] {
  ignore(path_in_w_z)
  ignore(dw_flags)
  ignore(ppsz_path_out)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `path_alloc_combine`")
pub fn alloc_combine(
  path_in_w_z : Bytes,
  more_w_z : Bytes,
  dw_flags : UInt32,
  ppsz_path_out : Bytes,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(path_in_w_z)
  defer @Win32Runtime.keep_alive(more_w_z)
  @Win32Runtime.result_from_hresult(
    path_alloc_combine_sys(
      @Win32Runtime.wide_cstr_ptr(path_in_w_z),
      @Win32Runtime.wide_cstr_ptr(more_w_z),
      dw_flags,
      ppsz_path_out,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `path_alloc_combine`")
pub fn alloc_combine(
  path_in_w_z : Bytes,
  more_w_z : Bytes,
  dw_flags : UInt32,
  ppsz_path_out : Bytes,
) -> Result[Unit, Int32] {
  ignore(path_in_w_z)
  ignore(more_w_z)
  ignore(dw_flags)
  ignore(ppsz_path_out)
  Ok(())
}
