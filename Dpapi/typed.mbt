///|
/// - **Overlay**: c-procedural
///
/// Typed DPAPI (`CryptProtectData` / `CryptUnprotectData`): per-user secret
/// sealing. Always passes `CRYPTPROTECT_UI_FORBIDDEN` (never prompts), and
/// frees the system-allocated output `DATA_BLOB` with `LocalFree`.

///|
/// `DATA_BLOB` (`CRYPT_INTEGER_BLOB`) describing `data` (`BytesView`); caller pins `data.data()`.
#cfg(platform="windows")
fn data_blob_view(data : BytesView) -> Bytes {
  defer @Win32Runtime.keep_alive(data.data())
  let blob = @Win32Runtime.struct_alloc(SIZEOF_CRYPT_INTEGER_BLOB)
  let p = @Win32Runtime.bytes_ptr(blob)
  @Win32Runtime.ptr_write_u32(
    @Win32Runtime.ptr_offset(p, OFF_CRYPT_INTEGER_BLOB_cbData),
    data.length().reinterpret_as_uint(),
  )
  // Win32 CryptProtectData rejects pbData == NULL with ERROR_INVALID_PARAMETER (87) even when cbData == 0.
  let data_ptr = @Win32Runtime.ptr_offset(
    @Win32Runtime.bytes_ptr(data.data()),
    data.start_offset(),
  )
  @Win32Runtime.ptr_write_u64(
    @Win32Runtime.ptr_offset(p, OFF_CRYPT_INTEGER_BLOB_pbData),
    data_ptr,
  )
  blob
}

///|
/// Copy out a system-allocated output `DATA_BLOB` and `LocalFree` it.
#cfg(platform="windows")
fn take_data_blob(out : Bytes) -> Bytes raise @Win32Runtime.Win32Failure {
  let cb = @Win32Runtime.read_u32_le(out, OFF_CRYPT_INTEGER_BLOB_cbData)
  let pb = @Win32Runtime.read_u64_le(out, OFF_CRYPT_INTEGER_BLOB_pbData)
  let n = cb.reinterpret_as_int()
  let copy = @Win32Runtime.ptr_read_bytes(pb, n)
  // Scrub the system copy (plaintext after unprotect) before freeing it.
  if n > 0 {
    @Win32Runtime.ptr_write_bytes(pb, Bytes::make(n, 0))
  }
  @Winbase.local_free_checked(pb)
  copy
}

///|
#cfg(platform="windows")
fn with_entropy_view(
  entropy : BytesView?,
  f : (UInt64) -> Bytes raise @Win32Runtime.Win32Failure,
) -> Bytes raise @Win32Runtime.Win32Failure {
  match entropy {
    None => f(0UL)
    Some(e) => {
      let blob = data_blob_view(e)
      defer @Win32Runtime.keep_alive(e.data())
      defer @Win32Runtime.keep_alive(blob)
      f(@Win32Runtime.bytes_ptr(blob))
    }
  }
}

///|
/// Zero-copy `BytesView` variant of `protect` (`CryptProtectData`).
#cfg(platform="windows")
pub fn protect_view(
  data : BytesView,
  entropy? : BytesView,
  description? : String,
) -> Bytes raise @Win32Runtime.Win32Failure {
  let input = data_blob_view(data)
  let out = @Win32Runtime.struct_alloc(SIZEOF_CRYPT_INTEGER_BLOB)
  defer @Win32Runtime.keep_alive(data.data())
  defer @Win32Runtime.keep_alive(input)
  defer @Win32Runtime.keep_alive(out)
  let desc = match description {
    Some(d) => @Win32Runtime.to_wide_cstr(d)
    None => Bytes::make(0, 0)
  }
  defer @Win32Runtime.keep_alive(desc)
  let p_desc = if description is Some(_) {
    @Win32Runtime.wide_cstr_ptr(desc)
  } else {
    0UL
  }
  with_entropy_view(entropy, p_entropy => {
    let ok = crypt_protect_data(
      input,
      p_desc,
      p_entropy,
      0UL,
      0UL,
      CRYPTPROTECT_UI_FORBIDDEN,
      out,
    )
    if ok == 0 {
      @Win32Runtime.raise_win32_error(@Win32Runtime.get_last_error())
    }
    take_data_blob(out)
  })
}

