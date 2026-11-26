///|
/// Typed helpers over Winbio sys bindings.
/// HRESULT → `result_from_hresult`.
#cfg(platform="windows")
pub fn acquire_focus() -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(win_bio_acquire_focus())
}

///|
#cfg(not(platform="windows"))
pub fn acquire_focus() -> Result[Unit, Int32] {
  Ok(())
}

///|
#cfg(platform="windows")
pub fn cancel(session_handle : UInt32) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(win_bio_cancel(session_handle))
}

///|
#cfg(not(platform="windows"))
pub fn cancel(session_handle : UInt32) -> Result[Unit, Int32] {
  ignore(session_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn close_framework(framework_handle : UInt32) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(win_bio_close_framework(framework_handle))
}

///|
#cfg(not(platform="windows"))
pub fn close_framework(framework_handle : UInt32) -> Result[Unit, Int32] {
  ignore(framework_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn close_session(session_handle : UInt32) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(win_bio_close_session(session_handle))
}

///|
#cfg(not(platform="windows"))
pub fn close_session(session_handle : UInt32) -> Result[Unit, Int32] {
  ignore(session_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn free(address : UInt64) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(win_bio_free(address))
}

///|
#cfg(not(platform="windows"))
pub fn free(address : UInt64) -> Result[Unit, Int32] {
  ignore(address)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn locate_sensor(
  session_handle : UInt32,
  unit_id : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    win_bio_locate_sensor(session_handle, unit_id),
  )
}

///|
#cfg(not(platform="windows"))
pub fn locate_sensor(
  session_handle : UInt32,
  unit_id : UInt64,
) -> Result[Unit, Int32] {
  ignore(session_handle)
  ignore(unit_id)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn lock_unit(
  session_handle : UInt32,
  unit_id : UInt32,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(win_bio_lock_unit(session_handle, unit_id))
}

///|
#cfg(not(platform="windows"))
pub fn lock_unit(
  session_handle : UInt32,
  unit_id : UInt32,
) -> Result[Unit, Int32] {
  ignore(session_handle)
  ignore(unit_id)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn release_focus() -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(win_bio_release_focus())
}

///|
#cfg(not(platform="windows"))
pub fn release_focus() -> Result[Unit, Int32] {
  Ok(())
}

///|
#cfg(platform="windows")
pub fn unlock_unit(
  session_handle : UInt32,
  unit_id : UInt32,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    win_bio_unlock_unit(session_handle, unit_id),
  )
}

///|
#cfg(not(platform="windows"))
pub fn unlock_unit(
  session_handle : UInt32,
  unit_id : UInt32,
) -> Result[Unit, Int32] {
  ignore(session_handle)
  ignore(unit_id)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn wait(session_handle : UInt32) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(win_bio_wait(session_handle))
}

///|
#cfg(not(platform="windows"))
pub fn wait(session_handle : UInt32) -> Result[Unit, Int32] {
  ignore(session_handle)
  Ok(())
}

///|
/// Deepen additions
#cfg(platform="windows")
pub fn open_session(
  factor : UInt32,
  pool_type : UInt32,
  flags : UInt32,
  unit_array : UInt64,
  unit_count : UInt64,
  database_id : UInt64,
  session_handle : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    win_bio_open_session(
      factor, pool_type, flags, unit_array, unit_count, database_id, session_handle,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn open_session(
  factor : UInt32,
  pool_type : UInt32,
  flags : UInt32,
  unit_array : UInt64,
  unit_count : UInt64,
  database_id : UInt64,
  session_handle : Bytes,
) -> Result[Unit, Int32] {
  ignore(factor)
  ignore(pool_type)
  ignore(flags)
  ignore(unit_array)
  ignore(unit_count)
  ignore(database_id)
  ignore(session_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn enum_biometric_units(
  factor : UInt32,
  unit_schema_array : Bytes,
  unit_count : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    win_bio_enum_biometric_units(factor, unit_schema_array, unit_count),
  )
}

///|
#cfg(not(platform="windows"))
pub fn enum_biometric_units(
  factor : UInt32,
  unit_schema_array : Bytes,
  unit_count : Bytes,
) -> Result[Unit, Int32] {
  ignore(factor)
  ignore(unit_schema_array)
  ignore(unit_count)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn enum_databases(
  factor : UInt32,
  storage_schema_array : Bytes,
  storage_count : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    win_bio_enum_databases(factor, storage_schema_array, storage_count),
  )
}

///|
#cfg(not(platform="windows"))
pub fn enum_databases(
  factor : UInt32,
  storage_schema_array : Bytes,
  storage_count : Bytes,
) -> Result[Unit, Int32] {
  ignore(factor)
  ignore(storage_schema_array)
  ignore(storage_count)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn enum_service_providers(
  factor : UInt32,
  bsp_schema_array : Bytes,
  bsp_count : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    win_bio_enum_service_providers(factor, bsp_schema_array, bsp_count),
  )
}

///|
#cfg(not(platform="windows"))
pub fn enum_service_providers(
  factor : UInt32,
  bsp_schema_array : Bytes,
  bsp_count : Bytes,
) -> Result[Unit, Int32] {
  ignore(factor)
  ignore(bsp_schema_array)
  ignore(bsp_count)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn enroll_begin(
  session_handle : UInt32,
  sub_factor : Byte,
  unit_id : UInt32,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    win_bio_enroll_begin(session_handle, sub_factor, unit_id),
  )
}

///|
#cfg(not(platform="windows"))
pub fn enroll_begin(
  session_handle : UInt32,
  sub_factor : Byte,
  unit_id : UInt32,
) -> Result[Unit, Int32] {
  ignore(session_handle)
  ignore(sub_factor)
  ignore(unit_id)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn enroll_discard(session_handle : UInt32) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(win_bio_enroll_discard(session_handle))
}

///|
#cfg(not(platform="windows"))
pub fn enroll_discard(session_handle : UInt32) -> Result[Unit, Int32] {
  ignore(session_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn improve_begin(
  session_handle : UInt32,
  unit_id : UInt32,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    win_bio_improve_begin(session_handle, unit_id),
  )
}

///|
#cfg(not(platform="windows"))
pub fn improve_begin(
  session_handle : UInt32,
  unit_id : UInt32,
) -> Result[Unit, Int32] {
  ignore(session_handle)
  ignore(unit_id)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn improve_end(session_handle : UInt32) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(win_bio_improve_end(session_handle))
}

///|
#cfg(not(platform="windows"))
pub fn improve_end(session_handle : UInt32) -> Result[Unit, Int32] {
  ignore(session_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn logon_identified_user(session_handle : UInt32) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    win_bio_logon_identified_user(session_handle),
  )
}

///|
#cfg(not(platform="windows"))
pub fn logon_identified_user(session_handle : UInt32) -> Result[Unit, Int32] {
  ignore(session_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn is_ess_capable(value : UInt64) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(win_bio_is_ess_capable(value))
}

///|
#cfg(not(platform="windows"))
pub fn is_ess_capable(value : UInt64) -> Result[Unit, Int32] {
  ignore(value)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn monitor_presence(
  session_handle : UInt32,
  unit_id : UInt32,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    win_bio_monitor_presence(session_handle, unit_id),
  )
}

///|
#cfg(not(platform="windows"))
pub fn monitor_presence(
  session_handle : UInt32,
  unit_id : UInt32,
) -> Result[Unit, Int32] {
  ignore(session_handle)
  ignore(unit_id)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn unregister_event_monitor(session_handle : UInt32) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    win_bio_unregister_event_monitor(session_handle),
  )
}

///|
#cfg(not(platform="windows"))
pub fn unregister_event_monitor(session_handle : UInt32) -> Result[Unit, Int32] {
  ignore(session_handle)
  Ok(())
}
