///|
/// `@Win32Async` smoke test: WinRT async operations awaited from
/// `moonbitlang/core/async` tasks (`async fn main`).
///
/// On Windows 11 x64 + MSVC:
/// - StorageFolder.GetFolderFromPathAsync(%TEMP%), CreateFolderAsync,
///   CreateFileAsync, FileIO.WriteTextAsync / ReadTextAsync (UTF-8, typed
///   `UnicodeEncoding` from Windows.Storage.Streams) awaited with `wait_async`
/// - ReadTextAsync and GetFilesAsync (`IVectorView<StorageFile>`) awaited
///   concurrently in one task group while a third task keeps ticking
/// - GetFileAsync on a missing name raises through `wait_async`
/// - IOutputStream.WriteAsync and RandomAccessStream.CopyAsync (WithProgress)
///   via `wait_async_with_progress`; real OS progress events from
///   HttpStreamContent.BufferAllAsync (Windows.Web.Http) over 64 MiB (at least
///   one, non-decreasing, first > 0)
/// - `@async.with_timeout_opt(1, ...)` on a 64 MiB CopyAsync: cancellation
///   reaches `IAsyncInfo::Cancel` (status Canceled, or Completed if it won
///   the race)
/// - DispatcherQueueController.CreateOnDedicatedThread + ShutdownQueueAsync
/// - live COM / HSTRING / async handler / waker / GIL source counters all 0
///
/// On other hosts: the same awaits on the runtime's fake async objects are
/// covered by `moon test Win32Async`; this checks the counters only.

///|
fn check_no_leaks(stage : String) -> Unit {
  let com = @Win32Runtime.live_com_ptrs()
  let hstr = @Win32Runtime.live_hstrings()
  let handlers = @Win32Runtime.live_winrt_async_handlers()
  let wakers = @Win32Runtime.live_winrt_async_wakers()
  let gil = @Win32Runtime.gil_sources()
  if com != 0L || hstr != 0 || handlers != 0L || wakers != 0L || gil != 0L {
    abort(
      "\{stage}: leak live_com=\{com} live_hstr=\{hstr} handlers=\{handlers} wakers=\{wakers} gil_sources=\{gil}",
    )
  }
}

///|
#cfg(platform="windows")
fn strip_trailing_backslash(path : String) -> String {
  if path.has_suffix("\\") {
    path[:path.length() - 1].to_owned()
  } else {
    path
  }
}

///|
#cfg(platform="windows")
fn item_name(
  com : @Win32Runtime.ComPtr,
) -> String raise @Win32Runtime.Win32Failure {
  let item = @Windows_Storage.IStorageItem::query(com)
  defer item.release()
  item.name()
}

