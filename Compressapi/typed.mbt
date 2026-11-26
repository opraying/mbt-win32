///|
/// Typed helpers over Compressapi sys bindings.
/// BOOL → `result_from_bool`; compressor handles are opaque `Int32`.
#cfg(platform="windows")
#deprecated("use `close_compressor`")
pub fn close_comp(
  compressor_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(close_compressor_sys(compressor_handle))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `close_compressor`")
pub fn close_comp(
  compressor_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(compressor_handle)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `close_decompressor`")
pub fn close_decomp(
  decompressor_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(close_decompressor_sys(decompressor_handle))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `close_decompressor`")
pub fn close_decomp(
  decompressor_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(decompressor_handle)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `create_compressor`")
pub fn try_create_compressor(
  algorithm : UInt32,
  allocation_routines : UInt64,
  compressor_handle : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    create_compressor_sys(algorithm, allocation_routines, compressor_handle),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `create_compressor`")
pub fn try_create_compressor(
  algorithm : UInt32,
  allocation_routines : UInt64,
  compressor_handle : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(algorithm)
  ignore(allocation_routines)
  ignore(compressor_handle)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `create_decompressor`")
pub fn try_create_decompressor(
  algorithm : UInt32,
  allocation_routines : UInt64,
  decompressor_handle : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    create_decompressor_sys(algorithm, allocation_routines, decompressor_handle),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `create_decompressor`")
pub fn try_create_decompressor(
  algorithm : UInt32,
  allocation_routines : UInt64,
  decompressor_handle : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(algorithm)
  ignore(allocation_routines)
  ignore(decompressor_handle)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `reset_compressor`")
pub fn reset_comp(
  compressor_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(reset_compressor_sys(compressor_handle))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `reset_compressor`")
pub fn reset_comp(
  compressor_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(compressor_handle)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `reset_decompressor`")
pub fn reset_decomp(
  decompressor_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(reset_decompressor_sys(decompressor_handle))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `reset_decompressor`")
pub fn reset_decomp(
  decompressor_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(decompressor_handle)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `query_compressor_information`")
pub fn try_query_compressor_information(
  compressor_handle : UInt64,
  compress_information_class : Int32,
  compress_information : UInt64,
  compress_information_size : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    query_compressor_information_sys(
      compressor_handle, compress_information_class, compress_information, compress_information_size,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `query_compressor_information`")
pub fn try_query_compressor_information(
  compressor_handle : UInt64,
  compress_information_class : Int32,
  compress_information : UInt64,
  compress_information_size : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(compressor_handle)
  ignore(compress_information_class)
  ignore(compress_information)
  ignore(compress_information_size)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `query_decompressor_information`")
pub fn try_query_decompressor_information(
  decompressor_handle : UInt64,
  compress_information_class : Int32,
  compress_information : UInt64,
  compress_information_size : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    query_decompressor_information_sys(
      decompressor_handle, compress_information_class, compress_information, compress_information_size,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `query_decompressor_information`")
pub fn try_query_decompressor_information(
  decompressor_handle : UInt64,
  compress_information_class : Int32,
  compress_information : UInt64,
  compress_information_size : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(decompressor_handle)
  ignore(compress_information_class)
  ignore(compress_information)
  ignore(compress_information_size)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `compress`")
pub fn try_compress(
  compressor_handle : UInt64,
  uncompressed_data : UInt64,
  uncompressed_data_size : UInt64,
  compressed_buffer : UInt64,
  compressed_buffer_size : UInt64,
  compressed_data_size : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    compress_sys(
      compressor_handle, uncompressed_data, uncompressed_data_size, compressed_buffer,
      compressed_buffer_size, compressed_data_size,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `compress`")
pub fn try_compress(
  compressor_handle : UInt64,
  uncompressed_data : UInt64,
  uncompressed_data_size : UInt64,
  compressed_buffer : UInt64,
  compressed_buffer_size : UInt64,
  compressed_data_size : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(compressor_handle)
  ignore(uncompressed_data)
  ignore(uncompressed_data_size)
  ignore(compressed_buffer)
  ignore(compressed_buffer_size)
  ignore(compressed_data_size)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `decompress`")
pub fn try_decompress(
  decompressor_handle : UInt64,
  compressed_data : UInt64,
  compressed_data_size : UInt64,
  uncompressed_buffer : UInt64,
  uncompressed_buffer_size : UInt64,
  uncompressed_data_size : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    decompress_sys(
      decompressor_handle, compressed_data, compressed_data_size, uncompressed_buffer,
      uncompressed_buffer_size, uncompressed_data_size,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `decompress`")
pub fn try_decompress(
  decompressor_handle : UInt64,
  compressed_data : UInt64,
  compressed_data_size : UInt64,
  uncompressed_buffer : UInt64,
  uncompressed_buffer_size : UInt64,
  uncompressed_data_size : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(decompressor_handle)
  ignore(compressed_data)
  ignore(compressed_data_size)
  ignore(uncompressed_buffer)
  ignore(uncompressed_buffer_size)
  ignore(uncompressed_data_size)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `set_compressor_information`")
pub fn try_set_compressor_information(
  compressor_handle : UInt64,
  compress_information_class : Int32,
  compress_information : UInt64,
  compress_information_size : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    set_compressor_information_sys(
      compressor_handle, compress_information_class, compress_information, compress_information_size,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `set_compressor_information`")
pub fn try_set_compressor_information(
  compressor_handle : UInt64,
  compress_information_class : Int32,
  compress_information : UInt64,
  compress_information_size : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(compressor_handle)
  ignore(compress_information_class)
  ignore(compress_information)
  ignore(compress_information_size)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `set_decompressor_information`")
pub fn try_set_decompressor_information(
  decompressor_handle : UInt64,
  compress_information_class : Int32,
  compress_information : UInt64,
  compress_information_size : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    set_decompressor_information_sys(
      decompressor_handle, compress_information_class, compress_information, compress_information_size,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `set_decompressor_information`")
pub fn try_set_decompressor_information(
  decompressor_handle : UInt64,
  compress_information_class : Int32,
  compress_information : UInt64,
  compress_information_size : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(decompressor_handle)
  ignore(compress_information_class)
  ignore(compress_information)
  ignore(compress_information_size)
  Ok(())
}

///|
/// Deepen additions
#cfg(platform="windows")
pub fn destroy(hfci : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(fci_destroy(hfci))
}

///|
#cfg(not(platform="windows"))
pub fn destroy(hfci : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hfci)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_destroy(hfdi : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(fdi_destroy(hfdi))
}

///|
#cfg(not(platform="windows"))
pub fn try_destroy(hfdi : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hfdi)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn is_cabinet(
  hfdi : UInt64,
  hf : Int64,
  pfdici : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(fdi_is_cabinet(hfdi, hf, pfdici))
}

///|
#cfg(not(platform="windows"))
pub fn is_cabinet(
  hfdi : UInt64,
  hf : Int64,
  pfdici : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hfdi)
  ignore(hf)
  ignore(pfdici)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn flush_cabinet(
  hfci : UInt64,
  f_get_next_cab : Int32,
  pfnfcignc : UInt64,
  pfnfcis : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    fci_flush_cabinet(hfci, f_get_next_cab, pfnfcignc, pfnfcis),
  )
}

///|
#cfg(not(platform="windows"))
pub fn flush_cabinet(
  hfci : UInt64,
  f_get_next_cab : Int32,
  pfnfcignc : UInt64,
  pfnfcis : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hfci)
  ignore(f_get_next_cab)
  ignore(pfnfcignc)
  ignore(pfnfcis)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn flush_folder(
  hfci : UInt64,
  pfnfcignc : UInt64,
  pfnfcis : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(fci_flush_folder(hfci, pfnfcignc, pfnfcis))
}

///|
#cfg(not(platform="windows"))
pub fn flush_folder(
  hfci : UInt64,
  pfnfcignc : UInt64,
  pfnfcis : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hfci)
  ignore(pfnfcignc)
  ignore(pfnfcis)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn truncate_cabinet(
  hfdi : UInt64,
  psz_cabinet_name : UInt64,
  i_folder_to_delete : UInt16,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    fdi_truncate_cabinet(hfdi, psz_cabinet_name, i_folder_to_delete),
  )
}

///|
#cfg(not(platform="windows"))
pub fn truncate_cabinet(
  hfdi : UInt64,
  psz_cabinet_name : UInt64,
  i_folder_to_delete : UInt16,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hfdi)
  ignore(psz_cabinet_name)
  ignore(i_folder_to_delete)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn create(
  perf : Bytes,
  pfnfcifp : UInt64,
  pfna : UInt64,
  pfnf : UInt64,
  pfnopen : UInt64,
  pfnread : UInt64,
  pfnwrite : UInt64,
  pfnclose : UInt64,
  pfnseek : UInt64,
  pfndelete : UInt64,
  pfnfcigtf : UInt64,
  pccab : Bytes,
  pv : UInt64,
) -> UInt64 {
  fci_create(
    perf, pfnfcifp, pfna, pfnf, pfnopen, pfnread, pfnwrite, pfnclose, pfnseek, pfndelete,
    pfnfcigtf, pccab, pv,
  )
}

///|
#cfg(not(platform="windows"))
pub fn create(
  perf : Bytes,
  pfnfcifp : UInt64,
  pfna : UInt64,
  pfnf : UInt64,
  pfnopen : UInt64,
  pfnread : UInt64,
  pfnwrite : UInt64,
  pfnclose : UInt64,
  pfnseek : UInt64,
  pfndelete : UInt64,
  pfnfcigtf : UInt64,
  pccab : Bytes,
  pv : UInt64,
) -> UInt64 {
  ignore(perf)
  ignore(pfnfcifp)
  ignore(pfna)
  ignore(pfnf)
  ignore(pfnopen)
  ignore(pfnread)
  ignore(pfnwrite)
  ignore(pfnclose)
  ignore(pfnseek)
  ignore(pfndelete)
  ignore(pfnfcigtf)
  ignore(pccab)
  ignore(pv)
  0UL
}

///|
#cfg(platform="windows")
pub fn try_create(
  pfnalloc : UInt64,
  pfnfree : UInt64,
  pfnopen : UInt64,
  pfnread : UInt64,
  pfnwrite : UInt64,
  pfnclose : UInt64,
  pfnseek : UInt64,
  cpu_type : Int32,
  perf : Bytes,
) -> UInt64 {
  fdi_create(
    pfnalloc, pfnfree, pfnopen, pfnread, pfnwrite, pfnclose, pfnseek, cpu_type, perf,
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_create(
  pfnalloc : UInt64,
  pfnfree : UInt64,
  pfnopen : UInt64,
  pfnread : UInt64,
  pfnwrite : UInt64,
  pfnclose : UInt64,
  pfnseek : UInt64,
  cpu_type : Int32,
  perf : Bytes,
) -> UInt64 {
  ignore(pfnalloc)
  ignore(pfnfree)
  ignore(pfnopen)
  ignore(pfnread)
  ignore(pfnwrite)
  ignore(pfnclose)
  ignore(pfnseek)
  ignore(cpu_type)
  ignore(perf)
  0UL
}

///|
#cfg(platform="windows")
pub fn add_file(
  hfci : UInt64,
  psz_source_file : UInt64,
  psz_file_name : UInt64,
  f_execute : Int32,
  pfnfcignc : UInt64,
  pfnfcis : UInt64,
  pfnfcigoi : UInt64,
  type_compress : UInt16,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    fci_add_file(
      hfci, psz_source_file, psz_file_name, f_execute, pfnfcignc, pfnfcis, pfnfcigoi,
      type_compress,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn add_file(
  hfci : UInt64,
  psz_source_file : UInt64,
  psz_file_name : UInt64,
  f_execute : Int32,
  pfnfcignc : UInt64,
  pfnfcis : UInt64,
  pfnfcigoi : UInt64,
  type_compress : UInt16,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hfci)
  ignore(psz_source_file)
  ignore(psz_file_name)
  ignore(f_execute)
  ignore(pfnfcignc)
  ignore(pfnfcis)
  ignore(pfnfcigoi)
  ignore(type_compress)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn copy(
  hfdi : UInt64,
  psz_cabinet : UInt64,
  psz_cab_path : UInt64,
  flags : Int32,
  pfnfdin : UInt64,
  pfnfdid : UInt64,
  pv_user : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    fdi_copy(hfdi, psz_cabinet, psz_cab_path, flags, pfnfdin, pfnfdid, pv_user),
  )
}

///|
#cfg(not(platform="windows"))
pub fn copy(
  hfdi : UInt64,
  psz_cabinet : UInt64,
  psz_cab_path : UInt64,
  flags : Int32,
  pfnfdin : UInt64,
  pfnfdid : UInt64,
  pv_user : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hfdi)
  ignore(psz_cabinet)
  ignore(psz_cab_path)
  ignore(flags)
  ignore(pfnfdin)
  ignore(pfnfdid)
  ignore(pv_user)
  Ok(())
}
