///|
/// WinRT async bridge and `moonbitlang/core/async` helpers (`W4`), aligned with
/// `Objc2Runtime` and `JniRuntime`.

///|
/// Run a MoonBit `async` entry point on `@async`'s native event loop.
pub fn run_async(main : async () -> Unit) -> Unit {
  @async.run_async_main(main)
}

///|
/// Suspend the current coroutine for `ms` milliseconds.
pub async fn sleep_ms(ms : Int) -> Unit noraise {
  @async.sleep(ms)
}

///|
/// Yield execution of the current coroutine to other ready tasks.
pub async fn yield_now() -> Unit noraise {
  @async.pause()
}

///|
async fn[X] propagate_cancel(f : async () -> X) -> X {
  let r : Result[X, Error] = try Ok(f()) catch { e => Err(e) }
  if @async.is_being_cancelled() {
    @async.pause()
  }
  match r {
    Ok(v) => v
    Err(e) => raise e
  }
}

///|
/// Run `f` with a timeout of `ms` milliseconds, returning `None` if cancelled by timeout.
pub async fn[X] with_timeout_ms(ms : Int, f : async () -> X) -> X? {
  @async.with_timeout_opt(ms, async fn() { propagate_cancel(f) })
}

///|
/// Run `f` with a timeout of `ms` milliseconds, raising `Win32Failure`
/// (`HResultError(E_ASYNC_TIMEOUT)`, where `is_timeout()` is `true`) if the
/// deadline expires. Other `Win32Failure` errors propagate unchanged.
pub async fn[X] with_timeout(ms : Int, f : async () -> X) -> X raise Win32Failure {
  let r = @async.with_timeout_opt(ms, async fn() { propagate_cancel(f) }) catch {
    e => {
      if @async.is_being_cancelled() {
        @async.pause()
      }
      match e {
        Win32Failure::Win32ErrorCode(c) => raise Win32ErrorCode(c)
        Win32Failure::HResultError(hr) => raise HResultError(hr)
        Win32Failure::RequiresWindows(api, b, run) =>
          raise RequiresWindows(api, b, run)
        _ => raise HResultError((0x80004005U).reinterpret_as_int())
      }
    }
  }
  match r {
    Some(x) => x
    None => raise HResultError(E_ASYNC_TIMEOUT)
  }
}

///|
/// Run all async tasks concurrently (optionally bounded by `max_concurrent`)
/// and collect results in order.
pub async fn[X] all_async(
  tasks : ArrayView[async () -> X],
  max_concurrent? : Int,
) -> Array[X] {
  match max_concurrent {
    None => {
      let wrapped : Array[async () -> X] = Array::makei(tasks.length(), fn(i) {
        let f = tasks[i]
        async fn() { propagate_cancel(f) }
      })
      @async.all(wrapped[:])
    }
    Some(limit) => {
      let eff = if limit < 1 { 1 } else { limit }
      let sem = @async.Semaphore(eff)
      let results : Array[X?] = Array::make(tasks.length(), None)
      @async.with_task_group(fn(tg) {
        for i in 0..<tasks.length() {
          let f = tasks[i]
          tg.spawn_bg(async fn() {
            sem.acquire()
            defer sem.release()
            results[i] = Some(propagate_cancel(f))
          })
        }
      })
      results.map(fn(r) {
        match r {
          Some(v) => v
          None => abort("all_async: incomplete task result")
        }
      })
    }
  }
}

///|
/// Run async tasks concurrently and return the first successful result,
/// cancelling remaining tasks.
pub async fn[X] any_async(
  tasks : ArrayView[async () -> X],
  max_concurrent? : Int,
  allow_failure~ : Bool = false,
) -> X {
  let sem : @async.Semaphore? = match max_concurrent {
    None => None
    Some(limit) => Some(@async.Semaphore(if limit < 1 { 1 } else { limit }))
  }
  let wrapped : Array[async () -> X] = Array::makei(tasks.length(), fn(i) {
    let f = tasks[i]
    match sem {
      None => async fn() { propagate_cancel(f) }
      Some(s) =>
        async fn() {
          s.acquire()
          defer s.release()
          propagate_cancel(f)
        }
    }
  })
  @async.any(wrapped[:], allow_failure~)
}

///|
/// Await `op` without blocking the event loop. Cancelling the task cancels
/// the WinRT operation (`IAsyncInfo::Cancel`). Ownership is unchanged: the
/// caller still `release()`s the operation when using `*_op`.
pub async fn[T] wait_async(op : AsyncOperation[T]) -> T {
  match op.poll_result() {
    Some(v) => return v
    None => ()
  }
  let (waker, r) = open_waker()
  defer r.close()
  // Runs first: closing the write end also ends a pending read.
  defer waker.close()
  op.attach_waker(waker)
  wake_loop(r, waker, () => op.poll_result(), () => op.cancel(), () => ())
}

///|
/// `wait_async` for a `*WithProgress` operation: `on_progress` runs on the
/// awaiting task (not a WinRT thread) with the latest report each time the
/// task wakes up; bursts of reports are coalesced to the newest one.
pub async fn[T, P] wait_async_with_progress(
  op : AsyncOperationWithProgress[T, P],
  on_progress : (P) -> Unit,
) -> T {
  let inner = op.operation()
  let (waker, r) = open_waker()
  defer r.close()
  // Runs first: closing the write end also ends a pending read.
  defer waker.close()
  let probe = op.attach_progress_waker(waker)
  inner.attach_waker(waker)
  wake_loop(r, waker, () => inner.poll_result(), () => inner.cancel(), () => match
    probe.poll() {
    Some(p) => on_progress(p)
    None => ()
  })
}

