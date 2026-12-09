///|
/// \`THREAD_START_ROUTINE\` trampoline: run a MoonBit closure on a new OS thread.
///
/// Safety model (see \`runtime.c\` "THREAD_START_ROUTINE trampoline"):
/// MoonBit's native runtime uses non-atomic reference counting but keeps no
/// other per-thread state, so MoonBit code may run on several OS threads as
/// long as execution is serialized by the GIL. Before any thread is spawned
/// the main thread runs MoonBit *without* holding the GIL; \`spawn_thread\`
/// therefore makes the calling thread adopt the GIL permanently. Consequences:
///
/// - Workers run MoonBit only while the spawning thread is parked inside a
///   GIL-releasing stub: \`wait_handle\` / \`join_thread\`, \`OwnedHandle::close\`,
///   COM \`call*\`, and the Typed Synchapi waits (\`@Synchapi.sleep_ms\`,
///   \`wait_one\` / \`wait_any\` / \`wait_all\`, \`Event::wait\`, \`wait\`). Raw Sys
///   externs (\`@Synchapi.sleep\`, \`wait_for_single_object\`,
///   \`wait_for_multiple_objects\`) do NOT release the GIL — waiting on a worker
///   through them deadlocks.
/// - \`@Threadpoolapiset\` work items / timers follow the same model (creating
///   one adopts the GIL; pool callbacks enter it).
/// - MoonBit state shared between threads needs no extra lock (the GIL
///   serializes it); only state observed across a GIL-releasing call can
///   change underneath you.
/// - This is concurrency (interleaving at blocking calls), not parallel
///   MoonBit execution. Workers themselves may block in GIL-releasing stubs.
/// - The closure must not raise (type \`() -> UInt32\`); its result becomes the
///   thread exit code (\`GetExitCodeThread\`).

///|
/// Thread body for `spawn_thread`; its result becomes the thread exit code.
pub type ThreadProc = () -> UInt32

///|
let thread_slots : Ref[Map[UInt64, ThreadProc]?] = { val: None, }

///|
let thread_next_id : Ref[UInt64] = { val: 1UL, }

///|
let thread_running : Ref[Int32] = { val: 0, }

///|
let thread_bound : Ref[Bool] = { val: false, }

///|
/// \`WaitForSingleObject\` result: the object is signaled.
pub const WAIT_OBJECT_0_RAW : UInt32 = 0U

///|
/// \`WaitForSingleObject\` result: the timeout elapsed.
pub const WAIT_TIMEOUT_RAW : UInt32 = 258U

///|
/// \`INFINITE\` timeout for \`wait_handle\`.
pub const INFINITE_TIMEOUT : UInt32 = 0xFFFFFFFFU

///|
extern "C" fn win32_thread_bind_dispatch(
  cb : FuncRef[(UInt64) -> UInt32],
) -> Unit = "win32_thread_bind_dispatch"

///|
extern "C" fn win32_thread_spawn(slot : UInt64) -> UInt64 = "win32_thread_spawn"

///|
extern "C" fn win32_wait_handle(h : UInt64, timeout_ms : UInt32) -> UInt32 = "win32_wait_handle"

///|
#borrow(out_code)
extern "C" fn win32_thread_exit_code(
  h : UInt64,
  out_code : FixedArray[UInt32],
) -> Int32 = "win32_thread_exit_code"

///|
extern "C" fn win32_gil_held_ffi() -> Int32 = "win32_gil_held"

///|
extern "C" fn win32_is_realtime_thread_ffi() -> Int32 = "win32_is_realtime_thread"

///|
/// Runs on the worker thread with the GIL held.
fn thread_dispatch(slot_id : UInt64) -> UInt32 {
  match thread_slots.val {
    None => 0U
    Some(m) =>
      match m.get(slot_id) {
        None => 0U
        Some(f) => {
          m.remove(slot_id)
          thread_running.val += 1
          let res = f()
          thread_running.val -= 1
          res
        }
      }
  }
}

///|
fn ensure_thread_bound() -> Unit {
  if !thread_bound.val {
    thread_bound.val = true
    win32_thread_bind_dispatch(fn(slot_id) { thread_dispatch(slot_id) })
  }
}

