///|
/// Typed helpers over Wincrypt sys bindings.
/// CryptoAPI: BOOL → `result_from_bool`; free helpers; OID / PFX queries.
#cfg(platform="windows")
#deprecated("use `cert_close_store`")
pub fn close_store(
  h_cert_store : UInt64,
  dw_flags : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(cert_close_store_sys(h_cert_store, dw_flags))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cert_close_store`")
pub fn close_store(
  h_cert_store : UInt64,
  dw_flags : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_cert_store)
  ignore(dw_flags)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn free_crl_context(
  p_crl_context : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(cert_free_crl_context(p_crl_context))
}

///|
#cfg(not(platform="windows"))
pub fn free_crl_context(
  p_crl_context : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(p_crl_context)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn free_ctl_context(
  p_ctl_context : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(cert_free_ctl_context(p_ctl_context))
}

///|
#cfg(not(platform="windows"))
pub fn free_ctl_context(
  p_ctl_context : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(p_ctl_context)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn free_certificate_chain(p_chain_context : UInt64) -> Unit {
  cert_free_certificate_chain(p_chain_context)
}

///|
#cfg(not(platform="windows"))
pub fn free_certificate_chain(p_chain_context : UInt64) -> Unit {
  ignore(p_chain_context)
}

///|
#cfg(platform="windows")
pub fn free_certificate_context(
  p_cert_context : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(cert_free_certificate_context(p_cert_context))
}

///|
#cfg(not(platform="windows"))
pub fn free_certificate_context(
  p_cert_context : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(p_cert_context)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cert_oid_to_alg_id`")
pub fn oid_to_alg_id(psz_obj_id_z : Bytes) -> UInt32 {
  defer @Win32Runtime.keep_alive(psz_obj_id_z)
  cert_oid_to_alg_id_sys(@Win32Runtime.cstr_ptr(psz_obj_id_z))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cert_oid_to_alg_id`")
pub fn oid_to_alg_id(psz_obj_id_z : Bytes) -> UInt32 {
  ignore(psz_obj_id_z)
  0U
}

///|
#cfg(platform="windows")
pub fn mem_alloc(cb_size : UInt32) -> Result[UInt64, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_handle(crypt_mem_alloc(cb_size))
}

///|
#cfg(not(platform="windows"))
pub fn mem_alloc(cb_size : UInt32) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(cb_size)
  Ok(0UL)
}

///|
#cfg(platform="windows")
pub fn mem_free(pv : UInt64) -> Unit {
  crypt_mem_free(pv)
}

///|
#cfg(not(platform="windows"))
pub fn mem_free(pv : UInt64) -> Unit {
  ignore(pv)
}

///|
#cfg(platform="windows")
pub fn is_pfx_blob(p_pfx : Bytes) -> Bool {
  @Win32Runtime.bool_from_win32(pfx_is_pfx_blob(p_pfx))
}

///|
#cfg(not(platform="windows"))
pub fn is_pfx_blob(p_pfx : Bytes) -> Bool {
  ignore(p_pfx)
  false
}

///| Certificate stores (wave 10)

///|
/// `CERT_STORE_PROV_SYSTEM_W` (`(LPCSTR)10`; an integer provider id, not a string).
pub const CERT_STORE_PROV_SYSTEM_W : UInt64 = 10UL

///|
/// `CERT_CLOSE_STORE_CHECK_FLAG`: `CertCloseStore` fails with
/// `CRYPT_E_PENDING_CLOSE` when certificate contexts are still referenced.
pub const CERT_CLOSE_STORE_CHECK_FLAG : UInt32 = 2U

///|
/// Summary of one certificate read from a store.
pub struct CertInfo {
  /// `CERT_NAME_SIMPLE_DISPLAY_TYPE` subject name.
  subject : String
  /// `CERT_NAME_SIMPLE_DISPLAY_TYPE` issuer name.
  issuer : String
  not_before : @Win32Runtime.FileTime
  not_after : @Win32Runtime.FileTime
  /// `CERT_SHA1_HASH_PROP_ID` (20 bytes).
  thumbprint_sha1 : Bytes
  /// DER encoding (`CERT_CONTEXT.pbCertEncoded`).
  der : Bytes
}

///|
/// An open certificate store (`HCERTSTORE`), backed by an
/// `@Win32Runtime.OwnedHandle` of kind `CertStore`. Close it with `close`
/// (which checks for leaked certificate contexts); a store dropped unclosed is
/// closed by the C finalizer (`CertCloseStore(h, 0)`).
/// `live_cert_stores()` counts stores opened but not yet closed.
pub struct CertStore {
  priv handle : @Win32Runtime.OwnedHandle
}

///|
/// Number of `CertStore`s opened and not yet closed (leak assertions).
pub fn live_cert_stores() -> Int32 {
  @Win32Runtime.live_handles_of(CertStore).to_int()
}

///|
/// Adopt an `HCERTSTORE` returned by `CertOpenStore`; `0` raises the
/// thread's last error.
fn CertStore::adopt(h : UInt64) -> CertStore raise @Win32Runtime.Win32Failure {
  match @Win32Runtime.OwnedHandle::from_raw_kind(h, CertStore) {
    Some(handle) => { handle, }
    None => @Win32Runtime.raise_win32_error(@Win32Runtime.get_last_error())
  }
}

///|
/// Raw `HCERTSTORE` (0 after `close`).
pub fn CertStore::raw(self : CertStore) -> UInt64 {
  self.handle.raw()
}

///|
/// FILETIME (100 ns ticks since 1601-01-01 UTC) → Unix seconds.
pub fn filetime_to_unix_seconds(ft : @Win32Runtime.FileTime) -> Int64 {
  ft.to_u64().reinterpret_as_int64() / 10000000L - 11644473600L
}

///|
/// Open a system store of the current user read-only
/// (`CertOpenStore(CERT_STORE_PROV_SYSTEM_W, CERT_SYSTEM_STORE_CURRENT_USER |
/// CERT_STORE_READONLY_FLAG | CERT_STORE_OPEN_EXISTING_FLAG)`), e.g. `"ROOT"`, `"MY"`, `"CA"`.
#cfg(platform="windows")
pub fn CertStore::open_system(
  name : String,
) -> CertStore raise @Win32Runtime.Win32Failure {
  let h = @Win32Runtime.with_wide_cstr(name, p => {
    cert_open_store(
      CERT_STORE_PROV_SYSTEM_W,
      0U,
      0UL,
      CERT_SYSTEM_STORE_CURRENT_USER |
      CERT_STORE_READONLY_FLAG |
      CERT_STORE_OPEN_EXISTING_FLAG,
      p,
    )
  })
  CertStore::adopt(h)
}

///|
#cfg(not(platform="windows"))
pub fn CertStore::open_system(
  name : String,
) -> CertStore raise @Win32Runtime.Win32Failure {
  ignore(name)
  let _ = CERT_SYSTEM_STORE_CURRENT_USER |
    CERT_STORE_READONLY_FLAG |
    CERT_STORE_OPEN_EXISTING_FLAG
  @Win32Runtime.set_last_error(50U) // ERROR_NOT_SUPPORTED
  CertStore::adopt(0UL)
}

///|
/// `CertCloseStore(CERT_CLOSE_STORE_CHECK_FLAG)`. Idempotent. The store is
/// always closed; raises (`CRYPT_E_PENDING_CLOSE`) if certificate contexts
/// obtained from it were leaked.
pub fn CertStore::close(
  self : CertStore,
) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.unwrap_win32(
    self.handle.close_with_flags(CERT_CLOSE_STORE_CHECK_FLAG),
  )
}

///|
#cfg(platform="windows")
fn cert_name(ctx : UInt64, flags : UInt32) -> String {
  // Returns the length incl. NUL; 1 (just the NUL) when the name is absent.
  // `ctx` is the original PCCERT_CONTEXT address ([raw_ptr_types] CERT_CONTEXT).
  let n = cert_get_name_string_w(
    ctx,
    CERT_NAME_SIMPLE_DISPLAY_TYPE,
    flags,
    0UL,
    0UL,
    0U,
  )
  if n <= 1U {
    return ""
  }
  let buf = Bytes::make(n.reinterpret_as_int() * 2, 0)
  defer @Win32Runtime.keep_alive(buf)
  let got = cert_get_name_string_w(
    ctx,
    CERT_NAME_SIMPLE_DISPLAY_TYPE,
    flags,
    0UL,
    @Win32Runtime.bytes_ptr(buf),
    n,
  )
  if got <= 1U {
    return ""
  }
  @Win32Runtime.from_wide_slice(buf, got.reinterpret_as_int() - 1)
}

///|
/// `CertGetCertificateContextProperty` (size query + fetch) for a raw
/// `PCCERT_CONTEXT`.
#cfg(platform="windows")
pub fn cert_context_property(
  ctx : UInt64,
  prop_id : UInt32,
) -> Bytes raise @Win32Runtime.Win32Failure {
  let pcb = Bytes::make(4, 0)
  if cert_get_certificate_context_property(ctx, prop_id, 0UL, pcb) == 0 {
    @Win32Runtime.raise_win32_error(@Win32Runtime.get_last_error())
  }
  let cb = @Win32Runtime.read_u32_le(pcb, 0).reinterpret_as_int()
  let out = Bytes::make(cb, 0)
  defer @Win32Runtime.keep_alive(out)
  if cert_get_certificate_context_property(
      ctx,
      prop_id,
      @Win32Runtime.bytes_ptr(out),
      pcb,
    ) ==
    0 {
    @Win32Runtime.raise_win32_error(@Win32Runtime.get_last_error())
  }
  let got = @Win32Runtime.read_u32_le(pcb, 0).reinterpret_as_int()
  if got == cb {
    out
  } else {
    @Win32Runtime.ptr_read_bytes(@Win32Runtime.bytes_ptr(out), got)
  }
}

///|
#cfg(not(platform="windows"))
pub fn cert_context_property(
  ctx : UInt64,
  prop_id : UInt32,
) -> Bytes raise @Win32Runtime.Win32Failure {
  ignore(ctx)
  ignore(prop_id)
  @Win32Runtime.raise_win32_error(50U)
}

///|
/// Read a `CertInfo` from a raw `PCCERT_CONTEXT` (does not free it).
#cfg(platform="windows")
pub fn cert_info_from_context(
  ctx : UInt64,
) -> CertInfo raise @Win32Runtime.Win32Failure {
  let p_info = @Win32Runtime.ptr_read_u64(
    @Win32Runtime.ptr_offset(ctx, OFF_CERT_CONTEXT_pCertInfo),
  )
  let pb = @Win32Runtime.ptr_read_u64(
    @Win32Runtime.ptr_offset(ctx, OFF_CERT_CONTEXT_pbCertEncoded),
  )
  let cb = @Win32Runtime.ptr_read_u32(
    @Win32Runtime.ptr_offset(ctx, OFF_CERT_CONTEXT_cbCertEncoded),
  )
  let not_before = @Win32Runtime.FileTime::from_u64(
    @Win32Runtime.ptr_read_u64(
      @Win32Runtime.ptr_offset(p_info, OFF_CERT_INFO_NotBefore),
    ),
  )
  let not_after = @Win32Runtime.FileTime::from_u64(
    @Win32Runtime.ptr_read_u64(
      @Win32Runtime.ptr_offset(p_info, OFF_CERT_INFO_NotAfter),
    ),
  )
  {
    subject: cert_name(ctx, 0U),
    issuer: cert_name(ctx, CERT_NAME_ISSUER_FLAG),
    not_before,
    not_after,
    thumbprint_sha1: cert_context_property(ctx, CERT_SHA1_HASH_PROP_ID),
    der: @Win32Runtime.ptr_read_bytes(pb, cb.reinterpret_as_int()),
  }
}

///|
#cfg(not(platform="windows"))
pub fn cert_info_from_context(
  ctx : UInt64,
) -> CertInfo raise @Win32Runtime.Win32Failure {
  ignore(ctx)
  let _ = CERT_NAME_ISSUER_FLAG
  let _ = CERT_SHA1_HASH_PROP_ID
  let _ = OFF_CERT_INFO_NotBefore + OFF_CERT_INFO_NotAfter
  let zero = @Win32Runtime.FileTime::from_u64(0UL)
  let unsupported : CertInfo = {
    subject: "",
    issuer: "",
    not_before: zero,
    not_after: zero,
    thumbprint_sha1: Bytes::make(0, 0),
    der: Bytes::make(0, 0),
  }
  ignore(unsupported)
  @Win32Runtime.raise_win32_error(50U)
}

///|
/// Visit every certificate (`CertEnumCertificatesInStore`). Return `false`
/// from `f` to stop early; the current context is then released with
/// `CertFreeCertificateContext` (also when `f` or a reader raises).
#cfg(platform="windows")
pub fn CertStore::for_each(
  self : CertStore,
  f : (CertInfo) -> Bool raise @Win32Runtime.Win32Failure,
) -> Unit raise @Win32Runtime.Win32Failure {
  let store = self.handle.raw()
  if store == 0UL {
    @Win32Runtime.raise_win32_error(6U) // ERROR_INVALID_HANDLE
  }
  defer @Win32Runtime.keep_alive_handle(self.handle)
  let mut ctx = cert_enum_certificates_in_store(store, 0UL)
  while ctx != 0UL {
    let cur = ctx
    let keep_going = {
      errdefer {
        let _ = cert_free_certificate_context(cur)
      }
      f(cert_info_from_context(cur))
    }
    if !keep_going {
      let _ = cert_free_certificate_context(ctx)
      return
    }
    // Frees the previous context.
    ctx = cert_enum_certificates_in_store(store, ctx)
  }
  // CRYPT_E_NOT_FOUND / ERROR_NO_MORE_FILES mark the normal end.
  let err = @Win32Runtime.get_last_error()
  if err != 0x80092004U && err != 18U && err != 0U {
    @Win32Runtime.raise_win32_error(err)
  }
}

///|
#cfg(not(platform="windows"))
pub fn CertStore::for_each(
  self : CertStore,
  f : (CertInfo) -> Bool raise @Win32Runtime.Win32Failure,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(self)
  ignore(f)
  @Win32Runtime.raise_win32_error(50U)
}

///|
/// All certificates in the store.
pub fn CertStore::certificates(
  self : CertStore,
) -> Array[CertInfo] raise @Win32Runtime.Win32Failure {
  let out = []
  self.for_each(info => {
    out.push(info)
    true
  })
  out
}
