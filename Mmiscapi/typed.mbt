///|
/// Typed helpers over Mmiscapi sys bindings.
/// MMRESULT (`0` = success); FOURCC helpers stay value returns; `sndOpenSound` is HRESULT.
#cfg(platform="windows")
pub fn try_mmio_rename_a(
  psz_file_name : UInt64,
  psz_new_file_name : UInt64,
  pmmioinfo : UInt64,
  fdw_rename : UInt32,
) -> Result[Unit, UInt32] {
  let st = mmio_rename_a(
    psz_file_name, psz_new_file_name, pmmioinfo, fdw_rename,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_mmio_rename_a(
  psz_file_name : UInt64,
  psz_new_file_name : UInt64,
  pmmioinfo : UInt64,
  fdw_rename : UInt32,
) -> Result[Unit, UInt32] {
  ignore(psz_file_name)
  ignore(psz_new_file_name)
  ignore(pmmioinfo)
  ignore(fdw_rename)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_mmio_rename_w(
  psz_file_name : UInt64,
  psz_new_file_name : UInt64,
  pmmioinfo : UInt64,
  fdw_rename : UInt32,
) -> Result[Unit, UInt32] {
  let st = mmio_rename_w(
    psz_file_name, psz_new_file_name, pmmioinfo, fdw_rename,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_mmio_rename_w(
  psz_file_name : UInt64,
  psz_new_file_name : UInt64,
  pmmioinfo : UInt64,
  fdw_rename : UInt32,
) -> Result[Unit, UInt32] {
  ignore(psz_file_name)
  ignore(psz_new_file_name)
  ignore(pmmioinfo)
  ignore(fdw_rename)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn string_to_fourcc_a(sz : UInt64, u_flags : UInt32) -> UInt32 {
  mmio_string_to_fourcca(sz, u_flags)
}

///|
#cfg(not(platform="windows"))
pub fn string_to_fourcc_a(sz : UInt64, u_flags : UInt32) -> UInt32 {
  ignore(sz)
  ignore(u_flags)
  0U
}

///|
#cfg(platform="windows")
pub fn string_to_fourcc_w(sz : UInt64, u_flags : UInt32) -> UInt32 {
  mmio_string_to_fourccw(sz, u_flags)
}

///|
#cfg(not(platform="windows"))
pub fn string_to_fourcc_w(sz : UInt64, u_flags : UInt32) -> UInt32 {
  ignore(sz)
  ignore(u_flags)
  0U
}

///|
#cfg(platform="windows")
pub fn try_snd_open_sound(
  event_name : UInt64,
  app_name : UInt64,
  flags : Int32,
  file_handle : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    snd_open_sound(event_name, app_name, flags, file_handle),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_snd_open_sound(
  event_name : UInt64,
  app_name : UInt64,
  flags : Int32,
  file_handle : Bytes,
) -> Result[Unit, Int32] {
  ignore(event_name)
  ignore(app_name)
  ignore(flags)
  ignore(file_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn open_w(
  psz_file_name : UInt64,
  pmmioinfo : UInt64,
  fdw_open : UInt32,
) -> UInt64 {
  mmio_open_w(psz_file_name, pmmioinfo, fdw_open)
}

///|
#cfg(not(platform="windows"))
pub fn open_w(
  psz_file_name : UInt64,
  pmmioinfo : UInt64,
  fdw_open : UInt32,
) -> UInt64 {
  ignore(psz_file_name)
  ignore(pmmioinfo)
  ignore(fdw_open)
  0
}

///|
#cfg(platform="windows")
pub fn try_close(hmmio : UInt64, fu_close : UInt32) -> Result[Unit, UInt32] {
  let st = mmio_close(hmmio, fu_close)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_close(hmmio : UInt64, fu_close : UInt32) -> Result[Unit, UInt32] {
  ignore(hmmio)
  ignore(fu_close)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn read(hmmio : UInt64, pch : UInt64, cch : Int32) -> Int32 {
  mmio_read(hmmio, pch, cch)
}

///|
#cfg(not(platform="windows"))
pub fn read(hmmio : UInt64, pch : UInt64, cch : Int32) -> Int32 {
  ignore(hmmio)
  ignore(pch)
  ignore(cch)
  0
}

///|
#cfg(platform="windows")
pub fn write(hmmio : UInt64, pch : UInt64, cch : Int32) -> Int32 {
  mmio_write(hmmio, pch, cch)
}

///|
#cfg(not(platform="windows"))
pub fn write(hmmio : UInt64, pch : UInt64, cch : Int32) -> Int32 {
  ignore(hmmio)
  ignore(pch)
  ignore(cch)
  0
}

///|
#cfg(platform="windows")
pub fn seek(hmmio : UInt64, l_offset : Int32, i_origin : Int32) -> Int32 {
  mmio_seek(hmmio, l_offset, i_origin)
}

///|
#cfg(not(platform="windows"))
pub fn seek(hmmio : UInt64, l_offset : Int32, i_origin : Int32) -> Int32 {
  ignore(hmmio)
  ignore(l_offset)
  ignore(i_origin)
  0
}

///|
#cfg(platform="windows")
pub fn try_flush(hmmio : UInt64, fu_flush : UInt32) -> Result[Unit, UInt32] {
  let st = mmio_flush(hmmio, fu_flush)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_flush(hmmio : UInt64, fu_flush : UInt32) -> Result[Unit, UInt32] {
  ignore(hmmio)
  ignore(fu_flush)
  Ok(())
}
