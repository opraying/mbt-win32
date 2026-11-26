///|
test "string_iterable: a MoonBit IIterable<String> consumed through the client wrappers" {
  let base = (
    @Win32Runtime.live_com_objects(),
    @Win32Runtime.live_com_object_handlers(),
    @Win32Runtime.gil_sources(),
  )
  let obj = string_iterable(["en-US", "fr-FR", "日本語"])
  assert_eq(string_iterable_to_array(obj.com()), ["en-US", "fr-FR", "日本語"])
  // Two independent iterators.
  let a = StringIterator::first(obj.com())
  let b = StringIterator::first(obj.com())
  assert_eq(a.next(), Some("en-US"))
  assert_eq(a.next(), Some("fr-FR"))
  assert_eq(b.next(), Some("en-US"))
  assert_eq(@Win32Runtime.live_com_object_handlers(), base.1 + 3)
  a.release()
  b.release()
  // Past the end: E_BOUNDS from current, GetMany not implemented.
  let it = StringIterator::first(obj.com())
  while it.next() is Some(_) {

  }
  let bounds = try {
    ignore(it.current())
    0
  } catch {
    @Win32Runtime.HResultError(hr) => hr
    _ => -1
  }
  assert_eq(bounds, 0x8000000B)
  it.release()
  obj.close()
  assert_eq(
    (
      @Win32Runtime.live_com_objects(),
      @Win32Runtime.live_com_object_handlers(),
      @Win32Runtime.gil_sources(),
    ),
    base,
  )
}

///|
test "IStringable / IClosable implemented in MoonBit" {
  let closed : Ref[Int32] = { val: 0, }
  let s = @Windows_Foundation.IStringable::implement({
    to_string: () => "hello from MoonBit",
  })
  let c = @Windows_Foundation.IClosable::implement({
    close: () => closed.val += 1,
  })
  let sw = @Windows_Foundation.IStringable::query(s.com())
  assert_eq(sw.to_string(), "hello from MoonBit")
  let cw = @Windows_Foundation.IClosable::query(c.com())
  cw.close()
  assert_eq(closed.val, 1)
  sw.release()
  cw.release()
  s.close()
  c.close()
  assert_eq(@Win32Runtime.live_com_objects(), 0L)
}