///|
#cfg(not(platform="windows"))
pub fn protect_view(
  data : BytesView,
  entropy? : BytesView,
  description? : String,
) -> Bytes raise @Win32Runtime.Win32Failure {
  ignore(data)
  ignore(entropy)
  ignore(description)
  let _ = CRYPTPROTECT_UI_FORBIDDEN
  let _ = @Winbase.WIN32_PACKAGE
  let _ = SIZEOF_CRYPT_INTEGER_BLOB
  let _ = OFF_CRYPT_INTEGER_BLOB_cbData + OFF_CRYPT_INTEGER_BLOB_pbData
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}

///|
/// Encrypt `data` for the current user (`CryptProtectData`). `entropy` is an
/// optional secondary secret required again by `unprotect`; `description` is
/// stored (unencrypted) in the blob.
pub fn protect(
  data : Bytes,
  entropy? : Bytes,
  description? : String,
) -> Bytes raise @Win32Runtime.Win32Failure {
  let ent_view = match entropy {
    Some(e) => Some(e[:])
    None => None
  }
  protect_view(data[:], entropy?=ent_view, description?)
}

///|
/// Zero-copy `BytesView` variant of `unprotect` (`CryptUnprotectData`).
#cfg(platform="windows")
pub fn unprotect_view(
  blob : BytesView,
  entropy? : BytesView,
) -> Bytes raise @Win32Runtime.Win32Failure {
  let input = data_blob_view(blob)
  let out = @Win32Runtime.struct_alloc(SIZEOF_CRYPT_INTEGER_BLOB)
  defer @Win32Runtime.keep_alive(blob.data())
  defer @Win32Runtime.keep_alive(input)
  defer @Win32Runtime.keep_alive(out)
  with_entropy_view(entropy, p_entropy => {
    let ok = crypt_unprotect_data(
      input,
      0UL,
      p_entropy,
      0UL,
      0UL,
      CRYPTPROTECT_UI_FORBIDDEN,
      out,
    )
    if ok == 0 {
      @Win32Runtime.raise_win32_error(@Win32Runtime.get_last_error())
    }
    take_data_blob(out)
  })
}

///|
#cfg(not(platform="windows"))
pub fn unprotect_view(
  blob : BytesView,
  entropy? : BytesView,
) -> Bytes raise @Win32Runtime.Win32Failure {
  ignore(blob)
  ignore(entropy)
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}

///|
/// Decrypt a `protect` blob (`CryptUnprotectData`). Raises (typically
/// `ERROR_INVALID_DATA`) when the blob is corrupt, belongs to another user,
/// or `entropy` does not match the one used to protect it.
pub fn unprotect(
  blob : Bytes,
  entropy? : Bytes,
) -> Bytes raise @Win32Runtime.Win32Failure {
  let ent_view = match entropy {
    Some(e) => Some(e[:])
    None => None
  }
  unprotect_view(blob[:], entropy?=ent_view)
}

///|
/// Encrypt `data` for the current user via DPAPI (`CryptProtectData`).
#cfg(platform="windows")
pub fn dpapi_protect(data : Bytes) -> Bytes raise @Win32Runtime.Win32Failure {
  protect(data)
}

///|
#cfg(not(platform="windows"))
pub fn dpapi_protect(data : Bytes) -> Bytes raise @Win32Runtime.Win32Failure {
  ignore(data)
  raise @Win32Runtime.requires_windows("Dpapi.dpapi_protect", 17763)
}

///|
/// Decrypt a DPAPI blob produced by `dpapi_protect` (`CryptUnprotectData`).
#cfg(platform="windows")
pub fn dpapi_unprotect(blob : Bytes) -> Bytes raise @Win32Runtime.Win32Failure {
  unprotect(blob)
}

///|
#cfg(not(platform="windows"))
pub fn dpapi_unprotect(blob : Bytes) -> Bytes raise @Win32Runtime.Win32Failure {
  ignore(blob)
  raise @Win32Runtime.requires_windows("Dpapi.dpapi_unprotect", 17763)
}
