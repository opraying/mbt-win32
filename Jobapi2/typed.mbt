///|
/// Typed helpers over Jobapi2 sys bindings.
/// Typed `Result` wrappers over sys bindings.
#cfg(platform="windows")
#deprecated("use `assign_process_to_job_object`")
pub fn try_assign_process_to_job_object(
  h_job : UInt64,
  h_process : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    assign_process_to_job_object_sys(h_job, h_process),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `assign_process_to_job_object`")
pub fn try_assign_process_to_job_object(
  h_job : UInt64,
  h_process : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_job)
  ignore(h_process)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `create_job_object`")
pub fn try_create_job_object_w(
  lp_job_attributes : UInt64,
  lp_name : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lp_name)
  @Win32Runtime.result_from_handle(
    create_job_object_w(lp_job_attributes, @Win32Runtime.wide_cstr_ptr(lp_name)),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `create_job_object`")
pub fn try_create_job_object_w(
  lp_job_attributes : UInt64,
  lp_name : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(lp_job_attributes)
  ignore(lp_name)
  Ok(0UL)
}

///|
#cfg(platform="windows")
pub fn try_free_memory_job_object(buffer : UInt64) -> Unit {
  free_memory_job_object(buffer)
}

///|
#cfg(not(platform="windows"))
pub fn try_free_memory_job_object(buffer : UInt64) -> Unit {
  ignore(buffer)
}

///|
#cfg(platform="windows")
#deprecated("use `open_job_object`")
pub fn try_open_job_object_w(
  dw_desired_access : UInt32,
  b_inherit_handle : Int32,
  lp_name : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lp_name)
  @Win32Runtime.result_from_handle(
    open_job_object_w(
      dw_desired_access,
      b_inherit_handle,
      @Win32Runtime.wide_cstr_ptr(lp_name),
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `open_job_object`")
pub fn try_open_job_object_w(
  dw_desired_access : UInt32,
  b_inherit_handle : Int32,
  lp_name : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(dw_desired_access)
  ignore(b_inherit_handle)
  ignore(lp_name)
  Ok(0UL)
}

///|
#cfg(platform="windows")
#deprecated("use `query_information_job_object`")
pub fn try_query_information_job_object(
  h_job : UInt64,
  job_object_information_class : Int32,
  lp_job_object_information : UInt64,
  cb_job_object_information_length : UInt32,
  lp_return_length : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    query_information_job_object_sys(
      h_job, job_object_information_class, lp_job_object_information, cb_job_object_information_length,
      lp_return_length,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `query_information_job_object`")
pub fn try_query_information_job_object(
  h_job : UInt64,
  job_object_information_class : Int32,
  lp_job_object_information : UInt64,
  cb_job_object_information_length : UInt32,
  lp_return_length : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_job)
  ignore(job_object_information_class)
  ignore(lp_job_object_information)
  ignore(cb_job_object_information_length)
  ignore(lp_return_length)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `set_information_job_object`")
pub fn try_set_information_job_object(
  h_job : UInt64,
  job_object_information_class : Int32,
  lp_job_object_information : UInt64,
  cb_job_object_information_length : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    set_information_job_object_sys(
      h_job, job_object_information_class, lp_job_object_information, cb_job_object_information_length,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `set_information_job_object`")
pub fn try_set_information_job_object(
  h_job : UInt64,
  job_object_information_class : Int32,
  lp_job_object_information : UInt64,
  cb_job_object_information_length : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_job)
  ignore(job_object_information_class)
  ignore(lp_job_object_information)
  ignore(cb_job_object_information_length)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `terminate_job_object`")
pub fn try_terminate_job_object(
  h_job : UInt64,
  u_exit_code : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(terminate_job_object_sys(h_job, u_exit_code))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `terminate_job_object`")
pub fn try_terminate_job_object(
  h_job : UInt64,
  u_exit_code : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_job)
  ignore(u_exit_code)
  Ok(())
}
