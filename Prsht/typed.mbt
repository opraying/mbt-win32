///|
/// Typed helpers over Prsht sys bindings.
/// Typed `Result` wrappers over sys bindings.
#cfg(platform="windows")
pub fn try_create_property_sheet_page_a(
  const_prop_sheet_page_pointer : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  let h = create_property_sheet_page_a(const_prop_sheet_page_pointer)
  if h == 0 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(h)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_create_property_sheet_page_a(
  const_prop_sheet_page_pointer : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(const_prop_sheet_page_pointer)
  Ok(0)
}

///|
#cfg(platform="windows")
pub fn try_create_property_sheet_page_w(
  const_prop_sheet_page_pointer : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  let h = create_property_sheet_page_w(const_prop_sheet_page_pointer)
  if h == 0 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(h)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_create_property_sheet_page_w(
  const_prop_sheet_page_pointer : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(const_prop_sheet_page_pointer)
  Ok(0)
}

///|
#cfg(platform="windows")
pub fn try_destroy_property_sheet_page(
  param0 : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(destroy_property_sheet_page(param0))
}

///|
#cfg(not(platform="windows"))
pub fn try_destroy_property_sheet_page(
  param0 : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(param0)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_property_sheet_a(param0 : Bytes) -> Int64 {
  property_sheet_a(param0)
}

///|
#cfg(not(platform="windows"))
pub fn try_property_sheet_a(param0 : Bytes) -> Int64 {
  ignore(param0)
  0L
}

///|
#cfg(platform="windows")
pub fn try_property_sheet_w(param0 : Bytes) -> Int64 {
  property_sheet_w(param0)
}

///|
#cfg(not(platform="windows"))
pub fn try_property_sheet_w(param0 : Bytes) -> Int64 {
  ignore(param0)
  0L
}

///|
#cfg(platform="windows")
pub fn try_sh_create_prop_sheet_ext_array(
  h_key : UInt64,
  psz_sub_key : UInt64,
  max_iface : UInt32,
) -> UInt64 {
  sh_create_prop_sheet_ext_array(h_key, psz_sub_key, max_iface)
}

///|
#cfg(not(platform="windows"))
pub fn try_sh_create_prop_sheet_ext_array(
  h_key : UInt64,
  psz_sub_key : UInt64,
  max_iface : UInt32,
) -> UInt64 {
  ignore(h_key)
  ignore(psz_sub_key)
  ignore(max_iface)
  0
}

///|
#cfg(platform="windows")
pub fn try_sh_destroy_prop_sheet_ext_array(hpsxa : UInt64) -> Unit {
  sh_destroy_prop_sheet_ext_array(hpsxa)
}

///|
#cfg(not(platform="windows"))
pub fn try_sh_destroy_prop_sheet_ext_array(hpsxa : UInt64) -> Unit {
  ignore(hpsxa)
}

///|
#cfg(platform="windows")
pub fn try_sh_add_from_prop_sheet_ext_array(
  hpsxa : UInt64,
  lpfn_add_page : UInt64,
  l_param : Int64,
) -> UInt32 {
  sh_add_from_prop_sheet_ext_array(hpsxa, lpfn_add_page, l_param)
}

///|
#cfg(not(platform="windows"))
pub fn try_sh_add_from_prop_sheet_ext_array(
  hpsxa : UInt64,
  lpfn_add_page : UInt64,
  l_param : Int64,
) -> UInt32 {
  ignore(hpsxa)
  ignore(lpfn_add_page)
  ignore(l_param)
  0U
}

///|
#cfg(platform="windows")
pub fn try_sh_open_prop_sheet_w(
  psz_caption : UInt64,
  ahkeys : UInt64,
  ckeys : UInt32,
  pclsid_default : UInt64,
  pdtobj : UInt64,
  psb : UInt64,
  p_start_page : UInt64,
) -> Int32 {
  sh_open_prop_sheet_w(
    psz_caption, ahkeys, ckeys, pclsid_default, pdtobj, psb, p_start_page,
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_sh_open_prop_sheet_w(
  psz_caption : UInt64,
  ahkeys : UInt64,
  ckeys : UInt32,
  pclsid_default : UInt64,
  pdtobj : UInt64,
  psb : UInt64,
  p_start_page : UInt64,
) -> Int32 {
  ignore(psz_caption)
  ignore(ahkeys)
  ignore(ckeys)
  ignore(pclsid_default)
  ignore(pdtobj)
  ignore(psb)
  ignore(p_start_page)
  0
}

///|
/// Deepen additions
#cfg(platform="windows")
pub fn try_common_property_sheet_uia(
  h_wnd_owner : UInt64,
  pfn_prop_sheet_ui : UInt64,
  l_param : Int64,
  p_result : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    common_property_sheet_uia(h_wnd_owner, pfn_prop_sheet_ui, l_param, p_result),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_common_property_sheet_uia(
  h_wnd_owner : UInt64,
  pfn_prop_sheet_ui : UInt64,
  l_param : Int64,
  p_result : UInt64,
) -> Result[Unit, Int32] {
  ignore(h_wnd_owner)
  ignore(pfn_prop_sheet_ui)
  ignore(l_param)
  ignore(p_result)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_common_property_sheet_uiw(
  h_wnd_owner : UInt64,
  pfn_prop_sheet_ui : UInt64,
  l_param : Int64,
  p_result : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    common_property_sheet_uiw(h_wnd_owner, pfn_prop_sheet_ui, l_param, p_result),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_common_property_sheet_uiw(
  h_wnd_owner : UInt64,
  pfn_prop_sheet_ui : UInt64,
  l_param : Int64,
  p_result : UInt64,
) -> Result[Unit, Int32] {
  ignore(h_wnd_owner)
  ignore(pfn_prop_sheet_ui)
  ignore(l_param)
  ignore(p_result)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `create_browser_prop_sheet_ext`")
pub fn try_create_browser_prop_sheet_ext(
  riid : Bytes,
  ppv : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    create_browser_prop_sheet_ext_sys(riid, ppv),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `create_browser_prop_sheet_ext`")
pub fn try_create_browser_prop_sheet_ext(
  riid : Bytes,
  ppv : Bytes,
) -> Result[Unit, Int32] {
  ignore(riid)
  ignore(ppv)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_create_property_sheet_pages(
  pi_data : UInt64,
  pi_callback : UInt64,
) -> Int32 {
  create_property_sheet_pages(pi_data, pi_callback)
}

///|
#cfg(not(platform="windows"))
pub fn try_create_property_sheet_pages(
  pi_data : UInt64,
  pi_callback : UInt64,
) -> Int32 {
  ignore(pi_data)
  ignore(pi_callback)
  0
}

///|
#cfg(platform="windows")
pub fn try_device_property_sheets(
  p_psui_info : Bytes,
  l_param : Int64,
) -> Int32 {
  device_property_sheets(p_psui_info, l_param)
}

///|
#cfg(not(platform="windows"))
pub fn try_device_property_sheets(
  p_psui_info : Bytes,
  l_param : Int64,
) -> Int32 {
  ignore(p_psui_info)
  ignore(l_param)
  0
}

///|
#cfg(platform="windows")
pub fn try_document_property_sheets(
  p_psui_info : Bytes,
  l_param : Int64,
) -> Int32 {
  document_property_sheets(p_psui_info, l_param)
}

///|
#cfg(not(platform="windows"))
pub fn try_document_property_sheets(
  p_psui_info : Bytes,
  l_param : Int64,
) -> Int32 {
  ignore(p_psui_info)
  ignore(l_param)
  0
}
