///|
/// Typed helpers over Namespaceapi sys bindings.
/// Private namespace / boundary descriptor: HANDLE / BOOL.
#cfg(platform="windows")
#deprecated("use `close_private_namespace`")
pub fn try_close_private_namespace(
  handle : UInt64,
  flags : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    close_private_namespace_sys(handle, flags).to_int(),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `close_private_namespace`")
pub fn try_close_private_namespace(
  handle : UInt64,
  flags : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(handle)
  ignore(flags)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `create_boundary_descriptor`")
pub fn try_create_boundary_descriptor_w(
  name_w_z : Bytes,
  flags : UInt32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(name_w_z)
  @Win32Runtime.result_from_handle(
    create_boundary_descriptor_w(@Win32Runtime.wide_cstr_ptr(name_w_z), flags),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `create_boundary_descriptor`")
pub fn try_create_boundary_descriptor_w(
  name_w_z : Bytes,
  flags : UInt32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(name_w_z)
  ignore(flags)
  Ok(0UL)
}

///|
#cfg(platform="windows")
#deprecated("use `create_private_namespace`")
pub fn try_create_private_namespace_w(
  lp_private_namespace_attributes : UInt64,
  lp_boundary_descriptor : UInt64,
  alias_prefix_w_z : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(alias_prefix_w_z)
  @Win32Runtime.result_from_handle(
    create_private_namespace_w(
      lp_private_namespace_attributes,
      lp_boundary_descriptor,
      @Win32Runtime.wide_cstr_ptr(alias_prefix_w_z),
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `create_private_namespace`")
pub fn try_create_private_namespace_w(
  lp_private_namespace_attributes : UInt64,
  lp_boundary_descriptor : UInt64,
  alias_prefix_w_z : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(lp_private_namespace_attributes)
  ignore(lp_boundary_descriptor)
  ignore(alias_prefix_w_z)
  Ok(0UL)
}

///|
#cfg(platform="windows")
pub fn delete_boundary(boundary_descriptor : UInt64) -> Unit {
  delete_boundary_descriptor(boundary_descriptor)
}

///|
#cfg(not(platform="windows"))
pub fn delete_boundary(boundary_descriptor : UInt64) -> Unit {
  ignore(boundary_descriptor)
}

///|
#cfg(platform="windows")
#deprecated("use `open_private_namespace`")
pub fn try_open_private_namespace_w(
  lp_boundary_descriptor : UInt64,
  alias_prefix_w_z : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(alias_prefix_w_z)
  @Win32Runtime.result_from_handle(
    open_private_namespace_w(
      lp_boundary_descriptor,
      @Win32Runtime.wide_cstr_ptr(alias_prefix_w_z),
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `open_private_namespace`")
pub fn try_open_private_namespace_w(
  lp_boundary_descriptor : UInt64,
  alias_prefix_w_z : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(lp_boundary_descriptor)
  ignore(alias_prefix_w_z)
  Ok(0UL)
}

///|
/// Deepen additions
#cfg(platform="windows")
#deprecated("use `add_sid_to_boundary_descriptor`")
pub fn try_add_sid_to_boundary_descriptor(
  boundary_descriptor : Bytes,
  required_sid : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    add_sid_to_boundary_descriptor_sys(boundary_descriptor, required_sid),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `add_sid_to_boundary_descriptor`")
pub fn try_add_sid_to_boundary_descriptor(
  boundary_descriptor : Bytes,
  required_sid : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(boundary_descriptor)
  ignore(required_sid)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `add_integrity_label_to_boundary_descriptor`")
pub fn try_add_integrity_label_to_boundary_descriptor(
  boundary_descriptor : Bytes,
  integrity_label : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    add_integrity_label_to_boundary_descriptor_sys(
      boundary_descriptor, integrity_label,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `add_integrity_label_to_boundary_descriptor`")
pub fn try_add_integrity_label_to_boundary_descriptor(
  boundary_descriptor : Bytes,
  integrity_label : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(boundary_descriptor)
  ignore(integrity_label)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `create_boundary_descriptor`")
pub fn try_create_boundary_descriptor_a(
  name_z : Bytes,
  flags : UInt32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(name_z)
  @Win32Runtime.result_from_handle(
    create_boundary_descriptor_a(@Win32Runtime.cstr_ptr(name_z), flags),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `create_boundary_descriptor`")
pub fn try_create_boundary_descriptor_a(
  name_z : Bytes,
  flags : UInt32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(name_z)
  ignore(flags)
  Ok(0UL)
}

///|
#cfg(platform="windows")
#deprecated("use `create_private_namespace`")
pub fn try_create_private_namespace_a(
  lp_private_namespace_attributes : UInt64,
  lp_boundary_descriptor : UInt64,
  alias_prefix_z : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(alias_prefix_z)
  @Win32Runtime.result_from_handle(
    create_private_namespace_a(
      lp_private_namespace_attributes,
      lp_boundary_descriptor,
      @Win32Runtime.cstr_ptr(alias_prefix_z),
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `create_private_namespace`")
pub fn try_create_private_namespace_a(
  lp_private_namespace_attributes : UInt64,
  lp_boundary_descriptor : UInt64,
  alias_prefix_z : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(lp_private_namespace_attributes)
  ignore(lp_boundary_descriptor)
  ignore(alias_prefix_z)
  Ok(0UL)
}

///|
#cfg(platform="windows")
#deprecated("use `open_private_namespace`")
pub fn try_open_private_namespace_a(
  lp_boundary_descriptor : UInt64,
  alias_prefix_z : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(alias_prefix_z)
  @Win32Runtime.result_from_handle(
    open_private_namespace_a(
      lp_boundary_descriptor,
      @Win32Runtime.cstr_ptr(alias_prefix_z),
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `open_private_namespace`")
pub fn try_open_private_namespace_a(
  lp_boundary_descriptor : UInt64,
  alias_prefix_z : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(lp_boundary_descriptor)
  ignore(alias_prefix_z)
  Ok(0UL)
}

///|
#cfg(platform="windows")
pub fn user_private_namespace_name() -> UInt64 {
  ie_get_user_private_namespace_name()
}

///|
#cfg(not(platform="windows"))
pub fn user_private_namespace_name() -> UInt64 {
  0UL
}
