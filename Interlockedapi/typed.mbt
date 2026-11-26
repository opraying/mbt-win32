///|
/// Typed helpers over Interlockedapi sys bindings.
/// SList interlocked helpers (pass-through; Sys names already clear).
#cfg(platform="windows")
pub fn flush_s_list(list_head : Bytes) -> UInt64 {
  interlocked_flush_s_list(list_head)
}

///|
#cfg(not(platform="windows"))
pub fn flush_s_list(list_head : Bytes) -> UInt64 {
  ignore(list_head)
  0UL
}

///|
#cfg(platform="windows")
pub fn pop_entry_s_list(list_head : Bytes) -> UInt64 {
  interlocked_pop_entry_s_list(list_head)
}

///|
#cfg(not(platform="windows"))
pub fn pop_entry_s_list(list_head : Bytes) -> UInt64 {
  ignore(list_head)
  0UL
}

///|
#cfg(platform="windows")
pub fn push_entry_s_list(list_head : Bytes, list_entry : Bytes) -> UInt64 {
  interlocked_push_entry_s_list(list_head, list_entry)
}

///|
#cfg(not(platform="windows"))
pub fn push_entry_s_list(list_head : Bytes, list_entry : Bytes) -> UInt64 {
  ignore(list_head)
  ignore(list_entry)
  0UL
}

///|
#cfg(platform="windows")
pub fn depth_s_list(list_head : Bytes) -> UInt16 {
  query_depth_s_list(list_head)
}

///|
#cfg(not(platform="windows"))
pub fn depth_s_list(list_head : Bytes) -> UInt16 {
  ignore(list_head)
  (0 : UInt16)
}

///|
#cfg(platform="windows")
pub fn init_s_list_head(list_head : Bytes) -> Unit {
  initialize_s_list_head(list_head)
}

///|
#cfg(not(platform="windows"))
pub fn init_s_list_head(list_head : Bytes) -> Unit {
  ignore(list_head)
}

///|
#cfg(platform="windows")
pub fn push_list_s_list_ex(
  list_head : Bytes,
  list : Bytes,
  list_end : Bytes,
  count : UInt32,
) -> UInt64 {
  interlocked_push_list_s_list_ex(list_head, list, list_end, count)
}

///|
#cfg(not(platform="windows"))
pub fn push_list_s_list_ex(
  list_head : Bytes,
  list : Bytes,
  list_end : Bytes,
  count : UInt32,
) -> UInt64 {
  ignore(list_head)
  ignore(list)
  ignore(list_end)
  ignore(count)
  0UL
}

///|
#cfg(platform="windows")
pub fn rtl_init_s_list_head(list_head : Bytes) -> Unit {
  rtl_initialize_s_list_head(list_head)
}

///|
#cfg(not(platform="windows"))
pub fn rtl_init_s_list_head(list_head : Bytes) -> Unit {
  ignore(list_head)
}

///|
#cfg(platform="windows")
pub fn rtl_depth_s_list(list_head : Bytes) -> UInt16 {
  rtl_query_depth_s_list(list_head)
}

///|
#cfg(not(platform="windows"))
pub fn rtl_depth_s_list(list_head : Bytes) -> UInt16 {
  ignore(list_head)
  (0 : UInt16)
}

///|
#cfg(platform="windows")
pub fn try_rtl_first_entry_s_list(list_head : Bytes) -> UInt64 {
  rtl_first_entry_s_list(list_head)
}

///|
#cfg(not(platform="windows"))
pub fn try_rtl_first_entry_s_list(list_head : Bytes) -> UInt64 {
  ignore(list_head)
  0UL
}

///|
#cfg(platform="windows")
pub fn rtl_push_entry_s_list(list_head : Bytes, list_entry : Bytes) -> UInt64 {
  rtl_interlocked_push_entry_s_list(list_head, list_entry)
}

///|
#cfg(not(platform="windows"))
pub fn rtl_push_entry_s_list(list_head : Bytes, list_entry : Bytes) -> UInt64 {
  ignore(list_head)
  ignore(list_entry)
  0UL
}

///|
#cfg(platform="windows")
pub fn rtl_pop_entry_s_list(list_head : Bytes) -> UInt64 {
  rtl_interlocked_pop_entry_s_list(list_head)
}

///|
#cfg(not(platform="windows"))
pub fn rtl_pop_entry_s_list(list_head : Bytes) -> UInt64 {
  ignore(list_head)
  0UL
}
