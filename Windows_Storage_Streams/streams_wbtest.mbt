///|
fn make_fake_buffer(
  cap : Int32,
) -> (IBuffer, FixedArray[Byte]) raise @Win32Runtime.Win32Failure {
  let backing = FixedArray::make(cap, b'\x00')
  let cur_len : Ref[UInt32] = { val: 0U, }
  let obj = @Win32Runtime.ComObject::new_multi(
    [
      {
        iids: [IBuffer::iid()],
        methods: [
          // slot 6: get_Capacity
          args => {
            @Win32Runtime.write_result_u32(args[0], cap.reinterpret_as_uint())
          },
          // slot 7: get_Length
          args => @Win32Runtime.write_result_u32(args[0], cur_len.val),
          // slot 8: put_Length
          args => cur_len.val = args[0].to_uint(),
        ],
        fp_masks: [0, 0, 0],
        inspectable: true,
      },
      {
        iids: [iid_ibuffer_byte_access()],
        methods: [
          // slot 3: Buffer(byte** value)
          args => {
            @Win32Runtime.write_result_u64(
              args[0],
              @Win32Runtime.fixed_bytes_ptr(backing),
            )
          },
        ],
        fp_masks: [0],
        inspectable: false,
      },
    ],
    class_name="Test.FakeBuffer",
  )
  let ptr = obj.into_com()
  let buf = IBuffer::query(ptr)
  ignore(ptr.release())
  (buf, backing)
}

///|
fn make_completed_op(
  result_iid : @Win32Runtime.Guid,
  status : Int32,
  error_hr : Int32,
  write_result : (UInt64) -> Unit raise @Win32Runtime.Win32Failure,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  let obj = @Win32Runtime.ComObject::new_multi(
    [
      {
        iids: [
          @Win32Runtime.Guid::parse("00000036-0000-0000-c000-000000000046").unwrap(),
        ],
        methods: [
          // slot 6: get_Id
          args => @Win32Runtime.write_result_u32(args[0], 1U),
          // slot 7: get_Status
          args => {
            @Win32Runtime.write_result_u32(
              args[0],
              status.reinterpret_as_uint(),
            )
          },
          // slot 8: get_ErrorCode
          args => {
            @Win32Runtime.write_result_u32(
              args[0],
              error_hr.reinterpret_as_uint(),
            )
          },
          // slot 9: Cancel
          _ => (),
          // slot 10: Close
          _ => (),
        ],
        fp_masks: [0, 0, 0, 0, 0],
        inspectable: true,
      },
      {
        iids: [result_iid],
        methods: [
          // slot 6: put_Progress
          _ => (),
          // slot 7: get_Progress
          args => @Win32Runtime.write_result_u64(args[0], 0UL),
          // slot 8: put_Completed
          _ => (),
          // slot 9: get_Completed
          args => @Win32Runtime.write_result_u64(args[0], 0UL),
          // slot 10: GetResults
          args => write_result(args[0]),
        ],
        fp_masks: [0, 0, 0, 0, 0],
        inspectable: true,
      },
    ],
    class_name="Test.FakeAsyncOpWithProgress",
  )
  let raw = obj.into_com()
  let op = raw.query_interface(result_iid)
  ignore(raw.release())
  op
}

///|
fn make_completed_flush_op() -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  let result_iid = IOutputStream::flush_async_result_iid()
  let obj = @Win32Runtime.ComObject::new_multi(
    [
      {
        iids: [
          @Win32Runtime.Guid::parse("00000036-0000-0000-c000-000000000046").unwrap(),
        ],
        methods: [
          args => @Win32Runtime.write_result_u32(args[0], 1U),
          args => @Win32Runtime.write_result_u32(args[0], 1U),
          args => @Win32Runtime.write_result_u32(args[0], 0U),
          _ => (),
          _ => (),
        ],
        fp_masks: [0, 0, 0, 0, 0],
        inspectable: true,
      },
      {
        iids: [result_iid],
        methods: [
          _ => (),
          args => @Win32Runtime.write_result_u64(args[0], 0UL),
          args => @Win32Runtime.write_result_u8(args[0], b'\x01'),
        ],
        fp_masks: [0, 0, 0],
        inspectable: true,
      },
    ],
    class_name="Test.FakeFlushOp",
  )
  let raw = obj.into_com()
  let op = raw.query_interface(result_iid)
  ignore(raw.release())
  op
}

