///|
/// Typed helpers over Winspool sys bindings.
#cfg(platform="windows")
pub fn try_abort_printer(
  h_printer : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(abort_printer(h_printer))
}

///|
#cfg(not(platform="windows"))
pub fn try_abort_printer(
  h_printer : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_printer)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `close_printer`")
pub fn try_close_printer(
  h_printer : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(close_printer_sys(h_printer))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `close_printer`")
pub fn try_close_printer(
  h_printer : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_printer)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_end_doc_printer(
  h_printer : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(end_doc_printer(h_printer))
}

///|
#cfg(not(platform="windows"))
pub fn try_end_doc_printer(
  h_printer : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_printer)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_end_page_printer(
  h_printer : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(end_page_printer(h_printer))
}

///|
#cfg(not(platform="windows"))
pub fn try_end_page_printer(
  h_printer : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_printer)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `enum_printers`")
pub fn try_enum_printers_w(
  flags : UInt32,
  name : Bytes,
  level : UInt32,
  p_printer_enum : UInt64,
  cb_buf : UInt32,
  pcb_needed : Bytes,
  pc_returned : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(name)
  @Win32Runtime.result_from_bool(
    enum_printers_w(
      flags,
      @Win32Runtime.wide_cstr_ptr(name),
      level,
      p_printer_enum,
      cb_buf,
      pcb_needed,
      pc_returned,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `enum_printers`")
pub fn try_enum_printers_w(
  flags : UInt32,
  name : Bytes,
  level : UInt32,
  p_printer_enum : UInt64,
  cb_buf : UInt32,
  pcb_needed : Bytes,
  pc_returned : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(flags)
  ignore(name)
  ignore(level)
  ignore(p_printer_enum)
  ignore(cb_buf)
  ignore(pcb_needed)
  ignore(pc_returned)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_default_printer`")
pub fn try_get_default_printer_a(
  psz_buffer : Bytes,
  pcch_buffer : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(psz_buffer)
  @Win32Runtime.result_from_bool(
    get_default_printer_a(@Win32Runtime.bytes_ptr(psz_buffer), pcch_buffer),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_default_printer`")
pub fn try_get_default_printer_a(
  psz_buffer : Bytes,
  pcch_buffer : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(psz_buffer)
  ignore(pcch_buffer)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_default_printer`")
pub fn try_get_default_printer_w(
  psz_buffer : Bytes,
  pcch_buffer : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(psz_buffer)
  @Win32Runtime.result_from_bool(
    get_default_printer_w(@Win32Runtime.bytes_ptr(psz_buffer), pcch_buffer),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_default_printer`")
pub fn try_get_default_printer_w(
  psz_buffer : Bytes,
  pcch_buffer : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(psz_buffer)
  ignore(pcch_buffer)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `open_printer`")
pub fn try_open_printer_a(
  p_printer_name : Bytes,
  ph_printer : Bytes,
  p_default : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(p_printer_name)
  @Win32Runtime.result_from_bool(
    open_printer_a(
      @Win32Runtime.cstr_ptr(p_printer_name),
      ph_printer,
      p_default,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `open_printer`")
pub fn try_open_printer_a(
  p_printer_name : Bytes,
  ph_printer : Bytes,
  p_default : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(p_printer_name)
  ignore(ph_printer)
  ignore(p_default)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `open_printer`")
pub fn try_open_printer_w(
  p_printer_name : Bytes,
  ph_printer : Bytes,
  p_default : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(p_printer_name)
  @Win32Runtime.result_from_bool(
    open_printer_w(
      @Win32Runtime.wide_cstr_ptr(p_printer_name),
      ph_printer,
      p_default,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `open_printer`")
pub fn try_open_printer_w(
  p_printer_name : Bytes,
  ph_printer : Bytes,
  p_default : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(p_printer_name)
  ignore(ph_printer)
  ignore(p_default)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `read_printer`")
pub fn try_read_printer(
  h_printer : UInt64,
  p_buf : UInt64,
  cb_buf : UInt32,
  p_no_bytes_read : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    read_printer_sys(h_printer, p_buf, cb_buf, p_no_bytes_read),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `read_printer`")
pub fn try_read_printer(
  h_printer : UInt64,
  p_buf : UInt64,
  cb_buf : UInt32,
  p_no_bytes_read : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_printer)
  ignore(p_buf)
  ignore(cb_buf)
  ignore(p_no_bytes_read)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_start_page_printer(
  h_printer : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(start_page_printer(h_printer))
}

///|
#cfg(not(platform="windows"))
pub fn try_start_page_printer(
  h_printer : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_printer)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `write_printer`")
pub fn try_write_printer(
  h_printer : UInt64,
  p_buf : UInt64,
  cb_buf : UInt32,
  pc_written : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    write_printer_sys(h_printer, p_buf, cb_buf, pc_written),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `write_printer`")
pub fn try_write_printer(
  h_printer : UInt64,
  p_buf : UInt64,
  cb_buf : UInt32,
  pc_written : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_printer)
  ignore(p_buf)
  ignore(cb_buf)
  ignore(pc_written)
  Ok(())
}
