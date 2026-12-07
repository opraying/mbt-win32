///|
test "Audioclient Wave 21 PcmOutputStream mock lifecycle, ring wrap, and clock" {
  let before = live_pcm_streams()
  let stream = PcmOutputStream::open_mock(
    sample_rate=48000U,
    channels=2U,
    ring_frames=8U,
  )
  assert_eq(live_pcm_streams(), before + 1L)
  assert_eq(stream.sample_rate(), 48000U)
  assert_eq(stream.channels(), 2U)
  assert_eq(stream.ring_frames(), 8U)
  assert_true(stream.is_mock())
  assert_eq(stream.state(), Created)

  // Push 5 stereo frames via FixedArray[Float] (capacity is 8 -> 5 accepted)
  let samples = FixedArray::make(10, (0.0 : Float))
  for i in 0..<5 {
    let v = Float::from_int(i + 1) * (0.1 : Float)
    samples[i * 2] = v
    samples[i * 2 + 1] = -v
  }
  assert_eq(stream.push_f32_samples(samples), 5)
  assert_eq(stream.queued_frames(), 5U)

  // Push 6 more -> backpressure caps at 3 remaining frames
  let extra = FixedArray::make(12, (0.5 : Float))
  assert_eq(stream.push_f32_samples(extra), 3)
  assert_eq(stream.queued_frames(), 8U)

  // Suspended/Created cannot drain
  assert_eq(stream.drain_mock_f32_bytes(4).length(), 0)

  // Start -> drain 4 frames (advances read_pos to 4), then push 4 more to wrap ring
  stream.start()
  assert_eq(stream.state(), Running)
  let drained1 = stream.drain_mock_f32_bytes(4)
  assert_eq(drained1.length(), 4 * 8)
  assert_eq(@Win32Runtime.read_f32_le(drained1, 0), (0.1 : Float))
  assert_eq(@Win32Runtime.read_f32_le(drained1, 4), (-0.1 : Float))
  assert_eq(stream.queued_frames(), 4U)

  // Wrap-around push via push_f32_array & push_f32_bytes
  assert_eq(stream.push_f32_array([0.75, -0.75, 0.25, -0.25]), 2)
  let raw_frame = FixedArray::make(8, b'\x00')
  @Win32Runtime.write_f32_le(raw_frame, 0, (0.9 : Float))
  @Win32Runtime.write_f32_le(raw_frame, 4, (-0.9 : Float))
  assert_eq(stream.push_f32_bytes(Bytes::from_array(raw_frame)), 1)
  assert_eq(stream.queued_frames(), 7U)

  // Suspend -> resume_stream -> drain remaining 7 frames
  stream.suspend()
  assert_eq(stream.state(), Suspended)
  assert_eq(stream.drain_mock_f32_bytes(4).length(), 0)
  stream.resume_stream()
  assert_eq(stream.state(), Running)
  let drained2 = stream.drain_mock_f32_bytes(7)
  assert_eq(drained2.length(), 7 * 8)
  assert_eq(@Win32Runtime.read_f32_le(drained2, 6 * 8), (0.9 : Float))
  assert_eq(@Win32Runtime.read_f32_le(drained2, 6 * 8 + 4), (-0.9 : Float))

  let clk = stream.clock()
  assert_eq(clk.frames_written, 11UL)
  assert_eq(clk.frames_played, 11UL)
  assert_eq(clk.clock_position, 11UL)
  assert_eq(clk.clock_frequency, 48000UL)
  assert_eq(clk.queued_frames, 0U)
  assert_true(stream.current_time() > 0.0)
  assert_true(clk.output_latency_sec() > 0.0)

  stream.clear_buffer()
  stream.close()
  stream.close() // idempotent
  assert_eq(stream.state(), Closed)
  assert_eq(live_pcm_streams(), before)

  // Invalid config fails cleanly without leaking
  let bad_cfg = try {
    ignore(PcmOutputStream::open_mock(sample_rate=0U, channels=2U))
    false
  } catch {
    _ => true
  }
  assert_true(bad_cfg)
  assert_eq(live_pcm_streams(), before)

  check_audioclient_open_platform()
}

