///|
/// Typed helpers over Avrt sys bindings.
/// BOOL → `result_from_bool`; MMCSS handle is opaque `Int32` (`0` = fail).
#cfg(platform="windows")
#deprecated("use `av_query_system_responsiveness`")
pub fn try_query_system_responsiveness(
  avrt_handle : UInt64,
  system_responsiveness_value : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    av_query_system_responsiveness_sys(avrt_handle, system_responsiveness_value),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `av_query_system_responsiveness`")
pub fn try_query_system_responsiveness(
  avrt_handle : UInt64,
  system_responsiveness_value : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(avrt_handle)
  ignore(system_responsiveness_value)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `av_revert_mm_thread_characteristics`")
pub fn revert_mm_thread_characteristics(
  avrt_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    av_revert_mm_thread_characteristics_sys(avrt_handle),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `av_revert_mm_thread_characteristics`")
pub fn revert_mm_thread_characteristics(
  avrt_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(avrt_handle)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `av_set_mm_thread_characteristics`")
pub fn set_mm_thread_characteristics_w(
  task_name_w_z : Bytes,
  task_index : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(task_name_w_z)
  let h = av_set_mm_thread_characteristics_w(
    @Win32Runtime.wide_cstr_ptr(task_name_w_z),
    task_index,
  )
  if h == 0 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(h)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `av_set_mm_thread_characteristics`")
pub fn set_mm_thread_characteristics_w(
  task_name_w_z : Bytes,
  task_index : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(task_name_w_z)
  ignore(task_index)
  Ok(0)
}

///|
#cfg(platform="windows")
#deprecated("use `av_set_mm_thread_characteristics`")
pub fn set_mm_thread_characteristics_a(
  task_name_z : Bytes,
  task_index : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(task_name_z)
  let h = av_set_mm_thread_characteristics_a(
    @Win32Runtime.cstr_ptr(task_name_z),
    task_index,
  )
  if h == 0 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(h)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `av_set_mm_thread_characteristics`")
pub fn set_mm_thread_characteristics_a(
  task_name_z : Bytes,
  task_index : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(task_name_z)
  ignore(task_index)
  Ok(0)
}

///|
#cfg(platform="windows")
#deprecated("use `av_set_mm_thread_priority`")
pub fn set_mm_thread_priority(
  avrt_handle : UInt64,
  priority : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    av_set_mm_thread_priority_sys(avrt_handle, priority),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `av_set_mm_thread_priority`")
pub fn set_mm_thread_priority(
  avrt_handle : UInt64,
  priority : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(avrt_handle)
  ignore(priority)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `av_rt_delete_thread_ordering_group`")
pub fn delete_thread_ordering_group(
  context : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    av_rt_delete_thread_ordering_group_sys(context),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `av_rt_delete_thread_ordering_group`")
pub fn delete_thread_ordering_group(
  context : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(context)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `av_rt_leave_thread_ordering_group`")
pub fn leave_thread_ordering_group(
  context : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(av_rt_leave_thread_ordering_group_sys(context))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `av_rt_leave_thread_ordering_group`")
pub fn leave_thread_ordering_group(
  context : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(context)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `av_rt_wait_on_thread_ordering_group`")
pub fn wait_on_thread_ordering_group(
  context : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    av_rt_wait_on_thread_ordering_group_sys(context),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `av_rt_wait_on_thread_ordering_group`")
pub fn wait_on_thread_ordering_group(
  context : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(context)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `av_rt_create_thread_ordering_group`")
pub fn try_create_thread_ordering_group(
  context : Bytes,
  period : Bytes,
  thread_ordering_guid : Bytes,
  timeout : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    av_rt_create_thread_ordering_group_sys(
      context, period, thread_ordering_guid, timeout,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `av_rt_create_thread_ordering_group`")
pub fn try_create_thread_ordering_group(
  context : Bytes,
  period : Bytes,
  thread_ordering_guid : Bytes,
  timeout : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(context)
  ignore(period)
  ignore(thread_ordering_guid)
  ignore(timeout)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `av_rt_join_thread_ordering_group`")
pub fn try_join_thread_ordering_group(
  context : Bytes,
  thread_ordering_guid : Bytes,
  before : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    av_rt_join_thread_ordering_group_sys(context, thread_ordering_guid, before),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `av_rt_join_thread_ordering_group`")
pub fn try_join_thread_ordering_group(
  context : Bytes,
  thread_ordering_guid : Bytes,
  before : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(context)
  ignore(thread_ordering_guid)
  ignore(before)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `av_set_mm_max_thread_characteristics`")
pub fn set_mm_max_thread_characteristics_a(
  first_task_z : Bytes,
  second_task_z : Bytes,
  task_index : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(first_task_z)
  defer @Win32Runtime.keep_alive(second_task_z)
  let h = av_set_mm_max_thread_characteristics_a(
    @Win32Runtime.cstr_ptr(first_task_z),
    @Win32Runtime.cstr_ptr(second_task_z),
    task_index,
  )
  if h == 0 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(h)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `av_set_mm_max_thread_characteristics`")
pub fn set_mm_max_thread_characteristics_a(
  first_task_z : Bytes,
  second_task_z : Bytes,
  task_index : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(first_task_z)
  ignore(second_task_z)
  ignore(task_index)
  Ok(0)
}

///|
#cfg(platform="windows")
#deprecated("use `av_set_mm_max_thread_characteristics`")
pub fn set_mm_max_thread_characteristics_w(
  first_task_z : Bytes,
  second_task_z : Bytes,
  task_index : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(first_task_z)
  defer @Win32Runtime.keep_alive(second_task_z)
  let h = av_set_mm_max_thread_characteristics_w(
    @Win32Runtime.wide_cstr_ptr(first_task_z),
    @Win32Runtime.wide_cstr_ptr(second_task_z),
    task_index,
  )
  if h == 0 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(h)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `av_set_mm_max_thread_characteristics`")
pub fn set_mm_max_thread_characteristics_w(
  first_task_z : Bytes,
  second_task_z : Bytes,
  task_index : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(first_task_z)
  ignore(second_task_z)
  ignore(task_index)
  Ok(0)
}
