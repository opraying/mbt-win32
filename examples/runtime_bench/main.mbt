///|
/// Runtime overhead micro-benchmarks (BUILD.md "Runtime overhead"):
/// median ns per operation over 5 rounds, printed as `name=ns` pairs.
///
/// On Windows 11 x64 + MSVC:
/// - Win32 call latency: a static extern (`GetTickCount64`), a typed
///   wrapper with an error check (`CloseHandle` on a fresh event pair is
///   too heavy, so `SetEvent` on a set event), and a `[nogil]` trampoline
///   (`WaitForSingleObject(signaled, 0)`) without and with the GIL held
///   (`with_threads`)
/// - `ComPtr` AddRef/Release churn (`clone` + `release`)
/// - `HString` creation (`from_string` + `delete`) and `to_string`
/// - WinRT activation: `RoActivateInstance` (+ default-interface QI) and a
///   statics accessor (`RoGetActivationFactory`)
/// - async completion latency of an already-complete operation
///   (`FlushAsync` on an in-memory stream): `wait_async` vs blocking `wait`
///
/// On other hosts it only prints a note.

///|
fn median(xs : Array[Int64]) -> Int64 {
  let ys = xs.copy()
  ys.sort()
  ys[ys.length() / 2]
}

///|
/// Median ns/op of `f` (which runs `n` operations) over 5 rounds after one warm-up.
fn measure(
  n : Int32,
  f : (Int32) -> Unit raise @Win32Runtime.Win32Failure,
) -> Int64 raise @Win32Runtime.Win32Failure {
  f(n / 10 + 1)
  let rounds : Array[Int64] = []
  for _ in 0..<5 {
    let t0 = @Win32Runtime.monotonic_now_ns()
    f(n)
    let t1 = @Win32Runtime.monotonic_now_ns()
    rounds.push((t1 - t0) / n.to_int64())
  }
  median(rounds)
}

///|
let sink : Ref[UInt64] = { val: 0UL, }

///|
#cfg(platform="windows")
fn sync_benches() -> Array[(String, Int64)] raise @Win32Runtime.Win32Failure {
  let out : Array[(String, Int64)] = []
  out.push(
    (
      "win32_static_GetTickCount64",
      measure(2_000_000, n => {
        for _ in 0..<n {
          sink.val += @Sysinfoapi.get_tick_count64()
        }
      }),
    ),
  )
  out.push(
    (
      "win32_static_GetCurrentProcessId",
      measure(2_000_000, n => {
        for _ in 0..<n {
          sink.val += @Processthreadsapi.get_current_process_id().to_uint64()
        }
      }),
    ),
  )
  let ev = @Synchapi.create_event(true, true)
  out.push(
    (
      "win32_typed_SetEvent",
      measure(500_000, n => {
        for _ in 0..<n {
          @Synchapi.set_event(ev)
        }
      }),
    ),
  )
  out.push(
    (
      "win32_nogil_WaitForSingleObject",
      measure(500_000, n => {
        for _ in 0..<n {
          sink.val += @Synchapi.wait_for_single_object(ev.raw(), 0U).to_uint64()
        }
      }),
    ),
  )
  out.push(
    (
      "win32_nogil_WaitForSingleObject_gil_held",
      @Win32Runtime.with_threads(() => {
        measure(500_000, n => {
          for _ in 0..<n {
            sink.val += @Synchapi.wait_for_single_object(ev.raw(), 0U).to_uint64()
          }
        })
      }),
    ),
  )
  @Handleapi.close_handle(ev)
  // COM / WinRT.
  let stream = @Windows_Storage_Streams.in_memory_random_access_stream_new()
  let com = stream.as_com()
  out.push(
    (
      "com_addref_release",
      measure(1_000_000, n => {
        for _ in 0..<n {
          ignore(com.clone().release())
        }
      }),
    ),
  )
  let class = @Windows_Storage_Streams.IN_MEMORY_RANDOM_ACCESS_STREAM_CLASS
  out.push(
    (
      "hstring_create_delete_51ch",
      measure(1_000_000, n => {
        for _ in 0..<n {
          @Win32Runtime.HString::from_string(class).delete()
        }
      }),
    ),
  )
  let h = @Win32Runtime.HString::from_string(class)
  out.push(
    (
      "hstring_to_string_51ch",
      measure(1_000_000, n => {
        for _ in 0..<n {
          sink.val += h.to_string().length().to_uint64()
        }
      }),
    ),
  )
  h.delete()
  out.push(
    (
      "winrt_ro_activate_instance",
      measure(50_000, n => {
        for _ in 0..<n {
          ignore(@Roapi.ro_activate_instance(class).release())
        }
      }),
    ),
  )
  out.push(
    (
      "winrt_activate_default_iface",
      measure(50_000, n => {
        for _ in 0..<n {
          @Windows_Storage_Streams.in_memory_random_access_stream_new().release()
        }
      }),
    ),
  )
  out.push(
    (
      "winrt_statics_accessor",
      measure(50_000, n => {
        for _ in 0..<n {
          @Windows_Storage_Streams.random_access_stream_statics().release()
        }
      }),
    ),
  )
  out.push(
    (
      "winrt_method_call_size",
      measure(1_000_000, n => {
        for _ in 0..<n {
          sink.val += stream.size()
        }
      }),
    ),
  )
  out.push(
    (
      "winrt_iid",
      measure(1_000_000, n => {
        for _ in 0..<n {
          sink.val += @Windows_Storage_Streams.IRandomAccessStream::iid().data1.to_uint64()
        }
      }),
    ),
  )
  out.push(
    (
      "winrt_query_interface",
      measure(500_000, n => {
        for _ in 0..<n {
          ignore(
            com
            .query_interface(
              @Windows_Storage_Streams.IRandomAccessStream::iid(),
            )
            .release(),
          )
        }
      }),
    ),
  )
  let generic = @Win32Runtime.Guid::parse(
    "9fc2b0bb-e446-44e2-aa61-9cab8f636af2",
  ).unwrap()
  out.push(
    (
      "winrt_parameterized_iid",
      measure(200_000, n => {
        for _ in 0..<n {
          sink.val += @Win32Runtime.winrt_parameterized_iid(generic, [
            "u8", "u8",
          ]).data1.to_uint64()
        }
      }),
    ),
  )
  let os = stream.get_output_stream_at(0UL)
  out.push(
    (
      "winrt_async_op_create_release",
      measure(100_000, n => {
        for _ in 0..<n {
          os.flush_op().release()
        }
      }),
    ),
  )
  os.release()
  out.push(
    (
      "availability_contract_guard",
      measure(1_000_000, n => {
        for _ in 0..<n {
          @Win32Runtime.require_api_contract(
            "Windows.Foundation.UniversalApiContract",
            10,
            19041,
            api="Bench.IFoo",
          )
        }
      }),
    ),
  )
  stream.release()
  out
}