///|
/// Start \`f\` on a new OS thread (\`CreateThread\`). Returns the thread
/// \`HANDLE\` as an \`OwnedHandle\`; wait with \`wait_handle\` / \`join_thread\`
/// and close it afterwards. Raises \`Win32ErrorCode(GetLastError())\` if the
/// thread could not be created (the closure is then dropped, never run).
pub fn spawn_thread(f : ThreadProc) -> OwnedHandle raise Win32Failure {
  ensure_thread_bound()
  let id = thread_next_id.val
  thread_next_id.val = id + 1UL
  let m = match thread_slots.val {
    Some(existing) => existing
    None => {
      let created : Map[UInt64, ThreadProc] = Map([])
      thread_slots.val = Some(created)
      created
    }
  }
  m[id] = f
  let raw = win32_thread_spawn(id)
  if raw == 0UL {
    let err = get_last_error()
    m.remove(id)
    raise Win32ErrorCode(err)
  }
  win32_handle_wrap_ffi(raw)
}

///|
/// \`WaitForSingleObject\` with the GIL released (so spawned workers can run).
/// Returns \`WAIT_OBJECT_0_RAW\` or \`WAIT_TIMEOUT_RAW\` (or another \`WAIT_*\`
/// code such as \`WAIT_ABANDONED\`); raises on \`WAIT_FAILED\`.
pub fn wait_handle(
  h : OwnedHandle,
  timeout_ms : UInt32,
) -> UInt32 raise Win32Failure {
  defer keep_alive_handle(h)
  let r = win32_wait_handle(h.raw(), timeout_ms)
  if r == 0xFFFFFFFFU {
    raise Win32ErrorCode(get_last_error())
  }
  r
}

///|
/// \`GetExitCodeThread\` (\`259\` = \`STILL_ACTIVE\` while running).
pub fn thread_exit_code(h : OwnedHandle) -> UInt32 raise Win32Failure {
  defer keep_alive_handle(h)
  let out : FixedArray[UInt32] = FixedArray::make(1, 0U)
  if win32_thread_exit_code(h.raw(), out) == 0 {
    raise Win32ErrorCode(get_last_error())
  }
  out[0]
}

///|
/// Wait (GIL released, no timeout) for the thread to finish and return its
/// exit code. Does not close the handle.
pub fn join_thread(h : OwnedHandle) -> UInt32 raise Win32Failure {
  let _ = wait_handle(h, INFINITE_TIMEOUT)
  thread_exit_code(h)
}

///|
/// Spawned closures not yet started plus closures currently running.
pub fn live_threads() -> Int32 {
  let queued = match thread_slots.val {
    Some(m) => m.length()
    None => 0
  }
  queued + thread_running.val
}

///|
/// Whether the current OS thread holds the MoonBit GIL.
pub fn gil_held() -> Bool {
  win32_gil_held_ffi() != 0
}

///|
/// Whether the calling OS thread is running at real-time / MMCSS priority
/// (`THREAD_PRIORITY_TIME_CRITICAL` or `REALTIME_PRIORITY_CLASS` on Windows;
/// always `false` on non-Windows hosts). Real-time audio threads must never
/// acquire the MoonBit GIL (set `WIN32_ABORT_ON_RT_GIL=1` to abort on violation).
pub fn is_realtime_thread() -> Bool {
  win32_is_realtime_thread_ffi() != 0
}

// ---------------------------------------------------------------------------
// Scoped GIL ownership
// ---------------------------------------------------------------------------

///|
extern "C" fn win32_gil_source_acquire_ffi() -> Unit = "win32_gil_source_acquire"

///|
extern "C" fn win32_gil_source_release_ffi() -> Unit = "win32_gil_source_release"

///|
extern "C" fn win32_gil_sources_ffi() -> Int64 = "win32_gil_sources"

///|
extern "C" fn win32_gil_adopted_ffi() -> Int32 = "win32_gil_adopted"

