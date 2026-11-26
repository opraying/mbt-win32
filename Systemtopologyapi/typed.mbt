///|
/// Typed helpers over Systemtopologyapi sys bindings.
/// NUMA queries: BOOL → `result_from_bool`.
#cfg(platform="windows")
#deprecated("use `get_numa_highest_node_number`")
pub fn numa_highest_node_number(
  highest_node_number : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    get_numa_highest_node_number_sys(highest_node_number),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_numa_highest_node_number`")
pub fn numa_highest_node_number(
  highest_node_number : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(highest_node_number)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_numa_node_processor_mask2`")
pub fn numa_node_processor_mask2(
  node_number : UInt16,
  processor_masks : UInt64,
  processor_mask_count : UInt16,
  required_mask_count : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    get_numa_node_processor_mask2_sys(
      node_number, processor_masks, processor_mask_count, required_mask_count,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_numa_node_processor_mask2`")
pub fn numa_node_processor_mask2(
  node_number : UInt16,
  processor_masks : UInt64,
  processor_mask_count : UInt16,
  required_mask_count : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(node_number)
  ignore(processor_masks)
  ignore(processor_mask_count)
  ignore(required_mask_count)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn numa_node_processor_mask_ex(
  node : UInt16,
  processor_mask : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    get_numa_node_processor_mask_ex(node, processor_mask),
  )
}

///|
#cfg(not(platform="windows"))
pub fn numa_node_processor_mask_ex(
  node : UInt16,
  processor_mask : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(node)
  ignore(processor_mask)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_numa_proximity_node_ex`")
pub fn numa_proximity_node_ex(
  proximity_id : UInt32,
  node_number : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    get_numa_proximity_node_ex_sys(proximity_id, node_number),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_numa_proximity_node_ex`")
pub fn numa_proximity_node_ex(
  proximity_id : UInt32,
  node_number : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(proximity_id)
  ignore(node_number)
  Ok(())
}