///|
#cfg(platform="windows")
async fn async_benches() -> Array[(String, Int64)] {
  let out : Array[(String, Int64)] = []
  let stream = @Windows_Storage_Streams.in_memory_random_access_stream_new()
  defer stream.release()
  let os = stream.get_output_stream_at(0UL)
  defer os.release()
  let n = 2000
  let await_rounds : Array[Int64] = []
  let wait_rounds : Array[Int64] = []
  for r in 0..<6 {
    let t0 = @Win32Runtime.monotonic_now_ns()
    for _ in 0..<n {
      let op = os.flush_op()
      defer op.release()
      ignore(@Win32Runtime.wait_async(op))
    }
    let t1 = @Win32Runtime.monotonic_now_ns()
    for _ in 0..<n {
      let op = os.flush_op()
      defer op.release()
      ignore(op.wait(timeout_ms=10000))
    }
    let t2 = @Win32Runtime.monotonic_now_ns()
    if r > 0 {
      await_rounds.push((t1 - t0) / n.to_int64())
      wait_rounds.push((t2 - t1) / n.to_int64())
    }
  }
  out.push(("async_flush_wait_async", median(await_rounds)))
  out.push(("async_flush_blocking_wait", median(wait_rounds)))
  out
}

///|
#cfg(platform="windows")
async fn run() -> Unit {
  @Roapi.ro_init_mta() catch {
    e => abort("ro_init_mta failed: \{e}")
  }
  let rows = sync_benches() catch { e => abort("bench failed: \{e}") }
  let arows = async_benches() catch { e => abort("async bench failed: \{e}") }
  @Roapi.ro_uninit()
  if @Win32Runtime.live_com_ptrs() != 0L || @Win32Runtime.live_hstrings() != 0 {
    abort(
      "leak live_com=\{@Win32Runtime.live_com_ptrs()} live_hstr=\{@Win32Runtime.live_hstrings()}",
    )
  }
  let parts = rows.map(r => "\{r.0}=\{r.1}") + arows.map(r => "\{r.0}=\{r.1}")
  println("runtime_bench ok (ns/op, median of 5): " + parts.join(" "))
}

///|
#cfg(not(platform="windows"))
async fn run() -> Unit {
  @Win32Runtime.sleep_ms(1)
  ignore(sink.val)
  ignore(measure)
  println("runtime_bench: run on Windows (MSVC + vcvars64)")
}

///|
async fn main {
  run()
}