///|
async test "WinRtStreamWriter and WinRtStreamReader roundtrip (mock COM)" {
  let base_com = @Win32Runtime.live_com_ptrs()
  let storage : Array[Byte] = []
  let flushes : Ref[Int32] = { val: 0, }
  let read_pos : Ref[Int32] = { val: 0, }
  let buf_map : Map[UInt64, (FixedArray[Byte], Ref[UInt32])] = Map([])
  let keep_buffers : Array[FixedArray[Byte]] = []
  let make_tracked_buffer = fn(
    cap : Int32,
  ) -> (IBuffer, FixedArray[Byte], Ref[UInt32]) raise @Win32Runtime.Win32Failure {
    let backing = FixedArray::make(cap, b'\x00')
    let cur_len : Ref[UInt32] = { val: 0U, }
    let obj = @Win32Runtime.ComObject::new_multi(
      [
        {
          iids: [IBuffer::iid()],
          methods: [
            args => {
              @Win32Runtime.write_result_u32(args[0], cap.reinterpret_as_uint())
            },
            args => @Win32Runtime.write_result_u32(args[0], cur_len.val),
            args => cur_len.val = args[0].to_uint(),
          ],
          fp_masks: [0, 0, 0],
          inspectable: true,
        },
        {
          iids: [iid_ibuffer_byte_access()],
          methods: [
            args => {
              @Win32Runtime.write_result_u64(
                args[0],
                @Win32Runtime.fixed_bytes_ptr(backing),
              )
            },
          ],
          fp_masks: [0],
          inspectable: false,
        },
      ],
      class_name="Test.FakeBuffer",
    )
    let ptr = obj.into_com()
    let buf = IBuffer::query(ptr)
    ignore(ptr.release())
    keep_buffers.push(backing)
    buf_map[buf.as_com().raw()] = (backing, cur_len)
    (buf, backing, cur_len)
  }
  let alloc_buf = fn(cap : Int32) -> IBuffer raise @Win32Runtime.Win32Failure {
    make_tracked_buffer(cap).0
  }
  let out_obj = @Win32Runtime.ComObject::new(
    [IOutputStream::iid()],
    [
      // slot 6: WriteAsync(IBuffer, out op)
      args => {
        let (backing, cur_len) = buf_map.get(args[0]).unwrap()
        let n = cur_len.val.reinterpret_as_int()
        for i in 0..<n {
          storage.push(backing[i])
        }
        let op = make_completed_op(
          IOutputStream::write_async_result_iid(),
          1,
          0,
          fn(out) raise @Win32Runtime.Win32Failure {
            @Win32Runtime.write_result_u32(out, n.reinterpret_as_uint())
          },
        )
        @Win32Runtime.write_result_u64(args[1], @Win32Runtime.com_result(op))
      },
      // slot 7: FlushAsync(out op)
      args => {
        flushes.val += 1
        let op = make_completed_flush_op()
        @Win32Runtime.write_result_u64(args[0], @Win32Runtime.com_result(op))
      },
    ],
    inspectable=true,
    class_name="Test.FakeOutputStream",
  )
  let in_obj = @Win32Runtime.ComObject::new(
    [IInputStream::iid()],
    [
      // slot 6: ReadAsync(IBuffer, count, options, out op)
      args => {
        let (backing, cur_len) = buf_map.get(args[0]).unwrap()
        let count = args[1].to_int()
        let avail = storage.length() - read_pos.val
        let n = if avail <= 0 {
          0
        } else if avail < count {
          avail
        } else {
          count
        }
        for i in 0..<n {
          backing[i] = storage[read_pos.val + i]
        }
        read_pos.val += n
        cur_len.val = n.reinterpret_as_uint()
        let (ret_buf, ret_backing, ret_len) = make_tracked_buffer(
          if n > 0 {
            n
          } else {
            1
          },
        )
        for i in 0..<n {
          ret_backing[i] = backing[i]
        }
        ret_len.val = n.reinterpret_as_uint()
        let op = make_completed_op(
          IInputStream::read_async_result_iid(),
          1,
          0,
          fn(out) raise @Win32Runtime.Win32Failure {
            @Win32Runtime.write_result_u64(
              out,
              @Win32Runtime.com_result(ret_buf.as_com()),
            )
          },
        )
        @Win32Runtime.write_result_u64(args[3], @Win32Runtime.com_result(op))
      },
    ],
    inspectable=true,
    class_name="Test.FakeInputStream",
  )
  {
    let out_stream = IOutputStream::query(out_obj.com())
    defer out_stream.release()
    let in_stream = IInputStream::query(in_obj.com())
    defer in_stream.release()

    let writer = WinRtStreamWriter::with_allocator(out_stream, 5, alloc_buf)
    defer writer.release()
    let reader = WinRtStreamReader::with_allocator(in_stream, 4, alloc_buf)
    defer reader.release()

    writer.write(b"hello|"[:])
    let sliced = b"xxworld|rest-of-data!!yy"
    writer.write(sliced[2:22])
    writer.flush_partial_data()
    assert_eq(flushes.val, 1)

    assert_eq(reader.read_until(b"|"), Some(b"hello"))
    assert_eq(reader.read_until(b"|"), Some(b"world"))
    assert_eq(reader.read_all(), b"rest-of-data!!")
    assert_eq(reader.read_until(b"|"), None)
  }
  out_obj.close()
  in_obj.close()
  ignore(keep_buffers)
  assert_eq(@Win32Runtime.live_com_ptrs(), base_com)
}

