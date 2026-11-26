///|
/// Typed helpers over Cfgmgr32 sys bindings.
/// `CONFIGRET` (`0` = `CR_SUCCESS`) → `Result[Unit, Int32]`.
#cfg(platform="windows")
fn result_from_configret(cr : Int32) -> Result[Unit, Int32] {
  if cr == 0 {
    Ok(())
  } else {
    Err(cr)
  }
}

///|
#cfg(platform="windows")
pub fn wait_no_pending_install_events(dw_timeout : UInt32) -> UInt32 {
  cmp_wait_no_pending_install_events(dw_timeout)
}

///|
#cfg(not(platform="windows"))
pub fn wait_no_pending_install_events(dw_timeout : UInt32) -> UInt32 {
  ignore(dw_timeout)
  0U
}

///|
#cfg(platform="windows")
pub fn map_cr_to_win32_err(
  cm_return_code : UInt32,
  default_err : UInt32,
) -> UInt32 {
  cm_map_cr_to_win32_err(cm_return_code, default_err)
}

///|
#cfg(not(platform="windows"))
pub fn map_cr_to_win32_err(
  cm_return_code : UInt32,
  default_err : UInt32,
) -> UInt32 {
  ignore(cm_return_code)
  ignore(default_err)
  0U
}

///|
#cfg(platform="windows")
#deprecated("use `cm_disable_dev_node`")
pub fn try_disable_dev_node(
  dn_dev_inst : UInt32,
  ul_flags : UInt32,
) -> Result[Unit, Int32] {
  result_from_configret(
    cm_disable_dev_node_sys(dn_dev_inst, ul_flags).reinterpret_as_int(),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cm_disable_dev_node`")
pub fn try_disable_dev_node(
  dn_dev_inst : UInt32,
  ul_flags : UInt32,
) -> Result[Unit, Int32] {
  ignore(dn_dev_inst)
  ignore(ul_flags)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cm_enable_dev_node`")
pub fn try_enable_dev_node(
  dn_dev_inst : UInt32,
  ul_flags : UInt32,
) -> Result[Unit, Int32] {
  result_from_configret(
    cm_enable_dev_node_sys(dn_dev_inst, ul_flags).reinterpret_as_int(),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cm_enable_dev_node`")
pub fn try_enable_dev_node(
  dn_dev_inst : UInt32,
  ul_flags : UInt32,
) -> Result[Unit, Int32] {
  ignore(dn_dev_inst)
  ignore(ul_flags)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cm_get_child`")
pub fn try_get_child(
  pdn_dev_inst : Bytes,
  dn_dev_inst : UInt32,
  ul_flags : UInt32,
) -> Result[Unit, Int32] {
  result_from_configret(
    cm_get_child_sys(pdn_dev_inst, dn_dev_inst, ul_flags).reinterpret_as_int(),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cm_get_child`")
pub fn try_get_child(
  pdn_dev_inst : Bytes,
  dn_dev_inst : UInt32,
  ul_flags : UInt32,
) -> Result[Unit, Int32] {
  ignore(pdn_dev_inst)
  ignore(dn_dev_inst)
  ignore(ul_flags)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cm_get_parent`")
pub fn try_get_parent(
  pdn_dev_inst : Bytes,
  dn_dev_inst : UInt32,
  ul_flags : UInt32,
) -> Result[Unit, Int32] {
  result_from_configret(
    cm_get_parent_sys(pdn_dev_inst, dn_dev_inst, ul_flags).reinterpret_as_int(),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cm_get_parent`")
pub fn try_get_parent(
  pdn_dev_inst : Bytes,
  dn_dev_inst : UInt32,
  ul_flags : UInt32,
) -> Result[Unit, Int32] {
  ignore(pdn_dev_inst)
  ignore(dn_dev_inst)
  ignore(ul_flags)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cm_get_sibling`")
pub fn try_get_sibling(
  pdn_dev_inst : Bytes,
  dn_dev_inst : UInt32,
  ul_flags : UInt32,
) -> Result[Unit, Int32] {
  result_from_configret(
    cm_get_sibling_sys(pdn_dev_inst, dn_dev_inst, ul_flags).reinterpret_as_int(),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cm_get_sibling`")
pub fn try_get_sibling(
  pdn_dev_inst : Bytes,
  dn_dev_inst : UInt32,
  ul_flags : UInt32,
) -> Result[Unit, Int32] {
  ignore(pdn_dev_inst)
  ignore(dn_dev_inst)
  ignore(ul_flags)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cm_get_depth`")
pub fn try_get_depth(
  pul_depth : Bytes,
  dn_dev_inst : UInt32,
  ul_flags : UInt32,
) -> Result[Unit, Int32] {
  result_from_configret(
    cm_get_depth_sys(pul_depth, dn_dev_inst, ul_flags).reinterpret_as_int(),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cm_get_depth`")
pub fn try_get_depth(
  pul_depth : Bytes,
  dn_dev_inst : UInt32,
  ul_flags : UInt32,
) -> Result[Unit, Int32] {
  ignore(pul_depth)
  ignore(dn_dev_inst)
  ignore(ul_flags)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cm_get_device_idw`")
pub fn try_get_device_id_w(
  dn_dev_inst : UInt32,
  buffer : UInt64,
  buffer_len : UInt32,
  ul_flags : UInt32,
) -> Result[Unit, Int32] {
  result_from_configret(
    cm_get_device_idw_sys(dn_dev_inst, buffer, buffer_len, ul_flags).reinterpret_as_int(),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cm_get_device_idw`")
pub fn try_get_device_id_w(
  dn_dev_inst : UInt32,
  buffer : UInt64,
  buffer_len : UInt32,
  ul_flags : UInt32,
) -> Result[Unit, Int32] {
  ignore(dn_dev_inst)
  ignore(buffer)
  ignore(buffer_len)
  ignore(ul_flags)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cm_get_device_id_size`")
pub fn try_get_device_id_size(
  pul_len : Bytes,
  dn_dev_inst : UInt32,
  ul_flags : UInt32,
) -> Result[Unit, Int32] {
  result_from_configret(
    cm_get_device_id_size_sys(pul_len, dn_dev_inst, ul_flags).reinterpret_as_int(),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cm_get_device_id_size`")
pub fn try_get_device_id_size(
  pul_len : Bytes,
  dn_dev_inst : UInt32,
  ul_flags : UInt32,
) -> Result[Unit, Int32] {
  ignore(pul_len)
  ignore(dn_dev_inst)
  ignore(ul_flags)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cm_is_dock_station_present`")
pub fn try_is_dock_station_present(pb_present : Bytes) -> Result[Unit, Int32] {
  result_from_configret(
    cm_is_dock_station_present_sys(pb_present).reinterpret_as_int(),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cm_is_dock_station_present`")
pub fn try_is_dock_station_present(pb_present : Bytes) -> Result[Unit, Int32] {
  ignore(pb_present)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cm_locate_dev_node`")
pub fn try_locate_dev_node_w(
  pdn_dev_inst : Bytes,
  device_id_w_z : Bytes,
  ul_flags : UInt32,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(device_id_w_z)
  result_from_configret(
    cm_locate_dev_node_w(
      pdn_dev_inst,
      @Win32Runtime.wide_cstr_ptr(device_id_w_z),
      ul_flags,
    ).reinterpret_as_int(),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cm_locate_dev_node`")
pub fn try_locate_dev_node_w(
  pdn_dev_inst : Bytes,
  device_id_w_z : Bytes,
  ul_flags : UInt32,
) -> Result[Unit, Int32] {
  ignore(pdn_dev_inst)
  ignore(device_id_w_z)
  ignore(ul_flags)
  Ok(())
}

///|
/// Deepen additions
#cfg(platform="windows")
#deprecated("use `cm_locate_dev_node`")
pub fn locate_dev_node_a(
  pdn_dev_inst : Bytes,
  p_device_id : UInt64,
  ul_flags : UInt32,
) -> Result[Unit, Int32] {
  let st = cm_locate_dev_node_a(pdn_dev_inst, p_device_id, ul_flags)
  if st == 0 {
    Ok(())
  } else {
    Err(st.reinterpret_as_int())
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cm_locate_dev_node`")
pub fn locate_dev_node_a(
  pdn_dev_inst : Bytes,
  p_device_id : UInt64,
  ul_flags : UInt32,
) -> Result[Unit, Int32] {
  ignore(pdn_dev_inst)
  ignore(p_device_id)
  ignore(ul_flags)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cm_get_device_ida`")
pub fn get_device_ida(
  dn_dev_inst : UInt32,
  buffer : UInt64,
  buffer_len : UInt32,
  ul_flags : UInt32,
) -> Result[Unit, Int32] {
  let st = cm_get_device_ida_sys(dn_dev_inst, buffer, buffer_len, ul_flags)
  if st == 0 {
    Ok(())
  } else {
    Err(st.reinterpret_as_int())
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cm_get_device_ida`")
pub fn get_device_ida(
  dn_dev_inst : UInt32,
  buffer : UInt64,
  buffer_len : UInt32,
  ul_flags : UInt32,
) -> Result[Unit, Int32] {
  ignore(dn_dev_inst)
  ignore(buffer)
  ignore(buffer_len)
  ignore(ul_flags)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cm_get_parent_ex`")
pub fn get_parent_ex(
  pdn_dev_inst : Bytes,
  dn_dev_inst : UInt32,
  ul_flags : UInt32,
  h_machine : Int64,
) -> Result[Unit, Int32] {
  let st = cm_get_parent_ex_sys(pdn_dev_inst, dn_dev_inst, ul_flags, h_machine)
  if st == 0 {
    Ok(())
  } else {
    Err(st.reinterpret_as_int())
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cm_get_parent_ex`")
pub fn get_parent_ex(
  pdn_dev_inst : Bytes,
  dn_dev_inst : UInt32,
  ul_flags : UInt32,
  h_machine : Int64,
) -> Result[Unit, Int32] {
  ignore(pdn_dev_inst)
  ignore(dn_dev_inst)
  ignore(ul_flags)
  ignore(h_machine)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cm_get_child_ex`")
pub fn get_child_ex(
  pdn_dev_inst : Bytes,
  dn_dev_inst : UInt32,
  ul_flags : UInt32,
  h_machine : Int64,
) -> Result[Unit, Int32] {
  let st = cm_get_child_ex_sys(pdn_dev_inst, dn_dev_inst, ul_flags, h_machine)
  if st == 0 {
    Ok(())
  } else {
    Err(st.reinterpret_as_int())
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cm_get_child_ex`")
pub fn get_child_ex(
  pdn_dev_inst : Bytes,
  dn_dev_inst : UInt32,
  ul_flags : UInt32,
  h_machine : Int64,
) -> Result[Unit, Int32] {
  ignore(pdn_dev_inst)
  ignore(dn_dev_inst)
  ignore(ul_flags)
  ignore(h_machine)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cm_get_sibling_ex`")
pub fn get_sibling_ex(
  pdn_dev_inst : Bytes,
  dn_dev_inst : UInt32,
  ul_flags : UInt32,
  h_machine : Int64,
) -> Result[Unit, Int32] {
  let st = cm_get_sibling_ex_sys(pdn_dev_inst, dn_dev_inst, ul_flags, h_machine)
  if st == 0 {
    Ok(())
  } else {
    Err(st.reinterpret_as_int())
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cm_get_sibling_ex`")
pub fn get_sibling_ex(
  pdn_dev_inst : Bytes,
  dn_dev_inst : UInt32,
  ul_flags : UInt32,
  h_machine : Int64,
) -> Result[Unit, Int32] {
  ignore(pdn_dev_inst)
  ignore(dn_dev_inst)
  ignore(ul_flags)
  ignore(h_machine)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cm_get_depth_ex`")
pub fn get_depth_ex(
  pul_depth : Bytes,
  dn_dev_inst : UInt32,
  ul_flags : UInt32,
  h_machine : Int64,
) -> Result[Unit, Int32] {
  let st = cm_get_depth_ex_sys(pul_depth, dn_dev_inst, ul_flags, h_machine)
  if st == 0 {
    Ok(())
  } else {
    Err(st.reinterpret_as_int())
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cm_get_depth_ex`")
pub fn get_depth_ex(
  pul_depth : Bytes,
  dn_dev_inst : UInt32,
  ul_flags : UInt32,
  h_machine : Int64,
) -> Result[Unit, Int32] {
  ignore(pul_depth)
  ignore(dn_dev_inst)
  ignore(ul_flags)
  ignore(h_machine)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cm_enable_dev_node_ex`")
pub fn enable_dev_node_ex(
  dn_dev_inst : UInt32,
  ul_flags : UInt32,
  h_machine : Int64,
) -> Result[Unit, Int32] {
  let st = cm_enable_dev_node_ex_sys(dn_dev_inst, ul_flags, h_machine)
  if st == 0 {
    Ok(())
  } else {
    Err(st.reinterpret_as_int())
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cm_enable_dev_node_ex`")
pub fn enable_dev_node_ex(
  dn_dev_inst : UInt32,
  ul_flags : UInt32,
  h_machine : Int64,
) -> Result[Unit, Int32] {
  ignore(dn_dev_inst)
  ignore(ul_flags)
  ignore(h_machine)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cm_disable_dev_node_ex`")
pub fn disable_dev_node_ex(
  dn_dev_inst : UInt32,
  ul_flags : UInt32,
  h_machine : Int64,
) -> Result[Unit, Int32] {
  let st = cm_disable_dev_node_ex_sys(dn_dev_inst, ul_flags, h_machine)
  if st == 0 {
    Ok(())
  } else {
    Err(st.reinterpret_as_int())
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cm_disable_dev_node_ex`")
pub fn disable_dev_node_ex(
  dn_dev_inst : UInt32,
  ul_flags : UInt32,
  h_machine : Int64,
) -> Result[Unit, Int32] {
  ignore(dn_dev_inst)
  ignore(ul_flags)
  ignore(h_machine)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cm_get_dev_node_status`")
pub fn get_dev_node_status(
  pul_status : Bytes,
  pul_problem_number : Bytes,
  dn_dev_inst : UInt32,
  ul_flags : UInt32,
) -> Result[Unit, Int32] {
  let st = cm_get_dev_node_status_sys(
    pul_status, pul_problem_number, dn_dev_inst, ul_flags,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st.reinterpret_as_int())
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cm_get_dev_node_status`")
pub fn get_dev_node_status(
  pul_status : Bytes,
  pul_problem_number : Bytes,
  dn_dev_inst : UInt32,
  ul_flags : UInt32,
) -> Result[Unit, Int32] {
  ignore(pul_status)
  ignore(pul_problem_number)
  ignore(dn_dev_inst)
  ignore(ul_flags)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cm_is_dock_station_present_ex`")
pub fn is_dock_station_present_ex(
  pb_present : Bytes,
  h_machine : Int64,
) -> Result[Unit, Int32] {
  let st = cm_is_dock_station_present_ex_sys(pb_present, h_machine)
  if st == 0 {
    Ok(())
  } else {
    Err(st.reinterpret_as_int())
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cm_is_dock_station_present_ex`")
pub fn is_dock_station_present_ex(
  pb_present : Bytes,
  h_machine : Int64,
) -> Result[Unit, Int32] {
  ignore(pb_present)
  ignore(h_machine)
  Ok(())
}
