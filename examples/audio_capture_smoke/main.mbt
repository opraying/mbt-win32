///|
/// Non-interactive WASAPI capture / event-driven render smoke (nothing
/// audible, no system volume changes):
/// 1. Event-driven render on the default render endpoint
///    (`AUDCLNT_STREAMFLAGS_EVENTCALLBACK` + `SetEventHandle` on a
///    `@Synchapi.Event`; GIL-released waits) filling silence for ~200 ms.
/// 2. Loopback capture of the default render endpoint
///    (`AUDCLNT_STREAMFLAGS_LOOPBACK`): GetNextPacketSize / GetBuffer /
///    ReleaseBuffer for ~300 ms while a silent render stream keeps the
///    endpoint active; counts frames and `AUDCLNT_BUFFERFLAGS_SILENT` packets.
/// 3. Capture endpoint enumeration (eCapture; 0 devices is fine).
/// 4. Read-only `ISimpleAudioVolume` / `IAudioEndpointVolume` queries.
/// Every step without a device is reported as skipped. Asserts
/// `live_com_ptrs() == 0` and `live_handles() == 0`.

///|
#cfg(platform="windows")
fn fmt_level(x : Float) -> String {
  let pct = (x * 100.0).to_int()
  "\{pct}%"
}

///|
#cfg(platform="windows")
fn render_event_driven(
  device : @Mmdeviceapi.IMMDevice,
) -> String raise @Win32Runtime.Win32Failure {
  let s = @Audioclient.RenderSession::open(device)
  defer s.close()
  if s.buffer_frames == 0U || s.format.block_align == 0U {
    abort("RenderSession: empty buffer/format")
  }
  // 4a. Session volume (read-only) on the initialized render client.
  let vol = s.client.simple_volume()
  let level = vol.master_volume()
  let muted = vol.is_muted()
  ignore(vol.release())
  if level < 0.0 || level > 1.0 {
    abort("ISimpleAudioVolume level out of range: \{level}")
  }
  let periods = s.render_silence_for(200U)
  if periods <= 0 || s.frames_written == 0UL {
    abort("event-driven render made no progress")
  }
  "render: event_periods=\{periods} buffer=\{s.buffer_frames} frames_written=\{s.frames_written} session_volume=\{fmt_level(level)} session_muted=\{muted}"
}

///|
#cfg(platform="windows")
fn loopback_capture(
  device : @Mmdeviceapi.IMMDevice,
) -> String raise @Win32Runtime.Win32Failure {
  let cap = @Audioclient.CaptureSession::open(device, loopback=true)
  defer cap.close()
  // Keep the endpoint streaming (silence) so loopback produces packets.
  let render = @Audioclient.RenderSession::open(device)
  defer render.close()
  render.start()
  cap.start()
  let mut waited = 0
  let mut elapsed = 0
  // Packets not flagged SILENT whose samples are nevertheless all zero
  // (the engine mixes our SILENT render periods into real zero samples).
  let zero_packets = Ref(0)
  let block_align = cap.format.block_align.reinterpret_as_int()
  let inspect = fn(p : @Audioclient.CapturePacket) {
    if !p.is_silent() && p.data != 0UL && p.frames > 0U {
      let bytes = @Win32Runtime.ptr_read_bytes(
        p.data,
        p.frames.reinterpret_as_int() * block_align,
      )
      if bytes.iter().all(fn(b) { b == b'\x00' }) {
        zero_packets.val += 1
      }
    }
  }
  while elapsed < 300 {
    match render.service(50U) {
      Some(_) => ()
      None => waited += 1
    }
    ignore(cap.poll(on_packet=inspect))
    elapsed += 10
  }
  cap.stop()
  ignore(cap.poll(on_packet=inspect))
  render.stop()
  let st = cap.stats
  if st.silent_frames > st.frames {
    abort("silent_frames > frames")
  }
  let fmt = cap.format
  "loopback: mix=\{fmt.channels}ch/\{fmt.sample_rate}Hz buffer=\{cap.buffer_frames} packets=\{st.packets} frames=\{st.frames} silent_packets=\{st.silent_packets} silent_frames=\{st.silent_frames} zero_packets=\{zero_packets.val} discontinuities=\{st.discontinuities} render_timeouts=\{waited}"
}