///|
#cfg(not(platform="windows"))
fn check_audioclient_open_platform() -> Unit raise {
  let req = try {
    ignore(PcmOutputStream::open())
    false
  } catch {
    @Win32Runtime.RequiresWindows(_, _, _) => true
    _ => false
  }
  assert_true(req)
}

///|
#cfg(platform="windows")
fn check_audioclient_open_platform() -> Unit {
  ()
}

///|
test "Audioclient PcmInputStream mock inject/pull and lifecycle" {
  let before = live_pcm_streams()
  let mic = PcmInputStream::open_mock(
    sample_rate=48000U,
    channels=2U,
    ring_frames=16U,
  )
  assert_eq(live_pcm_streams(), before + 1L)
  assert_eq(mic.sample_rate(), 48000U)
  assert_eq(mic.channels(), 2U)
  assert_true(mic.is_mock())
  assert_eq(mic.state(), Created)

  mic.start()
  assert_eq(mic.state(), Running)
  let src : FixedArray[Float] = [0.25F, -0.25F, 0.5F, -0.5F]
  assert_eq(mic.inject_mock_f32_samples(src), 2)
  assert_eq(mic.available_read_frames(), 2U)

  let dst = FixedArray::make(4, (0.0 : Float))
  assert_eq(mic.pull_f32_samples(dst), 2)
  assert_eq(dst[0], 0.25F)
  assert_eq(dst[1], -0.25F)
  assert_eq(dst[2], 0.5F)
  assert_eq(dst[3], -0.5F)
  assert_eq(mic.available_read_frames(), 0U)

  mic.suspend()
  assert_eq(mic.state(), Suspended)
  mic.resume_stream()
  assert_eq(mic.state(), Running)
  mic.close()
  assert_eq(mic.state(), Closed)
  assert_eq(live_pcm_streams(), before)
}

///|
test "Audioclient decode_audio_bytes WAV PCM16 and invalid bytes error" {
  let wav = Bytes::from_array([
    b'R', b'I', b'F', b'F', 44, 0, 0, 0, b'W', b'A', b'V', b'E', b'f', b'm', b't',
    b' ', 16, 0, 0, 0, 1, 0, 1, 0, 0x44, 0xAC, 0, 0, 0x88, 0x58, 0x01, 0, 2, 0, 16,
    0, b'd', b'a', b't', b'a', 8, 0, 0, 0, 0x00, 0x00, 0x00, 0x40, 0x00, 0xC0, 0xFF,
    0x7F,
  ])
  let dec = decode_audio_bytes(wav[:])
  assert_eq(dec.sample_rate, 44100U)
  assert_eq(dec.channels, 1U)
  assert_eq(dec.frames, 4U)
  assert_eq(dec.samples.length(), 4)
  assert_eq(dec.samples[0], 0.0F)
  assert_eq(dec.samples[1], 0.5F)
  assert_eq(dec.samples[2], -0.5F)

  let failed = try {
    ignore(decode_audio_bytes(b"not-valid-audio"[:]))
    false
  } catch {
    _ => true
  }
  assert_true(failed)

  // Crafted WAV with 0xFFFFFFFF chunk_size must not overflow or hang
  let bad_wav = Bytes::from_array([
    b'R', b'I', b'F', b'F', 20, 0, 0, 0, b'W', b'A', b'V', b'E', b'J', b'U', b'N',
    b'K', 0xFF, 0xFF, 0xFF, 0xFF, 0, 0, 0, 0,
  ])
  let failed2 = try {
    ignore(decode_audio_bytes(bad_wav[:]))
    false
  } catch {
    _ => true
  }
  assert_true(failed2)
}

///|
extern "C" fn test_pcm_bg_wait_idle_ffi() -> Unit = "win32_bg_dispose_wait_idle"