///|
/// Storage: folder / file creation, text round-trip, concurrent awaits,
/// error path. Returns a summary.
#cfg(platform="windows")
async fn storage_check() -> String {
  let tmp = strip_trailing_backslash(@Fileapi.temp_path_string())
  let fs = @Windows_Storage.storage_folder_statics()
  defer fs.release()
  let op = fs.get_folder_from_path_op(tmp)
  defer op.release()
  let root = @Win32Runtime.wait_async(op)
  defer root.release()
  let op = root.create_folder_op("mbt_await_smoke", options=OpenIfExists)
  defer op.release()
  let dir = @Win32Runtime.wait_async(op)
  defer dir.release()
  let op = dir.create_file_op("hello.txt", options=ReplaceExisting)
  defer op.release()
  let file = @Win32Runtime.wait_async(op)
  defer file.release()
  let fio = @Windows_Storage.file_io_statics()
  defer fio.release()
  let text = "wait_async ✓ \{tmp}"
  let op = fio.write_text_op(file, text, encoding=Utf8)
  defer op.release()
  @Win32Runtime.wait_async(op)
  // Two WinRT awaits in flight at once plus a ticking task.
  let read_back : Ref[String] = { val: "", }
  let names : Array[String] = []
  let ticks : Ref[Int32] = { val: 0, }
  let done : Ref[Bool] = { val: false, }
  @async.with_task_group(g => {
    g.spawn_bg(() => {
      while !done.val {
        ticks.val += 1
        @async.sleep(1)
      }
    })
    let a = g.spawn(() => {
      let op = fio.read_text_op(file, encoding=Utf8)
      defer op.release()
      read_back.val = @Win32Runtime.wait_async(op)
    })
    let b = g.spawn(() => {
      let op = dir.get_files_op()
      defer op.release()
      let files = @Win32Runtime.wait_async(op)
      defer files.release()
      for f in files.to_array() {
        defer f.release()
        names.push(item_name(f.as_com()))
      }
    })
    a.wait()
    b.wait()
    done.val = true
  })
  if read_back.val != text {
    abort("ReadTextAsync mismatch: \{read_back.val}")
  }
  if !names.contains("hello.txt") {
    abort("GetFilesAsync missing hello.txt: \{names.join(", ")}")
  }
  // Error path: a missing file raises through wait_async.
  let op = dir.get_file_op("does-not-exist.txt")
  defer op.release()
  let missing = try {
    let f = @Win32Runtime.wait_async(op)
    f.release()
    "found"
  } catch {
    @Win32Runtime.HResultError(hr) => "hr=\{hr}"
    e => "\{e}"
  }
  if missing == "found" {
    abort("GetFileAsync on a missing name succeeded")
  }
  // A file stream WriteAsync (WithProgress) of 16 MiB.
  let op = file.open_op(ReadWrite)
  defer op.release()
  let stream = @Win32Runtime.wait_async(op)
  defer stream.release()
  let out = stream.get_output_stream_at(0UL)
  defer out.release()
  let big = bytes_buffer(16 << 20)
  defer big.release()
  let wop = out.write_op(big)
  defer wop.release()
  let freports : Ref[Int32] = { val: 0, }
  let fwritten = @Win32Runtime.wait_async_with_progress(wop, _ => {
    freports.val += 1
  })
  if fwritten != 16U << 20 {
    abort("file WriteAsync wrote \{fwritten}")
  }
  // Clean up.
  let item = @Windows_Storage.IStorageItem::query(dir.as_com())
  defer item.release()
  let op = item.delete_op(option=PermanentDelete)
  defer op.release()
  @Win32Runtime.wait_async(op)
  "files=\{names.length()} ticks=\{ticks.val} missing(\{missing}) file_write=\{fwritten}(\{freports.val} reports)"
}

///|
#cfg(platform="windows")
fn bytes_buffer(
  n : Int32,
) -> @Windows_Storage_Streams.IBuffer raise @Win32Runtime.Win32Failure {
  let w = @Windows_Storage_Streams.data_writer_new()
  defer w.release()
  w.write_bytes(Bytes::make(n, b'\x5a'))
  w.detach_buffer()
}