///|
#cfg(platform="windows")
fn endpoint_volume(
  device : @Mmdeviceapi.IMMDevice,
) -> String raise @Win32Runtime.Win32Failure {
  let info = @Endpointvolume.endpoint_volume_info(device)
  if info.scalar < 0.0 || info.scalar > 1.0 {
    abort("endpoint volume out of range: \{info.scalar}")
  }
  let v = @Endpointvolume.activate_endpoint_volume(device)
  let (min_db, max_db, _) = v.range_db()
  ignore(v.release())
  if min_db > max_db {
    abort("volume range inverted: \{min_db} > \{max_db}")
  }
  "endpoint_volume=\{fmt_level(info.scalar)} muted=\{info.muted} channels=\{info.channels}"
}

///|
#cfg(platform="windows")
fn run_audio() -> String raise @Win32Runtime.Win32Failure {
  let parts : Array[String] = []
  // 3. Capture endpoints (may legitimately be empty).
  let captures = @Mmdeviceapi.enumerate_capture_devices()
  for d in captures {
    if d.id == "" {
      abort("capture endpoint with empty id")
    }
  }
  let names = captures.map(fn(d) { d.friendly_name })
  parts.push("capture_devices=\{captures.length()} [\{names.join(", ")}]")
  match @Mmdeviceapi.default_capture_device() {
    None => parts.push("default_capture=none")
    Some(dev) => {
      defer ignore(dev.release())
      parts.push("default_capture=\"\{dev.friendly_name()}\"")
      parts.push("capture_" + endpoint_volume(dev))
    }
  }
  match @Mmdeviceapi.default_render_device() {
    None =>
      parts.push(
        "skipped: no default render device (event render, loopback capture, render volume)",
      )
    Some(dev) => {
      defer ignore(dev.release())
      parts.push("default_render=\"\{dev.friendly_name()}\"")
      parts.push(endpoint_volume(dev))
      parts.push(render_event_driven(dev))
      parts.push(loopback_capture(dev))
    }
  }
  parts.join(" ")
}

///|
#cfg(platform="windows")
fn run_in_mta() -> String raise @Win32Runtime.Win32Failure {
  @Combaseapi.co_init_mta()
  defer @Combaseapi.co_uninit()
  run_audio()
}

///|
#cfg(platform="windows")
fn run_smoke() -> Unit {
  try {
    let summary = run_in_mta()
    let live_com = @Win32Runtime.live_com_ptrs()
    let live_handles = @Win32Runtime.live_handles()
    if live_com != 0L {
      abort("ComPtr leak detected: live_com_ptrs=\{live_com}")
    }
    if live_handles != 0L {
      abort("handle leak detected: live_handles=\{live_handles}")
    }
    println(
      "audio_capture_smoke ok: \{summary} live_com=\{live_com} live_handles=\{live_handles}",
    )
  } catch {
    e => abort("audio_capture_smoke failed: \{e}")
  }
}

///|
#cfg(not(platform="windows"))
fn run_smoke() -> Unit {
  let _ = @Combaseapi.CLSCTX_ALL
  let _ = @Mmdeviceapi.ECapture
  let _ = @Audioclient.AUDCLNT_STREAMFLAGS_LOOPBACK
  let _ = @Audioclient.AUDCLNT_STREAMFLAGS_EVENTCALLBACK
  let _ = @Endpointvolume.iid_i_audio_endpoint_volume()
  let live = @Win32Runtime.live_com_ptrs()
  println(
    "audio_capture_smoke: run on Windows (MSVC + vcvars64) for WASAPI loopback capture, event-driven render and volume queries (live_com=\{live})",
  )
}

///|
fn main {
  run_smoke()
}
