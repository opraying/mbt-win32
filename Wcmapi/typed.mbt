///|
/// Typed helpers over Wcmapi sys bindings.
/// Typed `Result` wrappers over sys bindings.
#cfg(platform="windows")
pub fn try_wcm_free_memory(p_memory : UInt64) -> Unit {
  wcm_free_memory(p_memory)
}

///|
#cfg(not(platform="windows"))
pub fn try_wcm_free_memory(p_memory : UInt64) -> Unit {
  ignore(p_memory)
}

///|
#cfg(platform="windows")
pub fn try_wcm_get_profile_list(
  p_reserved : UInt64,
  pp_profile_list : Bytes,
) -> Result[Unit, UInt32] {
  let st = wcm_get_profile_list(p_reserved, pp_profile_list)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_wcm_get_profile_list(
  p_reserved : UInt64,
  pp_profile_list : Bytes,
) -> Result[Unit, UInt32] {
  ignore(p_reserved)
  ignore(pp_profile_list)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_wcm_query_property(
  p_interface : UInt64,
  str_profile_name : Bytes,
  property : Int32,
  p_reserved : UInt64,
  pdw_data_size : Bytes,
  pp_data : Bytes,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(str_profile_name)
  let st = wcm_query_property(
    p_interface,
    @Win32Runtime.wide_cstr_ptr(str_profile_name),
    property,
    p_reserved,
    pdw_data_size,
    pp_data,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_wcm_query_property(
  p_interface : UInt64,
  str_profile_name : Bytes,
  property : Int32,
  p_reserved : UInt64,
  pdw_data_size : Bytes,
  pp_data : Bytes,
) -> Result[Unit, UInt32] {
  ignore(p_interface)
  ignore(str_profile_name)
  ignore(property)
  ignore(p_reserved)
  ignore(pdw_data_size)
  ignore(pp_data)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_wcm_set_profile_list(
  p_profile_list : Bytes,
  dw_position : UInt32,
  f_ignore_unknown_profiles : Int32,
  p_reserved : UInt64,
) -> Result[Unit, UInt32] {
  let st = wcm_set_profile_list(
    p_profile_list, dw_position, f_ignore_unknown_profiles, p_reserved,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_wcm_set_profile_list(
  p_profile_list : Bytes,
  dw_position : UInt32,
  f_ignore_unknown_profiles : Int32,
  p_reserved : UInt64,
) -> Result[Unit, UInt32] {
  ignore(p_profile_list)
  ignore(dw_position)
  ignore(f_ignore_unknown_profiles)
  ignore(p_reserved)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_wcm_set_property(
  p_interface : UInt64,
  str_profile_name : Bytes,
  property : Int32,
  p_reserved : UInt64,
  dw_data_size : UInt32,
  pb_data : UInt64,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(str_profile_name)
  let st = wcm_set_property(
    p_interface,
    @Win32Runtime.wide_cstr_ptr(str_profile_name),
    property,
    p_reserved,
    dw_data_size,
    pb_data,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_wcm_set_property(
  p_interface : UInt64,
  str_profile_name : Bytes,
  property : Int32,
  p_reserved : UInt64,
  dw_data_size : UInt32,
  pb_data : UInt64,
) -> Result[Unit, UInt32] {
  ignore(p_interface)
  ignore(str_profile_name)
  ignore(property)
  ignore(p_reserved)
  ignore(dw_data_size)
  ignore(pb_data)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_on_demand_get_routing_hint(
  host_name : UInt64,
  interface_index : Bytes,
) -> Result[Unit, Int32] {
  let st = on_demand_get_routing_hint(host_name, interface_index)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_on_demand_get_routing_hint(
  host_name : UInt64,
  interface_index : Bytes,
) -> Result[Unit, Int32] {
  ignore(host_name)
  ignore(interface_index)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_on_demand_register_notification(
  callback : UInt64,
  callback_context : UInt64,
  registration_handle : Bytes,
) -> Result[Unit, Int32] {
  let st = on_demand_register_notification(
    callback, callback_context, registration_handle,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_on_demand_register_notification(
  callback : UInt64,
  callback_context : UInt64,
  registration_handle : Bytes,
) -> Result[Unit, Int32] {
  ignore(callback)
  ignore(callback_context)
  ignore(registration_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_on_demand_un_register_notification(
  registration_handle : UInt64,
) -> Result[Unit, Int32] {
  let st = on_demand_un_register_notification(registration_handle)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_on_demand_un_register_notification(
  registration_handle : UInt64,
) -> Result[Unit, Int32] {
  ignore(registration_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_get_network_connectivity_hint(
  connectivity_hint : Bytes,
) -> Result[Unit, UInt32] {
  // Lazy binding (newer than the floor): a missing export is
  // ERROR_OLD_WIN_VERSION (1150).
  let st = get_network_connectivity_hint(connectivity_hint) catch {
    _ => return Err(1150U)
  }
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_get_network_connectivity_hint(
  connectivity_hint : Bytes,
) -> Result[Unit, UInt32] {
  ignore(connectivity_hint)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_get_network_connectivity_hint_for_interface(
  interface_index : UInt32,
  connectivity_hint : Bytes,
) -> Result[Unit, UInt32] {
  let st = get_network_connectivity_hint_for_interface(
    interface_index, connectivity_hint,
  ) catch {
    _ => return Err(1150U)
  }
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_get_network_connectivity_hint_for_interface(
  interface_index : UInt32,
  connectivity_hint : Bytes,
) -> Result[Unit, UInt32] {
  ignore(interface_index)
  ignore(connectivity_hint)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_notify_network_connectivity_hint_change(
  callback : UInt64,
  caller_context : UInt64,
  initial_notification : Byte,
  notification_handle : Bytes,
) -> Result[Unit, UInt32] {
  let st = notify_network_connectivity_hint_change(
    callback, caller_context, initial_notification, notification_handle,
  ) catch {
    _ => return Err(1150U)
  }
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_notify_network_connectivity_hint_change(
  callback : UInt64,
  caller_context : UInt64,
  initial_notification : Byte,
  notification_handle : Bytes,
) -> Result[Unit, UInt32] {
  ignore(callback)
  ignore(caller_context)
  ignore(initial_notification)
  ignore(notification_handle)
  Ok(())
}