///|
/// Live foreign-callback sources (spawned threads whose closure has not yet
/// returned, open thread-pool items, open WinRT delegates, open
/// `ThreadScope`s). The GIL is adopted while this is non-zero.
pub fn gil_sources() -> Int64 {
  win32_gil_sources_ffi()
}

///|
/// Alias of `gil_sources()` matching the mbt-objc2 / mbt-hermes naming
/// (`gil_sources_count`): live GIL sources; 0 means the lock-free fast path.
pub fn gil_source_count() -> Int64 {
  win32_gil_sources_ffi()
}

///|
/// Whether the current OS thread has adopted the GIL because a source is
/// live (the "home" thread outside callbacks). `false` inside a
/// GIL-releasing call and on worker / pool threads.
pub fn gil_adopted() -> Bool {
  win32_gil_adopted_ffi() != 0
}

///|
/// An explicit GIL-ownership scope: a source that keeps the current thread
/// adopted from `enter()` to `close()`. Useful to keep one ownership
/// window across several short-lived workers / pool items, or around raw Sys
/// callbacks you wire up yourself. Scopes nest (reference counted). Always
/// close it (no finalizer); prefer `with_threads`.
pub struct ThreadScope {
  open : Ref[Bool]
}

///|
/// Open a scope: the calling thread adopts the GIL (if it is not already
/// inside a foreign callback).
pub fn ThreadScope::enter() -> ThreadScope {
  win32_gil_source_acquire_ffi()
  { open: { val: true, }, }
}

///|
/// Close the scope. When it was the last live source the thread gives the
/// GIL back immediately. Idempotent.
pub fn ThreadScope::close(self : ThreadScope) -> Unit {
  if self.open.val {
    self.open.val = false
    win32_gil_source_release_ffi()
  }
}

///|
/// Whether `close()` has not been called yet.
pub fn ThreadScope::is_open(self : ThreadScope) -> Bool {
  self.open.val
}

///|
/// Run `f` inside a `ThreadScope`: the GIL is adopted on entry and given back
/// on exit (also when `f` raises) once no worker / pool item / delegate
/// created inside is still live. Nested calls are reference counted.
pub fn[T] with_threads(f : () -> T raise?) -> T raise? {
  let scope = ThreadScope::enter()
  defer scope.close()
  f()
}

// ---------------------------------------------------------------------------
// Main / UI thread identity & dispatching (W6)
// ---------------------------------------------------------------------------

///|
extern "C" fn win32_init_main_thread_ffi() -> Unit = "win32_init_main_thread"

///|
extern "C" fn win32_mark_main_thread_ffi() -> Unit = "win32_mark_main_thread"

///|
extern "C" fn win32_is_main_thread_ffi() -> Int32 = "win32_is_main_thread"

///|
fn init {
  win32_init_main_thread_ffi()
}

///|
/// Mark the calling OS thread as the UI / main thread (called by `@Winuser`
/// when entering `run_message_loop` / `run_app`).
pub fn mark_main_thread() -> Unit {
  win32_mark_main_thread_ffi()
}

///|
/// Whether the current OS thread is the process main / UI thread.
pub fn is_main_thread() -> Bool {
  win32_is_main_thread_ffi() != 0
}

///|
/// Zero-sized token witnessing execution on the main / UI thread.
pub struct MainThreadMarker {
  priv _unit : Unit
}

///|
/// Obtain `Some(MainThreadMarker)` iff called on the main / UI thread.
pub fn MainThreadMarker::obtain() -> MainThreadMarker? {
  if is_main_thread() {
    Some({ _unit: (), })
  } else {
    None
  }
}

///|
/// Obtain `MainThreadMarker` on the main / UI thread or abort if called off it.
pub fn MainThreadMarker::assert_main() -> MainThreadMarker {
  match MainThreadMarker::obtain() {
    Some(m) => m
    None => abort("MainThreadMarker::assert_main called off the main thread")
  }
}

///|
/// Execute synchronous `f` on the main / UI thread with a verified `MainThreadMarker`.
pub fn[X] MainThreadMarker::run_on_main(
  f : (MainThreadMarker) -> X raise?,
) -> X raise? {
  f(MainThreadMarker::assert_main())
}

