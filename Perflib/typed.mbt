///|
/// Typed helpers over Perflib sys bindings.
/// ULONG status (`0` = success) → `Result`; create/query instance return pointers.
#cfg(platform="windows")
pub fn add_counters(
  h_query : UInt64,
  p_counters : Bytes,
  cb_counters : UInt32,
) -> Result[Unit, UInt32] {
  let st = perf_add_counters(h_query, p_counters, cb_counters)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn add_counters(
  h_query : UInt64,
  p_counters : Bytes,
  cb_counters : UInt32,
) -> Result[Unit, UInt32] {
  ignore(h_query)
  ignore(p_counters)
  ignore(cb_counters)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn close_query_handle(h_query : UInt64) -> Result[Unit, UInt32] {
  let st = perf_close_query_handle(h_query)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn close_query_handle(h_query : UInt64) -> Result[Unit, UInt32] {
  ignore(h_query)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn create_instance(
  provider_handle : UInt64,
  counter_set_guid : Bytes,
  name : UInt64,
  id : UInt32,
) -> UInt64 {
  perf_create_instance(provider_handle, counter_set_guid, name, id)
}

///|
#cfg(not(platform="windows"))
pub fn create_instance(
  provider_handle : UInt64,
  counter_set_guid : Bytes,
  name : UInt64,
  id : UInt32,
) -> UInt64 {
  ignore(provider_handle)
  ignore(counter_set_guid)
  ignore(name)
  ignore(id)
  0UL
}

///|
#cfg(platform="windows")
pub fn decrement_u_long_counter_value(
  provider : UInt64,
  instance : Bytes,
  counter_id : UInt32,
  value : UInt32,
) -> Result[Unit, UInt32] {
  let st = perf_decrement_u_long_counter_value(
    provider, instance, counter_id, value,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn decrement_u_long_counter_value(
  provider : UInt64,
  instance : Bytes,
  counter_id : UInt32,
  value : UInt32,
) -> Result[Unit, UInt32] {
  ignore(provider)
  ignore(instance)
  ignore(counter_id)
  ignore(value)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn delete_instance(
  provider : UInt64,
  instance_block : Bytes,
) -> Result[Unit, UInt32] {
  let st = perf_delete_instance(provider, instance_block)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn delete_instance(
  provider : UInt64,
  instance_block : Bytes,
) -> Result[Unit, UInt32] {
  ignore(provider)
  ignore(instance_block)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn enumerate_counter_set(
  sz_machine : UInt64,
  p_counter_set_ids : UInt64,
  c_counter_set_ids : UInt32,
  pc_counter_set_ids_actual : Bytes,
) -> Result[Unit, UInt32] {
  let st = perf_enumerate_counter_set(
    sz_machine, p_counter_set_ids, c_counter_set_ids, pc_counter_set_ids_actual,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn enumerate_counter_set(
  sz_machine : UInt64,
  p_counter_set_ids : UInt64,
  c_counter_set_ids : UInt32,
  pc_counter_set_ids_actual : Bytes,
) -> Result[Unit, UInt32] {
  ignore(sz_machine)
  ignore(p_counter_set_ids)
  ignore(c_counter_set_ids)
  ignore(pc_counter_set_ids_actual)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn increment_u_long_counter_value(
  provider : UInt64,
  instance : Bytes,
  counter_id : UInt32,
  value : UInt32,
) -> Result[Unit, UInt32] {
  let st = perf_increment_u_long_counter_value(
    provider, instance, counter_id, value,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn increment_u_long_counter_value(
  provider : UInt64,
  instance : Bytes,
  counter_id : UInt32,
  value : UInt32,
) -> Result[Unit, UInt32] {
  ignore(provider)
  ignore(instance)
  ignore(counter_id)
  ignore(value)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn open_query_handle(
  sz_machine : UInt64,
  ph_query : Bytes,
) -> Result[Unit, UInt32] {
  let st = perf_open_query_handle(sz_machine, ph_query)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn open_query_handle(
  sz_machine : UInt64,
  ph_query : Bytes,
) -> Result[Unit, UInt32] {
  ignore(sz_machine)
  ignore(ph_query)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn query_instance(
  provider_handle : UInt64,
  counter_set_guid : Bytes,
  name : UInt64,
  id : UInt32,
) -> UInt64 {
  perf_query_instance(provider_handle, counter_set_guid, name, id)
}

///|
#cfg(not(platform="windows"))
pub fn query_instance(
  provider_handle : UInt64,
  counter_set_guid : Bytes,
  name : UInt64,
  id : UInt32,
) -> UInt64 {
  ignore(provider_handle)
  ignore(counter_set_guid)
  ignore(name)
  ignore(id)
  0UL
}

///|
#cfg(platform="windows")
pub fn set_u_long_counter_value(
  provider : UInt64,
  instance : Bytes,
  counter_id : UInt32,
  value : UInt32,
) -> Result[Unit, UInt32] {
  let st = perf_set_u_long_counter_value(provider, instance, counter_id, value)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn set_u_long_counter_value(
  provider : UInt64,
  instance : Bytes,
  counter_id : UInt32,
  value : UInt32,
) -> Result[Unit, UInt32] {
  ignore(provider)
  ignore(instance)
  ignore(counter_id)
  ignore(value)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn start_provider(
  provider_guid : Bytes,
  control_callback : UInt64,
  ph_provider : Bytes,
) -> Result[Unit, UInt32] {
  let st = perf_start_provider(provider_guid, control_callback, ph_provider)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn start_provider(
  provider_guid : Bytes,
  control_callback : UInt64,
  ph_provider : Bytes,
) -> Result[Unit, UInt32] {
  ignore(provider_guid)
  ignore(control_callback)
  ignore(ph_provider)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn stop_provider(provider_handle : UInt64) -> Result[Unit, UInt32] {
  let st = perf_stop_provider(provider_handle)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn stop_provider(provider_handle : UInt64) -> Result[Unit, UInt32] {
  ignore(provider_handle)
  Ok(())
}

///|
/// Deepen additions
#cfg(platform="windows")
pub fn delete_counters(
  h_query : UInt64,
  p_counters : Bytes,
  cb_counters : UInt32,
) -> Result[Unit, UInt32] {
  let st = perf_delete_counters(h_query, p_counters, cb_counters)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn delete_counters(
  h_query : UInt64,
  p_counters : Bytes,
  cb_counters : UInt32,
) -> Result[Unit, UInt32] {
  ignore(h_query)
  ignore(p_counters)
  ignore(cb_counters)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn decrement_u_long_long_counter_value(
  provider : UInt64,
  instance : Bytes,
  counter_id : UInt32,
  value : UInt64,
) -> Result[Unit, UInt32] {
  let st = perf_decrement_u_long_long_counter_value(
    provider, instance, counter_id, value,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn decrement_u_long_long_counter_value(
  provider : UInt64,
  instance : Bytes,
  counter_id : UInt32,
  value : UInt64,
) -> Result[Unit, UInt32] {
  ignore(provider)
  ignore(instance)
  ignore(counter_id)
  ignore(value)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn increment_u_long_long_counter_value(
  provider : UInt64,
  instance : Bytes,
  counter_id : UInt32,
  value : UInt64,
) -> Result[Unit, UInt32] {
  let st = perf_increment_u_long_long_counter_value(
    provider, instance, counter_id, value,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn increment_u_long_long_counter_value(
  provider : UInt64,
  instance : Bytes,
  counter_id : UInt32,
  value : UInt64,
) -> Result[Unit, UInt32] {
  ignore(provider)
  ignore(instance)
  ignore(counter_id)
  ignore(value)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn set_u_long_long_counter_value(
  provider : UInt64,
  instance : Bytes,
  counter_id : UInt32,
  value : UInt64,
) -> Result[Unit, UInt32] {
  let st = perf_set_u_long_long_counter_value(
    provider, instance, counter_id, value,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn set_u_long_long_counter_value(
  provider : UInt64,
  instance : Bytes,
  counter_id : UInt32,
  value : UInt64,
) -> Result[Unit, UInt32] {
  ignore(provider)
  ignore(instance)
  ignore(counter_id)
  ignore(value)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn enumerate_counter_set_instances(
  sz_machine : UInt64,
  p_counter_set_id : Bytes,
  p_instances : UInt64,
  cb_instances : UInt32,
  pcb_instances_actual : Bytes,
) -> Result[Unit, UInt32] {
  let st = perf_enumerate_counter_set_instances(
    sz_machine, p_counter_set_id, p_instances, cb_instances, pcb_instances_actual,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn enumerate_counter_set_instances(
  sz_machine : UInt64,
  p_counter_set_id : Bytes,
  p_instances : UInt64,
  cb_instances : UInt32,
  pcb_instances_actual : Bytes,
) -> Result[Unit, UInt32] {
  ignore(sz_machine)
  ignore(p_counter_set_id)
  ignore(p_instances)
  ignore(cb_instances)
  ignore(pcb_instances_actual)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn set_counter_ref_value(
  provider : UInt64,
  instance : Bytes,
  counter_id : UInt32,
  address : UInt64,
) -> Result[Unit, UInt32] {
  let st = perf_set_counter_ref_value(provider, instance, counter_id, address)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn set_counter_ref_value(
  provider : UInt64,
  instance : Bytes,
  counter_id : UInt32,
  address : UInt64,
) -> Result[Unit, UInt32] {
  ignore(provider)
  ignore(instance)
  ignore(counter_id)
  ignore(address)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn set_counter_set_info(
  provider_handle : UInt64,
  template : Bytes,
  template_size : UInt32,
) -> Result[Unit, UInt32] {
  let st = perf_set_counter_set_info(provider_handle, template, template_size)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn set_counter_set_info(
  provider_handle : UInt64,
  template : Bytes,
  template_size : UInt32,
) -> Result[Unit, UInt32] {
  ignore(provider_handle)
  ignore(template)
  ignore(template_size)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn start_provider_ex(
  provider_guid : Bytes,
  provider_context : UInt64,
  provider : Bytes,
) -> Result[Unit, UInt32] {
  let st = perf_start_provider_ex(provider_guid, provider_context, provider)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn start_provider_ex(
  provider_guid : Bytes,
  provider_context : UInt64,
  provider : Bytes,
) -> Result[Unit, UInt32] {
  ignore(provider_guid)
  ignore(provider_context)
  ignore(provider)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn query_counter_set_registration_info(
  sz_machine : UInt64,
  p_counter_set_id : Bytes,
  request_code : Int32,
  request_lang_id : UInt32,
  pb_reg_info : UInt64,
  cb_reg_info : UInt32,
  pcb_reg_info_actual : Bytes,
) -> Result[Unit, UInt32] {
  let st = perf_query_counter_set_registration_info(
    sz_machine, p_counter_set_id, request_code, request_lang_id, pb_reg_info, cb_reg_info,
    pcb_reg_info_actual,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn query_counter_set_registration_info(
  sz_machine : UInt64,
  p_counter_set_id : Bytes,
  request_code : Int32,
  request_lang_id : UInt32,
  pb_reg_info : UInt64,
  cb_reg_info : UInt32,
  pcb_reg_info_actual : Bytes,
) -> Result[Unit, UInt32] {
  ignore(sz_machine)
  ignore(p_counter_set_id)
  ignore(request_code)
  ignore(request_lang_id)
  ignore(pb_reg_info)
  ignore(cb_reg_info)
  ignore(pcb_reg_info_actual)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn query_counter_info(
  h_query : UInt64,
  p_counters : UInt64,
  cb_counters : UInt32,
  pcb_counters_actual : Bytes,
) -> Result[Unit, UInt32] {
  let st = perf_query_counter_info(
    h_query, p_counters, cb_counters, pcb_counters_actual,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn query_counter_info(
  h_query : UInt64,
  p_counters : UInt64,
  cb_counters : UInt32,
  pcb_counters_actual : Bytes,
) -> Result[Unit, UInt32] {
  ignore(h_query)
  ignore(p_counters)
  ignore(cb_counters)
  ignore(pcb_counters_actual)
  Ok(())
}
