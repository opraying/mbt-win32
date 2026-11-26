///|
/// Typed helpers over Commctrl sys bindings (`comctl32.lib`).

///|
#cfg(platform="windows")
pub fn init_common_controls(
  icc : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  let buf = FixedArray::make(8, b'\x00')
  @Win32Runtime.write_u32_le(buf, 0, 8U)
  @Win32Runtime.write_u32_le(buf, 4, icc)
  @Win32Runtime.result_from_bool(
    init_common_controls_ex(Bytes::from_array(buf)),
  )
}

///|
#cfg(not(platform="windows"))
pub fn init_common_controls(
  icc : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(icc)
  Ok(())
}
