///|
/// Typed helpers over Joystickapi sys bindings.
/// MMRESULT / JOYERR (`0` = success); `joyGetNumDevs` stays a count.
#cfg(platform="windows")
pub fn get_dev_caps_a(
  u_joy_id : UInt64,
  pjc : Bytes,
  cbjc : UInt32,
) -> Result[Unit, UInt32] {
  let st = joy_get_dev_caps_a(u_joy_id, pjc, cbjc)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn get_dev_caps_a(
  u_joy_id : UInt64,
  pjc : Bytes,
  cbjc : UInt32,
) -> Result[Unit, UInt32] {
  ignore(u_joy_id)
  ignore(pjc)
  ignore(cbjc)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_dev_caps_w(
  u_joy_id : UInt64,
  pjc : Bytes,
  cbjc : UInt32,
) -> Result[Unit, UInt32] {
  let st = joy_get_dev_caps_w(u_joy_id, pjc, cbjc)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn get_dev_caps_w(
  u_joy_id : UInt64,
  pjc : Bytes,
  cbjc : UInt32,
) -> Result[Unit, UInt32] {
  ignore(u_joy_id)
  ignore(pjc)
  ignore(cbjc)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn num_devs() -> UInt32 {
  joy_get_num_devs()
}

///|
#cfg(not(platform="windows"))
pub fn num_devs() -> UInt32 {
  0U
}

///|
#cfg(platform="windows")
pub fn get_pos(u_joy_id : UInt32, pji : Bytes) -> Result[Unit, UInt32] {
  let st = joy_get_pos(u_joy_id, pji)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn get_pos(u_joy_id : UInt32, pji : Bytes) -> Result[Unit, UInt32] {
  ignore(u_joy_id)
  ignore(pji)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_pos_ex(u_joy_id : UInt32, pji : Bytes) -> Result[Unit, UInt32] {
  let st = joy_get_pos_ex(u_joy_id, pji)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn get_pos_ex(u_joy_id : UInt32, pji : Bytes) -> Result[Unit, UInt32] {
  ignore(u_joy_id)
  ignore(pji)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_threshold(
  u_joy_id : UInt32,
  pu_threshold : Bytes,
) -> Result[Unit, UInt32] {
  let st = joy_get_threshold(u_joy_id, pu_threshold)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn get_threshold(
  u_joy_id : UInt32,
  pu_threshold : Bytes,
) -> Result[Unit, UInt32] {
  ignore(u_joy_id)
  ignore(pu_threshold)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn release_capture(u_joy_id : UInt32) -> Result[Unit, UInt32] {
  let st = joy_release_capture(u_joy_id)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn release_capture(u_joy_id : UInt32) -> Result[Unit, UInt32] {
  ignore(u_joy_id)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn set_capture(
  hwnd : UInt64,
  u_joy_id : UInt32,
  u_period : UInt32,
  f_changed : Int32,
) -> Result[Unit, UInt32] {
  let st = joy_set_capture(hwnd, u_joy_id, u_period, f_changed)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn set_capture(
  hwnd : UInt64,
  u_joy_id : UInt32,
  u_period : UInt32,
  f_changed : Int32,
) -> Result[Unit, UInt32] {
  ignore(hwnd)
  ignore(u_joy_id)
  ignore(u_period)
  ignore(f_changed)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn set_threshold(
  u_joy_id : UInt32,
  u_threshold : UInt32,
) -> Result[Unit, UInt32] {
  let st = joy_set_threshold(u_joy_id, u_threshold)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn set_threshold(
  u_joy_id : UInt32,
  u_threshold : UInt32,
) -> Result[Unit, UInt32] {
  ignore(u_joy_id)
  ignore(u_threshold)
  Ok(())
}
