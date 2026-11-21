///|
/// Typed helpers over Threadpoollegacyapiset sys bindings.
/// Typed `Result` wrappers over sys bindings.

#cfg(platform="windows")
pub fn try_change_timer_queue_timer(timer_queue : UInt64, timer : UInt64, due_time : UInt32, period : UInt32) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(change_timer_queue_timer(timer_queue, timer, due_time, period))
}

#cfg(not(platform="windows"))
pub fn try_change_timer_queue_timer(timer_queue : UInt64, timer : UInt64, due_time : UInt32, period : UInt32) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(timer_queue)
  ignore(timer)
  ignore(due_time)
  ignore(period)
  Ok(())
}

#cfg(platform="windows")
pub fn try_create_timer_queue() -> Result[UInt64, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_handle(create_timer_queue())
}

#cfg(not(platform="windows"))
pub fn try_create_timer_queue() -> Result[UInt64, @Win32Runtime.Win32Error] {
  Ok(0UL)
}

#cfg(platform="windows")
pub fn try_delete_timer_queue(timer_queue : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(delete_timer_queue(timer_queue))
}

#cfg(not(platform="windows"))
pub fn try_delete_timer_queue(timer_queue : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(timer_queue)
  Ok(())
}

#cfg(platform="windows")
pub fn try_delete_timer_queue_ex(timer_queue : UInt64, completion_event : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(delete_timer_queue_ex(timer_queue, completion_event))
}

#cfg(not(platform="windows"))
pub fn try_delete_timer_queue_ex(timer_queue : UInt64, completion_event : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(timer_queue)
  ignore(completion_event)
  Ok(())
}

#cfg(platform="windows")
pub fn try_delete_timer_queue_timer(timer_queue : UInt64, timer : UInt64, completion_event : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(delete_timer_queue_timer(timer_queue, timer, completion_event))
}

#cfg(not(platform="windows"))
pub fn try_delete_timer_queue_timer(timer_queue : UInt64, timer : UInt64, completion_event : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(timer_queue)
  ignore(timer)
  ignore(completion_event)
  Ok(())
}

#cfg(platform="windows")
pub fn try_unregister_wait_ex(wait_handle : UInt64, completion_event : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(unregister_wait_ex(wait_handle, completion_event))
}

#cfg(not(platform="windows"))
pub fn try_unregister_wait_ex(wait_handle : UInt64, completion_event : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(wait_handle)
  ignore(completion_event)
  Ok(())
}
