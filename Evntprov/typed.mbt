///|
/// Typed helpers over Evntprov sys bindings.
/// DWORD/ULONG status (`0` = success) → `Result[Unit, UInt32]`.
#cfg(platform="windows")
pub fn activity_id_control(
  control_code : UInt32,
  activity_id : Bytes,
) -> Result[Unit, UInt32] {
  let st = event_activity_id_control(control_code, activity_id)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn activity_id_control(
  control_code : UInt32,
  activity_id : Bytes,
) -> Result[Unit, UInt32] {
  ignore(control_code)
  ignore(activity_id)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn enabled(reg_handle : Int64, event_descriptor : Bytes) -> Bool {
  @Win32Runtime.bool_from_win32(
    event_enabled(reg_handle, event_descriptor).to_int(),
  )
}

///|
#cfg(not(platform="windows"))
pub fn enabled(reg_handle : Int64, event_descriptor : Bytes) -> Bool {
  ignore(reg_handle)
  ignore(event_descriptor)
  @Win32Runtime.bool_from_win32(0)
}

///|
#cfg(platform="windows")
pub fn provider_enabled(
  reg_handle : Int64,
  level : Byte,
  keyword : UInt64,
) -> Bool {
  @Win32Runtime.bool_from_win32(
    event_provider_enabled(reg_handle, level, keyword).to_int(),
  )
}

///|
#cfg(not(platform="windows"))
pub fn provider_enabled(
  reg_handle : Int64,
  level : Byte,
  keyword : UInt64,
) -> Bool {
  ignore(reg_handle)
  ignore(level)
  ignore(keyword)
  false
}

///|
#cfg(platform="windows")
pub fn register(
  provider_id : Bytes,
  enable_callback : UInt64,
  callback_context : UInt64,
  reg_handle : Bytes,
) -> Result[Unit, UInt32] {
  let st = event_register(
    provider_id, enable_callback, callback_context, reg_handle,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn register(
  provider_id : Bytes,
  enable_callback : UInt64,
  callback_context : UInt64,
  reg_handle : Bytes,
) -> Result[Unit, UInt32] {
  ignore(provider_id)
  ignore(enable_callback)
  ignore(callback_context)
  ignore(reg_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn set_information(
  reg_handle : Int64,
  information_class : Int32,
  event_information : UInt64,
  information_length : UInt32,
) -> Result[Unit, UInt32] {
  let st = event_set_information(
    reg_handle, information_class, event_information, information_length,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn set_information(
  reg_handle : Int64,
  information_class : Int32,
  event_information : UInt64,
  information_length : UInt32,
) -> Result[Unit, UInt32] {
  ignore(reg_handle)
  ignore(information_class)
  ignore(event_information)
  ignore(information_length)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn unregister(reg_handle : Int64) -> Result[Unit, UInt32] {
  let st = event_unregister(reg_handle)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn unregister(reg_handle : Int64) -> Result[Unit, UInt32] {
  ignore(reg_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn write(
  reg_handle : Int64,
  event_descriptor : Bytes,
  user_data_count : UInt32,
  user_data : UInt64,
) -> Result[Unit, UInt32] {
  let st = event_write(reg_handle, event_descriptor, user_data_count, user_data)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn write(
  reg_handle : Int64,
  event_descriptor : Bytes,
  user_data_count : UInt32,
  user_data : UInt64,
) -> Result[Unit, UInt32] {
  ignore(reg_handle)
  ignore(event_descriptor)
  ignore(user_data_count)
  ignore(user_data)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn write_ex(
  reg_handle : Int64,
  event_descriptor : Bytes,
  filter : UInt64,
  flags : UInt32,
  activity_id : UInt64,
  related_activity_id : UInt64,
  user_data_count : UInt32,
  user_data : UInt64,
) -> Result[Unit, UInt32] {
  let st = event_write_ex(
    reg_handle, event_descriptor, filter, flags, activity_id, related_activity_id,
    user_data_count, user_data,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn write_ex(
  reg_handle : Int64,
  event_descriptor : Bytes,
  filter : UInt64,
  flags : UInt32,
  activity_id : UInt64,
  related_activity_id : UInt64,
  user_data_count : UInt32,
  user_data : UInt64,
) -> Result[Unit, UInt32] {
  ignore(reg_handle)
  ignore(event_descriptor)
  ignore(filter)
  ignore(flags)
  ignore(activity_id)
  ignore(related_activity_id)
  ignore(user_data_count)
  ignore(user_data)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn write_string(
  reg_handle : Int64,
  level : Byte,
  keyword : UInt64,
  string : UInt64,
) -> Result[Unit, UInt32] {
  let st = event_write_string(reg_handle, level, keyword, string)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn write_string(
  reg_handle : Int64,
  level : Byte,
  keyword : UInt64,
  string : UInt64,
) -> Result[Unit, UInt32] {
  ignore(reg_handle)
  ignore(level)
  ignore(keyword)
  ignore(string)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn write_transfer(
  reg_handle : Int64,
  event_descriptor : Bytes,
  activity_id : UInt64,
  related_activity_id : UInt64,
  user_data_count : UInt32,
  user_data : UInt64,
) -> Result[Unit, UInt32] {
  let st = event_write_transfer(
    reg_handle, event_descriptor, activity_id, related_activity_id, user_data_count,
    user_data,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn write_transfer(
  reg_handle : Int64,
  event_descriptor : Bytes,
  activity_id : UInt64,
  related_activity_id : UInt64,
  user_data_count : UInt32,
  user_data : UInt64,
) -> Result[Unit, UInt32] {
  ignore(reg_handle)
  ignore(event_descriptor)
  ignore(activity_id)
  ignore(related_activity_id)
  ignore(user_data_count)
  ignore(user_data)
  Ok(())
}
