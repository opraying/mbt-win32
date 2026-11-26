///|
/// Typed helpers over Faultrep sys bindings.
/// `ReportFault` returns `EFaultRepRetVal` (`0` = `frrvOk`).
#cfg(platform="windows")
pub fn try_report_fault(pep : Bytes, dw_opt : UInt32) -> Result[Unit, Int32] {
  let st = report_fault(pep, dw_opt)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_report_fault(pep : Bytes, dw_opt : UInt32) -> Result[Unit, Int32] {
  ignore(pep)
  ignore(dw_opt)
  Ok(())
}