///|
/// WithProgress operations: WriteAsync, CopyAsync, cancelled CopyAsync.
#cfg(platform="windows")
async fn streams_check() -> String {
  let n = 1 << 20
  let mem = @Windows_Storage_Streams.in_memory_random_access_stream_new()
  defer mem.release()
  let buf = bytes_buffer(n)
  defer buf.release()
  let out = mem.get_output_stream_at(0UL)
  defer out.release()
  let wop = out.write_op(buf)
  defer wop.release()
  let wreports : Ref[Int32] = { val: 0, }
  let written = @Win32Runtime.wait_async_with_progress(wop, _ => {
    wreports.val += 1
  })
  if written != n.reinterpret_as_uint() || mem.size() != n.to_uint64() {
    abort("WriteAsync wrote \{written}, size \{mem.size()}")
  }
  let ras = @Windows_Storage_Streams.random_access_stream_statics()
  defer ras.release()
  let src = mem.get_input_stream_at(0UL)
  defer src.release()
  let mem2 = @Windows_Storage_Streams.in_memory_random_access_stream_new()
  defer mem2.release()
  let dst = mem2.get_output_stream_at(0UL)
  defer dst.release()
  let cop = ras.copy_op(src, dst)
  defer cop.release()
  let last : Ref[UInt64] = { val: 0UL, }
  let creports : Ref[Int32] = { val: 0, }
  let copied = @Win32Runtime.wait_async_with_progress(cop, p => {
    creports.val += 1
    last.val = p
  })
  if copied != n.to_uint64() ||
    mem2.size() != n.to_uint64() ||
    last.val > copied {
    abort(
      "CopyAsync copied \{copied}, size \{mem2.size()}, last progress \{last.val}",
    )
  }
  // Cancellation: a 64 MiB copy with a 1 ms budget.
  let big = @Windows_Storage_Streams.in_memory_random_access_stream_new()
  defer big.release()
  let chunk = bytes_buffer(n)
  defer chunk.release()
  let bout = big.get_output_stream_at(0UL)
  defer bout.release()
  for _ in 0..<64 {
    let op = bout.write_op(chunk)
    defer op.release()
    ignore(@Win32Runtime.wait_async_with_progress(op, _ => ()))
  }
  // Real OS progress events: HttpStreamContent.BufferAllAsync over the
  // 64 MiB stream reports bytes buffered (one event per 32-64 KiB chunk,
  // raised on a WinRT thread pool thread). RandomAccessStream.CopyAsync and
  // stream Read/WriteAsync never report progress on Windows 11 (checked
  // with C++/WinRT too), so they only cover the plumbing below.
  let hfac = @Windows_Web_Http.http_stream_content_factory()
  defer hfac.release()
  let hsrc = big.get_input_stream_at(0UL)
  defer hsrc.release()
  let content = hfac.create_from_input_stream(hsrc)
  defer content.release()
  let hop = content.buffer_all_op()
  defer hop.release()
  let hreports : Ref[Int32] = { val: 0, }
  let hfirst : Ref[UInt64] = { val: 0UL, }
  let hlast : Ref[UInt64] = { val: 0UL, }
  let hbuffered = @Win32Runtime.wait_async_with_progress(hop, p => {
    if p < hlast.val {
      abort("BufferAllAsync progress went backwards: \{p} < \{hlast.val}")
    }
    if hreports.val == 0 {
      hfirst.val = p
    }
    hreports.val += 1
    hlast.val = p
  })
  if hbuffered != (64 * n).to_uint64() ||
    hreports.val < 1 ||
    hfirst.val == 0UL ||
    hlast.val > hbuffered {
    abort(
      "BufferAllAsync: buffered=\{hbuffered} reports=\{hreports.val} first=\{hfirst.val} last=\{hlast.val} (want >= 1 real OS progress event)",
    )
  }
  // Full 64 MiB copy: progress reports arrive on this task (coalesced).
  let fsrc = big.get_input_stream_at(0UL)
  defer fsrc.release()
  let fsink = @Windows_Storage_Streams.in_memory_random_access_stream_new()
  defer fsink.release()
  let fdst = fsink.get_output_stream_at(0UL)
  defer fdst.release()
  let fop = ras.copy_op(fsrc, fdst)
  defer fop.release()
  let freports : Ref[Int32] = { val: 0, }
  let flast : Ref[UInt64] = { val: 0UL, }
  let fcopied = @Win32Runtime.wait_async_with_progress(fop, p => {
    if p < flast.val {
      abort("progress went backwards: \{p} < \{flast.val}")
    }
    freports.val += 1
    flast.val = p
  })
  if fcopied != (64 * n).to_uint64() || flast.val > fcopied {
    abort("64 MiB CopyAsync copied \{fcopied}, last progress \{flast.val}")
  }
  // Same copy through the blocking path (WinRtDelegate progress handler).
  let gsrc = big.get_input_stream_at(0UL)
  defer gsrc.release()
  let gsink = @Windows_Storage_Streams.in_memory_random_access_stream_new()
  defer gsink.release()
  let gdst = gsink.get_output_stream_at(0UL)
  defer gdst.release()
  let gop = ras.copy_op(gsrc, gdst)
  defer gop.release()
  let greports : Ref[Int32] = { val: 0, }
  gop.on_progress(_ => greports.val += 1)
  ignore(gop.wait(timeout_ms=30000))
  let bsrc = big.get_input_stream_at(0UL)
  defer bsrc.release()
  let sink = @Windows_Storage_Streams.in_memory_random_access_stream_new()
  defer sink.release()
  let bdst = sink.get_output_stream_at(0UL)
  defer bdst.release()
  let xop = ras.copy_op(bsrc, bdst)
  defer xop.release()
  let r = @async.with_timeout_opt(1, () => {
    @Win32Runtime.wait_async_with_progress(xop, _ => ())
  })
  let status = xop.status()
  let cancel = match (r, status) {
    (None, Canceled) => "canceled"
    (Some(_), Completed) => "completed-first"
    _ =>
      abort("cancel mismatch: finished=\{r is Some(_)} status=\{status.name()}")
  }
  "http_progress=\{hreports.val} events(first=\{hfirst.val} last=\{hlast.val} of \{hbuffered}) write=\{written}(\{wreports.val} reports) copy=\{copied}(\{creports.val} reports) copy64M=\{fcopied}(\{freports.val} reports, last=\{flast.val}; blocking on_progress \{greports.val}) cancel=\{cancel}"
}

