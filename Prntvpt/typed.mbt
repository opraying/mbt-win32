///|
/// Typed helpers over Prntvpt sys bindings.
/// HRESULT → `result_from_hresult`.
#cfg(platform="windows")
pub fn close_provider(h_provider : UInt64) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(pt_close_provider(h_provider))
}

///|
#cfg(not(platform="windows"))
pub fn close_provider(h_provider : UInt64) -> Result[Unit, Int32] {
  ignore(h_provider)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn convert_dev_mode_to_print_ticket(
  h_provider : UInt64,
  cb_devmode : UInt32,
  p_devmode : Bytes,
  scope : Int32,
  p_print_ticket : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    pt_convert_dev_mode_to_print_ticket(
      h_provider, cb_devmode, p_devmode, scope, p_print_ticket,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn convert_dev_mode_to_print_ticket(
  h_provider : UInt64,
  cb_devmode : UInt32,
  p_devmode : Bytes,
  scope : Int32,
  p_print_ticket : UInt64,
) -> Result[Unit, Int32] {
  ignore(h_provider)
  ignore(cb_devmode)
  ignore(p_devmode)
  ignore(scope)
  ignore(p_print_ticket)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn convert_print_ticket_to_dev_mode(
  h_provider : UInt64,
  p_print_ticket : UInt64,
  base_devmode_type : Int32,
  scope : Int32,
  pcb_devmode : Bytes,
  pp_devmode : Bytes,
  pbstr_error_message : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    pt_convert_print_ticket_to_dev_mode(
      h_provider, p_print_ticket, base_devmode_type, scope, pcb_devmode, pp_devmode,
      pbstr_error_message,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn convert_print_ticket_to_dev_mode(
  h_provider : UInt64,
  p_print_ticket : UInt64,
  base_devmode_type : Int32,
  scope : Int32,
  pcb_devmode : Bytes,
  pp_devmode : Bytes,
  pbstr_error_message : UInt64,
) -> Result[Unit, Int32] {
  ignore(h_provider)
  ignore(p_print_ticket)
  ignore(base_devmode_type)
  ignore(scope)
  ignore(pcb_devmode)
  ignore(pp_devmode)
  ignore(pbstr_error_message)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_print_capabilities(
  h_provider : UInt64,
  p_print_ticket : UInt64,
  p_capabilities : UInt64,
  pbstr_error_message : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    pt_get_print_capabilities(
      h_provider, p_print_ticket, p_capabilities, pbstr_error_message,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn get_print_capabilities(
  h_provider : UInt64,
  p_print_ticket : UInt64,
  p_capabilities : UInt64,
  pbstr_error_message : UInt64,
) -> Result[Unit, Int32] {
  ignore(h_provider)
  ignore(p_print_ticket)
  ignore(p_capabilities)
  ignore(pbstr_error_message)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_print_device_capabilities(
  h_provider : UInt64,
  p_print_ticket : UInt64,
  p_device_capabilities : UInt64,
  pbstr_error_message : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    pt_get_print_device_capabilities(
      h_provider, p_print_ticket, p_device_capabilities, pbstr_error_message,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn get_print_device_capabilities(
  h_provider : UInt64,
  p_print_ticket : UInt64,
  p_device_capabilities : UInt64,
  pbstr_error_message : UInt64,
) -> Result[Unit, Int32] {
  ignore(h_provider)
  ignore(p_print_ticket)
  ignore(p_device_capabilities)
  ignore(pbstr_error_message)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_print_device_resources(
  h_provider : UInt64,
  psz_locale_name : UInt64,
  p_print_ticket : UInt64,
  p_device_resources : UInt64,
  pbstr_error_message : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    pt_get_print_device_resources(
      h_provider, psz_locale_name, p_print_ticket, p_device_resources, pbstr_error_message,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn get_print_device_resources(
  h_provider : UInt64,
  psz_locale_name : UInt64,
  p_print_ticket : UInt64,
  p_device_resources : UInt64,
  pbstr_error_message : UInt64,
) -> Result[Unit, Int32] {
  ignore(h_provider)
  ignore(psz_locale_name)
  ignore(p_print_ticket)
  ignore(p_device_resources)
  ignore(pbstr_error_message)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn merge_and_validate_print_ticket(
  h_provider : UInt64,
  p_base_ticket : UInt64,
  p_delta_ticket : UInt64,
  scope : Int32,
  p_result_ticket : UInt64,
  pbstr_error_message : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    pt_merge_and_validate_print_ticket(
      h_provider, p_base_ticket, p_delta_ticket, scope, p_result_ticket, pbstr_error_message,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn merge_and_validate_print_ticket(
  h_provider : UInt64,
  p_base_ticket : UInt64,
  p_delta_ticket : UInt64,
  scope : Int32,
  p_result_ticket : UInt64,
  pbstr_error_message : UInt64,
) -> Result[Unit, Int32] {
  ignore(h_provider)
  ignore(p_base_ticket)
  ignore(p_delta_ticket)
  ignore(scope)
  ignore(p_result_ticket)
  ignore(pbstr_error_message)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn open_provider(
  psz_printer_name : UInt64,
  dw_version : UInt32,
  ph_provider : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    pt_open_provider(psz_printer_name, dw_version, ph_provider),
  )
}

///|
#cfg(not(platform="windows"))
pub fn open_provider(
  psz_printer_name : UInt64,
  dw_version : UInt32,
  ph_provider : Bytes,
) -> Result[Unit, Int32] {
  ignore(psz_printer_name)
  ignore(dw_version)
  ignore(ph_provider)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn open_provider_ex(
  psz_printer_name : UInt64,
  dw_max_version : UInt32,
  dw_pref_version : UInt32,
  ph_provider : Bytes,
  p_used_version : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    pt_open_provider_ex(
      psz_printer_name, dw_max_version, dw_pref_version, ph_provider, p_used_version,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn open_provider_ex(
  psz_printer_name : UInt64,
  dw_max_version : UInt32,
  dw_pref_version : UInt32,
  ph_provider : Bytes,
  p_used_version : Bytes,
) -> Result[Unit, Int32] {
  ignore(psz_printer_name)
  ignore(dw_max_version)
  ignore(dw_pref_version)
  ignore(ph_provider)
  ignore(p_used_version)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn query_schema_version_support(
  psz_printer_name : UInt64,
  p_max_version : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    pt_query_schema_version_support(psz_printer_name, p_max_version),
  )
}

///|
#cfg(not(platform="windows"))
pub fn query_schema_version_support(
  psz_printer_name : UInt64,
  p_max_version : Bytes,
) -> Result[Unit, Int32] {
  ignore(psz_printer_name)
  ignore(p_max_version)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn release_memory(p_buffer : UInt64) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(pt_release_memory(p_buffer))
}

///|
#cfg(not(platform="windows"))
pub fn release_memory(p_buffer : UInt64) -> Result[Unit, Int32] {
  ignore(p_buffer)
  Ok(())
}
