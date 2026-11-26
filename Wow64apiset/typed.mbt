///|
/// Typed helpers over Wow64apiset sys bindings.
/// BOOL → `result_from_bool`; directory helpers return char count (`0` = fail).
#cfg(platform="windows")
pub fn system_wow64_directory_a(
  lp_buffer : UInt64,
  u_size : UInt32,
) -> Result[UInt32, @Win32Runtime.Win32Error] {
  let n = get_system_wow64_directory_a(lp_buffer, u_size)
  if n == 0U {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn system_wow64_directory_a(
  lp_buffer : UInt64,
  u_size : UInt32,
) -> Result[UInt32, @Win32Runtime.Win32Error] {
  ignore(lp_buffer)
  ignore(u_size)
  Ok(0U)
}

///|
#cfg(platform="windows")
pub fn system_wow64_directory_w(
  lp_buffer : UInt64,
  u_size : UInt32,
) -> Result[UInt32, @Win32Runtime.Win32Error] {
  let n = get_system_wow64_directory_w(lp_buffer, u_size)
  if n == 0U {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn system_wow64_directory_w(
  lp_buffer : UInt64,
  u_size : UInt32,
) -> Result[UInt32, @Win32Runtime.Win32Error] {
  ignore(lp_buffer)
  ignore(u_size)
  Ok(0U)
}

///|
#cfg(platform="windows")
#deprecated("use `is_wow64_process`")
pub fn process_is_wow64(
  h_process : UInt64,
  wow64process : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(is_wow64_process_sys(h_process, wow64process))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `is_wow64_process`")
pub fn process_is_wow64(
  h_process : UInt64,
  wow64process : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_process)
  ignore(wow64process)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `is_wow64_process2`")
pub fn process_is_wow64_2(
  h_process : UInt64,
  p_process_machine : UInt64,
  p_native_machine : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    is_wow64_process2_sys(h_process, p_process_machine, p_native_machine),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `is_wow64_process2`")
pub fn process_is_wow64_2(
  h_process : UInt64,
  p_process_machine : UInt64,
  p_native_machine : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_process)
  ignore(p_process_machine)
  ignore(p_native_machine)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `wow64_disable_wow64_fs_redirection`")
pub fn disable_fs_redirection(
  old_value : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    wow64_disable_wow64_fs_redirection_sys(old_value),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `wow64_disable_wow64_fs_redirection`")
pub fn disable_fs_redirection(
  old_value : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(old_value)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn enable_fs_redirection(
  wow64fs_enable_redirection : Bool,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    wow64_enable_wow64_fs_redirection(
      if wow64fs_enable_redirection {
        1
      } else {
        0
      },
    ).to_int(),
  )
}

///|
#cfg(not(platform="windows"))
pub fn enable_fs_redirection(
  wow64fs_enable_redirection : Bool,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(wow64fs_enable_redirection)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `wow64_revert_wow64_fs_redirection`")
pub fn revert_fs_redirection(
  ol_value : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    wow64_revert_wow64_fs_redirection_sys(ol_value),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `wow64_revert_wow64_fs_redirection`")
pub fn revert_fs_redirection(
  ol_value : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(ol_value)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn suspend_thread(h_thread : UInt64) -> UInt32 {
  wow64_suspend_thread(h_thread)
}

///|
#cfg(not(platform="windows"))
pub fn suspend_thread(h_thread : UInt64) -> UInt32 {
  ignore(h_thread)
  0U
}

///|
#cfg(platform="windows")
pub fn system_wow64_directory2_a(
  lp_buffer : UInt64,
  u_size : UInt32,
  image_file_machine_type : UInt16,
) -> Result[UInt32, @Win32Runtime.Win32Error] {
  let n = get_system_wow64_directory2a(
    lp_buffer, u_size, image_file_machine_type,
  )
  if n == 0U {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn system_wow64_directory2_a(
  lp_buffer : UInt64,
  u_size : UInt32,
  image_file_machine_type : UInt16,
) -> Result[UInt32, @Win32Runtime.Win32Error] {
  ignore(lp_buffer)
  ignore(u_size)
  ignore(image_file_machine_type)
  Ok(0U)
}

///|
#cfg(platform="windows")
pub fn system_wow64_directory2_w(
  lp_buffer : UInt64,
  u_size : UInt32,
  image_file_machine_type : UInt16,
) -> Result[UInt32, @Win32Runtime.Win32Error] {
  let n = get_system_wow64_directory2w(
    lp_buffer, u_size, image_file_machine_type,
  )
  if n == 0U {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn system_wow64_directory2_w(
  lp_buffer : UInt64,
  u_size : UInt32,
  image_file_machine_type : UInt16,
) -> Result[UInt32, @Win32Runtime.Win32Error] {
  ignore(lp_buffer)
  ignore(u_size)
  ignore(image_file_machine_type)
  Ok(0U)
}

///|
#cfg(platform="windows")
#deprecated("use `is_wow64_guest_machine_supported`")
pub fn guest_machine_supported(
  wow_guest_machine : UInt16,
  machine_is_supported : Bytes,
) -> Result[Unit, Int32] {
  let hr = is_wow64_guest_machine_supported_sys(
    wow_guest_machine, machine_is_supported,
  )
  if hr == 0 {
    Ok(())
  } else {
    Err(hr)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `is_wow64_guest_machine_supported`")
pub fn guest_machine_supported(
  wow_guest_machine : UInt16,
  machine_is_supported : Bytes,
) -> Result[Unit, Int32] {
  ignore(wow_guest_machine)
  ignore(machine_is_supported)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `wow64_get_thread_context`")
pub fn try_wow64_get_thread_context(
  h_thread : UInt64,
  lp_context : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    wow64_get_thread_context_sys(h_thread, lp_context),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `wow64_get_thread_context`")
pub fn try_wow64_get_thread_context(
  h_thread : UInt64,
  lp_context : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_thread)
  ignore(lp_context)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `wow64_set_thread_context`")
pub fn try_wow64_set_thread_context(
  h_thread : UInt64,
  lp_context : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    wow64_set_thread_context_sys(h_thread, lp_context),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `wow64_set_thread_context`")
pub fn try_wow64_set_thread_context(
  h_thread : UInt64,
  lp_context : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_thread)
  ignore(lp_context)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn set_thread_default_guest_machine(machine : UInt16) -> UInt16 {
  wow64_set_thread_default_guest_machine(machine)
}

///|
#cfg(not(platform="windows"))
pub fn set_thread_default_guest_machine(machine : UInt16) -> UInt16 {
  ignore(machine)
  (0 : UInt16)
}
