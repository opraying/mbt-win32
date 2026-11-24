///|
#cfg(not(platform="windows"))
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
  check_not_supported(() => sha256_view(b"xxabcyy"[2:5]))
  check_not_supported(() => hmac_sha256_view(b"xkxx"[1:2], b"xxabcyy"[2:5]))
  check_not_supported(() => {
    pbkdf2_hmac_sha256_view(b"xpwx"[1:3], b"xsaltx"[1:5], 1000UL, 32)
  })
}

///|
#cfg(platform="windows")
test "Bcrypt BytesView helpers match Bytes helpers on Windows" {
  let msg_buf = b"__hello world__"
  assert_eq(sha256_view(msg_buf[2:13]), sha256(b"hello world"))
  let key_buf = b"!!secret-key!!"
  assert_eq(
    hmac_sha256_view(key_buf[2:12], msg_buf[2:13]),
    hmac_sha256(b"secret-key", b"hello world"),
  )
  let salt_buf = b"00salt00"
  assert_eq(
    pbkdf2_hmac_sha256_view(key_buf[2:8], salt_buf[2:6], 10UL, 16),
    pbkdf2_hmac_sha256(b"secret", b"salt", 10UL, 16),
  )
}

///|
#cfg(not(platform="windows"))
test "Bcrypt BytesView helpers platform check placeholder" {
  let msg = b"__abc__"
  let view = msg[2:5]
  assert_eq(view.length(), 3)
}
