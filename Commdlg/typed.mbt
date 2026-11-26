///|
/// Typed helpers over Commdlg sys bindings.
/// Dialog BOOL → `result_from_bool`.
#cfg(platform="windows")
pub fn extended_error() -> UInt32 {
  comm_dlg_extended_error()
}

///|
#cfg(not(platform="windows"))
pub fn extended_error() -> UInt32 {
  0
}

///|
#cfg(platform="windows")
pub fn try_choose_color_a(
  param0 : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(choose_color_a(param0))
}

///|
#cfg(not(platform="windows"))
pub fn try_choose_color_a(
  param0 : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(param0)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_choose_color_w(
  param0 : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(choose_color_w(param0))
}

///|
#cfg(not(platform="windows"))
pub fn try_choose_color_w(
  param0 : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(param0)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_choose_font_a(
  param0 : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(choose_font_a(param0))
}

///|
#cfg(not(platform="windows"))
pub fn try_choose_font_a(
  param0 : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(param0)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_choose_font_w(
  param0 : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(choose_font_w(param0))
}

///|
#cfg(not(platform="windows"))
pub fn try_choose_font_w(
  param0 : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(param0)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_open_file_name_a(
  param0 : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(get_open_file_name_a(param0))
}

///|
#cfg(not(platform="windows"))
pub fn try_open_file_name_a(
  param0 : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(param0)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_open_file_name_w(
  param0 : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(get_open_file_name_w(param0))
}

///|
#cfg(not(platform="windows"))
pub fn try_open_file_name_w(
  param0 : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(param0)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_save_file_name_a(
  param0 : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(get_save_file_name_a(param0))
}

///|
#cfg(not(platform="windows"))
pub fn try_save_file_name_a(
  param0 : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(param0)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_save_file_name_w(
  param0 : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(get_save_file_name_w(param0))
}

///|
#cfg(not(platform="windows"))
pub fn try_save_file_name_w(
  param0 : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(param0)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_file_title`")
pub fn file_title_a(path_z : Bytes, buf : Bytes, cch_size : UInt16) -> Int16 {
  defer @Win32Runtime.keep_alive(buf)
  defer @Win32Runtime.keep_alive(path_z)
  get_file_title_a(
    @Win32Runtime.cstr_ptr(path_z),
    @Win32Runtime.bytes_ptr(buf),
    cch_size,
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_file_title`")
pub fn file_title_a(path_z : Bytes, buf : Bytes, cch_size : UInt16) -> Int16 {
  ignore(path_z)
  ignore(buf)
  ignore(cch_size)
  0
}

///|
#cfg(platform="windows")
#deprecated("use `get_file_title`")
pub fn file_title_w(path_w_z : Bytes, buf : Bytes, cch_size : UInt16) -> Int16 {
  defer @Win32Runtime.keep_alive(buf)
  defer @Win32Runtime.keep_alive(path_w_z)
  get_file_title_w(
    @Win32Runtime.wide_cstr_ptr(path_w_z),
    @Win32Runtime.bytes_ptr(buf),
    cch_size,
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_file_title`")
pub fn file_title_w(path_w_z : Bytes, buf : Bytes, cch_size : UInt16) -> Int16 {
  ignore(path_w_z)
  ignore(buf)
  ignore(cch_size)
  0
}

///|
/// Deepen additions
#cfg(platform="windows")
pub fn try_find_text_a(param0 : Bytes) -> UInt64 {
  find_text_a(param0)
}

///|
#cfg(not(platform="windows"))
pub fn try_find_text_a(param0 : Bytes) -> UInt64 {
  ignore(param0)
  0UL
}

///|
#cfg(platform="windows")
pub fn try_find_text_w(param0 : Bytes) -> UInt64 {
  find_text_w(param0)
}

///|
#cfg(not(platform="windows"))
pub fn try_find_text_w(param0 : Bytes) -> UInt64 {
  ignore(param0)
  0UL
}

///|
#cfg(platform="windows")
pub fn try_replace_text_a(param0 : Bytes) -> UInt64 {
  replace_text_a(param0)
}

///|
#cfg(not(platform="windows"))
pub fn try_replace_text_a(param0 : Bytes) -> UInt64 {
  ignore(param0)
  0UL
}

///|
#cfg(platform="windows")
pub fn try_replace_text_w(param0 : Bytes) -> UInt64 {
  replace_text_w(param0)
}

///|
#cfg(not(platform="windows"))
pub fn try_replace_text_w(param0 : Bytes) -> UInt64 {
  ignore(param0)
  0UL
}

///|
#cfg(platform="windows")
pub fn try_page_setup_dlg_a(
  param0 : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(page_setup_dlg_a(param0))
}

///|
#cfg(not(platform="windows"))
pub fn try_page_setup_dlg_a(
  param0 : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(param0)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_page_setup_dlg_w(
  param0 : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(page_setup_dlg_w(param0))
}

///|
#cfg(not(platform="windows"))
pub fn try_page_setup_dlg_w(
  param0 : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(param0)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_print_dlg_a(
  param0 : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(print_dlg_a(param0))
}

///|
#cfg(not(platform="windows"))
pub fn try_print_dlg_a(
  param0 : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(param0)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_print_dlg_w(
  param0 : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(print_dlg_w(param0))
}

///|
#cfg(not(platform="windows"))
pub fn try_print_dlg_w(
  param0 : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(param0)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `print_dlg_ex`")
pub fn try_print_dlg_ex_w(p_pd : Bytes) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(print_dlg_ex_w(p_pd))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `print_dlg_ex`")
pub fn try_print_dlg_ex_w(p_pd : Bytes) -> Result[Unit, Int32] {
  ignore(p_pd)
  Ok(())
}

///|
const OFN_OVERWRITEPROMPT_RAW : UInt32 = 0x00000002U

///|
const OFN_HIDEREADONLY_RAW : UInt32 = 0x00000004U

///|
const OFN_NOCHANGEDIR_RAW : UInt32 = 0x00000008U

///|
const OFN_ALLOWMULTISELECT_RAW : UInt32 = 0x00000200U

///|
const OFN_PATHMUSTEXIST_RAW : UInt32 = 0x00000800U

///|
const OFN_FILEMUSTEXIST_RAW : UInt32 = 0x00001000U

///|
const OFN_EXPLORER_RAW : UInt32 = 0x00080000U

///|
/// Encode `[(label, pattern), ...]` into a double-NUL-terminated UTF-16LE
/// `OPENFILENAMEW.lpstrFilter` buffer (`None` when `filters` is empty).
fn encode_ofn_filters(filters : ArrayView[(String, String)]) -> Bytes? {
  if filters.length() == 0 {
    return None
  }
  let chunks : Array[Bytes] = []
  let mut total = 2 // final UTF-16 NUL terminator
  for pair in filters {
    let a = @Win32Runtime.to_wide_cstr(pair.0)
    let b = @Win32Runtime.to_wide_cstr(pair.1)
    chunks.push(a)
    chunks.push(b)
    total = total + a.length() + b.length()
  }
  let out = FixedArray::make(total, b'\x00')
  let mut off = 0
  for c in chunks {
    for i in 0..<c.length() {
      out[off + i] = c[i]
    }
    off = off + c.length()
  }
  Some(Bytes::from_array(out))
}

///|
/// Parse a UTF-16LE `OPENFILENAMEW.lpstrFile` output buffer.
/// Single selection returns `[path]`; multi-select returns `dir\\file` for
/// each entry when multiple entries are present, or `[parts[0]]` when one.
fn parse_open_file_names(
  buf : FixedArray[Byte],
  multi_select : Bool,
) -> Array[String] {
  let parts : Array[String] = []
  let mut off = 0
  while off + 1 < buf.length() {
    let mut len = 0
    while off + len * 2 + 1 < buf.length() {
      if buf[off + len * 2] == b'\x00' && buf[off + len * 2 + 1] == b'\x00' {
        break
      }
      len = len + 1
    }
    if len == 0 {
      break
    }
    let slice = Bytes::makei(len * 2, i => buf[off + i])
    parts.push(@Win32Runtime.from_wide_slice(slice, len))
    off = off + (len + 1) * 2
    if !multi_select {
      break
    }
  }
  if parts.length() <= 1 || !multi_select {
    return parts
  }
  let dir = parts[0]
  let sep = if dir.has_suffix("\\") || dir.has_suffix("/") { "" } else { "\\" }
  let out : Array[String] = []
  for i in 1..<parts.length() {
    out.push(dir + sep + parts[i])
  }
  out
}

///|
#cfg(platform="windows")
fn run_open_or_save_dialog(
  is_save : Bool,
  hwnd : UInt64,
  title : String?,
  default_dir : String?,
  default_name : String?,
  default_ext : String?,
  filters : ArrayView[(String, String)],
  multi_select : Bool,
  overwrite_prompt : Bool,
) -> Array[String]? raise @Win32Runtime.Win32Failure {
  let cch = if multi_select { 32768 } else { 4096 }
  let file_buf = FixedArray::make(cch * 2, b'\x00')
  defer @Win32Runtime.keep_alive_fixed(file_buf)
  match default_name {
    Some(name) => {
      let w = @Win32Runtime.to_wide_cstr(name)
      let copy_n = if w.length() <= file_buf.length() - 2 {
        w.length()
      } else {
        (file_buf.length() - 2) & -2
      }
      for i in 0..<copy_n {
        file_buf[i] = w[i]
      }
    }
    None => ()
  }
  let filter_w = encode_ofn_filters(filters)
  defer @Win32Runtime.keep_alive_opt(filter_w)
  let title_w = match title {
    Some(s) => Some(@Win32Runtime.to_wide_cstr(s))
    None => None
  }
  defer @Win32Runtime.keep_alive_opt(title_w)
  let dir_w = match default_dir {
    Some(s) => Some(@Win32Runtime.to_wide_cstr(s))
    None => None
  }
  defer @Win32Runtime.keep_alive_opt(dir_w)
  let ext_w = match default_ext {
    Some(s) => Some(@Win32Runtime.to_wide_cstr(s))
    None => None
  }
  defer @Win32Runtime.keep_alive_opt(ext_w)
  let ofn = FixedArray::make(SIZEOF_OPENFILENAMEW, b'\x00')
  defer @Win32Runtime.keep_alive_fixed(ofn)
  @Win32Runtime.write_u32_le(
    ofn,
    OFF_OPENFILENAMEW_lStructSize,
    SIZEOF_OPENFILENAMEW.reinterpret_as_uint(),
  )
  @Win32Runtime.write_u64_le(ofn, OFF_OPENFILENAMEW_hwndOwner, hwnd)
  @Win32Runtime.write_u64_le(
    ofn,
    OFF_OPENFILENAMEW_lpstrFilter,
    @Win32Runtime.wide_cstr_ptr_opt(filter_w),
  )
  if filter_w is Some(_) {
    @Win32Runtime.write_u32_le(ofn, OFF_OPENFILENAMEW_nFilterIndex, 1U)
  }
  @Win32Runtime.write_u64_le(
    ofn,
    OFF_OPENFILENAMEW_lpstrFile,
    @Win32Runtime.fixed_bytes_ptr(file_buf),
  )
  @Win32Runtime.write_u32_le(
    ofn,
    OFF_OPENFILENAMEW_nMaxFile,
    cch.reinterpret_as_uint(),
  )
  @Win32Runtime.write_u64_le(
    ofn,
    OFF_OPENFILENAMEW_lpstrInitialDir,
    @Win32Runtime.wide_cstr_ptr_opt(dir_w),
  )
  @Win32Runtime.write_u64_le(
    ofn,
    OFF_OPENFILENAMEW_lpstrTitle,
    @Win32Runtime.wide_cstr_ptr_opt(title_w),
  )
  @Win32Runtime.write_u64_le(
    ofn,
    OFF_OPENFILENAMEW_lpstrDefExt,
    @Win32Runtime.wide_cstr_ptr_opt(ext_w),
  )
  let mut flags = OFN_NOCHANGEDIR_RAW | OFN_PATHMUSTEXIST_RAW | OFN_EXPLORER_RAW
  if is_save {
    if overwrite_prompt {
      flags = flags | OFN_OVERWRITEPROMPT_RAW
    }
  } else {
    flags = flags | OFN_FILEMUSTEXIST_RAW | OFN_HIDEREADONLY_RAW
    if multi_select {
      flags = flags | OFN_ALLOWMULTISELECT_RAW
    }
  }
  @Win32Runtime.write_u32_le(ofn, OFF_OPENFILENAMEW_Flags, flags)
  let ofn_bytes = Bytes::from_array(ofn)
  defer @Win32Runtime.keep_alive(ofn_bytes)
  let ok = if is_save {
    get_save_file_name_w(ofn_bytes)
  } else {
    get_open_file_name_w(ofn_bytes)
  }
  if ok == 0 {
    let err = comm_dlg_extended_error()
    if err == 0U {
      return None
    }
    raise @Win32Runtime.Win32ErrorCode(err)
  }
  Some(parse_open_file_names(file_buf, multi_select))
}

///|
/// Show the standard Win32 Open File dialog (`GetOpenFileNameW`).
/// Returns `Some(paths)` on selection, `None` on cancel (`CommDlgExtendedError() == 0`),
/// or raises `Win32Failure` on dialog error.
#cfg(platform="windows")
pub fn open_file_dialog(
  hwnd~ : UInt64 = 0UL,
  title? : String,
  default_dir? : String,
  filters~ : ArrayView[(String, String)] = [],
  multi_select~ : Bool = false,
) -> Array[String]? raise @Win32Runtime.Win32Failure {
  run_open_or_save_dialog(
    false,
    hwnd,
    title,
    default_dir,
    None,
    None,
    filters,
    multi_select,
    false,
  )
}

///|
#cfg(not(platform="windows"))
pub fn open_file_dialog(
  hwnd~ : UInt64 = 0UL,
  title? : String,
  default_dir? : String,
  filters~ : ArrayView[(String, String)] = [],
  multi_select~ : Bool = false,
) -> Array[String]? raise @Win32Runtime.Win32Failure {
  ignore((hwnd, title, default_dir, filters, multi_select))
  let _ = (
    OFN_OVERWRITEPROMPT_RAW,
    OFN_HIDEREADONLY_RAW,
    OFN_NOCHANGEDIR_RAW,
    OFN_ALLOWMULTISELECT_RAW,
    OFN_PATHMUSTEXIST_RAW,
    OFN_FILEMUSTEXIST_RAW,
    OFN_EXPLORER_RAW,
    encode_ofn_filters,
    parse_open_file_names,
  )
  raise @Win32Runtime.requires_windows("Commdlg.open_file_dialog", 17763)
}

///|
/// Show the standard Win32 Save File dialog (`GetSaveFileNameW`).
/// Returns `Some(path)` on confirmation, `None` on cancel (`CommDlgExtendedError() == 0`),
/// or raises `Win32Failure` on dialog error.
#cfg(platform="windows")
pub fn save_file_dialog(
  hwnd~ : UInt64 = 0UL,
  title? : String,
  default_dir? : String,
  default_name? : String,
  default_ext? : String,
  filters~ : ArrayView[(String, String)] = [],
  overwrite_prompt~ : Bool = true,
) -> String? raise @Win32Runtime.Win32Failure {
  match
    run_open_or_save_dialog(
      true, hwnd, title, default_dir, default_name, default_ext, filters, false,
      overwrite_prompt,
    ) {
    Some(paths) => if paths.length() > 0 { Some(paths[0]) } else { None }
    None => None
  }
}

///|
#cfg(not(platform="windows"))
pub fn save_file_dialog(
  hwnd~ : UInt64 = 0UL,
  title? : String,
  default_dir? : String,
  default_name? : String,
  default_ext? : String,
  filters~ : ArrayView[(String, String)] = [],
  overwrite_prompt~ : Bool = true,
) -> String? raise @Win32Runtime.Win32Failure {
  ignore(
    (
      hwnd, title, default_dir, default_name, default_ext, filters, overwrite_prompt,
    ),
  )
  raise @Win32Runtime.requires_windows("Commdlg.save_file_dialog", 17763)
}
