///|
/// Typed helpers over Uxtheme sys bindings.
/// HRESULT → `result_from_hresult`; theme queries → `Bool`; HTHEME is opaque `UInt64`.
#cfg(platform="windows")
#deprecated("use `buffered_paint_init`")
pub fn try_buffered_paint_init() -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(buffered_paint_init_sys())
}

///|
#cfg(not(platform="windows"))
#deprecated("use `buffered_paint_init`")
pub fn try_buffered_paint_init() -> Result[Unit, Int32] {
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `buffered_paint_un_init`")
pub fn try_buffered_paint_un_init() -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(buffered_paint_un_init_sys())
}

///|
#cfg(not(platform="windows"))
#deprecated("use `buffered_paint_un_init`")
pub fn try_buffered_paint_un_init() -> Result[Unit, Int32] {
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `close_theme_data`")
pub fn try_close_theme_data(h_theme : UInt64) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(close_theme_data_sys(h_theme))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `close_theme_data`")
pub fn try_close_theme_data(h_theme : UInt64) -> Result[Unit, Int32] {
  ignore(h_theme)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn window_theme(hwnd : UInt64) -> UInt64 {
  get_window_theme(hwnd)
}

///|
#cfg(not(platform="windows"))
pub fn window_theme(hwnd : UInt64) -> UInt64 {
  ignore(hwnd)
  0UL
}

///|
#cfg(platform="windows")
pub fn app_themed() -> Bool {
  @Win32Runtime.bool_from_win32(is_app_themed())
}

///|
#cfg(not(platform="windows"))
pub fn app_themed() -> Bool {
  false
}

///|
#cfg(platform="windows")
pub fn theme_active() -> Bool {
  @Win32Runtime.bool_from_win32(is_theme_active())
}

///|
#cfg(not(platform="windows"))
pub fn theme_active() -> Bool {
  false
}

///|
#cfg(platform="windows")
pub fn theme_background_partially_transparent(
  h_theme : UInt64,
  i_part_id : Int32,
  i_state_id : Int32,
) -> Bool {
  @Win32Runtime.bool_from_win32(
    is_theme_background_partially_transparent(h_theme, i_part_id, i_state_id),
  )
}

///|
#cfg(not(platform="windows"))
pub fn theme_background_partially_transparent(
  h_theme : UInt64,
  i_part_id : Int32,
  i_state_id : Int32,
) -> Bool {
  ignore(h_theme)
  ignore(i_part_id)
  ignore(i_state_id)
  false
}

///|
#cfg(platform="windows")
pub fn theme_part_defined(
  h_theme : UInt64,
  i_part_id : Int32,
  i_state_id : Int32,
) -> Bool {
  @Win32Runtime.bool_from_win32(
    is_theme_part_defined(h_theme, i_part_id, i_state_id),
  )
}

///|
#cfg(not(platform="windows"))
pub fn theme_part_defined(
  h_theme : UInt64,
  i_part_id : Int32,
  i_state_id : Int32,
) -> Bool {
  ignore(h_theme)
  ignore(i_part_id)
  ignore(i_state_id)
  false
}

///|
#cfg(platform="windows")
#deprecated("use `open_theme_data`")
pub fn try_open_theme_data(
  hwnd : UInt64,
  class_list_w_z : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(class_list_w_z)
  @Win32Runtime.result_from_handle(
    open_theme_data_sys(hwnd, @Win32Runtime.wide_cstr_ptr(class_list_w_z)),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `open_theme_data`")
pub fn try_open_theme_data(
  hwnd : UInt64,
  class_list_w_z : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(hwnd)
  ignore(class_list_w_z)
  Ok(0UL)
}

///|
#cfg(platform="windows")
#deprecated("use `set_window_theme`")
pub fn try_set_window_theme(
  hwnd : UInt64,
  sub_app_name_w_z : Bytes,
  sub_id_list_w_z : Bytes,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(sub_app_name_w_z)
  defer @Win32Runtime.keep_alive(sub_id_list_w_z)
  @Win32Runtime.result_from_hresult(
    set_window_theme_sys(
      hwnd,
      @Win32Runtime.wide_cstr_ptr(sub_app_name_w_z),
      @Win32Runtime.wide_cstr_ptr(sub_id_list_w_z),
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `set_window_theme`")
pub fn try_set_window_theme(
  hwnd : UInt64,
  sub_app_name_w_z : Bytes,
  sub_id_list_w_z : Bytes,
) -> Result[Unit, Int32] {
  ignore(hwnd)
  ignore(sub_app_name_w_z)
  ignore(sub_id_list_w_z)
  Ok(())
}

///|
/// Deepen additions
#cfg(platform="windows")
#deprecated("use `open_theme_data_ex`")
pub fn try_open_theme_data_ex(
  hwnd : UInt64,
  class_list_w_z : Bytes,
  dw_flags : UInt32,
) -> UInt64 {
  defer @Win32Runtime.keep_alive(class_list_w_z)
  open_theme_data_ex_sys(
    hwnd,
    @Win32Runtime.wide_cstr_ptr(class_list_w_z),
    dw_flags,
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `open_theme_data_ex`")
pub fn try_open_theme_data_ex(
  hwnd : UInt64,
  class_list_w_z : Bytes,
  dw_flags : UInt32,
) -> UInt64 {
  ignore(hwnd)
  ignore(class_list_w_z)
  ignore(dw_flags)
  0UL
}

///|
#cfg(platform="windows")
#deprecated("use `open_theme_data_for_dpi`")
pub fn try_open_theme_data_for_dpi(
  hwnd : UInt64,
  class_list_w_z : Bytes,
  dpi : UInt32,
) -> UInt64 {
  defer @Win32Runtime.keep_alive(class_list_w_z)
  open_theme_data_for_dpi_sys(
    hwnd,
    @Win32Runtime.wide_cstr_ptr(class_list_w_z),
    dpi,
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `open_theme_data_for_dpi`")
pub fn try_open_theme_data_for_dpi(
  hwnd : UInt64,
  class_list_w_z : Bytes,
  dpi : UInt32,
) -> UInt64 {
  ignore(hwnd)
  ignore(class_list_w_z)
  ignore(dpi)
  0UL
}

///|
#cfg(platform="windows")
#deprecated("use `get_theme_color`")
pub fn theme_color(
  h_theme : UInt64,
  i_part_id : Int32,
  i_state_id : Int32,
  i_prop_id : Int32,
  p_color : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    get_theme_color_sys(h_theme, i_part_id, i_state_id, i_prop_id, p_color),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_theme_color`")
pub fn theme_color(
  h_theme : UInt64,
  i_part_id : Int32,
  i_state_id : Int32,
  i_prop_id : Int32,
  p_color : Bytes,
) -> Result[Unit, Int32] {
  ignore(h_theme)
  ignore(i_part_id)
  ignore(i_state_id)
  ignore(i_prop_id)
  ignore(p_color)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_theme_bool`")
pub fn theme_bool(
  h_theme : UInt64,
  i_part_id : Int32,
  i_state_id : Int32,
  i_prop_id : Int32,
  pf_val : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    get_theme_bool_sys(h_theme, i_part_id, i_state_id, i_prop_id, pf_val),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_theme_bool`")
pub fn theme_bool(
  h_theme : UInt64,
  i_part_id : Int32,
  i_state_id : Int32,
  i_prop_id : Int32,
  pf_val : Bytes,
) -> Result[Unit, Int32] {
  ignore(h_theme)
  ignore(i_part_id)
  ignore(i_state_id)
  ignore(i_prop_id)
  ignore(pf_val)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_theme_int`")
pub fn theme_int(
  h_theme : UInt64,
  i_part_id : Int32,
  i_state_id : Int32,
  i_prop_id : Int32,
  pi_val : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    get_theme_int_sys(h_theme, i_part_id, i_state_id, i_prop_id, pi_val),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_theme_int`")
pub fn theme_int(
  h_theme : UInt64,
  i_part_id : Int32,
  i_state_id : Int32,
  i_prop_id : Int32,
  pi_val : Bytes,
) -> Result[Unit, Int32] {
  ignore(h_theme)
  ignore(i_part_id)
  ignore(i_state_id)
  ignore(i_prop_id)
  ignore(pi_val)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn theme_app_properties() -> UInt32 {
  get_theme_app_properties()
}

///|
#cfg(not(platform="windows"))
pub fn theme_app_properties() -> UInt32 {
  0
}

///|
#cfg(platform="windows")
pub fn apply_theme_app_properties(dw_flags : UInt32) -> Unit {
  set_theme_app_properties(dw_flags)
}

///|
#cfg(not(platform="windows"))
pub fn apply_theme_app_properties(dw_flags : UInt32) -> Unit {
  ignore(dw_flags)
}

///|
#cfg(platform="windows")
#deprecated("use `enable_theming`")
pub fn try_enable_theming(f_enable : Int32) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(enable_theming_sys(f_enable))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `enable_theming`")
pub fn try_enable_theming(f_enable : Int32) -> Result[Unit, Int32] {
  ignore(f_enable)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `draw_theme_parent_background`")
pub fn try_draw_theme_parent_background(
  hwnd : UInt64,
  hdc : UInt64,
  prc : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    draw_theme_parent_background_sys(hwnd, hdc, prc),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `draw_theme_parent_background`")
pub fn try_draw_theme_parent_background(
  hwnd : UInt64,
  hdc : UInt64,
  prc : UInt64,
) -> Result[Unit, Int32] {
  ignore(hwnd)
  ignore(hdc)
  ignore(prc)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn theme_dialog_texture_enabled(hwnd : UInt64) -> Bool {
  @Win32Runtime.bool_from_win32(is_theme_dialog_texture_enabled(hwnd))
}

///|
#cfg(not(platform="windows"))
pub fn theme_dialog_texture_enabled(hwnd : UInt64) -> Bool {
  ignore(hwnd)
  false
}

///|
#cfg(platform="windows")
pub fn theme_sys_bool(h_theme : UInt64, i_bool_id : Int32) -> Bool {
  @Win32Runtime.bool_from_win32(get_theme_sys_bool(h_theme, i_bool_id))
}

///|
#cfg(not(platform="windows"))
pub fn theme_sys_bool(h_theme : UInt64, i_bool_id : Int32) -> Bool {
  ignore(h_theme)
  ignore(i_bool_id)
  false
}

///|
#cfg(platform="windows")
pub fn theme_sys_color(h_theme : UInt64, i_color_id : Int32) -> UInt32 {
  get_theme_sys_color(h_theme, i_color_id)
}

///|
#cfg(not(platform="windows"))
pub fn theme_sys_color(h_theme : UInt64, i_color_id : Int32) -> UInt32 {
  ignore(h_theme)
  ignore(i_color_id)
  0
}
