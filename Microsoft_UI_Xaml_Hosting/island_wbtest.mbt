///|
test "island c stubs are null-safe on host" {
  let hr1 = c_xaml_source_initialize(0UL, 0UL)
  assert_true(hr1 < 0)
  let out = FixedArray::make(8, b'\x00')
  let hr2 = c_xaml_source_site_bridge(0UL, out)
  assert_true(hr2 < 0)
}
