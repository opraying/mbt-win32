///|
/// Non-interactive WASAPI + Common Item Dialog smoke (nothing audible, no UI):
/// - Mmdeviceapi: `CLSID_MMDeviceEnumerator` → `EnumAudioEndpoints(eRender,
///   ACTIVE)` → ID + friendly name (`IPropertyStore` / `PropVariantClear`),
///   `GetDefaultAudioEndpoint` (`None` on `E_NOTFOUND`)
/// - Audioclient (only when a default render device exists): `Activate`,
///   `GetMixFormat`, shared-mode `Initialize` (100 ms), `GetService
///   (IAudioRenderClient)`, silent `GetBuffer`/`ReleaseBuffer` periods, Start/Stop
/// - `CLSID_FileOpenDialog`: SetTitle / SetOptions / GetOptions /
///   SetFileTypes / SetFileTypeIndex / SetFileName roundtrip (never `Show`)
/// Asserts `live_com_ptrs() == 0` and `live_handles() == 0`.

///|
#cfg(platform="windows")
fn render_silence(
  device : @Mmdeviceapi.IMMDevice,
) -> String raise @Win32Runtime.Win32Failure {
  let client = @Audioclient.activate_audio_client(device)
  defer ignore(client.release())
  let fmt = client.mix_format()
  if fmt.channels == 0U || fmt.sample_rate == 0U || fmt.block_align == 0U {
    abort("GetMixFormat returned an empty format")
  }
  client.initialize_shared(fmt, 100L * @Audioclient.REFTIMES_PER_MILLISEC)
  let buffer = client.buffer_frames()
  if buffer == 0U {
    abort("GetBufferSize returned 0 frames")
  }
  let render = client.render_client()
  defer ignore(render.release())
  // Pre-fill the whole endpoint buffer with silence, then keep it topped up.
  render.write_silence(buffer)
  let mut written = buffer.to_uint64()
  client.start_stream()
  for _ in 0..<8 {
    @Synchapi.sleep_ms(20U)
    let padding = client.padding_frames()
    let avail = buffer - padding
    render.write_silence(avail)
    written = written + avail.to_uint64()
  }
  client.stop_stream()
  let kind = if fmt.is_float { "float" } else { "pcm" }
  "mix=\{fmt.channels}ch/\{fmt.sample_rate}Hz/\{fmt.bits_per_sample}bit/\{kind} buffer=\{buffer} frames_written=\{written}"
}

///|
#cfg(platform="windows")
fn run_audio() -> String raise @Win32Runtime.Win32Failure {
  let devices = @Mmdeviceapi.enumerate_render_devices()
  for d in devices {
    if d.id == "" {
      abort("render endpoint with empty id")
    }
    if d.state != @Mmdeviceapi.DEVICE_STATE_ACTIVE {
      abort("render endpoint \{d.id} not active: state=\{d.state}")
    }
  }
  match @Mmdeviceapi.default_render_device() {
    None => "devices=\{devices.length()} default=none"
    Some(dev) => {
      defer ignore(dev.release())
      let name = dev.friendly_name()
      let render = render_silence(dev)
      let pcm = @Audioclient.PcmOutputStream::open(
        sample_rate=48000U,
        channels=2U,
        buffer_ms=40U,
      )
      defer pcm.close()
      let zero_samples = FixedArray::make(2048, (0.0 : Float))
      let pushed = pcm.push_f32_samples(zero_samples)
      if pushed != 1024 {
        abort("PcmOutputStream pushed \{pushed} frames, expected 1024")
      }
      pcm.start()
      @Synchapi.sleep_ms(40U)
      let clk = pcm.clock()
      pcm.suspend()
      pcm.resume_stream()
      @Synchapi.sleep_ms(20U)
      let t = pcm.current_time()
      pcm.close()
      if @Audioclient.live_pcm_streams() != 0L {
        abort("live_pcm_streams leak detected")
      }
      "devices=\{devices.length()} default=\"\{name}\" \{render} pcm_frames=\{clk.frames_played} pcm_t=\{t}"
    }
  }
}

///|
#cfg(platform="windows")
fn run_dialog() -> String raise @Win32Runtime.Win32Failure {
  let dlg = @Shobjidl_core.file_open_dialog_new()
  defer ignore(dlg.release())
  dlg.put_title("mbt-win32 audio_smoke (never shown)")
  let base = dlg.options()
  let want = base |
    @Shobjidl_core.FOS_FORCEFILESYSTEM |
    @Shobjidl_core.FOS_FILEMUSTEXIST |
    @Shobjidl_core.FOS_NOCHANGEDIR
  dlg.put_options(want)
  let got = dlg.options()
  if (got & want) != want {
    abort("GetOptions mismatch: got=\{got} want=\{want}")
  }
  dlg.put_file_types([("Wave audio", "*.wav"), ("All files", "*.*")])
  dlg.put_file_type_index(2U)
  let index = dlg.file_type_index()
  if index != 2U {
    abort("GetFileTypeIndex mismatch: \{index}")
  }
  dlg.put_file_name("smoke.wav")
  let name = dlg.file_name()
  if name != "smoke.wav" {
    abort("GetFileName mismatch: \{name}")
  }
  "dialog_options=0x\{got.to_string(radix=16)} type_index=\{index} file_name=\{name}"
}

///|
#cfg(platform="windows")
fn run_in_sta() -> String raise @Win32Runtime.Win32Failure {
  @Combaseapi.co_init_sta()
  defer @Combaseapi.co_uninit()
  let audio = run_audio()
  let dialog = run_dialog()
  "\{audio} \{dialog}"
}

///|
#cfg(platform="windows")
fn run_smoke() -> Unit {
  try {
    let summary = run_in_sta()
    let live_com = @Win32Runtime.live_com_ptrs()
    let live_handles = @Win32Runtime.live_handles()
    if live_com != 0L {
      abort("ComPtr leak detected: live_com_ptrs=\{live_com}")
    }
    if live_handles != 0L {
      abort("handle leak detected: live_handles=\{live_handles}")
    }
    println(
      "audio_smoke ok: \{summary} live_com=\{live_com} live_handles=\{live_handles}",
    )
  } catch {
    e => abort("audio_smoke failed: \{e}")
  }
}

///|
#cfg(not(platform="windows"))
fn run_smoke() -> Unit {
  let _ = @Combaseapi.CLSCTX_ALL
  let _ = @Mmdeviceapi.clsid_mm_device_enumerator()
  let _ = @Mmdeviceapi.DEVICE_STATE_ACTIVE
  let _ = @Audioclient.REFTIMES_PER_MILLISEC
  let _ = @Shobjidl_core.clsid_file_open_dialog()
  let _ = @Shobjidl_core.FOS_FORCEFILESYSTEM
  let _ = @Synchapi.WIN32_PACKAGE
  let live = @Win32Runtime.live_com_ptrs()
  println(
    "audio_smoke: run on Windows (MSVC + vcvars64) for WASAPI endpoints, silent render and IFileOpenDialog (live_com=\{live})",
  )
}

///|
fn main {
  run_smoke()
}
