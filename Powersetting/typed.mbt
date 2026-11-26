///|
/// Typed helpers over Powersetting sys bindings.
/// DWORD/ULONG status (`0` = success) → `Result[Unit, UInt32]`.
#cfg(platform="windows")
pub fn try_power_get_active_scheme(
  user_root_power_key : UInt64,
  active_policy_guid : Bytes,
) -> Result[Unit, UInt32] {
  let st = power_get_active_scheme(user_root_power_key, active_policy_guid)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_power_get_active_scheme(
  user_root_power_key : UInt64,
  active_policy_guid : Bytes,
) -> Result[Unit, UInt32] {
  ignore(user_root_power_key)
  ignore(active_policy_guid)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_power_read_ac_value(
  root_power_key : UInt64,
  scheme_guid : UInt64,
  sub_group_of_power_settings_guid : UInt64,
  power_setting_guid : UInt64,
  type_ : UInt64,
  buffer : UInt64,
  buffer_size : UInt64,
) -> Result[Unit, UInt32] {
  let st = power_read_ac_value(
    root_power_key, scheme_guid, sub_group_of_power_settings_guid, power_setting_guid,
    type_, buffer, buffer_size,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_power_read_ac_value(
  root_power_key : UInt64,
  scheme_guid : UInt64,
  sub_group_of_power_settings_guid : UInt64,
  power_setting_guid : UInt64,
  type_ : UInt64,
  buffer : UInt64,
  buffer_size : UInt64,
) -> Result[Unit, UInt32] {
  ignore(root_power_key)
  ignore(scheme_guid)
  ignore(sub_group_of_power_settings_guid)
  ignore(power_setting_guid)
  ignore(type_)
  ignore(buffer)
  ignore(buffer_size)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_power_read_dc_value(
  root_power_key : UInt64,
  scheme_guid : UInt64,
  sub_group_of_power_settings_guid : UInt64,
  power_setting_guid : UInt64,
  type_ : UInt64,
  buffer : UInt64,
  buffer_size : Bytes,
) -> Result[Unit, UInt32] {
  let st = power_read_dc_value(
    root_power_key, scheme_guid, sub_group_of_power_settings_guid, power_setting_guid,
    type_, buffer, buffer_size,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_power_read_dc_value(
  root_power_key : UInt64,
  scheme_guid : UInt64,
  sub_group_of_power_settings_guid : UInt64,
  power_setting_guid : UInt64,
  type_ : UInt64,
  buffer : UInt64,
  buffer_size : Bytes,
) -> Result[Unit, UInt32] {
  ignore(root_power_key)
  ignore(scheme_guid)
  ignore(sub_group_of_power_settings_guid)
  ignore(power_setting_guid)
  ignore(type_)
  ignore(buffer)
  ignore(buffer_size)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_power_set_active_scheme(
  user_root_power_key : UInt64,
  scheme_guid : UInt64,
) -> Result[Unit, UInt32] {
  let st = power_set_active_scheme(user_root_power_key, scheme_guid)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_power_set_active_scheme(
  user_root_power_key : UInt64,
  scheme_guid : UInt64,
) -> Result[Unit, UInt32] {
  ignore(user_root_power_key)
  ignore(scheme_guid)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_power_write_ac_value_index(
  root_power_key : UInt64,
  scheme_guid : Bytes,
  sub_group_of_power_settings_guid : UInt64,
  power_setting_guid : UInt64,
  ac_value_index : UInt32,
) -> Result[Unit, UInt32] {
  let st = power_write_ac_value_index(
    root_power_key, scheme_guid, sub_group_of_power_settings_guid, power_setting_guid,
    ac_value_index,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_power_write_ac_value_index(
  root_power_key : UInt64,
  scheme_guid : Bytes,
  sub_group_of_power_settings_guid : UInt64,
  power_setting_guid : UInt64,
  ac_value_index : UInt32,
) -> Result[Unit, UInt32] {
  ignore(root_power_key)
  ignore(scheme_guid)
  ignore(sub_group_of_power_settings_guid)
  ignore(power_setting_guid)
  ignore(ac_value_index)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_power_write_dc_value_index(
  root_power_key : UInt64,
  scheme_guid : Bytes,
  sub_group_of_power_settings_guid : UInt64,
  power_setting_guid : UInt64,
  dc_value_index : UInt32,
) -> Result[Unit, UInt32] {
  let st = power_write_dc_value_index(
    root_power_key, scheme_guid, sub_group_of_power_settings_guid, power_setting_guid,
    dc_value_index,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_power_write_dc_value_index(
  root_power_key : UInt64,
  scheme_guid : Bytes,
  sub_group_of_power_settings_guid : UInt64,
  power_setting_guid : UInt64,
  dc_value_index : UInt32,
) -> Result[Unit, UInt32] {
  ignore(root_power_key)
  ignore(scheme_guid)
  ignore(sub_group_of_power_settings_guid)
  ignore(power_setting_guid)
  ignore(dc_value_index)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_power_read_ac_value_index(
  root_power_key : UInt64,
  scheme_guid : UInt64,
  sub_group_of_power_settings_guid : UInt64,
  power_setting_guid : UInt64,
  ac_value_index : Bytes,
) -> Result[Unit, UInt32] {
  let st = power_read_ac_value_index(
    root_power_key, scheme_guid, sub_group_of_power_settings_guid, power_setting_guid,
    ac_value_index,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_power_read_ac_value_index(
  root_power_key : UInt64,
  scheme_guid : UInt64,
  sub_group_of_power_settings_guid : UInt64,
  power_setting_guid : UInt64,
  ac_value_index : Bytes,
) -> Result[Unit, UInt32] {
  ignore(root_power_key)
  ignore(scheme_guid)
  ignore(sub_group_of_power_settings_guid)
  ignore(power_setting_guid)
  ignore(ac_value_index)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_power_read_dc_value_index(
  root_power_key : UInt64,
  scheme_guid : UInt64,
  sub_group_of_power_settings_guid : UInt64,
  power_setting_guid : UInt64,
  dc_value_index : Bytes,
) -> Result[Unit, UInt32] {
  let st = power_read_dc_value_index(
    root_power_key, scheme_guid, sub_group_of_power_settings_guid, power_setting_guid,
    dc_value_index,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_power_read_dc_value_index(
  root_power_key : UInt64,
  scheme_guid : UInt64,
  sub_group_of_power_settings_guid : UInt64,
  power_setting_guid : UInt64,
  dc_value_index : Bytes,
) -> Result[Unit, UInt32] {
  ignore(root_power_key)
  ignore(scheme_guid)
  ignore(sub_group_of_power_settings_guid)
  ignore(power_setting_guid)
  ignore(dc_value_index)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_power_read_friendly_name(
  root_power_key : UInt64,
  scheme_guid : UInt64,
  sub_group_of_power_settings_guid : UInt64,
  power_setting_guid : UInt64,
  buffer : UInt64,
  buffer_size : Bytes,
) -> Result[Unit, UInt32] {
  let st = power_read_friendly_name(
    root_power_key, scheme_guid, sub_group_of_power_settings_guid, power_setting_guid,
    buffer, buffer_size,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_power_read_friendly_name(
  root_power_key : UInt64,
  scheme_guid : UInt64,
  sub_group_of_power_settings_guid : UInt64,
  power_setting_guid : UInt64,
  buffer : UInt64,
  buffer_size : Bytes,
) -> Result[Unit, UInt32] {
  ignore(root_power_key)
  ignore(scheme_guid)
  ignore(sub_group_of_power_settings_guid)
  ignore(power_setting_guid)
  ignore(buffer)
  ignore(buffer_size)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_power_setting_access_check(
  access_flags : Int32,
  power_guid : UInt64,
) -> Result[Unit, UInt32] {
  let st = power_setting_access_check(access_flags, power_guid)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_power_setting_access_check(
  access_flags : Int32,
  power_guid : UInt64,
) -> Result[Unit, UInt32] {
  ignore(access_flags)
  ignore(power_guid)
  Ok(())
}