///|
test "Audioclient hardening: concurrent control-vs-close, OOB FFI guards, and GC drop" {
  let before = live_pcm_streams()
  let stream = PcmOutputStream::open_mock(
    sample_rate=48000U,
    channels=2U,
    ring_frames=16U,
  )
  stream.start()

  // OOB / short-buffer guards on C FFI
  let small_samples = FixedArray::make(4, (0.25 : Float)) // 2 stereo frames
  assert_eq(win32_pcm_push_f32_ffi(stream.handle, small_samples, -1, 1), -1)
  assert_eq(win32_pcm_push_f32_ffi(stream.handle, small_samples, 0, -2), -1)
  assert_eq(win32_pcm_push_f32_ffi(stream.handle, small_samples, 2, 4), -1)
  assert_eq(win32_pcm_push_f32_ffi(stream.handle, small_samples, 0, 100), -1)
  assert_eq(win32_pcm_push_f32_ffi(stream.handle, small_samples, 0, 2), 2)
  assert_eq(
    win32_pcm_push_f32_bytes_ffi(stream.handle, b"\x00\x00\x00\x00", 64),
    0,
  )
  let short_clk = FixedArray::make(16, b'\x00')
  assert_eq(
    win32_pcm_query_clock_ffi(stream.handle, short_clk),
    0x80070057U.reinterpret_as_int(),
  )
  let short_drain = FixedArray::make(4, b'\x00')
  assert_eq(win32_pcm_drain_mock_bytes_ffi(stream.handle, 8, short_drain), 0)

  let mic = PcmInputStream::open_mock(
    sample_rate=48000U,
    channels=2U,
    ring_frames=16U,
  )
  mic.start()
  assert_eq(
    win32_pcm_input_inject_mock_f32_ffi(mic.handle, small_samples, -1, 1),
    -1,
  )
  assert_eq(
    win32_pcm_input_inject_mock_f32_ffi(mic.handle, small_samples, 0, 100),
    -1,
  )
  assert_eq(
    win32_pcm_input_inject_mock_f32_ffi(mic.handle, small_samples, 0, 2),
    2,
  )
  let dst = FixedArray::make(4, (0.0 : Float))
  assert_eq(win32_pcm_input_pull_f32_ffi(mic.handle, dst, -1, 1), -1)
  assert_eq(win32_pcm_input_pull_f32_ffi(mic.handle, dst, 0, 100), -1)
  assert_eq(win32_pcm_input_pull_f32_ffi(mic.handle, dst, 0, 2), 2)
  mic.close()

  // Concurrent start/suspend/resume/push/drain racing against close() under GIL threads
  @Win32Runtime.with_threads(fn() raise {
    let workers : Array[@Win32Runtime.OwnedHandle] = []
    for tid in 0..<4 {
      workers.push(
        @Win32Runtime.spawn_thread(fn() {
          let buf = FixedArray::make(8, (0.5 : Float))
          for _ in 0..<50 {
            if tid == 0 {
              ignore(stream.push_f32_samples(buf)) catch {
                _ => ()
              }
            } else if tid == 1 {
              ignore(stream.drain_mock_f32_bytes(4))
            } else if tid == 2 {
              ignore(stream.clock()) catch {
                _ => ()
              }
              stream.clear_buffer()
            } else {
              stream.suspend() catch {
                _ => ()
              }
              stream.resume_stream() catch {
                _ => ()
              }
            }
          }
          1U
        }),
      )
    }
    @Win32Runtime.sleep_gil_released(1U)
    stream.close()
    for w in workers {
      assert_eq(@Win32Runtime.join_thread(w), 1U)
      assert_true(w.close() is Ok(_))
    }
  })

  // Dropped unclosed mock streams are reaped asynchronously without deadlock or leak
  let drop_streams = fn() raise {
    let o = PcmOutputStream::open_mock(
      sample_rate=48000U,
      channels=2U,
      ring_frames=8U,
    )
    o.start()
    let m = PcmInputStream::open_mock(
      sample_rate=48000U,
      channels=2U,
      ring_frames=8U,
    )
    m.start()
  }
  drop_streams()
  test_pcm_bg_wait_idle_ffi()
  assert_eq(live_pcm_streams(), before)
}
