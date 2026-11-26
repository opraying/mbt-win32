///|
/// Typed helpers over Heapapi sys bindings.
#cfg(platform="windows")
pub fn process_heap() -> UInt64 {
  get_process_heap()
}

///|
#cfg(not(platform="windows"))
pub fn process_heap() -> UInt64 {
  0UL
}

///|
#cfg(platform="windows")
#deprecated("use `heap_create`")
pub fn create(
  fl_options : UInt32,
  dw_initial_size : UInt64,
  dw_maximum_size : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_handle(
    heap_create_sys(fl_options, dw_initial_size, dw_maximum_size),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `heap_create`")
pub fn create(
  fl_options : UInt32,
  dw_initial_size : UInt64,
  dw_maximum_size : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(fl_options)
  ignore(dw_initial_size)
  ignore(dw_maximum_size)
  Ok(0UL)
}

///|
#cfg(platform="windows")
#deprecated("use `heap_destroy`")
pub fn destroy(h_heap : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(heap_destroy_sys(h_heap))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `heap_destroy`")
pub fn destroy(h_heap : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_heap)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn alloc(
  h_heap : UInt64,
  dw_flags : UInt32,
  dw_bytes : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_handle(heap_alloc(h_heap, dw_flags, dw_bytes))
}

///|
#cfg(not(platform="windows"))
pub fn alloc(
  h_heap : UInt64,
  dw_flags : UInt32,
  dw_bytes : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(h_heap)
  ignore(dw_flags)
  ignore(dw_bytes)
  Ok(0UL)
}

///|
#cfg(platform="windows")
#deprecated("use `heap_free`")
pub fn free(
  h_heap : UInt64,
  dw_flags : UInt32,
  lp_mem : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(heap_free_sys(h_heap, dw_flags, lp_mem))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `heap_free`")
pub fn free(
  h_heap : UInt64,
  dw_flags : UInt32,
  lp_mem : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_heap)
  ignore(dw_flags)
  ignore(lp_mem)
  Ok(())
}

///|
/// `HeapSize` failure sentinel is `(SIZE_T)-1`.
#cfg(platform="windows")
pub fn size(
  h_heap : UInt64,
  dw_flags : UInt32,
  lp_mem : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  let n = heap_size(h_heap, dw_flags, lp_mem)
  if n == 0xFFFFFFFFFFFFFFFFUL {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
pub fn size(
  h_heap : UInt64,
  dw_flags : UInt32,
  lp_mem : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(h_heap)
  ignore(dw_flags)
  ignore(lp_mem)
  Ok(0UL)
}

///|
#cfg(platform="windows")
pub fn realloc(
  h_heap : UInt64,
  dw_flags : UInt32,
  lp_mem : UInt64,
  dw_bytes : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_handle(
    heap_re_alloc(h_heap, dw_flags, lp_mem, dw_bytes),
  )
}

///|
#cfg(not(platform="windows"))
pub fn realloc(
  h_heap : UInt64,
  dw_flags : UInt32,
  lp_mem : UInt64,
  dw_bytes : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(h_heap)
  ignore(dw_flags)
  ignore(lp_mem)
  ignore(dw_bytes)
  Ok(0UL)
}

///|
#cfg(platform="windows")
pub fn try_validate(
  h_heap : UInt64,
  dw_flags : UInt32,
  lp_mem : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(heap_validate(h_heap, dw_flags, lp_mem))
}

///|
#cfg(not(platform="windows"))
pub fn try_validate(
  h_heap : UInt64,
  dw_flags : UInt32,
  lp_mem : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_heap)
  ignore(dw_flags)
  ignore(lp_mem)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `heap_lock`")
pub fn try_lock(h_heap : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(heap_lock_sys(h_heap))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `heap_lock`")
pub fn try_lock(h_heap : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_heap)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `heap_unlock`")
pub fn try_unlock(h_heap : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(heap_unlock_sys(h_heap))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `heap_unlock`")
pub fn try_unlock(h_heap : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_heap)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn compact(h_heap : UInt64, dw_flags : UInt32) -> UInt64 {
  heap_compact(h_heap, dw_flags)
}

///|
#cfg(not(platform="windows"))
pub fn compact(h_heap : UInt64, dw_flags : UInt32) -> UInt64 {
  ignore(h_heap)
  ignore(dw_flags)
  0UL
}

///|
#cfg(platform="windows")
#deprecated("use `heap_walk`")
pub fn try_walk(
  h_heap : UInt64,
  lp_entry : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(heap_walk_sys(h_heap, lp_entry))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `heap_walk`")
pub fn try_walk(
  h_heap : UInt64,
  lp_entry : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_heap)
  ignore(lp_entry)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_summary(
  h_heap : UInt64,
  dw_flags : UInt32,
  lp_summary : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(heap_summary(h_heap, dw_flags, lp_summary))
}

///|
#cfg(not(platform="windows"))
pub fn try_summary(
  h_heap : UInt64,
  dw_flags : UInt32,
  lp_summary : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_heap)
  ignore(dw_flags)
  ignore(lp_summary)
  Ok(())
}
