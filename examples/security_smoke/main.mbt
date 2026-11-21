///|
/// Security / crypto smoke (offline, deterministic, self-cleaning):
/// - DPAPI protect/unprotect round-trip; wrong entropy must fail
/// - CurrentUser ROOT store: >= 1 cert with a subject and a 20-byte SHA-1
///   thumbprint (cross-checked against SHA-1 of the DER)
/// - Credential Manager generic credential write/read/delete (read after
///   delete -> None)
/// - CNG known-answer tests: HMAC-SHA256 (RFC 4231 case 2), AES-256-CBC
///   (NIST SP 800-38A F.2.5) + PKCS#7 round-trip
/// - 0 leaked handles / cert stores

///|
fn hex_to_bytes(s : String) -> Bytes {
  let nib = fn(c : Char) -> Int32 {
    match c {
      '0'..<='9' => c.to_int() - '0'.to_int()
      'a'..<='f' => c.to_int() - 'a'.to_int() + 10
      'A'..<='F' => c.to_int() - 'A'.to_int() + 10
      _ => abort("bad hex digit")
    }
  }
  let chars = s.to_array()
  let out = FixedArray::make(chars.length() / 2, b'\x00')
  for i in 0..<out.length() {
    out[i] = (nib(chars[2 * i]) * 16 + nib(chars[2 * i + 1])).to_byte()
  }
  Bytes::from_array(out)
}

///|
fn expect(cond : Bool, what : String) -> Unit {
  if !cond {
    abort("security_smoke failed: \{what}")
  }
}

///|
/// Generic credential write/read/delete round-trip. Returns "ok", or
/// "skipped(...)" when the logon session has no credential set
/// (ERROR_NO_SUCH_LOGON_SESSION, e.g. an OpenSSH network logon).
#cfg(platform="windows")
fn cred_roundtrip() -> String raise @Win32Runtime.Win32Failure {
  let target = "mbt-windows-smoke/test"
  let _ = @Wincred.cred_delete_generic(target) catch {
    @Win32Runtime.Win32ErrorCode(1312U) => false
    e => raise e
  }
  let cred_secret = b"\x00\x01s3cr3t\xff"
  @Wincred.cred_write_generic(target, "smoke-user", cred_secret) catch {
    @Win32Runtime.Win32ErrorCode(1312U) =>
      return "skipped(ERROR_NO_SUCH_LOGON_SESSION)"
    e => raise e
  }
  let read = @Wincred.cred_read_generic(target)
  let cleanup = @Wincred.cred_delete_generic(target)
  match read {
    Some(c) => {
      expect(c.target == target, "cred target \{c.target}")
      expect(c.user == "smoke-user", "cred user \{c.user}")
      expect(c.secret == cred_secret, "cred secret mismatch")
      expect(c.persist == @Wincred.CRED_PERSIST_LOCAL_MACHINE, "cred persist")
    }
    None => abort("security_smoke failed: credential not found after write")
  }
  expect(cleanup, "cred delete reported missing")
  expect(@Wincred.cred_read_generic(target) is None, "cred read after delete")
  expect(!@Wincred.cred_delete_generic(target), "cred double delete")
  "ok"
}

