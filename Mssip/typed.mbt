///|
/// Typed helpers over Mssip sys bindings.
/// BOOL → `result_from_bool`.
#cfg(platform="windows")
#deprecated("use `crypt_sip_add_provider`")
pub fn add_provider(
  ps_new_prov : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(crypt_sip_add_provider_sys(ps_new_prov))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `crypt_sip_add_provider`")
pub fn add_provider(
  ps_new_prov : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(ps_new_prov)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `crypt_sip_create_indirect_data`")
pub fn create_indirect_data(
  p_subject_info : Bytes,
  pcb_indirect_data : Bytes,
  p_indirect_data : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    crypt_sip_create_indirect_data_sys(
      p_subject_info, pcb_indirect_data, p_indirect_data,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `crypt_sip_create_indirect_data`")
pub fn create_indirect_data(
  p_subject_info : Bytes,
  pcb_indirect_data : Bytes,
  p_indirect_data : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(p_subject_info)
  ignore(pcb_indirect_data)
  ignore(p_indirect_data)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_caps(
  p_subj_info : Bytes,
  p_caps : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(crypt_sip_get_caps(p_subj_info, p_caps))
}

///|
#cfg(not(platform="windows"))
pub fn get_caps(
  p_subj_info : Bytes,
  p_caps : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(p_subj_info)
  ignore(p_caps)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_sealed_digest(
  p_subject_info : Bytes,
  p_sig : UInt64,
  dw_sig : UInt32,
  pb_digest : UInt64,
  pcb_digest : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    crypt_sip_get_sealed_digest(
      p_subject_info, p_sig, dw_sig, pb_digest, pcb_digest,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn get_sealed_digest(
  p_subject_info : Bytes,
  p_sig : UInt64,
  dw_sig : UInt32,
  pb_digest : UInt64,
  pcb_digest : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(p_subject_info)
  ignore(p_sig)
  ignore(dw_sig)
  ignore(pb_digest)
  ignore(pcb_digest)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `crypt_sip_get_signed_data_msg`")
pub fn get_signed_data_msg(
  p_subject_info : Bytes,
  pdw_encoding_type : Bytes,
  dw_index : UInt32,
  pcb_signed_data_msg : Bytes,
  pb_signed_data_msg : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    crypt_sip_get_signed_data_msg_sys(
      p_subject_info, pdw_encoding_type, dw_index, pcb_signed_data_msg, pb_signed_data_msg,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `crypt_sip_get_signed_data_msg`")
pub fn get_signed_data_msg(
  p_subject_info : Bytes,
  pdw_encoding_type : Bytes,
  dw_index : UInt32,
  pcb_signed_data_msg : Bytes,
  pb_signed_data_msg : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(p_subject_info)
  ignore(pdw_encoding_type)
  ignore(dw_index)
  ignore(pcb_signed_data_msg)
  ignore(pb_signed_data_msg)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `crypt_sip_load`")
pub fn load(
  pg_subject : Bytes,
  dw_flags : UInt32,
  p_sip_dispatch : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    crypt_sip_load_sys(pg_subject, dw_flags, p_sip_dispatch),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `crypt_sip_load`")
pub fn load(
  pg_subject : Bytes,
  dw_flags : UInt32,
  p_sip_dispatch : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(pg_subject)
  ignore(dw_flags)
  ignore(p_sip_dispatch)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `crypt_sip_put_signed_data_msg`")
pub fn put_signed_data_msg(
  p_subject_info : Bytes,
  dw_encoding_type : UInt32,
  pdw_index : Bytes,
  cb_signed_data_msg : UInt32,
  pb_signed_data_msg : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    crypt_sip_put_signed_data_msg_sys(
      p_subject_info, dw_encoding_type, pdw_index, cb_signed_data_msg, pb_signed_data_msg,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `crypt_sip_put_signed_data_msg`")
pub fn put_signed_data_msg(
  p_subject_info : Bytes,
  dw_encoding_type : UInt32,
  pdw_index : Bytes,
  cb_signed_data_msg : UInt32,
  pb_signed_data_msg : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(p_subject_info)
  ignore(dw_encoding_type)
  ignore(pdw_index)
  ignore(cb_signed_data_msg)
  ignore(pb_signed_data_msg)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `crypt_sip_remove_provider`")
pub fn remove_provider(
  pg_prov : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(crypt_sip_remove_provider_sys(pg_prov))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `crypt_sip_remove_provider`")
pub fn remove_provider(
  pg_prov : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(pg_prov)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `crypt_sip_remove_signed_data_msg`")
pub fn remove_signed_data_msg(
  p_subject_info : Bytes,
  dw_index : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    crypt_sip_remove_signed_data_msg_sys(p_subject_info, dw_index),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `crypt_sip_remove_signed_data_msg`")
pub fn remove_signed_data_msg(
  p_subject_info : Bytes,
  dw_index : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(p_subject_info)
  ignore(dw_index)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `crypt_sip_retrieve_subject_guid`")
pub fn retrieve_subject_guid(
  file_name : UInt64,
  h_file_in : UInt64,
  pg_subject : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    crypt_sip_retrieve_subject_guid_sys(file_name, h_file_in, pg_subject),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `crypt_sip_retrieve_subject_guid`")
pub fn retrieve_subject_guid(
  file_name : UInt64,
  h_file_in : UInt64,
  pg_subject : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(file_name)
  ignore(h_file_in)
  ignore(pg_subject)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `crypt_sip_retrieve_subject_guid_for_catalog_file`")
pub fn retrieve_subject_guid_for_catalog_file(
  file_name : UInt64,
  h_file_in : UInt64,
  pg_subject : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    crypt_sip_retrieve_subject_guid_for_catalog_file_sys(
      file_name, h_file_in, pg_subject,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `crypt_sip_retrieve_subject_guid_for_catalog_file`")
pub fn retrieve_subject_guid_for_catalog_file(
  file_name : UInt64,
  h_file_in : UInt64,
  pg_subject : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(file_name)
  ignore(h_file_in)
  ignore(pg_subject)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `crypt_sip_verify_indirect_data`")
pub fn verify_indirect_data(
  p_subject_info : Bytes,
  p_indirect_data : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    crypt_sip_verify_indirect_data_sys(p_subject_info, p_indirect_data),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `crypt_sip_verify_indirect_data`")
pub fn verify_indirect_data(
  p_subject_info : Bytes,
  p_indirect_data : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(p_subject_info)
  ignore(p_indirect_data)
  Ok(())
}
