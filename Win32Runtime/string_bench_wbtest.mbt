///|
/// Pre-Wave-5 char-by-char encoder, kept as the micro-benchmark baseline.
fn legacy_to_wide_cstr(s : String) -> Bytes {
  let n = s.length()
  let buf = FixedArray::make((n + 1) * 2, b'\x00')
  for i in 0..<n {
    let u = s[i].to_int()
    buf[i * 2] = (u & 0xFF).to_byte()
    buf[i * 2 + 1] = ((u >> 8) & 0xFF).to_byte()
  }
  Bytes::from_array(buf)
}

///|
/// Pre-Wave-5 `StringBuilder` decoder, kept as the micro-benchmark baseline.
fn legacy_from_wide_slice(b : Bytes, code_units : Int32) -> String {
  let avail = b.length() / 2
  let n = if code_units < avail { code_units } else { avail }
  let sb = StringBuilder()
  let mut i = 0
  while i < n {
    let u = b[i * 2].to_int() | (b[i * 2 + 1].to_int() << 8)
    if u >= 0xD800 && u <= 0xDBFF && i + 1 < n {
      let lo = b[(i + 1) * 2].to_int() | (b[(i + 1) * 2 + 1].to_int() << 8)
      if lo >= 0xDC00 && lo <= 0xDFFF {
        sb.write_char(
          Int32::unsafe_to_char(0x10000 + ((u - 0xD800) << 10) + (lo - 0xDC00)),
        )
        i = i + 2
        continue
      }
    }
    sb.write_char(Int32::unsafe_to_char(u))
    i = i + 1
  }
  sb.to_string()
}

///|
fn bench_ns_per_op(iters : Int32, f : () -> Int32) -> Int64 {
  let mut acc = 0
  let t0 = monotonic_now_ns()
  for _ in 0..<iters {
    acc = acc + f()
  }
  let dt = monotonic_now_ns() - t0
  assert_true(acc != 0) catch {
    _ => ()
  }
  dt / iters.to_int64()
}

///|
test "UTF-16 codec + LE reader micro-benchmark (legacy vs Wave 5)" {
  let path = "C:\\Users\\someone\\AppData\\Local\\Temp\\中文 🚀 file-name.txt"
  let wide = to_wide_cstr(path)
  assert_eq(legacy_to_wide_cstr(path), wide)
  assert_eq(legacy_from_wide_slice(wide, path.length()), path)
  let iters = 200000
  let enc_old = bench_ns_per_op(iters, () => legacy_to_wide_cstr(path).length())
  let enc_new = bench_ns_per_op(iters, () => to_wide_cstr(path).length())
  let dec_old = bench_ns_per_op(iters, () => {
    legacy_from_wide_slice(wide, path.length()).length()
  })
  let dec_new = bench_ns_per_op(iters, () => {
    from_wide_slice(wide, path.length()).length()
  })
  let out = FixedArray::make(8, b'\x01')
  let le_old = bench_ns_per_op(iters, () => {
    read_u64_le(Bytes::from_array(out), 0).to_int()
  })
  let le_new = bench_ns_per_op(iters, () => read_u64_le_fixed(out, 0).to_int())
  println(
    "to_wide_cstr: \{enc_old} -> \{enc_new} ns/op; from_wide_slice: \{dec_old} -> \{dec_new} ns/op; out-param u64 read: \{le_old} -> \{le_new} ns/op",
  )
}

///|
/// Pre-Wave-6 generated WinRT GUID decoder (`winrt_guid_at`), kept as baseline:
/// out buffer -> Bytes copy -> 16-byte scratch -> Bytes copy -> Guid::from_bytes.
fn legacy_winrt_guid_at(b : Bytes, off : Int32) -> Guid {
  let g = FixedArray::make(16, b'\x00')
  for i = 0; i < 16; i = i + 1 {
    g[i] = b[off + i]
  }
  Guid::from_bytes(Bytes::from_array(g)).unwrap()
}

///|
test "WinRT GUID / struct / fill-array out decoding (legacy copies vs in place)" {
  let out = FixedArray::makei(16, i => (i * 17 + 3).to_byte())
  let iters = 200000
  let g_old = legacy_winrt_guid_at(Bytes::from_array(out), 0)
  assert_eq(Guid::from_fixed(out, 0), Some(g_old))
  assert_eq(Guid::from_fixed(out, 1), None)
  let guid_old = bench_ns_per_op(iters, () => {
    legacy_winrt_guid_at(Bytes::from_array(out), 0).data1.reinterpret_as_int() |
    1
  })
  let guid_new = bench_ns_per_op(iters, () => {
    Guid::from_fixed(out, 0).unwrap().data1.reinterpret_as_int() | 1
  })
  // 16-byte Rect { x, y, width, height : Float } out-param.
  let rect_old = bench_ns_per_op(iters, () => {
    let b = Bytes::from_array(out)
    let s = read_f32_le(b, 0) +
      read_f32_le(b, 4) +
      read_f32_le(b, 8) +
      read_f32_le(b, 12)
    if s.is_nan() {
      1
    } else {
      2
    }
  })
  let rect_new = bench_ns_per_op(iters, () => {
    let s = read_f32_le_fixed(out, 0) +
      read_f32_le_fixed(out, 4) +
      read_f32_le_fixed(out, 8) +
      read_f32_le_fixed(out, 12)
    if s.is_nan() {
      1
    } else {
      2
    }
  })
  // GetMany fill array of 64 interface pointers.
  let fill = FixedArray::make(64 * 8, b'\x01')
  let fill_old = bench_ns_per_op(20000, () => {
    let b = Bytes::from_array(fill)
    let mut acc = 0UL
    for i = 0; i < 64; i = i + 1 {
      acc = acc ^ read_u64_le(b, i * 8)
    }
    acc.to_int() | 1
  })
  let fill_new = bench_ns_per_op(20000, () => {
    let mut acc = 0UL
    for i = 0; i < 64; i = i + 1 {
      acc = acc ^ read_u64_le_fixed(fill, i * 8)
    }
    acc.to_int() | 1
  })
  println(
    "winrt out GUID: \{guid_old} -> \{guid_new} ns/op; Rect: \{rect_old} -> \{rect_new} ns/op; GetMany(64): \{fill_old} -> \{fill_new} ns/op",
  )
}
