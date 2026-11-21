///|
/// Async-I/O smoke (Ioapiset / Fileapi / Namedpipeapi Typed layer):
/// - IOCP FIFO: post 3 packets, dequeue them in order; empty port times out (None)
/// - Overlapped WriteFile on a file associated with the port → one completion
/// - File roundtrip in %TEMP% (write / exists / read / delete)
/// - Anonymous pipe write → close writer → read to EOF
/// - Asserts 0 leaked OwnedHandles.

///|
#cfg(platform="windows")
fn check(cond : Bool, what : String) -> Unit {
  if !cond {
    abort("iocp_smoke failed: \{what}")
  }
}

///|
#cfg(platform="windows")
fn run_smoke() -> Unit {
  try {
    // 1. IOCP FIFO
    let port = @Ioapiset.IoCompletionPort::new(1U)
    let posted = [
      @Ioapiset.CompletionPacket::new(11U, 1UL, 0UL),
      @Ioapiset.CompletionPacket::new(222U, 2UL, 0xABCDUL),
      @Ioapiset.CompletionPacket::new(3333U, 3UL, 0UL),
    ]
    for p in posted {
      port.post(p.bytes, p.key, p.overlapped)
    }
    for p in posted {
      match port.get(1000U) {
        Some(got) => check(got == p, "fifo: got \{got}, expected \{p}")
        None => check(false, "fifo: timeout waiting for \{p}")
      }
    }
    check(port.get(50U) is None, "empty port should time out")

    // 2. Temp file roundtrip
    let tmp = @Fileapi.temp_path_string()
    check(tmp != "", "temp_path_string empty")
    let path = tmp + "mbt_iocp_smoke.bin"
    let payload = b"iocp-file-roundtrip\x00\x01\x02\xff"
    @Fileapi.write_file_bytes(path, payload)
    check(@Fileapi.file_exists(path), "file_exists after write")
    let back = @Fileapi.read_file_bytes(path)
    check(back == payload, "file roundtrip mismatch (\{back.length()} bytes)")
    match @Fileapi.delete_file(path) {
      Ok(_) => ()
      Err(e) => check(false, "delete_file error \{e}")
    }
    check(!@Fileapi.file_exists(path), "file_exists after delete")

    // 3. Overlapped WriteFile completion via the port
    let ov_path = tmp + "mbt_iocp_overlapped.bin"
    let fh = @Fileapi.open_overlapped(ov_path, true)
    port.associate(fh.raw(), 7UL)
    let ov_data = b"overlapped-mbt"
    let ov = @Fileapi.new_overlapped(0UL)
    let sync = @Fileapi.write_handle_overlapped(fh.raw(), ov_data, ov)
    let ov_pkt = port.get(5000U)
    @Win32Runtime.keep_alive(ov_data)
    @Win32Runtime.keep_alive(ov)
    match ov_pkt {
      Some(got) => {
        check(got.key == 7UL, "overlapped key \{got.key}")
        check(
          got.bytes == ov_data.length().reinterpret_as_uint(),
          "overlapped bytes \{got.bytes}",
        )
        check(
          got.overlapped == @Win32Runtime.bytes_ptr(ov),
          "overlapped ptr mismatch",
        )
      }
      None => check(false, "overlapped write: no completion")
    }
    match fh.close() {
      Ok(_) => ()
      Err(e) => check(false, "close overlapped file \{e}")
    }
    check(
      @Fileapi.read_file_bytes(ov_path) == ov_data,
      "overlapped file content mismatch",
    )
    match @Fileapi.delete_file(ov_path) {
      Ok(_) => ()
      Err(e) => check(false, "delete overlapped file \{e}")
    }
    port.close()

    // 4. Anonymous pipe
    let (rd, wr) = @Namedpipeapi.create_anonymous_pipe()
    let msg = b"pipe-mbt"
    let n = @Namedpipeapi.pipe_write(wr, msg)
    check(n == msg.length(), "pipe_write wrote \{n}")
    match wr.close() {
      Ok(_) => ()
      Err(e) => check(false, "close pipe writer \{e}")
    }
    let got = @Namedpipeapi.pipe_read_to_end(rd)
    check(got == msg, "pipe roundtrip mismatch (\{got.length()} bytes)")
    match rd.close() {
      Ok(_) => ()
      Err(e) => check(false, "close pipe reader \{e}")
    }
    let leaks = @Win32Runtime.live_handles()
    check(leaks == 0L, "live_handles=\{leaks}")
    let echo = @Win32Runtime.from_cstr_slice(got, got.length())
    println(
      "iocp_smoke ok: fifo=1,2,3 timeout=none overlapped=\{if sync { "sync" } else { "pending" }}+completed file=roundtrip pipe=\{echo} live_handles=\{leaks}",
    )
  } catch {
    e => abort("iocp_smoke failed: \{e}")
  }
}

///|
#cfg(not(platform="windows"))
fn run_smoke() -> Unit {
  let _ = @Win32Runtime.null_ptr()
  let _ = @Ioapiset.WIN32_PACKAGE
  let _ = @Fileapi.WIN32_PACKAGE
  let _ = @Namedpipeapi.WIN32_PACKAGE
  println(
    "iocp_smoke: run on Windows (MSVC + vcvars64) for IOCP / file / pipe I/O",
  )
}

///|
fn main {
  run_smoke()
}
