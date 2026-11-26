///|
/// Typed helpers over Netioapi sys bindings.
#cfg(platform="windows")
#deprecated("use `cancel_mib_change_notify2`")
pub fn try_cancel_mib_change_notify2(
  notification_handle : UInt64,
) -> Result[Unit, UInt32] {
  let st = cancel_mib_change_notify2_sys(notification_handle)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cancel_mib_change_notify2`")
pub fn try_cancel_mib_change_notify2(
  notification_handle : UInt64,
) -> Result[Unit, UInt32] {
  ignore(notification_handle)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `convert_interface_alias_to_luid`")
pub fn try_convert_interface_alias_to_luid(
  interface_alias : UInt64,
  interface_luid : Bytes,
) -> Result[Unit, UInt32] {
  let st = convert_interface_alias_to_luid_sys(interface_alias, interface_luid)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `convert_interface_alias_to_luid`")
pub fn try_convert_interface_alias_to_luid(
  interface_alias : UInt64,
  interface_luid : Bytes,
) -> Result[Unit, UInt32] {
  ignore(interface_alias)
  ignore(interface_luid)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `convert_interface_index_to_luid`")
pub fn try_convert_interface_index_to_luid(
  interface_index : UInt32,
  interface_luid : Bytes,
) -> Result[Unit, UInt32] {
  let st = convert_interface_index_to_luid_sys(interface_index, interface_luid)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `convert_interface_index_to_luid`")
pub fn try_convert_interface_index_to_luid(
  interface_index : UInt32,
  interface_luid : Bytes,
) -> Result[Unit, UInt32] {
  ignore(interface_index)
  ignore(interface_luid)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `convert_interface_luid_to_alias`")
pub fn try_convert_interface_luid_to_alias(
  interface_luid : Bytes,
  interface_alias : UInt64,
  length : UInt64,
) -> Result[Unit, UInt32] {
  let st = convert_interface_luid_to_alias_sys(
    interface_luid, interface_alias, length,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `convert_interface_luid_to_alias`")
pub fn try_convert_interface_luid_to_alias(
  interface_luid : Bytes,
  interface_alias : UInt64,
  length : UInt64,
) -> Result[Unit, UInt32] {
  ignore(interface_luid)
  ignore(interface_alias)
  ignore(length)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `convert_interface_luid_to_index`")
pub fn try_convert_interface_luid_to_index(
  interface_luid : Bytes,
  interface_index : Bytes,
) -> Result[Unit, UInt32] {
  let st = convert_interface_luid_to_index_sys(interface_luid, interface_index)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `convert_interface_luid_to_index`")
pub fn try_convert_interface_luid_to_index(
  interface_luid : Bytes,
  interface_index : Bytes,
) -> Result[Unit, UInt32] {
  ignore(interface_luid)
  ignore(interface_index)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `convert_interface_luid_to_name`")
pub fn try_convert_interface_luid_to_name_w(
  interface_luid : Bytes,
  interface_name : Bytes,
  length : UInt64,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(interface_name)
  let st = convert_interface_luid_to_name_w(
    interface_luid,
    @Win32Runtime.bytes_ptr(interface_name),
    length,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `convert_interface_luid_to_name`")
pub fn try_convert_interface_luid_to_name_w(
  interface_luid : Bytes,
  interface_name : Bytes,
  length : UInt64,
) -> Result[Unit, UInt32] {
  ignore(interface_luid)
  ignore(interface_name)
  ignore(length)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `convert_interface_name_to_luid`")
pub fn try_convert_interface_name_to_luid_w(
  interface_name : Bytes,
  interface_luid : Bytes,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(interface_name)
  let st = convert_interface_name_to_luid_w(
    @Win32Runtime.wide_cstr_ptr(interface_name),
    interface_luid,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `convert_interface_name_to_luid`")
pub fn try_convert_interface_name_to_luid_w(
  interface_name : Bytes,
  interface_luid : Bytes,
) -> Result[Unit, UInt32] {
  ignore(interface_name)
  ignore(interface_luid)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `convert_ipv4_mask_to_length`")
pub fn try_convert_ipv4_mask_to_length(
  mask : UInt32,
  mask_length : UInt64,
) -> Result[Unit, UInt32] {
  let st = convert_ipv4_mask_to_length_sys(mask, mask_length)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `convert_ipv4_mask_to_length`")
pub fn try_convert_ipv4_mask_to_length(
  mask : UInt32,
  mask_length : UInt64,
) -> Result[Unit, UInt32] {
  ignore(mask)
  ignore(mask_length)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `convert_length_to_ipv4_mask`")
pub fn try_convert_length_to_ipv4_mask(
  mask_length : UInt32,
  mask : Bytes,
) -> Result[Unit, UInt32] {
  let st = convert_length_to_ipv4_mask_sys(mask_length, mask)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `convert_length_to_ipv4_mask`")
pub fn try_convert_length_to_ipv4_mask(
  mask_length : UInt32,
  mask : Bytes,
) -> Result[Unit, UInt32] {
  ignore(mask_length)
  ignore(mask)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_free_mib_table(memory : UInt64) -> Unit {
  free_mib_table(memory)
}

///|
#cfg(not(platform="windows"))
pub fn try_free_mib_table(memory : UInt64) -> Unit {
  ignore(memory)
  ()
}

///|
#cfg(platform="windows")
pub fn try_get_current_thread_compartment_id() -> Result[
  Unit,
  @Win32Runtime.Win32Error,
] {
  @Win32Runtime.result_from_bool(
    get_current_thread_compartment_id().reinterpret_as_int(),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_get_current_thread_compartment_id() -> Result[
  Unit,
  @Win32Runtime.Win32Error,
] {
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_get_default_compartment_id() -> Result[
  Unit,
  @Win32Runtime.Win32Error,
] {
  @Win32Runtime.result_from_bool(
    get_default_compartment_id().reinterpret_as_int(),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_get_default_compartment_id() -> Result[
  Unit,
  @Win32Runtime.Win32Error,
] {
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_if_entry2`")
pub fn try_get_if_entry2(row : Bytes) -> Result[Unit, UInt32] {
  let st = get_if_entry2_sys(row)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_if_entry2`")
pub fn try_get_if_entry2(row : Bytes) -> Result[Unit, UInt32] {
  ignore(row)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_if_table2`")
pub fn try_get_if_table2(table : Bytes) -> Result[Unit, UInt32] {
  let st = get_if_table2_sys(table)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_if_table2`")
pub fn try_get_if_table2(table : Bytes) -> Result[Unit, UInt32] {
  ignore(table)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_network_connectivity_hint`")
pub fn try_get_network_connectivity_hint(
  connectivity_hint : Bytes,
) -> Result[Unit, UInt32] {
  // Lazy binding (newer than the floor): a missing export is
  // ERROR_OLD_WIN_VERSION (1150).
  let st = get_network_connectivity_hint_sys(connectivity_hint) catch {
    _ => return Err(1150U)
  }
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_network_connectivity_hint`")
pub fn try_get_network_connectivity_hint(
  connectivity_hint : Bytes,
) -> Result[Unit, UInt32] {
  ignore(connectivity_hint)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `set_current_thread_compartment_id`")
pub fn try_set_current_thread_compartment_id(
  compartment_id : UInt32,
) -> Result[Unit, UInt32] {
  let st = set_current_thread_compartment_id_sys(compartment_id)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `set_current_thread_compartment_id`")
pub fn try_set_current_thread_compartment_id(
  compartment_id : UInt32,
) -> Result[Unit, UInt32] {
  ignore(compartment_id)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_if_indextoname(
  interface_index : UInt32,
  interface_name : UInt64,
) -> UInt64 {
  if_indextoname(interface_index, interface_name)
}

///|
#cfg(not(platform="windows"))
pub fn try_if_indextoname(
  interface_index : UInt32,
  interface_name : UInt64,
) -> UInt64 {
  ignore(interface_index)
  ignore(interface_name)
  0UL
}

///|
#cfg(platform="windows")
pub fn try_if_nametoindex(interface_name : Bytes) -> UInt32 {
  defer @Win32Runtime.keep_alive(interface_name)
  if_nametoindex(@Win32Runtime.cstr_ptr(interface_name))
}

///|
#cfg(not(platform="windows"))
pub fn try_if_nametoindex(interface_name : Bytes) -> UInt32 {
  ignore(interface_name)
  0U
}
