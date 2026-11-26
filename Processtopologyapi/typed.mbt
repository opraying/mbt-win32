///|
/// Typed helpers over Processtopologyapi sys bindings.
/// BOOL → `result_from_bool`.
#cfg(platform="windows")
#deprecated("use `get_process_default_cpu_set_masks`")
pub fn try_get_process_default_cpu_set_masks(
  process : UInt64,
  cpu_set_masks : UInt64,
  cpu_set_mask_count : UInt16,
  required_mask_count : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    get_process_default_cpu_set_masks_sys(
      process, cpu_set_masks, cpu_set_mask_count, required_mask_count,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_process_default_cpu_set_masks`")
pub fn try_get_process_default_cpu_set_masks(
  process : UInt64,
  cpu_set_masks : UInt64,
  cpu_set_mask_count : UInt16,
  required_mask_count : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(process)
  ignore(cpu_set_masks)
  ignore(cpu_set_mask_count)
  ignore(required_mask_count)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_set_process_default_cpu_set_masks(
  process : UInt64,
  cpu_set_masks : UInt64,
  cpu_set_mask_count : UInt16,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    set_process_default_cpu_set_masks(
      process, cpu_set_masks, cpu_set_mask_count,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_set_process_default_cpu_set_masks(
  process : UInt64,
  cpu_set_masks : UInt64,
  cpu_set_mask_count : UInt16,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(process)
  ignore(cpu_set_masks)
  ignore(cpu_set_mask_count)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_thread_selected_cpu_set_masks`")
pub fn try_get_thread_selected_cpu_set_masks(
  thread : UInt64,
  cpu_set_masks : UInt64,
  cpu_set_mask_count : UInt16,
  required_mask_count : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    get_thread_selected_cpu_set_masks_sys(
      thread, cpu_set_masks, cpu_set_mask_count, required_mask_count,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_thread_selected_cpu_set_masks`")
pub fn try_get_thread_selected_cpu_set_masks(
  thread : UInt64,
  cpu_set_masks : UInt64,
  cpu_set_mask_count : UInt16,
  required_mask_count : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(thread)
  ignore(cpu_set_masks)
  ignore(cpu_set_mask_count)
  ignore(required_mask_count)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_set_thread_selected_cpu_set_masks(
  thread : UInt64,
  cpu_set_masks : UInt64,
  cpu_set_mask_count : UInt16,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    set_thread_selected_cpu_set_masks(thread, cpu_set_masks, cpu_set_mask_count),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_set_thread_selected_cpu_set_masks(
  thread : UInt64,
  cpu_set_masks : UInt64,
  cpu_set_mask_count : UInt16,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(thread)
  ignore(cpu_set_masks)
  ignore(cpu_set_mask_count)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `release_exclusive_cpu_sets`")
pub fn try_release_exclusive_cpu_sets() -> Result[Unit, Int32] {
  let st = release_exclusive_cpu_sets_sys()
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `release_exclusive_cpu_sets`")
pub fn try_release_exclusive_cpu_sets() -> Result[Unit, Int32] {
  Ok(())
}
