///|
/// Typed helpers over Restartmanager sys bindings.
#cfg(platform="windows")
pub fn add_filter(
  dw_session_handle : UInt32,
  str_module_name : UInt64,
  p_process : UInt64,
  str_service_short_name : UInt64,
  filter_action : Int32,
) -> Result[Unit, UInt32] {
  let st = rm_add_filter(
    dw_session_handle, str_module_name, p_process, str_service_short_name, filter_action,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn add_filter(
  dw_session_handle : UInt32,
  str_module_name : UInt64,
  p_process : UInt64,
  str_service_short_name : UInt64,
  filter_action : Int32,
) -> Result[Unit, UInt32] {
  ignore(dw_session_handle)
  ignore(str_module_name)
  ignore(p_process)
  ignore(str_service_short_name)
  ignore(filter_action)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn cancel_current_task(dw_session_handle : UInt32) -> Result[Unit, UInt32] {
  let st = rm_cancel_current_task(dw_session_handle)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn cancel_current_task(dw_session_handle : UInt32) -> Result[Unit, UInt32] {
  ignore(dw_session_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn end_session(dw_session_handle : UInt32) -> Result[Unit, UInt32] {
  let st = rm_end_session(dw_session_handle)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn end_session(dw_session_handle : UInt32) -> Result[Unit, UInt32] {
  ignore(dw_session_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_filter_list(
  dw_session_handle : UInt32,
  pb_filter_buf : UInt64,
  cb_filter_buf : UInt32,
  cb_filter_buf_needed : Bytes,
) -> Result[Unit, UInt32] {
  let st = rm_get_filter_list(
    dw_session_handle, pb_filter_buf, cb_filter_buf, cb_filter_buf_needed,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn get_filter_list(
  dw_session_handle : UInt32,
  pb_filter_buf : UInt64,
  cb_filter_buf : UInt32,
  cb_filter_buf_needed : Bytes,
) -> Result[Unit, UInt32] {
  ignore(dw_session_handle)
  ignore(pb_filter_buf)
  ignore(cb_filter_buf)
  ignore(cb_filter_buf_needed)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_list(
  dw_session_handle : UInt32,
  pn_proc_info_needed : Bytes,
  pn_proc_info : Bytes,
  rg_affected_apps : UInt64,
  lpdw_reboot_reasons : Bytes,
) -> Result[Unit, UInt32] {
  let st = rm_get_list(
    dw_session_handle, pn_proc_info_needed, pn_proc_info, rg_affected_apps, lpdw_reboot_reasons,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn get_list(
  dw_session_handle : UInt32,
  pn_proc_info_needed : Bytes,
  pn_proc_info : Bytes,
  rg_affected_apps : UInt64,
  lpdw_reboot_reasons : Bytes,
) -> Result[Unit, UInt32] {
  ignore(dw_session_handle)
  ignore(pn_proc_info_needed)
  ignore(pn_proc_info)
  ignore(rg_affected_apps)
  ignore(lpdw_reboot_reasons)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn join_session(
  p_session_handle : Bytes,
  str_session_key : UInt64,
) -> Result[Unit, UInt32] {
  let st = rm_join_session(p_session_handle, str_session_key)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn join_session(
  p_session_handle : Bytes,
  str_session_key : UInt64,
) -> Result[Unit, UInt32] {
  ignore(p_session_handle)
  ignore(str_session_key)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn register_resources(
  dw_session_handle : UInt32,
  n_files : UInt32,
  rgs_file_names : UInt64,
  n_applications : UInt32,
  rg_applications : UInt64,
  n_services : UInt32,
  rgs_service_names : UInt64,
) -> Result[Unit, UInt32] {
  let st = rm_register_resources(
    dw_session_handle, n_files, rgs_file_names, n_applications, rg_applications,
    n_services, rgs_service_names,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn register_resources(
  dw_session_handle : UInt32,
  n_files : UInt32,
  rgs_file_names : UInt64,
  n_applications : UInt32,
  rg_applications : UInt64,
  n_services : UInt32,
  rgs_service_names : UInt64,
) -> Result[Unit, UInt32] {
  ignore(dw_session_handle)
  ignore(n_files)
  ignore(rgs_file_names)
  ignore(n_applications)
  ignore(rg_applications)
  ignore(n_services)
  ignore(rgs_service_names)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn remove_filter(
  dw_session_handle : UInt32,
  str_module_name : UInt64,
  p_process : UInt64,
  str_service_short_name : UInt64,
) -> Result[Unit, UInt32] {
  let st = rm_remove_filter(
    dw_session_handle, str_module_name, p_process, str_service_short_name,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn remove_filter(
  dw_session_handle : UInt32,
  str_module_name : UInt64,
  p_process : UInt64,
  str_service_short_name : UInt64,
) -> Result[Unit, UInt32] {
  ignore(dw_session_handle)
  ignore(str_module_name)
  ignore(p_process)
  ignore(str_service_short_name)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn restart(
  dw_session_handle : UInt32,
  dw_restart_flags : UInt32,
  fn_status : UInt64,
) -> Result[Unit, UInt32] {
  let st = rm_restart(dw_session_handle, dw_restart_flags, fn_status)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn restart(
  dw_session_handle : UInt32,
  dw_restart_flags : UInt32,
  fn_status : UInt64,
) -> Result[Unit, UInt32] {
  ignore(dw_session_handle)
  ignore(dw_restart_flags)
  ignore(fn_status)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn shutdown(
  dw_session_handle : UInt32,
  l_action_flags : UInt32,
  fn_status : UInt64,
) -> Result[Unit, UInt32] {
  let st = rm_shutdown(dw_session_handle, l_action_flags, fn_status)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn shutdown(
  dw_session_handle : UInt32,
  l_action_flags : UInt32,
  fn_status : UInt64,
) -> Result[Unit, UInt32] {
  ignore(dw_session_handle)
  ignore(l_action_flags)
  ignore(fn_status)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn start_session(
  p_session_handle : Bytes,
  dw_session_flags : UInt32,
  str_session_key : UInt64,
) -> Result[Unit, UInt32] {
  let st = rm_start_session(p_session_handle, dw_session_flags, str_session_key)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn start_session(
  p_session_handle : Bytes,
  dw_session_flags : UInt32,
  str_session_key : UInt64,
) -> Result[Unit, UInt32] {
  ignore(p_session_handle)
  ignore(dw_session_flags)
  ignore(str_session_key)
  Ok(())
}
