///|
/// Typed helpers over Clusapi sys bindings.
/// Open handles are opaque `Int32` (`0` = fail); BOOL/DWORD → `Result`.
#cfg(platform="windows")
fn result_from_win32_error(st : UInt32) -> Result[Unit, UInt32] {
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(platform="windows")
#deprecated("use `open_cluster`")
pub fn open(
  cluster_name_w_z : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(cluster_name_w_z)
  let h = open_cluster_sys(@Win32Runtime.wide_cstr_ptr(cluster_name_w_z))
  if h == 0 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(h)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `open_cluster`")
pub fn open(
  cluster_name_w_z : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(cluster_name_w_z)
  Ok(0)
}

///|
#cfg(platform="windows")
pub fn close(h_cluster : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(close_cluster(h_cluster))
}

///|
#cfg(not(platform="windows"))
pub fn close(h_cluster : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_cluster)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `open_cluster_group`")
pub fn open_group(
  h_cluster : UInt64,
  group_name_w_z : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(group_name_w_z)
  let h = open_cluster_group_sys(
    h_cluster,
    @Win32Runtime.wide_cstr_ptr(group_name_w_z),
  )
  if h == 0 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(h)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `open_cluster_group`")
pub fn open_group(
  h_cluster : UInt64,
  group_name_w_z : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(h_cluster)
  ignore(group_name_w_z)
  Ok(0)
}

///|
#cfg(platform="windows")
#deprecated("use `close_cluster_group`")
pub fn close_group(h_group : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(close_cluster_group_sys(h_group))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `close_cluster_group`")
pub fn close_group(h_group : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_group)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `open_cluster_node`")
pub fn open_node(
  h_cluster : UInt64,
  node_name_w_z : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(node_name_w_z)
  let h = open_cluster_node_sys(
    h_cluster,
    @Win32Runtime.wide_cstr_ptr(node_name_w_z),
  )
  if h == 0 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(h)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `open_cluster_node`")
pub fn open_node(
  h_cluster : UInt64,
  node_name_w_z : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(h_cluster)
  ignore(node_name_w_z)
  Ok(0)
}

///|
#cfg(platform="windows")
#deprecated("use `close_cluster_node`")
pub fn close_node(h_node : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(close_cluster_node_sys(h_node))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `close_cluster_node`")
pub fn close_node(h_node : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_node)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `open_cluster_resource`")
pub fn open_resource(
  h_cluster : UInt64,
  resource_name_w_z : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(resource_name_w_z)
  let h = open_cluster_resource_sys(
    h_cluster,
    @Win32Runtime.wide_cstr_ptr(resource_name_w_z),
  )
  if h == 0 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(h)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `open_cluster_resource`")
pub fn open_resource(
  h_cluster : UInt64,
  resource_name_w_z : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(h_cluster)
  ignore(resource_name_w_z)
  Ok(0)
}

///|
#cfg(platform="windows")
#deprecated("use `close_cluster_resource`")
pub fn close_resource(
  h_resource : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(close_cluster_resource_sys(h_resource))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `close_cluster_resource`")
pub fn close_resource(
  h_resource : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_resource)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn node_state(h_node : UInt64) -> Int32 {
  get_cluster_node_state(h_node)
}

///|
#cfg(not(platform="windows"))
pub fn node_state(h_node : UInt64) -> Int32 {
  ignore(h_node)
  0
}

///|
#cfg(platform="windows")
pub fn try_get_information(
  h_cluster : UInt64,
  cluster_name : UInt64,
  cluster_name_len : Bytes,
  cluster_info : UInt64,
) -> Result[Unit, UInt32] {
  result_from_win32_error(
    get_cluster_information(
      h_cluster, cluster_name, cluster_name_len, cluster_info,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_get_information(
  h_cluster : UInt64,
  cluster_name : UInt64,
  cluster_name_len : Bytes,
  cluster_info : UInt64,
) -> Result[Unit, UInt32] {
  ignore(h_cluster)
  ignore(cluster_name)
  ignore(cluster_name_len)
  ignore(cluster_info)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_node_cluster_state`")
pub fn try_get_node_cluster_state(
  node_name_w_z : Bytes,
  pdw_cluster_state : Bytes,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(node_name_w_z)
  result_from_win32_error(
    get_node_cluster_state_sys(
      @Win32Runtime.wide_cstr_ptr(node_name_w_z),
      pdw_cluster_state,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_node_cluster_state`")
pub fn try_get_node_cluster_state(
  node_name_w_z : Bytes,
  pdw_cluster_state : Bytes,
) -> Result[Unit, UInt32] {
  ignore(node_name_w_z)
  ignore(pdw_cluster_state)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_online_resource(h_resource : UInt64) -> Result[Unit, UInt32] {
  result_from_win32_error(online_cluster_resource(h_resource))
}

///|
#cfg(not(platform="windows"))
pub fn try_online_resource(h_resource : UInt64) -> Result[Unit, UInt32] {
  ignore(h_resource)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_offline_resource(h_resource : UInt64) -> Result[Unit, UInt32] {
  result_from_win32_error(offline_cluster_resource(h_resource))
}

///|
#cfg(not(platform="windows"))
pub fn try_offline_resource(h_resource : UInt64) -> Result[Unit, UInt32] {
  ignore(h_resource)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_online_group(
  h_group : UInt64,
  h_destination_node : UInt64,
) -> Result[Unit, UInt32] {
  result_from_win32_error(online_cluster_group(h_group, h_destination_node))
}

///|
#cfg(not(platform="windows"))
pub fn try_online_group(
  h_group : UInt64,
  h_destination_node : UInt64,
) -> Result[Unit, UInt32] {
  ignore(h_group)
  ignore(h_destination_node)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_offline_group(h_group : UInt64) -> Result[Unit, UInt32] {
  result_from_win32_error(offline_cluster_group(h_group))
}

///|
#cfg(not(platform="windows"))
pub fn try_offline_group(h_group : UInt64) -> Result[Unit, UInt32] {
  ignore(h_group)
  Ok(())
}