///|
let main_dispatch_queue : Array[() -> Unit] = []

///|
let main_dispatcher_wake : Ref[(() -> Unit)?] = { val: None, }

///|
/// Install (or clear with `None`) the wake hook used by `dispatch_main` to
/// notify the active UI message loop (`@Winuser`'s hidden `HWND_MESSAGE` window).
pub fn set_main_dispatcher(wake : (() -> Unit)?) -> Unit {
  main_dispatcher_wake.val = wake
}

///|
/// Enqueue `f` to run on the main / UI thread and wake the UI dispatcher if
/// registered. Safe to call from any thread holding the MoonBit GIL.
pub fn dispatch_main(f : () -> Unit) -> Unit {
  main_dispatch_queue.push(f)
  match main_dispatcher_wake.val {
    Some(wake) => wake()
    None => ()
  }
}

///|
extern "C" fn win32_waker_drain_pending_ffi() -> Int32 = "win32_waker_drain_pending"

///|
extern "C" fn win32_runtime_instance_id_ffi() -> UInt64 = "win32_runtime_instance_id"

///|
/// Unique per-module runtime instance address (`&win32_gil_enter`), used to
/// isolate `RegisterClassExW` names when a host `.exe` and `.node` DLL co-load.
pub fn runtime_instance_id() -> UInt64 {
  win32_runtime_instance_id_ffi()
}

///|
priv struct WakerBox {
  mut handler : () -> Unit
}

///|
/// Lock-free coalescing main-loop wake handle safe to signal from any foreign
/// thread (`wake()` never acquires the MoonBit GIL or allocates on the heap).
pub type MainLoopWaker

///|
#borrow(box)
extern "C" fn win32_waker_create_ffi(
  box : WakerBox,
  invoke : FuncRef[(WakerBox) -> Unit],
) -> MainLoopWaker = "win32_waker_create"

///|
#borrow(w)
extern "C" fn win32_waker_wake_ffi(w : MainLoopWaker) -> Unit = "win32_waker_wake"

///|
#borrow(w)
extern "C" fn win32_waker_is_active_ffi(w : MainLoopWaker) -> Int32 = "win32_waker_is_active"

///|
extern "C" fn win32_drain_deferred_releases_ffi() -> Unit = "win32_drain_deferred_releases"

///|
/// Drain all deferred COM/OLE/GIL-source releases queued by Perceus finalizers
/// on the current OS thread. Safe to call at any non-finalizer point; preserves
/// `GetLastError()`.
pub fn drain_deferred_releases() -> Unit {
  win32_drain_deferred_releases_ffi()
}

///|
#borrow(w)
extern "C" fn win32_waker_close_ffi(w : MainLoopWaker) -> Unit = "win32_waker_close"

///|
#borrow(w)
extern "C" fn win32_waker_retain_raw_ffi(w : MainLoopWaker) -> UInt64 = "win32_waker_retain_raw"

///|
extern "C" fn win32_waker_wake_raw_ffi(raw_state : UInt64) -> Unit = "win32_waker_wake_raw"

///|
extern "C" fn win32_waker_release_raw_ffi(raw_state : UInt64) -> Unit = "win32_waker_release_raw"

///|
/// Create an active `MainLoopWaker` that runs `on_wake` on the main loop when
/// woken. Zero-GIL: it does not register a GIL source (waking only posts
/// `WM_APP` to the main-thread message window; `on_wake` runs on the main/UI
/// loop), so an idle or woken waker keeps `gil_sources() == 0`.
pub fn MainLoopWaker::new(on_wake : () -> Unit) -> MainLoopWaker {
  let box : WakerBox = { handler: on_wake, }
  win32_waker_create_ffi(box, fn(b) { (b.handler)() })
}

///|
/// Coalescing, lock-free wake signal safe from any OS/foreign thread.
/// Never acquires the MoonBit GIL or allocates on the MoonBit heap.
pub fn MainLoopWaker::wake(self : MainLoopWaker) -> Unit {
  win32_waker_wake_ffi(self)
}

