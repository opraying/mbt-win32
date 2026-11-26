///|
/// Typed helpers over Memoryapi sys bindings.
#cfg(platform="windows")
pub fn large_page_minimum() -> UInt64 {
  get_large_page_minimum()
}

///|
#cfg(not(platform="windows"))
pub fn large_page_minimum() -> UInt64 {
  0UL
}

///|
#cfg(platform="windows")
pub fn virtual_query_into(
  lp_address : UInt64,
  lp_buffer : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  let n = virtual_query(
    lp_address,
    lp_buffer,
    lp_buffer.length().reinterpret_as_uint().to_uint64(),
  )
  if n == 0UL {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn virtual_query_into(
  lp_address : UInt64,
  lp_buffer : Bytes,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(lp_address)
  ignore(lp_buffer)
  Ok(0UL)
}

///|
#cfg(platform="windows")
#deprecated("use `set_process_working_set_size`")
pub fn set_working_set(
  h_process : UInt64,
  dw_minimum_working_set_size : UInt64,
  dw_maximum_working_set_size : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    set_process_working_set_size_sys(
      h_process, dw_minimum_working_set_size, dw_maximum_working_set_size,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `set_process_working_set_size`")
pub fn set_working_set(
  h_process : UInt64,
  dw_minimum_working_set_size : UInt64,
  dw_maximum_working_set_size : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_process)
  ignore(dw_minimum_working_set_size)
  ignore(dw_maximum_working_set_size)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn memory_basic_information(
  lp_address : UInt64,
) -> Result[Bytes, @Win32Runtime.Win32Error] {
  let buf = Bytes::make(SIZEOF_MEMORY_BASIC_INFORMATION, 0)
  match virtual_query_into(lp_address, buf) {
    Ok(_) => Ok(buf)
    Err(e) => Err(e)
  }
}

///|
#cfg(not(platform="windows"))
pub fn memory_basic_information(
  lp_address : UInt64,
) -> Result[Bytes, @Win32Runtime.Win32Error] {
  ignore(lp_address)
  Ok(Bytes::make(SIZEOF_MEMORY_BASIC_INFORMATION, 0))
}

///|
#cfg(platform="windows")
#deprecated("use `virtual_free`")
pub fn virtual_free_mem(
  lp_address : UInt64,
  dw_size : UInt64,
  dw_free_type : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    virtual_free_sys(lp_address, dw_size, dw_free_type),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `virtual_free`")
pub fn virtual_free_mem(
  lp_address : UInt64,
  dw_size : UInt64,
  dw_free_type : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lp_address)
  ignore(dw_size)
  ignore(dw_free_type)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `virtual_lock`")
pub fn virtual_lock_mem(
  lp_address : UInt64,
  dw_size : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(virtual_lock_sys(lp_address, dw_size))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `virtual_lock`")
pub fn virtual_lock_mem(
  lp_address : UInt64,
  dw_size : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lp_address)
  ignore(dw_size)
  Ok(())
}