///|
/// A waker plus its pipe's read end as an event-loop stream.
async fn open_waker() -> (AsyncWaker, @raw_fd.RawFdStream) {
  let (waker, rfd) = AsyncWaker::new()
  let mut handed_over = false
  defer {
    if !handed_over {
      waker.close()
      close_fd_bits(rfd)
    }
  }
  let r = @raw_fd.RawFdStream(fd_from_bits(rfd))
  handed_over = true
  (waker, r)
}

///|
/// Re-arm, report progress, return when finished, else sleep on the pipe.
/// Any error escaping (task cancellation included) cancels the operation.
async fn[T] wake_loop(
  r : @raw_fd.RawFdStream,
  waker : AsyncWaker,
  poll : () -> T? raise Win32Failure,
  cancel : () -> Unit raise Win32Failure,
  progress : () -> Unit,
) -> T {
  errdefer {
    cancel() catch {
      _ => ()
    }
  }
  while true {
    waker.rearm()
    progress()
    match poll() {
      Some(v) => return v
      None => ()
    }
    ignore(r.read_exactly(1))
  }
  abort("unreachable")
}

///|
/// Windows: `@types.Fd` is an external (pointer-sized) type with no public
/// constructor, so the `HANDLE` bits are converted in C.
#cfg(platform="windows")
extern "C" fn fd_from_bits(bits : UInt64) -> @types.Fd = "win32_async_fd_from_bits"

///|
/// POSIX: the descriptor type of `@raw_fd` is a plain integer (`Int`; older
/// toolchains), converted through `FdBits`.
#cfg(not(platform="windows"))
fn[F : FdBits] fd_from_bits(bits : UInt64) -> F {
  F::from_bits(bits)
}

///|
/// Raw descriptor bits as an integer descriptor type (POSIX `@raw_fd`).
pub trait FdBits {
  from_bits(UInt64) -> Self
}

///|
pub impl FdBits for Int with from_bits(bits) {
  bits.to_int()
}

///|
/// Bounded or unbounded cooperative MPMC async queue backed by `moonbitlang/core/async`.
pub struct AsyncQueue[X] {
  priv inner : @async.Queue[X]
}

///|
pub fn[X] AsyncQueue::unbounded() -> AsyncQueue[X] {
  { inner: @async.Queue(kind=Unbounded) }
}

///|
pub fn[X] AsyncQueue::bounded(capacity : Int) -> AsyncQueue[X] {
  { inner: @async.Queue(kind=Blocking(capacity)) }
}

///|
pub fn[X] AsyncQueue::discard_oldest(capacity : Int) -> AsyncQueue[X] {
  { inner: @async.Queue(kind=DiscardOldest(capacity)) }
}

///|
pub fn[X] AsyncQueue::discard_latest(capacity : Int) -> AsyncQueue[X] {
  { inner: @async.Queue(kind=DiscardLatest(capacity)) }
}

///|
pub async fn[X] AsyncQueue::put(self : AsyncQueue[X], item : X) -> Unit {
  self.inner.put(item)
}

///|
pub fn[X] AsyncQueue::try_put(self : AsyncQueue[X], item : X) -> Bool raise {
  self.inner.try_put(item)
}

///|
pub async fn[X] AsyncQueue::get(self : AsyncQueue[X]) -> X {
  self.inner.get()
}

///|
pub fn[X] AsyncQueue::try_get(self : AsyncQueue[X]) -> X? raise {
  self.inner.try_get()
}

///|
pub fn[X] AsyncQueue::close(
  self : AsyncQueue[X],
  clear? : Bool = false,
) -> Unit {
  self.inner.close(clear~)
}

///|
/// Handle to a task spawned in an `AsyncScope`.
pub struct AsyncTask[X] {
  priv inner : @async.Task[X]
}

///|
pub async fn[X] AsyncTask::wait(self : AsyncTask[X]) -> X {
  self.inner.wait()
}

///|
pub fn[X] AsyncTask::try_wait(self : AsyncTask[X]) -> X? raise {
  self.inner.try_wait()
}

///|
pub fn[X] AsyncTask::cancel(self : AsyncTask[X]) -> Unit {
  self.inner.cancel()
}

///|
/// Structured-concurrency task scope wrapping `@async.TaskGroup`.
pub struct AsyncScope {
  priv inner : @async.TaskGroup
}

///|
#callsite(autofill(loc))
pub fn[X] AsyncScope::spawn(
  self : AsyncScope,
  f : async () -> X,
  no_wait? : Bool = false,
  allow_failure? : Bool = false,
  loc~ : SourceLoc,
) -> AsyncTask[X] {
  { inner: self.inner.spawn(f, no_wait~, allow_failure~, loc~) }
}

///|
#callsite(autofill(loc))
pub fn AsyncScope::spawn_bg(
  self : AsyncScope,
  f : async () -> Unit,
  no_wait? : Bool = true,
  allow_failure? : Bool = false,
  loc~ : SourceLoc,
) -> Unit {
  self.inner.spawn_bg(f, no_wait~, allow_failure~, loc~)
}

///|
pub fn AsyncScope::add_defer(
  self : AsyncScope,
  f : async () -> Unit nocancel,
) -> Unit {
  self.inner.add_defer(f)
}

///|
pub async fn AsyncScope::return_immediately(self : AsyncScope) -> Unit noraise {
  self.inner.return_immediately()
}

///|
/// Execute `f` inside a structured `AsyncScope`, waiting for child tasks before returning.
pub async fn with_async_scope(f : async (AsyncScope) -> Unit) -> Unit {
  @async.with_task_group(async fn(tg) { f({ inner: tg }) })
}

///|
pub impl FdBits for UInt64 with from_bits(bits) {
  bits
}