///|
/// Retain a refcounted raw C waker handle (`0UL` if closed) that foreign OS
/// threads can wake with `waker_wake_raw` without touching MoonBit heap state.
/// Pair every non-zero return value with `waker_release_raw`.
pub fn MainLoopWaker::retain_raw(self : MainLoopWaker) -> UInt64 {
  win32_waker_retain_raw_ffi(self)
}

///|
/// Wake a retained raw handle returned by `MainLoopWaker::retain_raw`.
/// Safe from any OS thread without holding the MoonBit GIL.
pub fn waker_wake_raw(raw_state : UInt64) -> Unit {
  win32_waker_wake_raw_ffi(raw_state)
}

///|
/// Release a retained raw handle returned by `MainLoopWaker::retain_raw`.
pub fn waker_release_raw(raw_state : UInt64) -> Unit {
  win32_waker_release_raw_ffi(raw_state)
}

///|
extern "C" fn win32_waker_wake_raw_fn_addr_ffi() -> UInt64 = "win32_waker_wake_raw_fn_addr"

///|
/// Address of the pure-C `void win32_waker_wake_raw_ptr(void *raw_state)`
/// trampoline. Pair it with a handle from `MainLoopWaker::retain_raw` as the
/// user data of a raw C wakeup hook (e.g. hermes `Runtime::set_wakeup_raw`):
/// waking never touches the MoonBit heap/RC and needs no GIL source.
/// Release the handle with `MainLoopWaker::release_raw` once the hook is
/// uninstalled.
pub fn MainLoopWaker::wake_raw_fn_addr() -> UInt64 {
  win32_waker_wake_raw_fn_addr_ffi()
}

///|
/// Release a raw handle returned by `MainLoopWaker::retain_raw` (same as
/// `waker_release_raw`). Safe from any OS thread.
pub fn MainLoopWaker::release_raw(raw_state : UInt64) -> Unit {
  win32_waker_release_raw_ffi(raw_state)
}

///|
/// `true` until `close()` is called.
pub fn MainLoopWaker::is_active(self : MainLoopWaker) -> Bool {
  win32_waker_is_active_ffi(self) != 0
}

///|
/// Deactivate and release the `MainLoopWaker` (idempotent).
pub fn MainLoopWaker::close(self : MainLoopWaker) -> Unit {
  win32_waker_close_ffi(self)
}

///|
/// Wrap this `MainLoopWaker` as a `Subscription` (`cancel()` calls `close()`).
pub fn MainLoopWaker::to_subscription(self : MainLoopWaker) -> Subscription {
  Subscription::with_active(fn() { self.close() }, fn() { self.is_active() })
}

///|
/// Run all queued `dispatch_main` callbacks and pending `MainLoopWaker`s on
/// the main / UI thread and return the number executed. Called by `@Winuser`'s
/// message loop.
pub fn drain_main_dispatches() -> Int32 {
  let mut count = win32_waker_drain_pending_ffi()
  while !main_dispatch_queue.is_empty() {
    let batch = main_dispatch_queue.copy()
    main_dispatch_queue.clear()
    for cb in batch {
      cb()
      count = count + 1
    }
    count = count + win32_waker_drain_pending_ffi()
  }
  count
}

///|
/// Execute `f` on the main / UI thread with a `MainThreadMarker` and await its
/// result. If already on the main thread, runs immediately; otherwise posts via
/// `dispatch_main` and suspends until the UI loop executes it.
pub async fn[X] MainThreadMarker::run_on_main_async(
  f : (MainThreadMarker) -> X raise,
) -> X {
  if is_main_thread() {
    return f({ _unit: (), })
  }
  let (waker, r) = open_waker()
  defer r.close()
  defer waker.close()
  let slot : Ref[Result[X, Error]?] = { val: None, }
  dispatch_main(fn() {
    let res : Result[X, Error] = Ok(f({ _unit: (), })) catch { e => Err(e) }
    slot.val = Some(res)
    waker.signal()
  })
  ignore(r.read_exactly(1))
  match slot.val {
    Some(Ok(v)) => v
    Some(Err(e)) => raise e
    None => abort("MainThreadMarker::run_on_main_async: missing result")
  }
}
