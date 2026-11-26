///|
test "sha1 FIPS 180 vectors" {
  assert_eq(hex_lower(sha1(b"")), "da39a3ee5e6b4b0d3255bfef95601890afd80709")
  assert_eq(hex_lower(sha1(b"abc")), "a9993e364706816aba3e25717850c26c9cd0d89d")
  assert_eq(
    hex_lower(sha1(b"abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq")),
    "84983e441c3bd26ebaae4aa1f95129e5e54670f1",
  )
  // 64-byte input: padding spills into a second block.
  let block = Bytes::from_array(FixedArray::make(64, b'a'))
  assert_eq(hex_lower(sha1(block)), "0098ba824b5c16427bd7a1122a5a442a25ec644d")
  // 1,000,000 x 'a' (FIPS 180 long vector).
  let million = Bytes::from_array(FixedArray::make(1000000, b'a'))
  assert_eq(
    hex_lower(sha1(million)),
    "34aa973cd4c4daa4f61eeb2bdbad27316534016f",
  )
}

///|
test "Guid parse / to_string roundtrip" {
  let g = Guid::parse("{9FC2B0BB-E446-44E2-AA61-9CAB8F636AF2}").unwrap()
  assert_eq(g.to_string(), "9fc2b0bb-e446-44e2-aa61-9cab8f636af2")
  assert_eq(
    Guid::parse("00000000-0000-0000-c000-000000000046"),
    Some(iid_iunknown()),
  )
  assert_eq(Guid::parse("not-a-guid"), None)
  assert_eq(Guid::parse("9fc2b0bb-e446-44e2-aa61x9cab8f636af2"), None)
}

///|
fn g(s : String) -> Guid {
  Guid::parse(s).unwrap()
}

///|
// Expected values: Windows SDK 10.0.26100.0 winrt/windows.storage.h, the
// `struct __declspec(uuid("..."))` specializations of
// ABI::Windows::Foundation[::Collections] templates (also the IIDs windows-rs
// computes at compile time for the same instantiations).
test "WinRT pinterface IIDs match Windows SDK" {
  let async_op = g("9fc2b0bb-e446-44e2-aa61-9cab8f636af2") // IAsyncOperation`1
  let async_op_handler = g("fcdcf02c-e5d8-4478-915a-4d90b74b83a5") // AsyncOperationCompletedHandler`1
  let vector = g("913337e9-11a1-4345-a3a2-4e7f956e222d") // IVector`1
  let iterable = g("faa585ea-6214-4217-afda-7f46de5869b3") // IIterable`1
  assert_eq(
    winrt_sig_pinterface(async_op, [WINRT_SIG_STRING]),
    "pinterface({9fc2b0bb-e446-44e2-aa61-9cab8f636af2};string)",
  )
  assert_eq(
    winrt_parameterized_iid(async_op, [WINRT_SIG_STRING]),
    g("3e1fe603-f897-5263-b328-0806426b8a79"),
  )
  assert_eq(
    winrt_parameterized_iid(async_op_handler, [WINRT_SIG_STRING]),
    g("b79a741f-7fb5-50ae-9e99-911201ec3d41"),
  )
  assert_eq(
    winrt_parameterized_iid(vector, [WINRT_SIG_STRING]),
    g("98b9acc1-4b56-532e-ac73-03d5291cca90"),
  )
  assert_eq(
    winrt_parameterized_iid(iterable, [WINRT_SIG_STRING]),
    g("e2fcc7c1-3bfc-5a0b-b2b0-72e769d1cb7e"),
  )
  assert_eq(
    winrt_parameterized_iid(async_op, [WINRT_SIG_BOOL]),
    g("cdb5efb3-5788-509d-9be1-71ccb8a3362a"),
  )
  // Runtime-class argument: rc(Name;{default interface}).
  let folder = winrt_sig_rc(
    "Windows.Storage.StorageFolder",
    g("72d1cb78-b3ef-4f75-a80b-6fd9dae2944b"),
  )
  assert_eq(
    folder, "rc(Windows.Storage.StorageFolder;{72d1cb78-b3ef-4f75-a80b-6fd9dae2944b})",
  )
  assert_eq(
    winrt_parameterized_iid(async_op, [folder]),
    g("6be9e7d7-e83a-5cbc-802c-1768960b52c3"),
  )
  assert_eq(
    winrt_parameterized_iid(async_op_handler, [folder]),
    g("c211026e-9e63-5452-ba54-3a07d6a96874"),
  )
}
