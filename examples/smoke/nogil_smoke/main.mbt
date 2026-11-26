///|
/// GIL-releasing generated Sys calls (\`[nogil]\` in translation-config.toml).
///
/// After \`spawn_thread\` the main thread holds the MoonBit GIL; a worker only
/// runs MoonBit while the main thread is parked in a GIL-releasing call. This
/// smoke blocks the main thread in the *generated* externs (no Typed helper):
/// - \`@Synchapi.wait_for_single_object\` until a worker that first does some
///   work (and sleeps in the generated \`@Synchapi.sleep\`) signals an event;
/// - \`@Winsock2.recv\` on a loopback socket until the worker \`send\`s.
///
/// Before \`[nogil]\` both would deadlock (bounded here by timeouts so a
/// regression fails instead of hanging). Also checks the trampolines preserve
/// \`GetLastError\` across the GIL restore, and 0 leaked handles/threads.

///|
#cfg(platform="windows")
fn run_smoke() -> Unit {
  try {
    // 1. Event wait: worker computes, sleeps (generated, nogil), signals.
    let ev = @Synchapi.Event::new(true, false)
    let work : Ref[UInt64] = { val: 0UL, }
    let t1 = @Win32Runtime.spawn_thread(fn() {
      let mut acc = 0UL
      for i = 1; i <= 100000; i = i + 1 {
        acc = acc + i.to_uint64()
      }
      @Synchapi.sleep(30U)
      work.val = acc
      if @Synchapi.set_event_sys(ev.handle().raw()) == 0 {
        return 1U
      }
      0U
    })
    let w = @Synchapi.wait_for_single_object(ev.handle().raw(), 10000U)
    if w != 0U {
      abort("wait_for_single_object returned \{w} (258 = deadlock/timeout)")
    }
    let c1 = @Win32Runtime.join_thread(t1)
    ignore(t1.close())
    if c1 != 0U || work.val != 5000050000UL {
      abort("worker 1: code=\{c1} work=\{work.val}")
    }

    // 2. GetLastError survives the GIL restore (threads exist, so the
    //    trampoline really unlocks/relocks).
    let bad = @Synchapi.wait_for_single_object(0x1234UL, 0U)
    let lasterr = @Win32Runtime.get_last_error()
    if bad != 0xFFFFFFFFU || lasterr != 6U {
      abort("WAIT_FAILED/last error: r=\{bad} err=\{lasterr} (want 6)")
    }

    // 3. Loopback recv: main blocks in generated recv, worker sends.
    @Winsock2.wsa_init()
    let srv = @Winsock2.tcp_socket()
    @Winsock2.bind_loopback(srv, (0).to_uint16())
    @Winsock2.listen_socket(srv, 4)
    let port = @Winsock2.local_port(srv)
    let cli = @Winsock2.tcp_socket()
    @Winsock2.connect_loopback(cli, port)
    let conn = @Winsock2.accept_socket(srv)
    // SO_RCVTIMEO = 10 s so a regression times out instead of hanging.
    let tmo : FixedArray[Byte] = FixedArray::make(4, b'\x00')
    @Win32Runtime.write_u32_le(tmo, 0, 10000U)
    let so = @Winsock2.setsockopt(
      conn,
      0xffff,
      0x1006,
      @Win32Runtime.fixed_bytes_ptr(tmo),
      4,
    )
    ignore(tmo[0])
    if so != 0 {
      abort("setsockopt(SO_RCVTIMEO) failed")
    }
    let payload = b"nogil-recv-ok"
    let t2 = @Win32Runtime.spawn_thread(fn() {
      @Synchapi.sleep(50U) // main is already parked in recv
      let n = @Winsock2.send(
        cli,
        @Win32Runtime.bytes_ptr(payload),
        payload.length(),
        0,
      )
      @Win32Runtime.keep_alive(payload)
      if n == payload.length() {
        0U
      } else {
        2U
      }
    })
    let buf : FixedArray[Byte] = FixedArray::make(64, b'\x00')
    let n = @Winsock2.recv(conn, @Win32Runtime.fixed_bytes_ptr(buf), 64, 0)
    let recv_err = @Winsock2.wsa_get_last_error()
    let c2 = @Win32Runtime.join_thread(t2)
    ignore(t2.close())
    if n != payload.length() {
      abort(
        "recv returned \{n} (wsa error \{recv_err}; 10060 = deadlock/timeout)",
      )
    }
    let got = Bytes::makei(n, fn(i) { buf[i] })
    if got != payload || c2 != 0U {
      abort("recv payload mismatch or worker 2 code=\{c2}")
    }
    let echo = @Win32Runtime.from_cstr_slice(got, got.length())
    @Winsock2.close_socket(conn)
    @Winsock2.close_socket(cli)
    @Winsock2.close_socket(srv)
    @Winsock2.wsa_deinit()
    ev.close()

    // 4. Leaks.
    let threads = @Win32Runtime.live_threads()
    let handles = @Win32Runtime.live_handles()
    if threads != 0 || handles != 0L {
      abort("leaks: threads=\{threads} handles=\{handles}")
    }
    println(
      "nogil_smoke ok: wait=signaled work=\{work.val} lasterr=\{lasterr} recv=\{echo} threads=\{threads} handles=\{handles}",
    )
  } catch {
    e => abort("nogil_smoke failed: \{e}")
  }
}

///|
#cfg(not(platform="windows"))
fn run_smoke() -> Unit {
  let _ = @Win32Runtime.null_ptr()
  let _ = @Synchapi.WIN32_PACKAGE
  let _ = @Synchapi.INFINITE_WAIT
  let _ = @Winsock2.WIN32_PACKAGE
  let _ = @Winsock2.AF_INET
  println(
    "nogil_smoke: run on Windows (MSVC + vcvars64) for GIL-releasing generated waits/recv",
  )
}

///|
fn main {
  run_smoke()
}
