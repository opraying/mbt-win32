///|
test "Icu Intl / Segmenter helpers unavailable on non-Windows host" {
  assert_true(!icu_available())
  let check_unavail = fn(
    f : () -> Unit raise @Win32Runtime.Win32Failure,
  ) raise {
    let ok = try {
      f()
      false
    } catch {
      e => e.is_unavailable()
    }
    assert_true(ok)
  }
  check_unavail(() => ignore(segment_utf16("hello world")))
  check_unavail(() => ignore(format_number(1234.5, locale="en-US")))
  check_unavail(() => ignore(format_date(0.0, locale="en-US")))
  check_unavail(() => ignore(plural_select(1.0, locale="en-US")))
  check_unavail(() => ignore(collate_compare("a", "b", locale="en-US")))
}
