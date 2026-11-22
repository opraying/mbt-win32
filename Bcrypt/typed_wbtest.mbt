///|
test "Bcrypt SubtleCrypto helpers raise STATUS_NOT_SUPPORTED on non-Windows host" {
  let check_not_supported = fn(
    f : () -> Bytes raise @Win32Runtime.Win32Failure,
  ) raise {
    let ok = try {
      ignore(f())
      false
    } catch {
      e => e.code() == 0xC00000BBU
    }
    assert_true(ok)
  }
  check_not_supported(() => sha1(b"abc"))
  check_not_supported(() => sha384(b"abc"))
  check_not_supported(() => sha512(b"abc"))
  check_not_supported(() => hmac_sha1(b"k", b"abc"))
  check_not_supported(() => hmac_sha384(b"k", b"abc"))
  check_not_supported(() => hmac_sha512(b"k", b"abc"))
  check_not_supported(() => pbkdf2_hmac_sha256(b"pw", b"salt", 1000UL, 32))
  let key = Bytes::make(16, b'\x01')
  let iv = Bytes::make(12, b'\x02')
  check_not_supported(() => aes_gcm_encrypt(key, iv, b"hello", aad=b"aad"))
  check_not_supported(() => {
    aes_gcm_decrypt(key, iv, Bytes::make(21, b'\x00'), aad=b"aad")
  })
}