///|
/// Cost per await: `wait_async` (pipe waker + event loop) vs the blocking
/// `AsyncOperation::wait` (Win32 event), N sequential
/// GetFolderFromPathAsync(%TEMP%) each. Returns average microseconds.
#cfg(platform="windows")
async fn bench_check() -> String {
  let n = 200
  let tmp = strip_trailing_backslash(@Fileapi.temp_path_string())
  let fs = @Windows_Storage.storage_folder_statics()
  defer fs.release()
  let t0 = @Win32Runtime.monotonic_now_ns()
  for _ in 0..<n {
    let op = fs.get_folder_from_path_op(tmp)
    defer op.release()
    @Win32Runtime.wait_async(op).release()
  }
  let t1 = @Win32Runtime.monotonic_now_ns()
  for _ in 0..<n {
    let op = fs.get_folder_from_path_op(tmp)
    defer op.release()
    op.wait(timeout_ms=10000).release()
  }
  let t2 = @Win32Runtime.monotonic_now_ns()
  let us = fn(dt : Int64) { dt / n.to_int64() / 1000L }
  "await_us=\{us(t1 - t0)} blocking_wait_us=\{us(t2 - t1)} (n=\{n})"
}

///|
/// DispatcherQueueController on a dedicated thread, shut down by awaiting.
#cfg(platform="windows")
async fn dispatcher_check() -> String {
  let st = @Windows_System.dispatcher_queue_controller_statics()
  defer st.release()
  let ctl = st.create_on_dedicated_thread()
  defer ctl.release()
  match ctl.dispatcher_queue() {
    Some(q) => q.release()
    None => abort("DispatcherQueueController.DispatcherQueue is null")
  }
  let op = ctl.shutdown_queue_op()
  defer op.release()
  @Win32Runtime.wait_async(op)
  "dispatcher=shutdown"
}

///|
/// WinRT releases completion / progress handlers (and with them the wakers
/// they reference) when an operation object is torn down, which for a
/// cancelled operation happens on a WinRT thread shortly after `Cancel`.
/// Wait (bounded) for that before the leak check; returns the time taken.
#cfg(platform="windows")
async fn settle_handlers() -> Int64 {
  let start = @async.now()
  while @async.now() - start < 5000L {
    if @Win32Runtime.live_winrt_async_handlers() == 0L &&
      @Win32Runtime.live_winrt_async_wakers() == 0L {
      break
    }
    @async.sleep(5)
  }
  @async.now() - start
}

///|
#cfg(platform="windows")
async fn run_smoke() -> Unit {
  @Roapi.ro_init_mta() catch {
    e => abort("ro_init_mta failed: \{e}")
  }
  let storage = storage_check() catch { e => abort("storage failed: \{e}") }
  let streams = streams_check() catch { e => abort("streams failed: \{e}") }
  let dispatcher = dispatcher_check() catch {
    e => abort("dispatcher failed: \{e}")
  }
  let bench = bench_check() catch { e => abort("bench failed: \{e}") }
  let settle_ms = settle_handlers()
  check_no_leaks("after awaits")
  @Roapi.ro_uninit()
  println(
    "winrt_await_smoke ok: \{storage} \{streams} \{dispatcher} \{bench} settle=\{settle_ms}ms live_com=0 live_hstr=0 handlers=0 wakers=0 gil_sources=0",
  )
}

///|
#cfg(not(platform="windows"))
async fn run_smoke() -> Unit {
  @async.sleep(1)
  check_no_leaks("host")
  println(
    "winrt_await_smoke: run on Windows (MSVC + vcvars64); counters ok (\{@Windows_Storage.WINRT_NAMESPACE}, \{@Windows_Storage_Streams.WINRT_NAMESPACE}, \{@Windows_System.WINRT_NAMESPACE})",
  )
}

///|
async fn main {
  run_smoke()
}
