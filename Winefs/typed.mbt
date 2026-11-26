///|
/// Typed helpers over Winefs sys bindings.
/// DWORD status (`0` = success) → `Result`; `EncryptionDisable` is BOOL.
#cfg(platform="windows")
pub fn try_add_users_to_encrypted_file(
  lp_file_name : UInt64,
  p_encryption_certificates : Bytes,
) -> Result[Unit, UInt32] {
  let st = add_users_to_encrypted_file_sys(
    lp_file_name, p_encryption_certificates,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_add_users_to_encrypted_file(
  lp_file_name : UInt64,
  p_encryption_certificates : Bytes,
) -> Result[Unit, UInt32] {
  ignore(lp_file_name)
  ignore(p_encryption_certificates)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_duplicate_encryption_info_file(
  src_file_name : UInt64,
  dst_file_name : UInt64,
  dw_creation_distribution : UInt32,
  dw_attributes : UInt32,
  lp_security_attributes : UInt64,
) -> Result[Unit, UInt32] {
  let st = duplicate_encryption_info_file_sys(
    src_file_name, dst_file_name, dw_creation_distribution, dw_attributes, lp_security_attributes,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_duplicate_encryption_info_file(
  src_file_name : UInt64,
  dst_file_name : UInt64,
  dw_creation_distribution : UInt32,
  dw_attributes : UInt32,
  lp_security_attributes : UInt64,
) -> Result[Unit, UInt32] {
  ignore(src_file_name)
  ignore(dst_file_name)
  ignore(dw_creation_distribution)
  ignore(dw_attributes)
  ignore(lp_security_attributes)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `encryption_disable`")
pub fn try_encryption_disable(
  dir_path : UInt64,
  disable : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(encryption_disable_sys(dir_path, disable))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `encryption_disable`")
pub fn try_encryption_disable(
  dir_path : UInt64,
  disable : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(dir_path)
  ignore(disable)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn release_encrypted_file_metadata(pb_metadata : UInt64) -> Unit {
  free_encrypted_file_metadata(pb_metadata)
}

///|
#cfg(not(platform="windows"))
pub fn release_encrypted_file_metadata(pb_metadata : UInt64) -> Unit {
  ignore(pb_metadata)
  ()
}

///|
#cfg(platform="windows")
pub fn release_encryption_certificate_hash_list(p_users : Bytes) -> Unit {
  free_encryption_certificate_hash_list(p_users)
}

///|
#cfg(not(platform="windows"))
pub fn release_encryption_certificate_hash_list(p_users : Bytes) -> Unit {
  ignore(p_users)
  ()
}

///|
#cfg(platform="windows")
pub fn try_get_encrypted_file_metadata(
  lp_file_name : UInt64,
  pcb_metadata : Bytes,
  ppb_metadata : Bytes,
) -> Result[Unit, UInt32] {
  let st = get_encrypted_file_metadata_sys(
    lp_file_name, pcb_metadata, ppb_metadata,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_get_encrypted_file_metadata(
  lp_file_name : UInt64,
  pcb_metadata : Bytes,
  ppb_metadata : Bytes,
) -> Result[Unit, UInt32] {
  ignore(lp_file_name)
  ignore(pcb_metadata)
  ignore(ppb_metadata)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_query_recovery_agents_on_encrypted_file(
  lp_file_name : UInt64,
  p_recovery_agents : Bytes,
) -> Result[Unit, UInt32] {
  let st = query_recovery_agents_on_encrypted_file_sys(
    lp_file_name, p_recovery_agents,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_query_recovery_agents_on_encrypted_file(
  lp_file_name : UInt64,
  p_recovery_agents : Bytes,
) -> Result[Unit, UInt32] {
  ignore(lp_file_name)
  ignore(p_recovery_agents)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_query_users_on_encrypted_file(
  lp_file_name : UInt64,
  p_users : Bytes,
) -> Result[Unit, UInt32] {
  let st = query_users_on_encrypted_file_sys(lp_file_name, p_users)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_query_users_on_encrypted_file(
  lp_file_name : UInt64,
  p_users : Bytes,
) -> Result[Unit, UInt32] {
  ignore(lp_file_name)
  ignore(p_users)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_remove_users_from_encrypted_file(
  lp_file_name : UInt64,
  p_hashes : Bytes,
) -> Result[Unit, UInt32] {
  let st = remove_users_from_encrypted_file_sys(lp_file_name, p_hashes)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_remove_users_from_encrypted_file(
  lp_file_name : UInt64,
  p_hashes : Bytes,
) -> Result[Unit, UInt32] {
  ignore(lp_file_name)
  ignore(p_hashes)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_set_encrypted_file_metadata(
  lp_file_name : UInt64,
  pb_old_metadata : UInt64,
  pb_new_metadata : UInt64,
  p_owner_hash : Bytes,
  dw_operation : UInt32,
  p_certificates_added : UInt64,
) -> Result[Unit, UInt32] {
  let st = set_encrypted_file_metadata_sys(
    lp_file_name, pb_old_metadata, pb_new_metadata, p_owner_hash, dw_operation, p_certificates_added,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_set_encrypted_file_metadata(
  lp_file_name : UInt64,
  pb_old_metadata : UInt64,
  pb_new_metadata : UInt64,
  p_owner_hash : Bytes,
  dw_operation : UInt32,
  p_certificates_added : UInt64,
) -> Result[Unit, UInt32] {
  ignore(lp_file_name)
  ignore(pb_old_metadata)
  ignore(pb_new_metadata)
  ignore(p_owner_hash)
  ignore(dw_operation)
  ignore(p_certificates_added)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_set_user_file_encryption_key(
  p_encryption_certificate : UInt64,
) -> Result[Unit, UInt32] {
  let st = set_user_file_encryption_key(p_encryption_certificate)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_set_user_file_encryption_key(
  p_encryption_certificate : UInt64,
) -> Result[Unit, UInt32] {
  ignore(p_encryption_certificate)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_set_user_file_encryption_key_ex(
  p_encryption_certificate : UInt64,
  dw_capabilities : UInt32,
  dw_flags : UInt32,
  pv_reserved : UInt64,
) -> Result[Unit, UInt32] {
  let st = set_user_file_encryption_key_ex(
    p_encryption_certificate, dw_capabilities, dw_flags, pv_reserved,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_set_user_file_encryption_key_ex(
  p_encryption_certificate : UInt64,
  dw_capabilities : UInt32,
  dw_flags : UInt32,
  pv_reserved : UInt64,
) -> Result[Unit, UInt32] {
  ignore(p_encryption_certificate)
  ignore(dw_capabilities)
  ignore(dw_flags)
  ignore(pv_reserved)
  Ok(())
}
