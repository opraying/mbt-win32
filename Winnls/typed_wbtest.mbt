///|
test "Winnls user_default_locale_name unavailable on host" {
  let unavailable = try {
    ignore(user_default_locale_name())
    false
  } catch {
    e => e.is_unavailable()
  }
  assert_true(unavailable)
}
