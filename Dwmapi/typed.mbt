///|
/// - **Overlay**: c-procedural
///
/// Typed helpers over Dwmapi sys bindings.

///|
/// Attach a Media Integration Layer (MIL) content handle to `hwnd` (`DwmAttachMilContent`).
#cfg(platform="windows")
pub fn attach_mil_content(hwnd : UInt64) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(dwm_attach_mil_content(hwnd))
}

///|
#cfg(not(platform="windows"))
pub fn attach_mil_content(hwnd : UInt64) -> Result[Unit, Int32] {
  ignore(hwnd)
  Ok(())
}

///|
/// Detach a Media Integration Layer (MIL) content handle from `hwnd` (`DwmDetachMilContent`).
#cfg(platform="windows")
pub fn detach_mil_content(hwnd : UInt64) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(dwm_detach_mil_content(hwnd))
}

///|
#cfg(not(platform="windows"))
pub fn detach_mil_content(hwnd : UInt64) -> Result[Unit, Int32] {
  ignore(hwnd)
  Ok(())
}

///|
/// Enable or disable Desktop Window Manager (DWM) composition (`DwmEnableComposition`).
#cfg(platform="windows")
pub fn enable_composition(u_composition_action : UInt32) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    dwm_enable_composition(u_composition_action),
  )
}

///|
#cfg(not(platform="windows"))
pub fn enable_composition(u_composition_action : UInt32) -> Result[Unit, Int32] {
  ignore(u_composition_action)
  Ok(())
}

///|
/// Enable or disable Multimedia Class Scheduler Service (MMCSS) for DWM (`DwmEnableMMCSS`).
#cfg(platform="windows")
pub fn enable_mmcss(f_enable_mmcss : Int32) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(dwm_enable_mmcss(f_enable_mmcss))
}

///|
#cfg(not(platform="windows"))
pub fn enable_mmcss(f_enable_mmcss : Int32) -> Result[Unit, Int32] {
  ignore(f_enable_mmcss)
  Ok(())
}

///|
/// Extend the window frame into the client area (`DwmExtendFrameIntoClientArea`).
#cfg(platform="windows")
pub fn extend_frame_into_client_area(
  h_wnd : UInt64,
  p_mar_inset : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    dwm_extend_frame_into_client_area(h_wnd, p_mar_inset),
  )
}

///|
#cfg(not(platform="windows"))
pub fn extend_frame_into_client_area(
  h_wnd : UInt64,
  p_mar_inset : Bytes,
) -> Result[Unit, Int32] {
  ignore(h_wnd)
  ignore(p_mar_inset)
  Ok(())
}

///|
/// Flush pending DWM composition calls (`DwmFlush`).
#cfg(platform="windows")
pub fn flush() -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(dwm_flush())
}

///|
#cfg(not(platform="windows"))
pub fn flush() -> Result[Unit, Int32] {
  Ok(())
}

///|
/// Query the current DWM glass colorization color and opacity (`DwmGetColorizationColor`).
#cfg(platform="windows")
pub fn get_colorization_color(
  pcr_colorization : Bytes,
  pf_opaque_blend : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    dwm_get_colorization_color(pcr_colorization, pf_opaque_blend),
  )
}

///|
#cfg(not(platform="windows"))
pub fn get_colorization_color(
  pcr_colorization : Bytes,
  pf_opaque_blend : Bytes,
) -> Result[Unit, Int32] {
  ignore(pcr_colorization)
  ignore(pf_opaque_blend)
  Ok(())
}

///|
/// Query a DWM window attribute into `pv_attribute` (`DwmGetWindowAttribute`).
#cfg(platform="windows")
pub fn get_window_attribute(
  hwnd : UInt64,
  dw_attribute : UInt32,
  pv_attribute : UInt64,
  cb_attribute : UInt32,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    dwm_get_window_attribute(hwnd, dw_attribute, pv_attribute, cb_attribute),
  )
}

///|
#cfg(not(platform="windows"))
pub fn get_window_attribute(
  hwnd : UInt64,
  dw_attribute : UInt32,
  pv_attribute : UInt64,
  cb_attribute : UInt32,
) -> Result[Unit, Int32] {
  ignore(hwnd)
  ignore(dw_attribute)
  ignore(pv_attribute)
  ignore(cb_attribute)
  Ok(())
}

///|
/// Invalidate cached iconic bitmaps for `hwnd` (`DwmInvalidateIconicBitmaps`).
#cfg(platform="windows")
pub fn invalidate_iconic_bitmaps(hwnd : UInt64) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(dwm_invalidate_iconic_bitmaps(hwnd))
}

///|
#cfg(not(platform="windows"))
pub fn invalidate_iconic_bitmaps(hwnd : UInt64) -> Result[Unit, Int32] {
  ignore(hwnd)
  Ok(())
}

