///|
/// Typed helpers over Xinput sys bindings.
/// XInput: DWORD status (`0` = success).
#cfg(platform="windows")
pub fn enable(enable : Int32) -> Unit {
  x_input_enable(enable)
}

///|
#cfg(not(platform="windows"))
pub fn enable(enable : Int32) -> Unit {
  ignore(enable)
}

///|
#cfg(platform="windows")
pub fn get_audio_device_ids(
  dw_user_index : UInt32,
  p_render_device_id : UInt64,
  p_render_count : UInt64,
  p_capture_device_id : UInt64,
  p_capture_count : UInt64,
) -> Result[Unit, UInt32] {
  let st = x_input_get_audio_device_ids(
    dw_user_index, p_render_device_id, p_render_count, p_capture_device_id, p_capture_count,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn get_audio_device_ids(
  dw_user_index : UInt32,
  p_render_device_id : UInt64,
  p_render_count : UInt64,
  p_capture_device_id : UInt64,
  p_capture_count : UInt64,
) -> Result[Unit, UInt32] {
  ignore(dw_user_index)
  ignore(p_render_device_id)
  ignore(p_render_count)
  ignore(p_capture_device_id)
  ignore(p_capture_count)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_battery_information(
  dw_user_index : UInt32,
  dev_type : Byte,
  p_battery_information : Bytes,
) -> Result[Unit, UInt32] {
  let st = x_input_get_battery_information(
    dw_user_index, dev_type, p_battery_information,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn get_battery_information(
  dw_user_index : UInt32,
  dev_type : Byte,
  p_battery_information : Bytes,
) -> Result[Unit, UInt32] {
  ignore(dw_user_index)
  ignore(dev_type)
  ignore(p_battery_information)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_capabilities(
  dw_user_index : UInt32,
  dw_flags : UInt32,
  p_capabilities : Bytes,
) -> Result[Unit, UInt32] {
  let st = x_input_get_capabilities(dw_user_index, dw_flags, p_capabilities)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn get_capabilities(
  dw_user_index : UInt32,
  dw_flags : UInt32,
  p_capabilities : Bytes,
) -> Result[Unit, UInt32] {
  ignore(dw_user_index)
  ignore(dw_flags)
  ignore(p_capabilities)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_keystroke(
  dw_user_index : UInt32,
  dw_reserved : UInt32,
  p_keystroke : Bytes,
) -> Result[Unit, UInt32] {
  let st = x_input_get_keystroke(dw_user_index, dw_reserved, p_keystroke)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn get_keystroke(
  dw_user_index : UInt32,
  dw_reserved : UInt32,
  p_keystroke : Bytes,
) -> Result[Unit, UInt32] {
  ignore(dw_user_index)
  ignore(dw_reserved)
  ignore(p_keystroke)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_state(
  dw_user_index : UInt32,
  p_state : Bytes,
) -> Result[Unit, UInt32] {
  let st = x_input_get_state(dw_user_index, p_state)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn get_state(
  dw_user_index : UInt32,
  p_state : Bytes,
) -> Result[Unit, UInt32] {
  ignore(dw_user_index)
  ignore(p_state)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn set_state(
  dw_user_index : UInt32,
  p_vibration : Bytes,
) -> Result[Unit, UInt32] {
  let st = x_input_set_state(dw_user_index, p_vibration)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn set_state(
  dw_user_index : UInt32,
  p_vibration : Bytes,
) -> Result[Unit, UInt32] {
  ignore(dw_user_index)
  ignore(p_vibration)
  Ok(())
}