///|
async test "WinRtStreamReader and WinRtStreamWriter wrap failures as TransportError" {
  let base_com = @Win32Runtime.live_com_ptrs()
  let alloc_buf = fn(cap : Int32) -> IBuffer raise @Win32Runtime.Win32Failure {
    make_fake_buffer(cap).0
  }
  let fail_hr = 0x80070005U.reinterpret_as_int()
  let bad_out = @Win32Runtime.ComObject::new(
    [IOutputStream::iid()],
    [_ => @Win32Runtime.raise_hresult(fail_hr)],
    inspectable=true,
  )
  let bad_in = @Win32Runtime.ComObject::new(
    [IInputStream::iid()],
    [_ => @Win32Runtime.raise_hresult(fail_hr)],
    inspectable=true,
  )
  {
    let out_stream = IOutputStream::query(bad_out.com())
    defer out_stream.release()
    let in_stream = IInputStream::query(bad_in.com())
    defer in_stream.release()

    let writer = WinRtStreamWriter::with_allocator(out_stream, 16, alloc_buf)
    defer writer.release()
    let reader = WinRtStreamReader::with_allocator(in_stream, 16, alloc_buf)
    defer reader.release()

    let w_ok = try {
      writer.write(b"abc"[:])
      false
    } catch {
      @io.WriterError::TransportError(_, context~) =>
        context == "@Windows_Storage_Streams.WinRtStreamWriter"
      @io.WriterError::.. => false
    }
    assert_true(w_ok)

    let r_ok = try {
      ignore(reader.read_all())
      false
    } catch {
      @io.ReaderError::TransportError(_, context~) =>
        context == "@Windows_Storage_Streams.WinRtStreamReader"
      UnexpectedEof
      | LengthLimitExceeded
      | MalformedText
      | @io.ReaderError::.. => false
    }
    assert_true(r_ok)
  }
  bad_out.close()
  bad_in.close()
  assert_eq(@Win32Runtime.live_com_ptrs(), base_com)
}

///|
#cfg(platform="windows")
async fn run_live_in_memory_stream_roundtrip() -> Unit {
  let did_init = try {
    @Roapi.ro_init_mta()
    true
  } catch {
    @Win32Runtime.HResultError(hr) if hr.reinterpret_as_uint() == 0x80010106U =>
      false
    e => raise e
  }
  defer (if did_init { @Roapi.ro_uninit() })

  let base_com = @Win32Runtime.live_com_ptrs()
  {
    let mem = in_memory_random_access_stream_new()
    defer mem.release()

    let out = mem.get_output_stream_at(0UL)
    defer out.release()
    let writer = WinRtStreamWriter::new(out, chunk_size=7)
    defer writer.release()

    writer.write(b"first-line\n"[:])
    let sliced = b"00second-line\ntail-bytes-payload99"
    writer.write(sliced[2:32])
    writer.flush_partial_data()

    let inp = mem.get_input_stream_at(0UL)
    defer inp.release()
    let reader = WinRtStreamReader::new(inp, chunk_size=5)
    defer reader.release()

    assert_eq(reader.read_until(b"\n"), Some(b"first-line"))
    assert_eq(
      reader.read_until(b"\n", include_delimiter=true),
      Some(b"second-line\n"),
    )
    assert_eq(reader.read_all(), b"tail-bytes-payload")
    assert_eq(reader.read_until(b"\n"), None)

    // Multi-KiB write_reader roundtrip across default chunk boundaries
    let mem2 = in_memory_random_access_stream_new()
    defer mem2.release()
    let out2 = mem2.get_output_stream_at(0UL)
    defer out2.release()
    let writer2 = WinRtStreamWriter::new(out2, chunk_size=1024)
    defer writer2.release()
    let inp1_again = mem.get_input_stream_at(0UL)
    defer inp1_again.release()
    let reader1_again = WinRtStreamReader::new(inp1_again, chunk_size=512)
    defer reader1_again.release()
    writer2.write_reader(reader1_again)
    writer2.flush_partial_data()

    let inp2 = mem2.get_input_stream_at(0UL)
    defer inp2.release()
    let reader2 = WinRtStreamReader::new(inp2, chunk_size=256)
    defer reader2.release()
    assert_eq(
      reader2.read_all(),
      b"first-line\nsecond-line\ntail-bytes-payload",
    )
  }
  assert_eq(@Win32Runtime.live_com_ptrs(), base_com)
}

