///|
test "site_bridge c stub is null-safe on host" {
  let hr = c_site_bridge_move_and_resize(0UL, 0, 0, 100, 32)
  assert_true(hr < 0)
}
