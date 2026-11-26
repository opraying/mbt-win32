///|
/// Typed helpers over Ktmw32 sys bindings.
/// KTM transactions: BOOL → `result_from_bool`; HANDLE → `result_from_handle`.
#cfg(platform="windows")
#deprecated("use `commit_transaction`")
pub fn try_commit_transaction(
  transaction_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(commit_transaction_sys(transaction_handle))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `commit_transaction`")
pub fn try_commit_transaction(
  transaction_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(transaction_handle)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `commit_transaction_async`")
pub fn try_commit_transaction_async(
  transaction_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    commit_transaction_async_sys(transaction_handle),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `commit_transaction_async`")
pub fn try_commit_transaction_async(
  transaction_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(transaction_handle)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `create_transaction`")
pub fn try_create_transaction(
  lp_transaction_attributes : UInt64,
  uow : UInt64,
  create_options : UInt32,
  isolation_level : UInt32,
  isolation_flags : UInt32,
  timeout : UInt32,
  description : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_handle(
    create_transaction_sys(
      lp_transaction_attributes, uow, create_options, isolation_level, isolation_flags,
      timeout, description,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `create_transaction`")
pub fn try_create_transaction(
  lp_transaction_attributes : UInt64,
  uow : UInt64,
  create_options : UInt32,
  isolation_level : UInt32,
  isolation_flags : UInt32,
  timeout : UInt32,
  description : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(lp_transaction_attributes)
  ignore(uow)
  ignore(create_options)
  ignore(isolation_level)
  ignore(isolation_flags)
  ignore(timeout)
  ignore(description)
  Ok(0UL)
}

///|
#cfg(platform="windows")
#deprecated("use `get_transaction_id`")
pub fn try_get_transaction_id(
  transaction_handle : UInt64,
  transaction_id : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    get_transaction_id_sys(transaction_handle, transaction_id),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_transaction_id`")
pub fn try_get_transaction_id(
  transaction_handle : UInt64,
  transaction_id : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(transaction_handle)
  ignore(transaction_id)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `open_transaction`")
pub fn try_open_transaction(
  dw_desired_access : UInt32,
  transaction_id : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_handle(
    open_transaction_sys(dw_desired_access, transaction_id),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `open_transaction`")
pub fn try_open_transaction(
  dw_desired_access : UInt32,
  transaction_id : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(dw_desired_access)
  ignore(transaction_id)
  Ok(0UL)
}

///|
#cfg(platform="windows")
#deprecated("use `recover_enlistment`")
pub fn try_recover_enlistment(
  enlistment_handle : UInt64,
  enlistment_key : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    recover_enlistment_sys(enlistment_handle, enlistment_key),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `recover_enlistment`")
pub fn try_recover_enlistment(
  enlistment_handle : UInt64,
  enlistment_key : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(enlistment_handle)
  ignore(enlistment_key)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `recover_resource_manager`")
pub fn try_recover_resource_manager(
  resource_manager_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    recover_resource_manager_sys(resource_manager_handle),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `recover_resource_manager`")
pub fn try_recover_resource_manager(
  resource_manager_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(resource_manager_handle)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `recover_transaction_manager`")
pub fn try_recover_transaction_manager(
  transaction_manager_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    recover_transaction_manager_sys(transaction_manager_handle),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `recover_transaction_manager`")
pub fn try_recover_transaction_manager(
  transaction_manager_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(transaction_manager_handle)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `rollback_transaction`")
pub fn try_rollback_transaction(
  transaction_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(rollback_transaction_sys(transaction_handle))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `rollback_transaction`")
pub fn try_rollback_transaction(
  transaction_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(transaction_handle)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `rollback_transaction_async`")
pub fn try_rollback_transaction_async(
  transaction_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    rollback_transaction_async_sys(transaction_handle),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `rollback_transaction_async`")
pub fn try_rollback_transaction_async(
  transaction_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(transaction_handle)
  Ok(())
}

///|
/// Deepen additions
#cfg(platform="windows")
#deprecated("use `create_transaction_manager`")
pub fn try_create_transaction_manager(
  lp_transaction_attributes : UInt64,
  log_file_name : UInt64,
  create_options : UInt32,
  commit_strength : UInt32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_handle(
    create_transaction_manager_sys(
      lp_transaction_attributes, log_file_name, create_options, commit_strength,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `create_transaction_manager`")
pub fn try_create_transaction_manager(
  lp_transaction_attributes : UInt64,
  log_file_name : UInt64,
  create_options : UInt32,
  commit_strength : UInt32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(lp_transaction_attributes)
  ignore(log_file_name)
  ignore(create_options)
  ignore(commit_strength)
  Ok(0UL)
}

///|
#cfg(platform="windows")
#deprecated("use `open_transaction_manager`")
pub fn try_open_transaction_manager(
  log_file_name : UInt64,
  desired_access : UInt32,
  open_options : UInt32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_handle(
    open_transaction_manager_sys(log_file_name, desired_access, open_options),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `open_transaction_manager`")
pub fn try_open_transaction_manager(
  log_file_name : UInt64,
  desired_access : UInt32,
  open_options : UInt32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(log_file_name)
  ignore(desired_access)
  ignore(open_options)
  Ok(0UL)
}

///|
#cfg(platform="windows")
#deprecated("use `get_transaction_manager_id`")
pub fn try_get_transaction_manager_id(
  transaction_manager_handle : UInt64,
  transaction_manager_id : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    get_transaction_manager_id_sys(
      transaction_manager_handle, transaction_manager_id,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_transaction_manager_id`")
pub fn try_get_transaction_manager_id(
  transaction_manager_handle : UInt64,
  transaction_manager_id : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(transaction_manager_handle)
  ignore(transaction_manager_id)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `commit_complete`")
pub fn try_commit_complete(
  enlistment_handle : UInt64,
  tm_virtual_clock : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    commit_complete_sys(enlistment_handle, tm_virtual_clock),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `commit_complete`")
pub fn try_commit_complete(
  enlistment_handle : UInt64,
  tm_virtual_clock : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(enlistment_handle)
  ignore(tm_virtual_clock)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `commit_enlistment`")
pub fn try_commit_enlistment(
  enlistment_handle : UInt64,
  tm_virtual_clock : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    commit_enlistment_sys(enlistment_handle, tm_virtual_clock),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `commit_enlistment`")
pub fn try_commit_enlistment(
  enlistment_handle : UInt64,
  tm_virtual_clock : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(enlistment_handle)
  ignore(tm_virtual_clock)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `prepare_complete`")
pub fn try_prepare_complete(
  enlistment_handle : UInt64,
  tm_virtual_clock : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    prepare_complete_sys(enlistment_handle, tm_virtual_clock),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `prepare_complete`")
pub fn try_prepare_complete(
  enlistment_handle : UInt64,
  tm_virtual_clock : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(enlistment_handle)
  ignore(tm_virtual_clock)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `prepare_enlistment`")
pub fn try_prepare_enlistment(
  enlistment_handle : UInt64,
  tm_virtual_clock : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    prepare_enlistment_sys(enlistment_handle, tm_virtual_clock),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `prepare_enlistment`")
pub fn try_prepare_enlistment(
  enlistment_handle : UInt64,
  tm_virtual_clock : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(enlistment_handle)
  ignore(tm_virtual_clock)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `rollback_complete`")
pub fn try_rollback_complete(
  enlistment_handle : UInt64,
  tm_virtual_clock : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    rollback_complete_sys(enlistment_handle, tm_virtual_clock),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `rollback_complete`")
pub fn try_rollback_complete(
  enlistment_handle : UInt64,
  tm_virtual_clock : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(enlistment_handle)
  ignore(tm_virtual_clock)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `rollback_enlistment`")
pub fn try_rollback_enlistment(
  enlistment_handle : UInt64,
  tm_virtual_clock : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    rollback_enlistment_sys(enlistment_handle, tm_virtual_clock),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `rollback_enlistment`")
pub fn try_rollback_enlistment(
  enlistment_handle : UInt64,
  tm_virtual_clock : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(enlistment_handle)
  ignore(tm_virtual_clock)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `set_transaction_information`")
pub fn try_set_transaction_information(
  transaction_handle : UInt64,
  isolation_level : UInt32,
  isolation_flags : UInt32,
  timeout : UInt32,
  description : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    set_transaction_information_sys(
      transaction_handle, isolation_level, isolation_flags, timeout, description,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `set_transaction_information`")
pub fn try_set_transaction_information(
  transaction_handle : UInt64,
  isolation_level : UInt32,
  isolation_flags : UInt32,
  timeout : UInt32,
  description : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(transaction_handle)
  ignore(isolation_level)
  ignore(isolation_flags)
  ignore(timeout)
  ignore(description)
  Ok(())
}