///|
#cfg(not(platform="windows"))
async fn run_live_in_memory_stream_roundtrip() -> Unit {
  @async.pause()
}

///|
async test "InMemoryRandomAccessStream roundtrip (Windows live)" {
  run_live_in_memory_stream_roundtrip()
}

///|
test "IBuffer zero-copy read/write/utf8/clear helpers and stream RAII wrappers" {
  let base_com = @Win32Runtime.live_com_ptrs()
  {
    let (buf, backing) = make_fake_buffer(16)
    defer buf.release()
    let payload = b"xxHello WinRT!yy"
    buf.write_bytes(payload[2:14])
    assert_eq(buf.length(), 12U)
    assert_eq(buf.to_bytes(), b"Hello WinRT!")
    assert_eq(buf.as_string_utf8(), "Hello WinRT!")
    // Zero-copy read_into directly into FixedArray slice
    let dst = FixedArray::make(16, b'\x55')
    let n = buf.read_into(dst, offset=2)
    assert_eq(n, 12)
    assert_eq(Bytes::from_array(dst)[2:14].to_owned(), b"Hello WinRT!")
    assert_eq(dst[0], b'\x55')
    assert_eq(dst[14], b'\x55')
    // Clamped read_into when destination tail is smaller than buffer length
    let small = FixedArray::make(6, b'\x00')
    assert_eq(buf.read_into(small, offset=1), 5)
    assert_eq(Bytes::from_array(small)[1:6].to_owned(), b"Hello")
    // Clear resets length without freeing backing store
    buf.clear()
    assert_eq(buf.length(), 0U)
    assert_eq(buf.to_bytes(), b"")
    // Overflow capacity raises E_INVALIDARG (0x80070057)
    let overflow_ok = try {
      buf.write_bytes(b"0123456789abcdefX"[:])
      false
    } catch {
      @Win32Runtime.HResultError(hr) => hr.reinterpret_as_uint() == 0x80070057U
      _ => false
    }
    assert_true(overflow_ok)
    @Win32Runtime.keep_alive_fixed(backing)

    // Scoped reader/writer and extension helpers with mock streams
    let in_obj = @Win32Runtime.ComObject::new(
      [IInputStream::iid()],
      [_ => ()],
      inspectable=true,
    )
    defer in_obj.close()
    let out_obj = @Win32Runtime.ComObject::new(
      [IOutputStream::iid()],
      [_ => ()],
      inspectable=true,
    )
    defer out_obj.close()
    let in_s = IInputStream::query(in_obj.com())
    defer in_s.release()
    let out_s = IOutputStream::query(out_obj.com())
    defer out_s.release()
    let r = in_s.to_binary_reader(chunk_size=128)
    assert_eq(r.chunk_size(), 128)
    r.close()
    let w = out_s.to_binary_writer(chunk_size=256)
    assert_eq(w.chunk_size(), 256)
    w.close()
    assert_eq(
      with_stream_reader(in_s, fn(rd) { rd.chunk_size() }, chunk_size=64),
      64,
    )
    assert_eq(
      with_stream_writer(out_s, fn(wr) { wr.chunk_size() }, chunk_size=32),
      32,
    )
  }
  assert_eq(@Win32Runtime.live_com_ptrs(), base_com)
}
