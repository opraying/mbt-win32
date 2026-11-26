///|
/// Typed helpers over Timeapi sys bindings.
/// MMRESULT (`0` = success); `timeGetTime` is a free-running tick.
#cfg(platform="windows")
pub fn begin_period(u_period : UInt32) -> Result[Unit, UInt32] {
  let st = time_begin_period(u_period)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn begin_period(u_period : UInt32) -> Result[Unit, UInt32] {
  ignore(u_period)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn end_period(u_period : UInt32) -> Result[Unit, UInt32] {
  let st = time_end_period(u_period)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn end_period(u_period : UInt32) -> Result[Unit, UInt32] {
  ignore(u_period)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_dev_caps(ptc : Bytes, cbtc : UInt32) -> Result[Unit, UInt32] {
  let st = time_get_dev_caps(ptc, cbtc)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn get_dev_caps(ptc : Bytes, cbtc : UInt32) -> Result[Unit, UInt32] {
  ignore(ptc)
  ignore(cbtc)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_system_time(pmmt : Bytes, cbmmt : UInt32) -> Result[Unit, UInt32] {
  let st = time_get_system_time(pmmt, cbmmt)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn get_system_time(pmmt : Bytes, cbmmt : UInt32) -> Result[Unit, UInt32] {
  ignore(pmmt)
  ignore(cbmmt)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_time() -> UInt32 {
  time_get_time()
}

///|
#cfg(not(platform="windows"))
pub fn get_time() -> UInt32 {
  0U
}

///|
#cfg(platform="windows")
pub fn set_event(
  u_delay : UInt32,
  u_resolution : UInt32,
  fptc : UInt64,
  dw_user : UInt64,
  fu_event : UInt32,
) -> UInt32 {
  time_set_event(u_delay, u_resolution, fptc, dw_user, fu_event)
}

///|
#cfg(not(platform="windows"))
pub fn set_event(
  u_delay : UInt32,
  u_resolution : UInt32,
  fptc : UInt64,
  dw_user : UInt64,
  fu_event : UInt32,
) -> UInt32 {
  ignore(u_delay)
  ignore(u_resolution)
  ignore(fptc)
  ignore(dw_user)
  ignore(fu_event)
  0U
}

///|
#cfg(platform="windows")
pub fn kill_event(u_timer_id : UInt32) -> Result[Unit, UInt32] {
  let st = time_kill_event(u_timer_id)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn kill_event(u_timer_id : UInt32) -> Result[Unit, UInt32] {
  ignore(u_timer_id)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn tick_count() -> UInt32 {
  get_tick_count()
}

///|
#cfg(not(platform="windows"))
pub fn tick_count() -> UInt32 {
  0U
}

///|
#cfg(platform="windows")
pub fn tick_count64() -> UInt64 {
  get_tick_count64()
}

///|
#cfg(not(platform="windows"))
pub fn tick_count64() -> UInt64 {
  0UL
}

///|
#cfg(platform="windows")
#deprecated("use `query_performance_counter`")
pub fn try_query_performance_counter(
  lp_performance_count : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    query_performance_counter_sys(lp_performance_count),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `query_performance_counter`")
pub fn try_query_performance_counter(
  lp_performance_count : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lp_performance_count)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `query_performance_frequency`")
pub fn try_query_performance_frequency(
  lp_frequency : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(query_performance_frequency_sys(lp_frequency))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `query_performance_frequency`")
pub fn try_query_performance_frequency(
  lp_frequency : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lp_frequency)
  Ok(())
}