///|
/// Query whether Desktop Window Manager (DWM) composition is enabled.
#cfg(platform="windows")
pub fn is_composition_enabled() -> Bool {
  let buf = Bytes::make(4, b'\x00')
  let hr = dwm_is_composition_enabled(buf)
  if @Win32Runtime.hresult_ok(hr) {
    @Win32Runtime.read_i32_le(buf, 0) != 0
  } else {
    false
  }
}

///|
#cfg(not(platform="windows"))
pub fn is_composition_enabled() -> Bool {
  false
}

///|
/// Enable or disable DWM immersive dark mode (`DWMWA_USE_IMMERSIVE_DARK_MODE`)
/// on the given top-level window.
#cfg(platform="windows")
pub fn set_window_dark_mode(
  hwnd : UInt64,
  dark : Bool,
) -> Unit raise @Win32Runtime.Win32Failure {
  let arr = FixedArray::make(4, b'\x00')
  @Win32Runtime.write_i32_le(arr, 0, if dark { 1 } else { 0 })
  let buf = Bytes::from_array(arr)
  let hr = dwm_set_window_attribute(
    hwnd,
    DWMWA_USE_IMMERSIVE_DARK_MODE.reinterpret_as_uint(),
    @Win32Runtime.bytes_ptr(buf),
    4U,
  )
  @Win32Runtime.keep_alive(buf)
  @Win32Runtime.check_hresult(hr)
}

///|
#cfg(not(platform="windows"))
pub fn set_window_dark_mode(
  hwnd : UInt64,
  dark : Bool,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(hwnd)
  ignore(dark)
  @Win32Runtime.check_hresult(0x80004001U.reinterpret_as_int())
}

///|
/// Set a DWM window attribute on `hwnd` (`DwmSetWindowAttribute`).
#cfg(platform="windows")
pub fn set_window_attribute(
  hwnd : UInt64,
  dw_attribute : UInt32,
  pv_attribute : UInt64,
  cb_attribute : UInt32,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    dwm_set_window_attribute(hwnd, dw_attribute, pv_attribute, cb_attribute),
  )
}

///|
#cfg(not(platform="windows"))
pub fn set_window_attribute(
  hwnd : UInt64,
  dw_attribute : UInt32,
  pv_attribute : UInt64,
  cb_attribute : UInt32,
) -> Result[Unit, Int32] {
  ignore(hwnd)
  ignore(dw_attribute)
  ignore(pv_attribute)
  ignore(cb_attribute)
  Ok(())
}

///|
/// Unregister a DWM thumbnail relationship (`DwmUnregisterThumbnail`).
#cfg(platform="windows")
pub fn unregister_thumbnail(h_thumbnail_id : Int64) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(dwm_unregister_thumbnail(h_thumbnail_id))
}

///|
#cfg(not(platform="windows"))
pub fn unregister_thumbnail(h_thumbnail_id : Int64) -> Result[Unit, Int32] {
  ignore(h_thumbnail_id)
  Ok(())
}

///| Deepen additions

///|
/// Enable or disable blur-behind effect on `h_wnd` (`DwmEnableBlurBehindWindow`).
#cfg(platform="windows")
pub fn enable_blur_behind_window(
  h_wnd : UInt64,
  p_blur_behind : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    dwm_enable_blur_behind_window(h_wnd, p_blur_behind),
  )
}

///|
#cfg(not(platform="windows"))
pub fn enable_blur_behind_window(
  h_wnd : UInt64,
  p_blur_behind : Bytes,
) -> Result[Unit, Int32] {
  ignore(h_wnd)
  ignore(p_blur_behind)
  Ok(())
}

///|
/// Default DWM window procedure for non-client hit testing and caption handling (`DwmDefWindowProc`).
#cfg(platform="windows")
pub fn def_window_proc(
  h_wnd : UInt64,
  msg : UInt32,
  w_param : UInt64,
  l_param : Int64,
  pl_result : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    dwm_def_window_proc(h_wnd, msg, w_param, l_param, pl_result),
  )
}

///|
#cfg(not(platform="windows"))
pub fn def_window_proc(
  h_wnd : UInt64,
  msg : UInt32,
  w_param : UInt64,
  l_param : Int64,
  pl_result : Bytes,
) -> Result[Unit, Int32] {
  ignore(h_wnd)
  ignore(msg)
  ignore(w_param)
  ignore(l_param)
  ignore(pl_result)
  Ok(())
}

///|
/// Register a DWM thumbnail link between `hwnd_destination` and `hwnd_source` (`DwmRegisterThumbnail`).
#cfg(platform="windows")
pub fn register_thumbnail(
  hwnd_destination : UInt64,
  hwnd_source : UInt64,
  ph_thumbnail_id : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    dwm_register_thumbnail(hwnd_destination, hwnd_source, ph_thumbnail_id),
  )
}

