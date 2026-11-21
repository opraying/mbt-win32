///|
/// WinRT async objects as `moonbitlang/core/async` awaits.
///
/// `wait_async(op)` suspends the calling async task until the WinRT
/// operation finishes and returns its typed result; other tasks keep running
/// on the event loop meanwhile. Completion (and progress) arrive through a
/// native, GIL-free handler that writes one byte to a private OS pipe
/// (`@Win32Runtime.AsyncWaker`) read via `@raw_fd.RawFdStream`, so no MoonBit
/// code runs on WinRT threads and the event loop never waits on the GIL. Cancelling the task (task group
/// failure, `@async.with_timeout`, ...) cancels the WinRT operation
/// (`IAsyncInfo::Cancel`) before the cancellation propagates. Failures raise
/// `@Win32Runtime.Win32Failure` exactly like `AsyncOperation::wait`.
///
/// Ownership is unchanged: the caller still `release()`s the operation.

///|
/// Await `op` without blocking the event loop. See the package doc.
pub async fn[T] wait_async(op : @Win32Runtime.AsyncOperation[T]) -> T {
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
  op : @Win32Runtime.AsyncOperationWithProgress[T, P],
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
async fn open_waker() -> (@Win32Runtime.AsyncWaker, @raw_fd.RawFdStream) {
  let (waker, rfd) = @Win32Runtime.AsyncWaker::new()
  let mut handed_over = false
  defer {
    if !handed_over {
      waker.close()
      @Win32Runtime.close_fd_bits(rfd)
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
  waker : @Win32Runtime.AsyncWaker,
  poll : () -> T? raise @Win32Runtime.Win32Failure,
  cancel : () -> Unit raise @Win32Runtime.Win32Failure,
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
pub impl FdBits for UInt64 with from_bits(bits) {
  bits
}