///|
#cfg(platform="windows")
fn run_smoke() -> Unit {
  let mut phase = "dpapi"
  try {
    // 1. DPAPI
    let secret = b"mbt-windows dpapi secret"
    let entropy = b"pepper"
    let blob = @Dpapi.protect(secret, entropy~, description="security_smoke")
    expect(blob.length() > secret.length(), "dpapi blob too short")
    expect(@Dpapi.unprotect(blob, entropy~) == secret, "dpapi round-trip")
    let wrong_rejected = try {
      let _ = @Dpapi.unprotect(blob, entropy=b"salt")
      false
    } catch {
      _ => true
    }
    expect(wrong_rejected, "dpapi accepted wrong entropy")
    let plain_blob = @Dpapi.protect(b"")
    expect(@Dpapi.unprotect(plain_blob) == b"", "dpapi empty round-trip")

    // 2. Certificate store
    phase = "certstore"
    let store = @Wincrypt.CertStore::open_system("ROOT")
    let certs = {
      errdefer (store.close() catch { _ => () })
      store.certificates()
    }
    store.close()
    store.close() // idempotent
    let mut good = 0
    let mut sample = ""
    for c in certs {
      if c.subject != "" && c.thumbprint_sha1.length() == 20 {
        expect(
          @Win32Runtime.sha1(c.der) == c.thumbprint_sha1,
          "thumbprint != sha1(der) for \{c.subject}",
        )
        expect(
          c.not_before.to_u64() < c.not_after.to_u64(),
          "validity window for \{c.subject}",
        )
        if good == 0 {
          sample = c.subject
        }
        good += 1
      }
    }
    expect(good >= 1, "ROOT store has no usable certificate")

    // 3. Credential Manager
    phase = "credman"
    let cred = cred_roundtrip()
    // 4. CNG known-answer tests
    phase = "cng"
    let mac = @Bcrypt.hmac_sha256(b"Jefe", b"what do ya want for nothing?")
    expect(
      @Win32Runtime.hex_lower(mac) ==
      "5bdcc146bf60754e6a042426089575c75a003f089d2739839dec58b964ec3843",
      "HMAC-SHA256 RFC 4231 case 2: \{@Win32Runtime.hex_lower(mac)}",
    )
    let key = hex_to_bytes(
      "603deb1015ca71be2b73aef0857d77811f352c073b6108d72d9810a30914dff4",
    )
    let iv = hex_to_bytes("000102030405060708090a0b0c0d0e0f")
    let pt = hex_to_bytes(
      "6bc1bee22e409f96e93d7e117393172aae2d8a571e03ac9c9eb76fac45af8e51",
    )
    let ct_expected = "f58c4c04d6e5f1ba779eabfb5f7bfbd69cfc4e967edb808d679f777bc6702c7d"
    let ct = @Bcrypt.aes_cbc_encrypt(key, iv, pt, padding=false)
    expect(
      @Win32Runtime.hex_lower(ct) == ct_expected,
      "AES-256-CBC KAT: \{@Win32Runtime.hex_lower(ct)}",
    )
    expect(
      @Bcrypt.aes_cbc_decrypt(key, iv, ct, padding=false) == pt,
      "AES-256-CBC KAT decrypt",
    )
    let msg = b"PKCS#7 padded message, 37 bytes long"
    let padded = @Bcrypt.aes_cbc_encrypt(key, iv, msg)
    expect(padded.length() == 48, "padded length \{padded.length()}")
    expect(@Bcrypt.aes_cbc_decrypt(key, iv, padded) == msg, "padded round-trip")
    let full = @Bcrypt.aes_cbc_encrypt(key, iv, pt)
    expect(full.length() == 48, "full-block padding adds a block")
    expect(
      @Win32Runtime.hex_lower(full).has_prefix(ct_expected),
      "padded prefix matches KAT",
    )

    // 5. Leaks
    let handles = @Win32Runtime.live_handles()
    let stores = @Wincrypt.live_cert_stores()
    expect(handles == 0L, "live_handles=\{handles}")
    expect(stores == 0, "live_cert_stores=\{stores}")
    println(
      "security_smoke ok: dpapi=\{blob.length()}B root_certs=\{certs.length()} usable=\{good} sample=\"\{sample}\" cred=\{cred} hmac=ok aes=ok live_handles=\{handles}",
    )
  } catch {
    e => abort("security_smoke failed (\{phase}): \{e}")
  }
}

///|
#cfg(not(platform="windows"))
fn run_smoke() -> Unit {
  let _ = @Win32Runtime.null_ptr()
  let _ = @Dpapi.CRYPTPROTECT_UI_FORBIDDEN
  let _ = @Wincrypt.CERT_SHA1_HASH_PROP_ID
  let _ = @Wincrypt.live_cert_stores()
  let _ = @Wincred.CRED_TYPE_GENERIC
  let _ = @Bcrypt.BCRYPT_ALG_HANDLE_HMAC_FLAG
  expect(hex_to_bytes("00ff") == b"\x00\xff", "hex_to_bytes")
  println(
    "security_smoke: run on Windows (MSVC + vcvars64) for DPAPI / cert store / Credential Manager / CNG",
  )
}

///|
fn main {
  run_smoke()
}
