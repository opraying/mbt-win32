///|
/// - **Overlay**: c-procedural
///
/// Typed helpers over Bcrypt sys bindings.
/// `BCrypt*` returns `NTSTATUS` (`0` / high-bit clear = success).
#cfg(platform="windows")
#deprecated("use `b_crypt_open_algorithm_provider`")
pub fn open_algorithm(
  alg_id_w_z : Bytes,
  flags : UInt32,
) -> Result[UInt64, UInt32] {
  defer @Win32Runtime.keep_alive(alg_id_w_z)
  let ph = Bytes::make(8, 0)
  let st = b_crypt_open_algorithm_provider_sys(
    ph,
    @Win32Runtime.wide_cstr_ptr(alg_id_w_z),
    @Win32Runtime.null_ptr(),
    flags,
  )
  let st = st.reinterpret_as_uint()
  if st == 0U {
    Ok(@Win32Runtime.read_u64_le(ph, 0))
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `b_crypt_open_algorithm_provider`")
pub fn open_algorithm(
  alg_id_w_z : Bytes,
  flags : UInt32,
) -> Result[UInt64, UInt32] {
  ignore(alg_id_w_z)
  ignore(flags)
  Ok(0UL)
}

///|
#cfg(platform="windows")
#deprecated("use `b_crypt_close_algorithm_provider`")
pub fn close_algorithm(h_algorithm : UInt64) -> Result[Unit, UInt32] {
  let st = b_crypt_close_algorithm_provider_sys(h_algorithm, 0U)
  let st = st.reinterpret_as_uint()
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `b_crypt_close_algorithm_provider`")
pub fn close_algorithm(h_algorithm : UInt64) -> Result[Unit, UInt32] {
  ignore(h_algorithm)
  Ok(())
}

///|
/// Deepen additions
#cfg(platform="windows")
#deprecated("use `b_crypt_encrypt`")
pub fn encrypt(
  h_key : UInt64,
  pb_input : UInt64,
  cb_input : UInt32,
  p_padding_info : UInt64,
  pb_iv : UInt64,
  cb_iv : UInt32,
  pb_output : UInt64,
  cb_output : UInt32,
  pcb_result : Bytes,
  dw_flags : UInt32,
) -> Result[Unit, UInt32] {
  let st = b_crypt_encrypt_sys(
    h_key, pb_input, cb_input, p_padding_info, pb_iv, cb_iv, pb_output, cb_output,
    pcb_result, dw_flags,
  )
  let st = st.reinterpret_as_uint()
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `b_crypt_encrypt`")
pub fn encrypt(
  h_key : UInt64,
  pb_input : UInt64,
  cb_input : UInt32,
  p_padding_info : UInt64,
  pb_iv : UInt64,
  cb_iv : UInt32,
  pb_output : UInt64,
  cb_output : UInt32,
  pcb_result : Bytes,
  dw_flags : UInt32,
) -> Result[Unit, UInt32] {
  ignore(h_key)
  ignore(pb_input)
  ignore(cb_input)
  ignore(p_padding_info)
  ignore(pb_iv)
  ignore(cb_iv)
  ignore(pb_output)
  ignore(cb_output)
  ignore(pcb_result)
  ignore(dw_flags)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `b_crypt_decrypt`")
pub fn decrypt(
  h_key : UInt64,
  pb_input : UInt64,
  cb_input : UInt32,
  p_padding_info : UInt64,
  pb_iv : UInt64,
  cb_iv : UInt32,
  pb_output : UInt64,
  cb_output : UInt32,
  pcb_result : Bytes,
  dw_flags : UInt32,
) -> Result[Unit, UInt32] {
  let st = b_crypt_decrypt_sys(
    h_key, pb_input, cb_input, p_padding_info, pb_iv, cb_iv, pb_output, cb_output,
    pcb_result, dw_flags,
  )
  let st = st.reinterpret_as_uint()
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `b_crypt_decrypt`")
pub fn decrypt(
  h_key : UInt64,
  pb_input : UInt64,
  cb_input : UInt32,
  p_padding_info : UInt64,
  pb_iv : UInt64,
  cb_iv : UInt32,
  pb_output : UInt64,
  cb_output : UInt32,
  pcb_result : Bytes,
  dw_flags : UInt32,
) -> Result[Unit, UInt32] {
  ignore(h_key)
  ignore(pb_input)
  ignore(cb_input)
  ignore(p_padding_info)
  ignore(pb_iv)
  ignore(cb_iv)
  ignore(pb_output)
  ignore(cb_output)
  ignore(pcb_result)
  ignore(dw_flags)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `b_crypt_hash`")
pub fn hash_once(
  h_algorithm : UInt64,
  pb_secret : UInt64,
  cb_secret : UInt32,
  pb_input : UInt64,
  cb_input : UInt32,
  pb_output : UInt64,
  cb_output : UInt32,
) -> Result[Unit, UInt32] {
  let st = b_crypt_hash_sys(
    h_algorithm, pb_secret, cb_secret, pb_input, cb_input, pb_output, cb_output,
  )
  let st = st.reinterpret_as_uint()
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `b_crypt_hash`")
pub fn hash_once(
  h_algorithm : UInt64,
  pb_secret : UInt64,
  cb_secret : UInt32,
  pb_input : UInt64,
  cb_input : UInt32,
  pb_output : UInt64,
  cb_output : UInt32,
) -> Result[Unit, UInt32] {
  ignore(h_algorithm)
  ignore(pb_secret)
  ignore(cb_secret)
  ignore(pb_input)
  ignore(cb_input)
  ignore(pb_output)
  ignore(cb_output)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `b_crypt_set_property`")
pub fn set_property(
  h_object : UInt64,
  psz_property : UInt64,
  pb_input : UInt64,
  cb_input : UInt32,
  dw_flags : UInt32,
) -> Result[Unit, UInt32] {
  let st = b_crypt_set_property_sys(
    h_object, psz_property, pb_input, cb_input, dw_flags,
  )
  let st = st.reinterpret_as_uint()
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `b_crypt_set_property`")
pub fn set_property(
  h_object : UInt64,
  psz_property : UInt64,
  pb_input : UInt64,
  cb_input : UInt32,
  dw_flags : UInt32,
) -> Result[Unit, UInt32] {
  ignore(h_object)
  ignore(psz_property)
  ignore(pb_input)
  ignore(cb_input)
  ignore(dw_flags)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `b_crypt_generate_symmetric_key`")
pub fn generate_symmetric_key(
  h_algorithm : UInt64,
  ph_key : Bytes,
  pb_key_object : UInt64,
  cb_key_object : UInt32,
  pb_secret : UInt64,
  cb_secret : UInt32,
  dw_flags : UInt32,
) -> Result[Unit, UInt32] {
  let st = b_crypt_generate_symmetric_key_sys(
    h_algorithm, ph_key, pb_key_object, cb_key_object, pb_secret, cb_secret, dw_flags,
  )
  let st = st.reinterpret_as_uint()
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `b_crypt_generate_symmetric_key`")
pub fn generate_symmetric_key(
  h_algorithm : UInt64,
  ph_key : Bytes,
  pb_key_object : UInt64,
  cb_key_object : UInt32,
  pb_secret : UInt64,
  cb_secret : UInt32,
  dw_flags : UInt32,
) -> Result[Unit, UInt32] {
  ignore(h_algorithm)
  ignore(ph_key)
  ignore(pb_key_object)
  ignore(cb_key_object)
  ignore(pb_secret)
  ignore(cb_secret)
  ignore(dw_flags)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `b_crypt_duplicate_hash`")
pub fn duplicate_hash(
  h_hash : UInt64,
  ph_new_hash : Bytes,
  pb_hash_object : UInt64,
  cb_hash_object : UInt32,
  dw_flags : UInt32,
) -> Result[Unit, UInt32] {
  let st = b_crypt_duplicate_hash_sys(
    h_hash, ph_new_hash, pb_hash_object, cb_hash_object, dw_flags,
  )
  let st = st.reinterpret_as_uint()
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `b_crypt_duplicate_hash`")
pub fn duplicate_hash(
  h_hash : UInt64,
  ph_new_hash : Bytes,
  pb_hash_object : UInt64,
  cb_hash_object : UInt32,
  dw_flags : UInt32,
) -> Result[Unit, UInt32] {
  ignore(h_hash)
  ignore(ph_new_hash)
  ignore(pb_hash_object)
  ignore(cb_hash_object)
  ignore(dw_flags)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `b_crypt_duplicate_key`")
pub fn duplicate_key(
  h_key : UInt64,
  ph_new_key : Bytes,
  pb_key_object : UInt64,
  cb_key_object : UInt32,
  dw_flags : UInt32,
) -> Result[Unit, UInt32] {
  let st = b_crypt_duplicate_key_sys(
    h_key, ph_new_key, pb_key_object, cb_key_object, dw_flags,
  )
  let st = st.reinterpret_as_uint()
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `b_crypt_duplicate_key`")
pub fn duplicate_key(
  h_key : UInt64,
  ph_new_key : Bytes,
  pb_key_object : UInt64,
  cb_key_object : UInt32,
  dw_flags : UInt32,
) -> Result[Unit, UInt32] {
  ignore(h_key)
  ignore(ph_new_key)
  ignore(pb_key_object)
  ignore(cb_key_object)
  ignore(dw_flags)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `b_crypt_secret_agreement`")
pub fn secret_agreement(
  h_priv_key : UInt64,
  h_pub_key : UInt64,
  ph_agreed_secret : Bytes,
  dw_flags : UInt32,
) -> Result[Unit, UInt32] {
  let st = b_crypt_secret_agreement_sys(
    h_priv_key, h_pub_key, ph_agreed_secret, dw_flags,
  )
  let st = st.reinterpret_as_uint()
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `b_crypt_secret_agreement`")
pub fn secret_agreement(
  h_priv_key : UInt64,
  h_pub_key : UInt64,
  ph_agreed_secret : Bytes,
  dw_flags : UInt32,
) -> Result[Unit, UInt32] {
  ignore(h_priv_key)
  ignore(h_pub_key)
  ignore(ph_agreed_secret)
  ignore(dw_flags)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `b_crypt_import_key`")
pub fn import_key(
  h_algorithm : UInt64,
  h_import_key : UInt64,
  psz_blob_type : UInt64,
  ph_key : Bytes,
  pb_key_object : UInt64,
  cb_key_object : UInt32,
  pb_input : UInt64,
  cb_input : UInt32,
  dw_flags : UInt32,
) -> Result[Unit, UInt32] {
  let st = b_crypt_import_key_sys(
    h_algorithm, h_import_key, psz_blob_type, ph_key, pb_key_object, cb_key_object,
    pb_input, cb_input, dw_flags,
  )
  let st = st.reinterpret_as_uint()
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `b_crypt_import_key`")
pub fn import_key(
  h_algorithm : UInt64,
  h_import_key : UInt64,
  psz_blob_type : UInt64,
  ph_key : Bytes,
  pb_key_object : UInt64,
  cb_key_object : UInt32,
  pb_input : UInt64,
  cb_input : UInt32,
  dw_flags : UInt32,
) -> Result[Unit, UInt32] {
  ignore(h_algorithm)
  ignore(h_import_key)
  ignore(psz_blob_type)
  ignore(ph_key)
  ignore(pb_key_object)
  ignore(cb_key_object)
  ignore(pb_input)
  ignore(cb_input)
  ignore(dw_flags)
  Ok(())
}

///|
/// Free a CNG-allocated buffer via `BCryptFreeBuffer`.
#cfg(platform="windows")
pub fn free_buffer(pv_buffer : UInt64) -> Unit {
  b_crypt_free_buffer(pv_buffer)
}

///|
#cfg(not(platform="windows"))
pub fn free_buffer(pv_buffer : UInt64) -> Unit {
  ignore(pv_buffer)
}

///| Raising helpers (Win32Failure)

///|
/// Raise when `NTSTATUS` signals failure (`(LONG)st < 0`). The status is carried as
/// `Win32Failure::HResultError(st)` (NTSTATUS and HRESULT share the sign-bit convention).
pub fn check_ntstatus(st : UInt32) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_hresult(st.reinterpret_as_int())
}

///|
/// `n` cryptographically random bytes from `BCryptGenRandom(NULL, …, BCRYPT_USE_SYSTEM_PREFERRED_RNG)`.
#cfg(platform="windows")
pub fn random_bytes(n : Int32) -> Bytes raise @Win32Runtime.Win32Failure {
  if n < 0 {
    // STATUS_INVALID_PARAMETER
    check_ntstatus(0xC000000DU)
  }
  let buf = Bytes::make(n, 0)
  defer @Win32Runtime.keep_alive(buf)
  check_ntstatus(
    b_crypt_gen_random(
      0UL,
      @Win32Runtime.bytes_ptr(buf),
      n.reinterpret_as_uint(),
      BCRYPT_USE_SYSTEM_PREFERRED_RNG,
    ).reinterpret_as_uint(),
  )
  buf
}

///|
#cfg(not(platform="windows"))
pub fn random_bytes(n : Int32) -> Bytes raise @Win32Runtime.Win32Failure {
  ignore(n)
  let _ = BCRYPT_USE_SYSTEM_PREFERRED_RNG
  // STATUS_NOT_SUPPORTED
  check_ntstatus(0xC00000BBU)
  Bytes::make(0, 0)
}

///|
/// One-shot digest: `BCryptOpenAlgorithmProvider(alg_id)` + `BCryptHash` + close.
/// `digest_len` must match the algorithm (e.g. 32 for `"SHA256"`).
#cfg(platform="windows")
pub fn hash_bytes_view(
  alg_id : String,
  data : BytesView,
  digest_len : Int32,
) -> Bytes raise @Win32Runtime.Win32Failure {
  let ph = Bytes::make(8, 0)
  let st = @Win32Runtime.with_wide_cstr(alg_id, p => {
    b_crypt_open_algorithm_provider_sys(ph, p, @Win32Runtime.null_ptr(), 0)
  })
  check_ntstatus(st.reinterpret_as_uint())
  let h_alg = @Win32Runtime.read_u64_le(ph, 0)
  defer {
    let _ = b_crypt_close_algorithm_provider_sys(h_alg, 0U)
  }
  let out = Bytes::make(digest_len, 0)
  defer @Win32Runtime.keep_alive(out)
  let raw = data.data()
  defer @Win32Runtime.keep_alive(raw)
  let data_ptr = if data.length() == 0 {
    @Win32Runtime.bytes_ptr(raw)
  } else {
    @Win32Runtime.ptr_offset(@Win32Runtime.bytes_ptr(raw), data.start_offset())
  }
  check_ntstatus(
    b_crypt_hash_sys(
      h_alg,
      @Win32Runtime.null_ptr(),
      0U,
      data_ptr,
      data.length().reinterpret_as_uint(),
      @Win32Runtime.bytes_ptr(out),
      digest_len.reinterpret_as_uint(),
    ).reinterpret_as_uint(),
  )
  out
}

///|
#cfg(not(platform="windows"))
pub fn hash_bytes_view(
  alg_id : String,
  data : BytesView,
  digest_len : Int32,
) -> Bytes raise @Win32Runtime.Win32Failure {
  ignore(alg_id)
  ignore(data)
  ignore(digest_len)
  check_ntstatus(0xC00000BBU)
  Bytes::make(0, 0)
}

///|
/// One-shot cryptographic digest (`Bytes` convenience wrapper).
pub fn hash_bytes(
  alg_id : String,
  data : Bytes,
  digest_len : Int32,
) -> Bytes raise @Win32Runtime.Win32Failure {
  hash_bytes_view(alg_id, data[:], digest_len)
}

///|
/// SHA-1 digest (20 bytes) via CNG.
pub fn sha1(data : Bytes) -> Bytes raise @Win32Runtime.Win32Failure {
  hash_bytes("SHA1", data, 20)
}

///|
/// SHA-256 digest (32 bytes) via CNG.
pub fn sha256(data : Bytes) -> Bytes raise @Win32Runtime.Win32Failure {
  hash_bytes("SHA256", data, 32)
}

///|
/// SHA-256 digest (32 bytes) over a `BytesView` slice via CNG.
pub fn sha256_view(data : BytesView) -> Bytes raise @Win32Runtime.Win32Failure {
  hash_bytes_view("SHA256", data, 32)
}

///|
/// SHA-384 digest (48 bytes) via CNG.
pub fn sha384(data : Bytes) -> Bytes raise @Win32Runtime.Win32Failure {
  hash_bytes("SHA384", data, 48)
}

///|
/// SHA-512 digest (64 bytes) via CNG.
pub fn sha512(data : Bytes) -> Bytes raise @Win32Runtime.Win32Failure {
  hash_bytes("SHA512", data, 64)
}

///| HMAC + AES-CBC (wave 10)

///|
#cfg(platform="windows")
fn open_alg_raising(
  alg_id : String,
  flags : UInt32,
) -> UInt64 raise @Win32Runtime.Win32Failure {
  let ph = Bytes::make(8, 0)
  defer @Win32Runtime.keep_alive(ph)
  let st = @Win32Runtime.with_wide_cstr(alg_id, p => {
    b_crypt_open_algorithm_provider_sys(ph, p, @Win32Runtime.null_ptr(), flags)
  })
  check_ntstatus(st.reinterpret_as_uint())
  @Win32Runtime.read_u64_le(ph, 0)
}

///|
/// One-shot keyed digest over byte slices: `BCryptOpenAlgorithmProvider(alg_id,
/// BCRYPT_ALG_HANDLE_HMAC_FLAG)` + `BCryptHash(secret = key)` + close.
/// `digest_len` must match the hash (32 for `"SHA256"`).
#cfg(platform="windows")
pub fn hmac_bytes_view(
  alg_id : String,
  key : BytesView,
  data : BytesView,
  digest_len : Int32,
) -> Bytes raise @Win32Runtime.Win32Failure {
  let h_alg = open_alg_raising(alg_id, BCRYPT_ALG_HANDLE_HMAC_FLAG)
  defer {
    let _ = b_crypt_close_algorithm_provider_sys(h_alg, 0U)
  }
  let out = Bytes::make(digest_len, 0)
  defer @Win32Runtime.keep_alive(out)
  let raw_key = key.data()
  let raw_data = data.data()
  defer @Win32Runtime.keep_alive(raw_key)
  defer @Win32Runtime.keep_alive(raw_data)
  let key_ptr = if key.length() == 0 {
    @Win32Runtime.bytes_ptr(raw_key)
  } else {
    @Win32Runtime.ptr_offset(
      @Win32Runtime.bytes_ptr(raw_key),
      key.start_offset(),
    )
  }
  let data_ptr = if data.length() == 0 {
    @Win32Runtime.bytes_ptr(raw_data)
  } else {
    @Win32Runtime.ptr_offset(
      @Win32Runtime.bytes_ptr(raw_data),
      data.start_offset(),
    )
  }
  check_ntstatus(
    b_crypt_hash_sys(
      h_alg,
      key_ptr,
      key.length().reinterpret_as_uint(),
      data_ptr,
      data.length().reinterpret_as_uint(),
      @Win32Runtime.bytes_ptr(out),
      digest_len.reinterpret_as_uint(),
    ).reinterpret_as_uint(),
  )
  out
}

///|
#cfg(not(platform="windows"))
pub fn hmac_bytes_view(
  alg_id : String,
  key : BytesView,
  data : BytesView,
  digest_len : Int32,
) -> Bytes raise @Win32Runtime.Win32Failure {
  ignore(alg_id)
  ignore(key)
  ignore(data)
  ignore(digest_len)
  let _ = BCRYPT_ALG_HANDLE_HMAC_FLAG
  check_ntstatus(0xC00000BBU)
  Bytes::make(0, 0)
}

///|
/// One-shot keyed digest (`Bytes` convenience wrapper).
pub fn hmac_bytes(
  alg_id : String,
  key : Bytes,
  data : Bytes,
  digest_len : Int32,
) -> Bytes raise @Win32Runtime.Win32Failure {
  hmac_bytes_view(alg_id, key[:], data[:], digest_len)
}

///|
/// HMAC-SHA1 (20 bytes) via CNG.
pub fn hmac_sha1(
  key : Bytes,
  data : Bytes,
) -> Bytes raise @Win32Runtime.Win32Failure {
  hmac_bytes("SHA1", key, data, 20)
}

///|
/// HMAC-SHA256 (32 bytes) via CNG.
pub fn hmac_sha256(
  key : Bytes,
  data : Bytes,
) -> Bytes raise @Win32Runtime.Win32Failure {
  hmac_bytes("SHA256", key, data, 32)
}

///|
/// HMAC-SHA256 (32 bytes) over `BytesView` slices via CNG.
pub fn hmac_sha256_view(
  key : BytesView,
  data : BytesView,
) -> Bytes raise @Win32Runtime.Win32Failure {
  hmac_bytes_view("SHA256", key, data, 32)
}

///|
/// HMAC-SHA384 (48 bytes) via CNG.
pub fn hmac_sha384(
  key : Bytes,
  data : Bytes,
) -> Bytes raise @Win32Runtime.Win32Failure {
  hmac_bytes("SHA384", key, data, 48)
}

///|
/// HMAC-SHA512 (64 bytes) via CNG.
pub fn hmac_sha512(
  key : Bytes,
  data : Bytes,
) -> Bytes raise @Win32Runtime.Win32Failure {
  hmac_bytes("SHA512", key, data, 64)
}

///|
/// PBKDF2-HMAC-SHA256 (`BCryptDeriveKeyPBKDF2`) over `BytesView` slices.
#cfg(platform="windows")
pub fn pbkdf2_hmac_sha256_view(
  password : BytesView,
  salt : BytesView,
  iterations : UInt64,
  key_len : Int32,
) -> Bytes raise @Win32Runtime.Win32Failure {
  if key_len < 0 {
    check_ntstatus(0xC000000DU)
  }
  if key_len == 0 {
    return Bytes::make(0, 0)
  }
  let h_alg = open_alg_raising("SHA256", BCRYPT_ALG_HANDLE_HMAC_FLAG)
  defer {
    let _ = b_crypt_close_algorithm_provider_sys(h_alg, 0U)
  }
  let out = FixedArray::make(key_len, b'\x00')
  let raw_pw = password.data()
  let raw_salt = salt.data()
  defer @Win32Runtime.keep_alive(raw_pw)
  defer @Win32Runtime.keep_alive(raw_salt)
  b_crypt_derive_key_pbkdf2(
    h_alg,
    password.length().reinterpret_as_uint(),
    salt.length().reinterpret_as_uint(),
    iterations,
    out,
    key_len.reinterpret_as_uint(),
    pb_password=if password.length() == 0 {
      0UL
    } else {
      @Win32Runtime.ptr_offset(
        @Win32Runtime.bytes_ptr(raw_pw),
        password.start_offset(),
      )
    },
    pb_salt=if salt.length() == 0 {
      0UL
    } else {
      @Win32Runtime.ptr_offset(
        @Win32Runtime.bytes_ptr(raw_salt),
        salt.start_offset(),
      )
    },
  )
  Bytes::from_array(out)
}

///|
#cfg(not(platform="windows"))
pub fn pbkdf2_hmac_sha256_view(
  password : BytesView,
  salt : BytesView,
  iterations : UInt64,
  key_len : Int32,
) -> Bytes raise @Win32Runtime.Win32Failure {
  ignore(password)
  ignore(salt)
  ignore(iterations)
  ignore(key_len)
  check_ntstatus(0xC00000BBU)
  Bytes::make(0, 0)
}

///|
/// PBKDF2-HMAC-SHA256 (`BCryptDeriveKeyPBKDF2`, `Bytes` convenience wrapper).
pub fn pbkdf2_hmac_sha256(
  password : Bytes,
  salt : Bytes,
  iterations : UInt64,
  key_len : Int32,
) -> Bytes raise @Win32Runtime.Win32Failure {
  pbkdf2_hmac_sha256_view(password[:], salt[:], iterations, key_len)
}

///|
/// Run `f(h_key)` with an AES key configured for `chaining_mode`
/// (`"ChainingModeCBC"` or `"ChainingModeGCM"`).
#cfg(platform="windows")
fn with_aes_mode_key(
  key : Bytes,
  chaining_mode : String,
  f : (UInt64) -> Bytes raise @Win32Runtime.Win32Failure,
) -> Bytes raise @Win32Runtime.Win32Failure {
  let n = key.length()
  if n != 16 && n != 24 && n != 32 {
    check_ntstatus(0xC000000DU) // STATUS_INVALID_PARAMETER
  }
  let h_alg = open_alg_raising("AES", 0U)
  defer {
    let _ = b_crypt_close_algorithm_provider_sys(h_alg, 0U)
  }
  let mode = @Win32Runtime.to_wide_cstr(chaining_mode)
  defer @Win32Runtime.keep_alive(mode)
  let st = @Win32Runtime.with_wide_cstr("ChainingMode", p => {
    b_crypt_set_property_sys(
      h_alg,
      p,
      @Win32Runtime.bytes_ptr(mode),
      mode.length().reinterpret_as_uint(),
      0U,
    )
  })
  check_ntstatus(st.reinterpret_as_uint())
  let ph = Bytes::make(8, 0)
  defer @Win32Runtime.keep_alive(ph)
  defer @Win32Runtime.keep_alive(key)
  check_ntstatus(
    b_crypt_generate_symmetric_key_sys(
      h_alg,
      ph,
      0UL,
      0U,
      @Win32Runtime.bytes_ptr(key),
      n.reinterpret_as_uint(),
      0U,
    ).reinterpret_as_uint(),
  )
  let h_key = @Win32Runtime.read_u64_le(ph, 0)
  defer {
    let _ = b_crypt_destroy_key(h_key)
  }
  f(h_key)
}

///|
/// Run `f(h_key)` with an AES-CBC key (`BCryptGenerateSymmetricKey`, CNG-owned
/// key object), then destroy the key and close the provider.
#cfg(platform="windows")
fn with_aes_cbc_key(
  key : Bytes,
  f : (UInt64) -> Bytes raise @Win32Runtime.Win32Failure,
) -> Bytes raise @Win32Runtime.Win32Failure {
  with_aes_mode_key(key, "ChainingModeCBC", f)
}

///|
/// `BCryptEncrypt` / `BCryptDecrypt` size query + run. The IV is copied first
/// (CNG updates it in place).
#cfg(platform="windows")
fn aes_cbc_run(
  key : Bytes,
  iv : Bytes,
  input : Bytes,
  padding : Bool,
  encrypt : Bool,
) -> Bytes raise @Win32Runtime.Win32Failure {
  if iv.length() != 16 {
    check_ntstatus(0xC000000DU) // STATUS_INVALID_PARAMETER
  }
  let flags = if padding { BCRYPT_BLOCK_PADDING } else { 0U }
  with_aes_cbc_key(key, h_key => {
    let call = fn(
      iv_buf : Bytes,
      out_ptr : UInt64,
      out_len : Int32,
      pcb : Bytes,
    ) {
      defer @Win32Runtime.keep_alive(iv_buf)
      if encrypt {
        b_crypt_encrypt_sys(
          h_key,
          @Win32Runtime.bytes_ptr(input),
          input.length().reinterpret_as_uint(),
          0UL,
          @Win32Runtime.bytes_ptr(iv_buf),
          16U,
          out_ptr,
          out_len.reinterpret_as_uint(),
          pcb,
          flags,
        )
      } else {
        b_crypt_decrypt_sys(
          h_key,
          @Win32Runtime.bytes_ptr(input),
          input.length().reinterpret_as_uint(),
          0UL,
          @Win32Runtime.bytes_ptr(iv_buf),
          16U,
          out_ptr,
          out_len.reinterpret_as_uint(),
          pcb,
          flags,
        )
      }
    }
    let pcb = Bytes::make(4, 0)
    let iv_query = Bytes::from_array(iv.to_fixedarray())
    let iv_run = Bytes::from_array(iv.to_fixedarray())
    defer @Win32Runtime.keep_alive(input)
    defer @Win32Runtime.keep_alive(pcb)
    defer @Win32Runtime.keep_alive(iv_query)
    defer @Win32Runtime.keep_alive(iv_run)
    check_ntstatus(call(iv_query, 0UL, 0, pcb).reinterpret_as_uint())
    let cap = @Win32Runtime.read_u32_le(pcb, 0).reinterpret_as_int()
    let out = Bytes::make(cap, 0)
    defer @Win32Runtime.keep_alive(out)
    check_ntstatus(
      call(iv_run, @Win32Runtime.bytes_ptr(out), cap, pcb).reinterpret_as_uint(),
    )
    let got = @Win32Runtime.read_u32_le(pcb, 0).reinterpret_as_int()
    if got == cap {
      out
    } else {
      // Decrypt with padding: the size query reports the padded length.
      @Win32Runtime.ptr_read_bytes(@Win32Runtime.bytes_ptr(out), got)
    }
  })
}

///|
/// AES-CBC encrypt (`key` 16/24/32 bytes → AES-128/192/256, `iv` 16 bytes).
/// `padding` (default) applies PKCS#7 (`BCRYPT_BLOCK_PADDING`); without it the
/// plaintext length must be a multiple of 16.
#cfg(platform="windows")
pub fn aes_cbc_encrypt(
  key : Bytes,
  iv : Bytes,
  plaintext : Bytes,
  padding~ : Bool = true,
) -> Bytes raise @Win32Runtime.Win32Failure {
  aes_cbc_run(key, iv, plaintext, padding, true)
}

///|
#cfg(not(platform="windows"))
pub fn aes_cbc_encrypt(
  key : Bytes,
  iv : Bytes,
  plaintext : Bytes,
  padding~ : Bool = true,
) -> Bytes raise @Win32Runtime.Win32Failure {
  ignore(key)
  ignore(iv)
  ignore(plaintext)
  ignore(padding)
  let _ = BCRYPT_BLOCK_PADDING
  check_ntstatus(0xC00000BBU)
  Bytes::make(0, 0)
}

///|
/// AES-CBC decrypt; with `padding` (default) PKCS#7 padding is verified and
/// stripped (bad padding raises).
#cfg(platform="windows")
pub fn aes_cbc_decrypt(
  key : Bytes,
  iv : Bytes,
  ciphertext : Bytes,
  padding~ : Bool = true,
) -> Bytes raise @Win32Runtime.Win32Failure {
  aes_cbc_run(key, iv, ciphertext, padding, false)
}

///|
#cfg(not(platform="windows"))
pub fn aes_cbc_decrypt(
  key : Bytes,
  iv : Bytes,
  ciphertext : Bytes,
  padding~ : Bool = true,
) -> Bytes raise @Win32Runtime.Win32Failure {
  ignore(key)
  ignore(iv)
  ignore(ciphertext)
  ignore(padding)
  check_ntstatus(0xC00000BBU)
  Bytes::make(0, 0)
}

///|
/// Build an 88-byte `BCRYPT_AUTHENTICATED_CIPHER_MODE_INFO` struct
/// (`cbSize=88`, `dwInfoVersion=1`) for one-shot AES-GCM.
#cfg(platform="windows")
fn build_gcm_auth_info(
  iv : Bytes,
  aad : Bytes,
  tag : Bytes,
) -> FixedArray[Byte] {
  let info = FixedArray::make(88, b'\x00')
  @Win32Runtime.write_u32_le(info, 0, 88U) // cbSize
  @Win32Runtime.write_u32_le(info, 4, 1U) // dwInfoVersion
  if iv.length() > 0 {
    @Win32Runtime.write_u64_le(info, 8, @Win32Runtime.bytes_ptr(iv))
    @Win32Runtime.write_u32_le(info, 16, iv.length().reinterpret_as_uint())
  }
  if aad.length() > 0 {
    @Win32Runtime.write_u64_le(info, 24, @Win32Runtime.bytes_ptr(aad))
    @Win32Runtime.write_u32_le(info, 32, aad.length().reinterpret_as_uint())
  }
  if tag.length() > 0 {
    @Win32Runtime.write_u64_le(info, 40, @Win32Runtime.bytes_ptr(tag))
    @Win32Runtime.write_u32_le(info, 48, tag.length().reinterpret_as_uint())
  }
  info
}

///|
/// AES-GCM authenticated encryption (`key` 16/24/32 bytes, `iv` typically 12 bytes).
/// Returns `ciphertext || tag`.
#cfg(platform="windows")
pub fn aes_gcm_encrypt(
  key : Bytes,
  iv : Bytes,
  plaintext : Bytes,
  aad~ : Bytes = b"",
  tag_len~ : Int32 = 16,
) -> Bytes raise @Win32Runtime.Win32Failure {
  if tag_len <= 0 || tag_len > 16 || iv.length() == 0 {
    check_ntstatus(0xC000000DU)
  }
  with_aes_mode_key(key, "ChainingModeGCM", h_key => {
    let ct = Bytes::make(plaintext.length(), 0)
    let tag = Bytes::make(tag_len, 0)
    let pcb = Bytes::make(4, 0)
    let info = build_gcm_auth_info(iv, aad, tag)
    defer @Win32Runtime.keep_alive(iv)
    defer @Win32Runtime.keep_alive(aad)
    defer @Win32Runtime.keep_alive(plaintext)
    defer @Win32Runtime.keep_alive(ct)
    defer @Win32Runtime.keep_alive(tag)
    defer @Win32Runtime.keep_alive(pcb)
    defer @Win32Runtime.keep_alive_fixed(info)
    let in_ptr = if plaintext.length() == 0 {
      0UL
    } else {
      @Win32Runtime.bytes_ptr(plaintext)
    }
    let ct_ptr = if ct.length() == 0 {
      0UL
    } else {
      @Win32Runtime.bytes_ptr(ct)
    }
    check_ntstatus(
      b_crypt_encrypt_sys(
        h_key,
        in_ptr,
        plaintext.length().reinterpret_as_uint(),
        @Win32Runtime.fixed_bytes_ptr(info),
        0UL,
        0U,
        ct_ptr,
        ct.length().reinterpret_as_uint(),
        pcb,
        0U,
      ).reinterpret_as_uint(),
    )
    Bytes::makei(ct.length() + tag.length(), i => {
      if i < ct.length() {
        ct[i]
      } else {
        tag[i - ct.length()]
      }
    })
  })
}

///|
#cfg(not(platform="windows"))
pub fn aes_gcm_encrypt(
  key : Bytes,
  iv : Bytes,
  plaintext : Bytes,
  aad~ : Bytes = b"",
  tag_len~ : Int32 = 16,
) -> Bytes raise @Win32Runtime.Win32Failure {
  ignore(key)
  ignore(iv)
  ignore(plaintext)
  ignore(aad)
  ignore(tag_len)
  check_ntstatus(0xC00000BBU)
  Bytes::make(0, 0)
}

///|
/// AES-GCM authenticated decryption; `ciphertext_and_tag` ends with `tag_len`
/// tag bytes. Raises `Win32Failure` (`STATUS_AUTH_TAG_MISMATCH`) if verification fails.
#cfg(platform="windows")
pub fn aes_gcm_decrypt(
  key : Bytes,
  iv : Bytes,
  ciphertext_and_tag : Bytes,
  aad~ : Bytes = b"",
  tag_len~ : Int32 = 16,
) -> Bytes raise @Win32Runtime.Win32Failure {
  if tag_len <= 0 ||
    tag_len > 16 ||
    iv.length() == 0 ||
    ciphertext_and_tag.length() < tag_len {
    check_ntstatus(0xC000000DU)
  }
  let ct_len = ciphertext_and_tag.length() - tag_len
  let ct = Bytes::makei(ct_len, i => ciphertext_and_tag[i])
  let tag = Bytes::makei(tag_len, i => ciphertext_and_tag[ct_len + i])
  with_aes_mode_key(key, "ChainingModeGCM", h_key => {
    let pt = Bytes::make(ct_len, 0)
    let pcb = Bytes::make(4, 0)
    let info = build_gcm_auth_info(iv, aad, tag)
    defer @Win32Runtime.keep_alive(iv)
    defer @Win32Runtime.keep_alive(aad)
    defer @Win32Runtime.keep_alive(ct)
    defer @Win32Runtime.keep_alive(tag)
    defer @Win32Runtime.keep_alive(pt)
    defer @Win32Runtime.keep_alive(pcb)
    defer @Win32Runtime.keep_alive_fixed(info)
    let ct_ptr = if ct_len == 0 { 0UL } else { @Win32Runtime.bytes_ptr(ct) }
    let pt_ptr = if ct_len == 0 { 0UL } else { @Win32Runtime.bytes_ptr(pt) }
    check_ntstatus(
      b_crypt_decrypt_sys(
        h_key,
        ct_ptr,
        ct_len.reinterpret_as_uint(),
        @Win32Runtime.fixed_bytes_ptr(info),
        0UL,
        0U,
        pt_ptr,
        ct_len.reinterpret_as_uint(),
        pcb,
        0U,
      ).reinterpret_as_uint(),
    )
    pt
  })
}

///|
#cfg(not(platform="windows"))
pub fn aes_gcm_decrypt(
  key : Bytes,
  iv : Bytes,
  ciphertext_and_tag : Bytes,
  aad~ : Bytes = b"",
  tag_len~ : Int32 = 16,
) -> Bytes raise @Win32Runtime.Win32Failure {
  ignore(key)
  ignore(iv)
  ignore(ciphertext_and_tag)
  ignore(aad)
  ignore(tag_len)
  check_ntstatus(0xC00000BBU)
  Bytes::make(0, 0)
}
