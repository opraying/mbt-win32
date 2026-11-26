///|
/// Typed helpers over Evntrace sys bindings.
#cfg(platform="windows")
#deprecated("use `close_trace`")
pub fn try_close_trace(trace_handle : UInt64) -> Result[Unit, UInt32] {
  let st = close_trace_sys(trace_handle)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `close_trace`")
pub fn try_close_trace(trace_handle : UInt64) -> Result[Unit, UInt32] {
  ignore(trace_handle)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `control_trace`")
pub fn try_control_trace_w(
  trace_id : UInt64,
  instance_name : Bytes,
  properties : Bytes,
  control_code : UInt32,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(instance_name)
  let st = control_trace_w(
    trace_id,
    @Win32Runtime.wide_cstr_ptr(instance_name),
    properties,
    control_code,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `control_trace`")
pub fn try_control_trace_w(
  trace_id : UInt64,
  instance_name : Bytes,
  properties : Bytes,
  control_code : UInt32,
) -> Result[Unit, UInt32] {
  ignore(trace_id)
  ignore(instance_name)
  ignore(properties)
  ignore(control_code)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `enable_trace`")
pub fn try_enable_trace(
  enable : UInt32,
  enable_flag : UInt32,
  enable_level : UInt32,
  control_guid : Bytes,
  trace_id : UInt64,
) -> Result[Unit, UInt32] {
  let st = enable_trace_sys(
    enable, enable_flag, enable_level, control_guid, trace_id,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `enable_trace`")
pub fn try_enable_trace(
  enable : UInt32,
  enable_flag : UInt32,
  enable_level : UInt32,
  control_guid : Bytes,
  trace_id : UInt64,
) -> Result[Unit, UInt32] {
  ignore(enable)
  ignore(enable_flag)
  ignore(enable_level)
  ignore(control_guid)
  ignore(trace_id)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `flush_trace`")
pub fn try_flush_trace_w(
  trace_id : UInt64,
  instance_name : Bytes,
  properties : Bytes,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(instance_name)
  let st = flush_trace_w(
    trace_id,
    @Win32Runtime.wide_cstr_ptr(instance_name),
    properties,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `flush_trace`")
pub fn try_flush_trace_w(
  trace_id : UInt64,
  instance_name : Bytes,
  properties : Bytes,
) -> Result[Unit, UInt32] {
  ignore(trace_id)
  ignore(instance_name)
  ignore(properties)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_get_trace_enable_flags(
  trace_handle : UInt64,
) -> Result[Unit, UInt32] {
  let st = get_trace_enable_flags(trace_handle)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_get_trace_enable_flags(
  trace_handle : UInt64,
) -> Result[Unit, UInt32] {
  ignore(trace_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_get_trace_enable_level(trace_handle : UInt64) -> Byte {
  get_trace_enable_level(trace_handle)
}

///|
#cfg(not(platform="windows"))
pub fn try_get_trace_enable_level(trace_handle : UInt64) -> Byte {
  ignore(trace_handle)
  0
}

///|
#cfg(platform="windows")
pub fn try_get_trace_logger_handle(
  buffer : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_handle(get_trace_logger_handle(buffer))
}

///|
#cfg(not(platform="windows"))
pub fn try_get_trace_logger_handle(
  buffer : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(buffer)
  Ok(0UL)
}

///|
#cfg(platform="windows")
#deprecated("use `query_trace`")
pub fn try_query_trace_w(
  trace_id : UInt64,
  instance_name : Bytes,
  properties : Bytes,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(instance_name)
  let st = query_trace_w(
    trace_id,
    @Win32Runtime.wide_cstr_ptr(instance_name),
    properties,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `query_trace`")
pub fn try_query_trace_w(
  trace_id : UInt64,
  instance_name : Bytes,
  properties : Bytes,
) -> Result[Unit, UInt32] {
  ignore(trace_id)
  ignore(instance_name)
  ignore(properties)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `remove_trace_callback`")
pub fn try_remove_trace_callback(p_guid : Bytes) -> Result[Unit, UInt32] {
  let st = remove_trace_callback_sys(p_guid)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `remove_trace_callback`")
pub fn try_remove_trace_callback(p_guid : Bytes) -> Result[Unit, UInt32] {
  ignore(p_guid)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `start_trace`")
pub fn try_start_trace_w(
  trace_id : Bytes,
  instance_name : Bytes,
  properties : Bytes,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(instance_name)
  let st = start_trace_w(
    trace_id,
    @Win32Runtime.wide_cstr_ptr(instance_name),
    properties,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `start_trace`")
pub fn try_start_trace_w(
  trace_id : Bytes,
  instance_name : Bytes,
  properties : Bytes,
) -> Result[Unit, UInt32] {
  ignore(trace_id)
  ignore(instance_name)
  ignore(properties)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `stop_trace`")
pub fn try_stop_trace_w(
  trace_id : UInt64,
  instance_name : Bytes,
  properties : Bytes,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(instance_name)
  let st = stop_trace_w(
    trace_id,
    @Win32Runtime.wide_cstr_ptr(instance_name),
    properties,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `stop_trace`")
pub fn try_stop_trace_w(
  trace_id : UInt64,
  instance_name : Bytes,
  properties : Bytes,
) -> Result[Unit, UInt32] {
  ignore(trace_id)
  ignore(instance_name)
  ignore(properties)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_unregister_trace_guids(
  registration_handle : UInt64,
) -> Result[Unit, UInt32] {
  let st = unregister_trace_guids(registration_handle)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_unregister_trace_guids(
  registration_handle : UInt64,
) -> Result[Unit, UInt32] {
  ignore(registration_handle)
  Ok(())
}

///|
/// Deepen additions
#cfg(platform="windows")
#deprecated("use `control_trace`")
pub fn try_control_trace_a(
  trace_id : UInt64,
  instance_name : UInt64,
  properties : Bytes,
  control_code : UInt32,
) -> Result[Unit, UInt32] {
  let st = control_trace_a(trace_id, instance_name, properties, control_code)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `control_trace`")
pub fn try_control_trace_a(
  trace_id : UInt64,
  instance_name : UInt64,
  properties : Bytes,
  control_code : UInt32,
) -> Result[Unit, UInt32] {
  ignore(trace_id)
  ignore(instance_name)
  ignore(properties)
  ignore(control_code)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `flush_trace`")
pub fn try_flush_trace_a(
  trace_id : UInt64,
  instance_name : UInt64,
  properties : Bytes,
) -> Result[Unit, UInt32] {
  let st = flush_trace_a(trace_id, instance_name, properties)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `flush_trace`")
pub fn try_flush_trace_a(
  trace_id : UInt64,
  instance_name : UInt64,
  properties : Bytes,
) -> Result[Unit, UInt32] {
  ignore(trace_id)
  ignore(instance_name)
  ignore(properties)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `query_trace`")
pub fn try_query_trace_a(
  trace_id : UInt64,
  instance_name : UInt64,
  properties : Bytes,
) -> Result[Unit, UInt32] {
  let st = query_trace_a(trace_id, instance_name, properties)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `query_trace`")
pub fn try_query_trace_a(
  trace_id : UInt64,
  instance_name : UInt64,
  properties : Bytes,
) -> Result[Unit, UInt32] {
  ignore(trace_id)
  ignore(instance_name)
  ignore(properties)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `stop_trace`")
pub fn try_stop_trace_a(
  trace_id : UInt64,
  instance_name : UInt64,
  properties : Bytes,
) -> Result[Unit, UInt32] {
  let st = stop_trace_a(trace_id, instance_name, properties)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `stop_trace`")
pub fn try_stop_trace_a(
  trace_id : UInt64,
  instance_name : UInt64,
  properties : Bytes,
) -> Result[Unit, UInt32] {
  ignore(trace_id)
  ignore(instance_name)
  ignore(properties)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `start_trace`")
pub fn try_start_trace_a(
  trace_id : Bytes,
  instance_name : UInt64,
  properties : Bytes,
) -> Result[Unit, UInt32] {
  let st = start_trace_a(trace_id, instance_name, properties)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `start_trace`")
pub fn try_start_trace_a(
  trace_id : Bytes,
  instance_name : UInt64,
  properties : Bytes,
) -> Result[Unit, UInt32] {
  ignore(trace_id)
  ignore(instance_name)
  ignore(properties)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `query_all_traces`")
pub fn try_query_all_traces_w(
  property_array : Bytes,
  property_array_count : UInt32,
  logger_count : Bytes,
) -> Result[Unit, UInt32] {
  let st = query_all_traces_w(
    property_array, property_array_count, logger_count,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `query_all_traces`")
pub fn try_query_all_traces_w(
  property_array : Bytes,
  property_array_count : UInt32,
  logger_count : Bytes,
) -> Result[Unit, UInt32] {
  ignore(property_array)
  ignore(property_array_count)
  ignore(logger_count)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `enable_trace_ex`")
pub fn try_enable_trace_ex(
  provider_id : Bytes,
  source_id : UInt64,
  trace_id : UInt64,
  is_enabled : UInt32,
  level : Byte,
  match_any_keyword : UInt64,
  match_all_keyword : UInt64,
  enable_property : UInt32,
  enable_filter_desc : UInt64,
) -> Result[Unit, UInt32] {
  let st = enable_trace_ex_sys(
    provider_id, source_id, trace_id, is_enabled, level, match_any_keyword, match_all_keyword,
    enable_property, enable_filter_desc,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `enable_trace_ex`")
pub fn try_enable_trace_ex(
  provider_id : Bytes,
  source_id : UInt64,
  trace_id : UInt64,
  is_enabled : UInt32,
  level : Byte,
  match_any_keyword : UInt64,
  match_all_keyword : UInt64,
  enable_property : UInt32,
  enable_filter_desc : UInt64,
) -> Result[Unit, UInt32] {
  ignore(provider_id)
  ignore(source_id)
  ignore(trace_id)
  ignore(is_enabled)
  ignore(level)
  ignore(match_any_keyword)
  ignore(match_all_keyword)
  ignore(enable_property)
  ignore(enable_filter_desc)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `enable_trace_ex2`")
pub fn try_enable_trace_ex2(
  trace_id : UInt64,
  provider_id : Bytes,
  control_code : UInt32,
  level : Byte,
  match_any_keyword : UInt64,
  match_all_keyword : UInt64,
  timeout : UInt32,
  enable_parameters : UInt64,
) -> Result[Unit, UInt32] {
  let st = enable_trace_ex2_sys(
    trace_id, provider_id, control_code, level, match_any_keyword, match_all_keyword,
    timeout, enable_parameters,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `enable_trace_ex2`")
pub fn try_enable_trace_ex2(
  trace_id : UInt64,
  provider_id : Bytes,
  control_code : UInt32,
  level : Byte,
  match_any_keyword : UInt64,
  match_all_keyword : UInt64,
  timeout : UInt32,
  enable_parameters : UInt64,
) -> Result[Unit, UInt32] {
  ignore(trace_id)
  ignore(provider_id)
  ignore(control_code)
  ignore(level)
  ignore(match_any_keyword)
  ignore(match_all_keyword)
  ignore(timeout)
  ignore(enable_parameters)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `enumerate_trace_guids`")
pub fn try_enumerate_trace_guids(
  guid_properties_array : Bytes,
  property_array_count : UInt32,
  guid_count : Bytes,
) -> Result[Unit, UInt32] {
  let st = enumerate_trace_guids_sys(
    guid_properties_array, property_array_count, guid_count,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `enumerate_trace_guids`")
pub fn try_enumerate_trace_guids(
  guid_properties_array : Bytes,
  property_array_count : UInt32,
  guid_count : Bytes,
) -> Result[Unit, UInt32] {
  ignore(guid_properties_array)
  ignore(property_array_count)
  ignore(guid_count)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `create_trace_instance_id`")
pub fn try_create_trace_instance_id(
  reg_handle : UInt64,
  inst_info : Bytes,
) -> Result[Unit, UInt32] {
  let st = create_trace_instance_id_sys(reg_handle, inst_info)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `create_trace_instance_id`")
pub fn try_create_trace_instance_id(
  reg_handle : UInt64,
  inst_info : Bytes,
) -> Result[Unit, UInt32] {
  ignore(reg_handle)
  ignore(inst_info)
  Ok(())
}