///|
#cfg(not(platform="windows"))
pub fn register_thumbnail(
  hwnd_destination : UInt64,
  hwnd_source : UInt64,
  ph_thumbnail_id : Bytes,
) -> Result[Unit, Int32] {
  ignore(hwnd_destination)
  ignore(hwnd_source)
  ignore(ph_thumbnail_id)
  Ok(())
}

///|
/// Query the source size of a registered DWM thumbnail (`DwmQueryThumbnailSourceSize`).
#cfg(platform="windows")
pub fn query_thumbnail_source_size(
  h_thumbnail : Int64,
  p_size : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    dwm_query_thumbnail_source_size(h_thumbnail, p_size),
  )
}

///|
#cfg(not(platform="windows"))
pub fn query_thumbnail_source_size(
  h_thumbnail : Int64,
  p_size : Bytes,
) -> Result[Unit, Int32] {
  ignore(h_thumbnail)
  ignore(p_size)
  Ok(())
}

///|
/// Update properties of a registered DWM thumbnail (`DwmUpdateThumbnailProperties`).
#cfg(platform="windows")
pub fn update_thumbnail_properties(
  h_thumbnail_id : Int64,
  ptn_properties : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    dwm_update_thumbnail_properties(h_thumbnail_id, ptn_properties),
  )
}

///|
#cfg(not(platform="windows"))
pub fn update_thumbnail_properties(
  h_thumbnail_id : Int64,
  ptn_properties : Bytes,
) -> Result[Unit, Int32] {
  ignore(h_thumbnail_id)
  ignore(ptn_properties)
  Ok(())
}

///|
/// Retrieve DWM transport attributes for remoting/session state (`DwmGetTransportAttributes`).
#cfg(platform="windows")
pub fn get_transport_attributes(
  pf_is_remoting : Bytes,
  pf_is_connected : Bytes,
  p_dw_generation : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    dwm_get_transport_attributes(
      pf_is_remoting, pf_is_connected, p_dw_generation,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn get_transport_attributes(
  pf_is_remoting : Bytes,
  pf_is_connected : Bytes,
  p_dw_generation : Bytes,
) -> Result[Unit, Int32] {
  ignore(pf_is_remoting)
  ignore(pf_is_connected)
  ignore(p_dw_generation)
  Ok(())
}

///|
/// Coordinate transition animation for an owned window (`DwmTransitionOwnedWindow`).
#cfg(platform="windows")
pub fn transition_owned_window(
  hwnd : UInt64,
  target : Int32,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(dwm_transition_owned_window(hwnd, target))
}

///|
#cfg(not(platform="windows"))
pub fn transition_owned_window(
  hwnd : UInt64,
  target : Int32,
) -> Result[Unit, Int32] {
  ignore(hwnd)
  ignore(target)
  Ok(())
}

///|
/// Query unmet tab requirements for an application window (`DwmGetUnmetTabRequirements`).
#cfg(platform="windows")
pub fn get_unmet_tab_requirements(
  app_window : UInt64,
  value : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    dwm_get_unmet_tab_requirements(app_window, value),
  )
}

///|
#cfg(not(platform="windows"))
pub fn get_unmet_tab_requirements(
  app_window : UInt64,
  value : Bytes,
) -> Result[Unit, Int32] {
  ignore(app_window)
  ignore(value)
  Ok(())
}

///|
/// Set a static iconic thumbnail bitmap for `hwnd` (`DwmSetIconicThumbnail`).
#cfg(platform="windows")
pub fn set_iconic_thumbnail(
  hwnd : UInt64,
  hbmp : UInt64,
  dw_sit_flags : UInt32,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    dwm_set_iconic_thumbnail(hwnd, hbmp, dw_sit_flags),
  )
}

///|
#cfg(not(platform="windows"))
pub fn set_iconic_thumbnail(
  hwnd : UInt64,
  hbmp : UInt64,
  dw_sit_flags : UInt32,
) -> Result[Unit, Int32] {
  ignore(hwnd)
  ignore(hbmp)
  ignore(dw_sit_flags)
  Ok(())
}

///|
/// Set a static iconic live preview bitmap for `hwnd` (`DwmSetIconicLivePreviewBitmap`).
#cfg(platform="windows")
pub fn set_iconic_live_preview_bitmap(
  hwnd : UInt64,
  hbmp : UInt64,
  ppt_client : UInt64,
  dw_sit_flags : UInt32,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    dwm_set_iconic_live_preview_bitmap(hwnd, hbmp, ppt_client, dw_sit_flags),
  )
}

///|
#cfg(not(platform="windows"))
pub fn set_iconic_live_preview_bitmap(
  hwnd : UInt64,
  hbmp : UInt64,
  ppt_client : UInt64,
  dw_sit_flags : UInt32,
) -> Result[Unit, Int32] {
  ignore(hwnd)
  ignore(hbmp)
  ignore(ppt_client)
  ignore(dw_sit_flags)
  Ok(())
}
