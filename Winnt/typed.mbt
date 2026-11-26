///|
/// Typed helpers over Winnt sys bindings.
/// CRC / stack back-trace stay values; `RtlGetProductInfo` is BOOL.
#cfg(platform="windows")
pub fn capture_stack_back_trace(
  frames_to_skip : UInt32,
  frames_to_capture : UInt32,
  back_trace : Bytes,
  back_trace_hash : UInt64,
) -> UInt16 {
  rtl_capture_stack_back_trace(
    frames_to_skip, frames_to_capture, back_trace, back_trace_hash,
  )
}

///|
#cfg(not(platform="windows"))
pub fn capture_stack_back_trace(
  frames_to_skip : UInt32,
  frames_to_capture : UInt32,
  back_trace : Bytes,
  back_trace_hash : UInt64,
) -> UInt16 {
  ignore(frames_to_skip)
  ignore(frames_to_capture)
  ignore(back_trace)
  ignore(back_trace_hash)
  (0 : UInt16)
}

///|
#cfg(platform="windows")
pub fn crc32(buffer : UInt64, size : UInt64, initial_crc : UInt32) -> UInt32 {
  rtl_crc32(buffer, size, initial_crc)
}

///|
#cfg(not(platform="windows"))
pub fn crc32(buffer : UInt64, size : UInt64, initial_crc : UInt32) -> UInt32 {
  ignore(buffer)
  ignore(size)
  ignore(initial_crc)
  0U
}

///|
#cfg(platform="windows")
pub fn crc64(buffer : UInt64, size : UInt64, initial_crc : UInt64) -> UInt64 {
  rtl_crc64(buffer, size, initial_crc)
}

///|
#cfg(not(platform="windows"))
pub fn crc64(buffer : UInt64, size : UInt64, initial_crc : UInt64) -> UInt64 {
  ignore(buffer)
  ignore(size)
  ignore(initial_crc)
  0UL
}

///|
#cfg(platform="windows")
#deprecated("use `rtl_get_product_info`")
pub fn get_product_info(
  os_major_version : UInt32,
  os_minor_version : UInt32,
  sp_major_version : UInt32,
  sp_minor_version : UInt32,
  returned_product_type : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    rtl_get_product_info_sys(
      os_major_version, os_minor_version, sp_major_version, sp_minor_version, returned_product_type,
    ).to_int(),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `rtl_get_product_info`")
pub fn get_product_info(
  os_major_version : UInt32,
  os_minor_version : UInt32,
  sp_major_version : UInt32,
  sp_minor_version : UInt32,
  returned_product_type : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(os_major_version)
  ignore(os_minor_version)
  ignore(sp_major_version)
  ignore(sp_minor_version)
  ignore(returned_product_type)
  Ok(())
}
