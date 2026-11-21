///|
/// Typed helpers over Realtimeapiset sys bindings.
/// BOOL → `result_from_bool`.

#cfg(platform="windows")
pub fn try_convert_auxiliary_counter_to_performance_counter(
  ull_auxiliary_counter_value : UInt64,
  lp_performance_counter_value : Bytes,
  lp_conversion_error : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(convert_auxiliary_counter_to_performance_counter(ull_auxiliary_counter_value, lp_performance_counter_value, lp_conversion_error))
}

#cfg(not(platform="windows"))
pub fn try_convert_auxiliary_counter_to_performance_counter(
  ull_auxiliary_counter_value : UInt64,
  lp_performance_counter_value : Bytes,
  lp_conversion_error : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(ull_auxiliary_counter_value)
  ignore(lp_performance_counter_value)
  ignore(lp_conversion_error)
  Ok(())
}

#cfg(platform="windows")
pub fn try_convert_performance_counter_to_auxiliary_counter(
  ull_performance_counter_value : UInt64,
  lp_auxiliary_counter_value : Bytes,
  lp_conversion_error : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(convert_performance_counter_to_auxiliary_counter(ull_performance_counter_value, lp_auxiliary_counter_value, lp_conversion_error))
}

#cfg(not(platform="windows"))
pub fn try_convert_performance_counter_to_auxiliary_counter(
  ull_performance_counter_value : UInt64,
  lp_auxiliary_counter_value : Bytes,
  lp_conversion_error : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(ull_performance_counter_value)
  ignore(lp_auxiliary_counter_value)
  ignore(lp_conversion_error)
  Ok(())
}

#cfg(platform="windows")
pub fn try_query_auxiliary_counter_frequency(lp_auxiliary_counter_frequency : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(query_auxiliary_counter_frequency(lp_auxiliary_counter_frequency))
}

#cfg(not(platform="windows"))
pub fn try_query_auxiliary_counter_frequency(lp_auxiliary_counter_frequency : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lp_auxiliary_counter_frequency)
  Ok(())
}

#cfg(platform="windows")
pub fn try_query_process_cycle_time(process_handle : UInt64, cycle_time : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(query_process_cycle_time(process_handle, cycle_time))
}

#cfg(not(platform="windows"))
pub fn try_query_process_cycle_time(process_handle : UInt64, cycle_time : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(process_handle)
  ignore(cycle_time)
  Ok(())
}

#cfg(platform="windows")
pub fn try_query_thread_cycle_time(thread_handle : UInt64, cycle_time : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(query_thread_cycle_time(thread_handle, cycle_time))
}

#cfg(not(platform="windows"))
pub fn try_query_thread_cycle_time(thread_handle : UInt64, cycle_time : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(thread_handle)
  ignore(cycle_time)
  Ok(())
}

#cfg(platform="windows")
pub fn try_query_unbiased_interrupt_time(unbiased_time : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(query_unbiased_interrupt_time(unbiased_time))
}

#cfg(not(platform="windows"))
pub fn try_query_unbiased_interrupt_time(unbiased_time : Bytes) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(unbiased_time)
  Ok(())
}
