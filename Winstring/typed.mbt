///|
/// Typed helpers over Winstring sys bindings.
/// HRESULT → `result_from_hresult`; len/raw-buffer/empty are value/query helpers.
#cfg(platform="windows")
pub fn compare_string_ordinal(
  string1 : UInt64,
  string2 : UInt64,
  result : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    windows_compare_string_ordinal(string1, string2, result),
  )
}

///|
#cfg(not(platform="windows"))
pub fn compare_string_ordinal(
  string1 : UInt64,
  string2 : UInt64,
  result : Bytes,
) -> Result[Unit, Int32] {
  ignore(string1)
  ignore(string2)
  ignore(result)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn concat_string(
  string1 : UInt64,
  string2 : UInt64,
  new_string : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    windows_concat_string(string1, string2, new_string),
  )
}

///|
#cfg(not(platform="windows"))
pub fn concat_string(
  string1 : UInt64,
  string2 : UInt64,
  new_string : Bytes,
) -> Result[Unit, Int32] {
  ignore(string1)
  ignore(string2)
  ignore(new_string)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn create_string(
  source_string : UInt64,
  length : UInt32,
  string : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    windows_create_string(source_string, length, string),
  )
}

///|
#cfg(not(platform="windows"))
pub fn create_string(
  source_string : UInt64,
  length : UInt32,
  string : Bytes,
) -> Result[Unit, Int32] {
  ignore(source_string)
  ignore(length)
  ignore(string)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn delete_string(string : UInt64) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(windows_delete_string(string))
}

///|
#cfg(not(platform="windows"))
pub fn delete_string(string : UInt64) -> Result[Unit, Int32] {
  ignore(string)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn delete_string_buffer(buffer_handle : UInt64) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(windows_delete_string_buffer(buffer_handle))
}

///|
#cfg(not(platform="windows"))
pub fn delete_string_buffer(buffer_handle : UInt64) -> Result[Unit, Int32] {
  ignore(buffer_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn duplicate_string(
  string : UInt64,
  new_string : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    windows_duplicate_string(string, new_string),
  )
}

///|
#cfg(not(platform="windows"))
pub fn duplicate_string(
  string : UInt64,
  new_string : Bytes,
) -> Result[Unit, Int32] {
  ignore(string)
  ignore(new_string)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_string_len(string : UInt64) -> UInt32 {
  windows_get_string_len(string)
}

///|
#cfg(not(platform="windows"))
pub fn get_string_len(string : UInt64) -> UInt32 {
  ignore(string)
  0U
}

///|
#cfg(platform="windows")
pub fn get_string_raw_buffer(string : UInt64, length : UInt64) -> UInt64 {
  windows_get_string_raw_buffer(string, length)
}

///|
#cfg(not(platform="windows"))
pub fn get_string_raw_buffer(string : UInt64, length : UInt64) -> UInt64 {
  ignore(string)
  ignore(length)
  0UL
}

///|
#cfg(platform="windows")
pub fn is_string_empty(string : UInt64) -> Bool {
  @Win32Runtime.bool_from_win32(windows_is_string_empty(string))
}

///|
#cfg(not(platform="windows"))
pub fn is_string_empty(string : UInt64) -> Bool {
  ignore(string)
  false
}

///|
#cfg(platform="windows")
pub fn replace_string(
  string : UInt64,
  string_replaced : UInt64,
  string_replace_with : UInt64,
  new_string : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    windows_replace_string(
      string, string_replaced, string_replace_with, new_string,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn replace_string(
  string : UInt64,
  string_replaced : UInt64,
  string_replace_with : UInt64,
  new_string : Bytes,
) -> Result[Unit, Int32] {
  ignore(string)
  ignore(string_replaced)
  ignore(string_replace_with)
  ignore(new_string)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn string_has_embedded_null(
  string : UInt64,
  has_embed_null : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    windows_string_has_embedded_null(string, has_embed_null),
  )
}

///|
#cfg(not(platform="windows"))
pub fn string_has_embedded_null(
  string : UInt64,
  has_embed_null : Bytes,
) -> Result[Unit, Int32] {
  ignore(string)
  ignore(has_embed_null)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn substring(
  string : UInt64,
  start_index : UInt32,
  new_string : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    windows_substring(string, start_index, new_string),
  )
}

///|
#cfg(not(platform="windows"))
pub fn substring(
  string : UInt64,
  start_index : UInt32,
  new_string : Bytes,
) -> Result[Unit, Int32] {
  ignore(string)
  ignore(start_index)
  ignore(new_string)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn substring_with_specified_length(
  string : UInt64,
  start_index : UInt32,
  length : UInt32,
  new_string : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    windows_substring_with_specified_length(
      string, start_index, length, new_string,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn substring_with_specified_length(
  string : UInt64,
  start_index : UInt32,
  length : UInt32,
  new_string : Bytes,
) -> Result[Unit, Int32] {
  ignore(string)
  ignore(start_index)
  ignore(length)
  ignore(new_string)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn trim_string_end(
  string : UInt64,
  trim_string : UInt64,
  new_string : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    windows_trim_string_end(string, trim_string, new_string),
  )
}

///|
#cfg(not(platform="windows"))
pub fn trim_string_end(
  string : UInt64,
  trim_string : UInt64,
  new_string : Bytes,
) -> Result[Unit, Int32] {
  ignore(string)
  ignore(trim_string)
  ignore(new_string)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn trim_string_start(
  string : UInt64,
  trim_string : UInt64,
  new_string : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    windows_trim_string_start(string, trim_string, new_string),
  )
}

///|
#cfg(not(platform="windows"))
pub fn trim_string_start(
  string : UInt64,
  trim_string : UInt64,
  new_string : Bytes,
) -> Result[Unit, Int32] {
  ignore(string)
  ignore(trim_string)
  ignore(new_string)
  Ok(())
}
