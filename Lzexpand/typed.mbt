///|
/// Typed helpers over Lzexpand sys bindings.
/// LZ status (negative = error) → `Result[Int32, Int32]`.
#cfg(platform="windows")
pub fn try_copy_lz_file(
  hf_source : Int32,
  hf_dest : Int32,
) -> Result[Int32, Int32] {
  let n = copy_lz_file(hf_source, hf_dest)
  if n < 0 {
    Err(n)
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_copy_lz_file(
  hf_source : Int32,
  hf_dest : Int32,
) -> Result[Int32, Int32] {
  ignore(hf_source)
  ignore(hf_dest)
  Ok(0)
}

///|
#cfg(platform="windows")
pub fn try_get_expanded_name_a(
  lpsz_source : UInt64,
  lpsz_buffer : UInt64,
) -> Result[Int32, Int32] {
  let n = get_expanded_name_a(lpsz_source, lpsz_buffer)
  if n < 0 {
    Err(n)
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_get_expanded_name_a(
  lpsz_source : UInt64,
  lpsz_buffer : UInt64,
) -> Result[Int32, Int32] {
  ignore(lpsz_source)
  ignore(lpsz_buffer)
  Ok(0)
}

///|
#cfg(platform="windows")
pub fn try_get_expanded_name_w(
  lpsz_source : UInt64,
  lpsz_buffer : UInt64,
) -> Result[Int32, Int32] {
  let n = get_expanded_name_w(lpsz_source, lpsz_buffer)
  if n < 0 {
    Err(n)
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_get_expanded_name_w(
  lpsz_source : UInt64,
  lpsz_buffer : UInt64,
) -> Result[Int32, Int32] {
  ignore(lpsz_source)
  ignore(lpsz_buffer)
  Ok(0)
}

///|
#cfg(platform="windows")
pub fn try_lz_copy(hf_source : Int32, hf_dest : Int32) -> Result[Int32, Int32] {
  let n = lz_copy(hf_source, hf_dest)
  if n < 0 {
    Err(n)
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_lz_copy(hf_source : Int32, hf_dest : Int32) -> Result[Int32, Int32] {
  ignore(hf_source)
  ignore(hf_dest)
  Ok(0)
}

///|
#cfg(platform="windows")
pub fn try_lz_init(hf_source : Int32) -> Result[Int32, Int32] {
  let n = lz_init(hf_source)
  if n < 0 {
    Err(n)
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_lz_init(hf_source : Int32) -> Result[Int32, Int32] {
  ignore(hf_source)
  Ok(0)
}

///|
#cfg(platform="windows")
pub fn try_lz_read(
  h_file : Int32,
  lp_buffer : UInt64,
  cb_read : Int32,
) -> Result[Int32, Int32] {
  let n = lz_read(h_file, lp_buffer, cb_read)
  if n < 0 {
    Err(n)
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_lz_read(
  h_file : Int32,
  lp_buffer : UInt64,
  cb_read : Int32,
) -> Result[Int32, Int32] {
  ignore(h_file)
  ignore(lp_buffer)
  ignore(cb_read)
  Ok(0)
}

///|
#cfg(platform="windows")
pub fn try_lz_seek(
  h_file : Int32,
  l_offset : Int32,
  i_origin : Int32,
) -> Result[Int32, Int32] {
  let n = lz_seek(h_file, l_offset, i_origin)
  if n < 0 {
    Err(n)
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_lz_seek(
  h_file : Int32,
  l_offset : Int32,
  i_origin : Int32,
) -> Result[Int32, Int32] {
  ignore(h_file)
  ignore(l_offset)
  ignore(i_origin)
  Ok(0)
}

///|
#cfg(platform="windows")
pub fn try_lz_start() -> Result[Int32, Int32] {
  let n = lz_start()
  if n < 0 {
    Err(n)
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_lz_start() -> Result[Int32, Int32] {
  Ok(0)
}

///|
/// Deepen additions
#cfg(platform="windows")
pub fn try_lz_open_file_a(
  lp_file_name : UInt64,
  lp_re_open_buf : Bytes,
  w_style : UInt16,
) -> Result[Int32, Int32] {
  let n = lz_open_file_a(lp_file_name, lp_re_open_buf, w_style)
  if n < 0 {
    Err(n)
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_lz_open_file_a(
  lp_file_name : UInt64,
  lp_re_open_buf : Bytes,
  w_style : UInt16,
) -> Result[Int32, Int32] {
  ignore(lp_file_name)
  ignore(lp_re_open_buf)
  ignore(w_style)
  Ok(0)
}

///|
#cfg(platform="windows")
pub fn try_lz_open_file_w(
  lp_file_name : UInt64,
  lp_re_open_buf : Bytes,
  w_style : UInt16,
) -> Result[Int32, Int32] {
  let n = lz_open_file_w(lp_file_name, lp_re_open_buf, w_style)
  if n < 0 {
    Err(n)
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_lz_open_file_w(
  lp_file_name : UInt64,
  lp_re_open_buf : Bytes,
  w_style : UInt16,
) -> Result[Int32, Int32] {
  ignore(lp_file_name)
  ignore(lp_re_open_buf)
  ignore(w_style)
  Ok(0)
}

///|
#cfg(platform="windows")
pub fn lz_close_file(h_file : Int32) -> Unit {
  lz_close(h_file)
}

///|
#cfg(not(platform="windows"))
pub fn lz_close_file(h_file : Int32) -> Unit {
  ignore(h_file)
  ()
}

///|
#cfg(platform="windows")
pub fn lz_done_cleanup() -> Unit {
  lz_done()
}

///|
#cfg(not(platform="windows"))
pub fn lz_done_cleanup() -> Unit {
  ()
}
