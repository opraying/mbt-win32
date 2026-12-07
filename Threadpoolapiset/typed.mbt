///|
/// Typed helpers over Threadpoolapiset sys bindings.
#cfg(platform="windows")
pub fn try_cancel_threadpool_io(pio : UInt64) -> Unit {
  cancel_threadpool_io(pio)
}

///|
#cfg(not(platform="windows"))
pub fn try_cancel_threadpool_io(pio : UInt64) -> Unit {
  ignore(pio)
  ()
}

///|
#cfg(platform="windows")
pub fn try_close_threadpool(ptpp : UInt64) -> Unit {
  close_threadpool(ptpp)
}

///|
#cfg(not(platform="windows"))
pub fn try_close_threadpool(ptpp : UInt64) -> Unit {
  ignore(ptpp)
  ()
}

///|
#cfg(platform="windows")
pub fn try_close_threadpool_cleanup_group(ptpcg : UInt64) -> Unit {
  close_threadpool_cleanup_group(ptpcg)
}

///|
#cfg(not(platform="windows"))
pub fn try_close_threadpool_cleanup_group(ptpcg : UInt64) -> Unit {
  ignore(ptpcg)
  ()
}

///|
#cfg(platform="windows")
pub fn try_close_threadpool_cleanup_group_members(
  ptpcg : UInt64,
  f_cancel_pending_callbacks : Int32,
  pv_cleanup_context : UInt64,
) -> Unit {
  close_threadpool_cleanup_group_members(
    ptpcg, f_cancel_pending_callbacks, pv_cleanup_context,
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_close_threadpool_cleanup_group_members(
  ptpcg : UInt64,
  f_cancel_pending_callbacks : Int32,
  pv_cleanup_context : UInt64,
) -> Unit {
  ignore(ptpcg)
  ignore(f_cancel_pending_callbacks)
  ignore(pv_cleanup_context)
  ()
}

///|
#cfg(platform="windows")
pub fn try_close_threadpool_io(pio : UInt64) -> Unit {
  close_threadpool_io(pio)
}

///|
#cfg(not(platform="windows"))
pub fn try_close_threadpool_io(pio : UInt64) -> Unit {
  ignore(pio)
  ()
}

///|
#cfg(platform="windows")
pub fn try_close_threadpool_timer(pti : UInt64) -> Unit {
  close_threadpool_timer(pti)
}

///|
#cfg(not(platform="windows"))
pub fn try_close_threadpool_timer(pti : UInt64) -> Unit {
  ignore(pti)
  ()
}

///|
#cfg(platform="windows")
pub fn try_close_threadpool_wait(pwa : UInt64) -> Unit {
  close_threadpool_wait(pwa)
}

///|
#cfg(not(platform="windows"))
pub fn try_close_threadpool_wait(pwa : UInt64) -> Unit {
  ignore(pwa)
  ()
}

///|
#cfg(platform="windows")
pub fn try_close_threadpool_work(pwk : UInt64) -> Unit {
  close_threadpool_work(pwk)
}

///|
#cfg(not(platform="windows"))
pub fn try_close_threadpool_work(pwk : UInt64) -> Unit {
  ignore(pwk)
  ()
}

///|
#cfg(platform="windows")
pub fn try_create_threadpool(
  reserved : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_handle(create_threadpool(reserved))
}

///|
#cfg(not(platform="windows"))
pub fn try_create_threadpool(
  reserved : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(reserved)
  Ok(0UL)
}

///|
#cfg(platform="windows")
pub fn try_create_threadpool_cleanup_group() -> Result[
  UInt64,
  @Win32Runtime.Win32Error,
] {
  @Win32Runtime.result_from_handle(create_threadpool_cleanup_group())
}

///|
#cfg(not(platform="windows"))
pub fn try_create_threadpool_cleanup_group() -> Result[
  UInt64,
  @Win32Runtime.Win32Error,
] {
  Ok(0UL)
}

///|
#cfg(platform="windows")
pub fn try_is_threadpool_timer_set(
  pti : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(is_threadpool_timer_set(pti))
}

///|
#cfg(not(platform="windows"))
pub fn try_is_threadpool_timer_set(
  pti : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(pti)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_set_threadpool_thread_maximum(
  ptpp : UInt64,
  cthrd_most : UInt32,
) -> Unit {
  set_threadpool_thread_maximum(ptpp, cthrd_most)
}

///|
#cfg(not(platform="windows"))
pub fn try_set_threadpool_thread_maximum(
  ptpp : UInt64,
  cthrd_most : UInt32,
) -> Unit {
  ignore(ptpp)
  ignore(cthrd_most)
  ()
}

///|
#cfg(platform="windows")
#deprecated("use `set_threadpool_thread_minimum`")
pub fn try_set_threadpool_thread_minimum(
  ptpp : UInt64,
  cthrd_mic : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    set_threadpool_thread_minimum_sys(ptpp, cthrd_mic),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `set_threadpool_thread_minimum`")
pub fn try_set_threadpool_thread_minimum(
  ptpp : UInt64,
  cthrd_mic : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(ptpp)
  ignore(cthrd_mic)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_start_threadpool_io(pio : UInt64) -> Unit {
  start_threadpool_io(pio)
}

///|
#cfg(not(platform="windows"))
pub fn try_start_threadpool_io(pio : UInt64) -> Unit {
  ignore(pio)
  ()
}

///|
#cfg(platform="windows")
pub fn try_submit_threadpool_work(pwk : UInt64) -> Unit {
  submit_threadpool_work(pwk)
}

///|
#cfg(not(platform="windows"))
pub fn try_submit_threadpool_work(pwk : UInt64) -> Unit {
  ignore(pwk)
  ()
}

///|
#cfg(platform="windows")
pub fn try_wait_for_threadpool_io_callbacks(
  pio : UInt64,
  f_cancel_pending_callbacks : Int32,
) -> Unit {
  wait_for_threadpool_io_callbacks(pio, f_cancel_pending_callbacks)
}

///|
#cfg(not(platform="windows"))
pub fn try_wait_for_threadpool_io_callbacks(
  pio : UInt64,
  f_cancel_pending_callbacks : Int32,
) -> Unit {
  ignore(pio)
  ignore(f_cancel_pending_callbacks)
  ()
}

///|
#cfg(platform="windows")
pub fn try_wait_for_threadpool_timer_callbacks(
  pti : UInt64,
  f_cancel_pending_callbacks : Int32,
) -> Unit {
  wait_for_threadpool_timer_callbacks(pti, f_cancel_pending_callbacks)
}

///|
#cfg(not(platform="windows"))
pub fn try_wait_for_threadpool_timer_callbacks(
  pti : UInt64,
  f_cancel_pending_callbacks : Int32,
) -> Unit {
  ignore(pti)
  ignore(f_cancel_pending_callbacks)
  ()
}

///|
#cfg(platform="windows")
pub fn try_wait_for_threadpool_wait_callbacks(
  pwa : UInt64,
  f_cancel_pending_callbacks : Int32,
) -> Unit {
  wait_for_threadpool_wait_callbacks(pwa, f_cancel_pending_callbacks)
}

///|
#cfg(not(platform="windows"))
pub fn try_wait_for_threadpool_wait_callbacks(
  pwa : UInt64,
  f_cancel_pending_callbacks : Int32,
) -> Unit {
  ignore(pwa)
  ignore(f_cancel_pending_callbacks)
  ()
}

///|
#cfg(platform="windows")
pub fn try_wait_for_threadpool_work_callbacks(
  pwk : UInt64,
  f_cancel_pending_callbacks : Int32,
) -> Unit {
  wait_for_threadpool_work_callbacks(pwk, f_cancel_pending_callbacks)
}

///|
#cfg(not(platform="windows"))
pub fn try_wait_for_threadpool_work_callbacks(
  pwk : UInt64,
  f_cancel_pending_callbacks : Int32,
) -> Unit {
  ignore(pwk)
  ignore(f_cancel_pending_callbacks)
  ()
}

// ---------------------------------------------------------------------------
// GIL-aware thread pool work items and timers (C trampolines: tpool_gil.c).
//
// Same model as `@Win32Runtime.spawn_thread`: a work item or timer is a GIL
// source from `new` to `close()`, so the creating thread adopts the GIL
// while it is open; pool callbacks enter the GIL before running the MoonBit
// closure. Callbacks therefore only run while the creating thread is parked
// in a GIL-releasing call (`@Synchapi.sleep_ms`, `@Synchapi.wait_one` /
// `Event::wait`, `ThreadpoolWork::wait`, ...); plain Sys waits deadlock while
// an item is open. Closing the last source gives the GIL back
// (`@Win32Runtime.gil_held()` is `false` again; see `with_threads` to keep
// it across batches). MoonBit state shared with callbacks needs no lock.
//
// Every closure lives in a registration slot until `close()` or until the
// object's Perceus finalizer cancels/closes it (`live_threadpool_callbacks()`
// reports active slots).
// ---------------------------------------------------------------------------

///|
pub type ThreadpoolCallback = () -> Unit

///|
type TpHandle

///|
let tp_slots : Map[UInt64, ThreadpoolCallback] = Map([])

///|
let tp_next_id : Ref[UInt64] = { val: 1UL, }

///|
let tp_bound : Ref[Bool] = { val: false, }

///|
extern "C" fn tp_bind_dispatch_ffi(
  cb : FuncRef[(UInt64, Int32) -> Unit],
) -> Unit = "win32_tp_bind_dispatch"

///|
extern "C" fn tp_work_create_ffi(slot : UInt64) -> TpHandle = "win32_tp_work_create"

///|
#borrow(h)
extern "C" fn tp_box_raw_ffi(h : TpHandle) -> UInt64 = "win32_tp_box_raw"

///|
#borrow(h)
extern "C" fn tp_work_submit_ffi(h : TpHandle) -> Unit = "win32_tp_work_submit"

///|
#borrow(h)
extern "C" fn tp_work_wait_ffi(h : TpHandle, cancel_pending : Int32) -> Unit = "win32_tp_work_wait"

///|
#borrow(h)
extern "C" fn tp_work_close_ffi(h : TpHandle) -> Unit = "win32_tp_work_close"

///|
extern "C" fn tp_timer_create_ffi(slot : UInt64) -> TpHandle = "win32_tp_timer_create"

///|
#borrow(h)
extern "C" fn tp_timer_set_ffi(
  h : TpHandle,
  due_ms : UInt32,
  period_ms : UInt32,
) -> Unit = "win32_tp_timer_set"

///|
#borrow(h)
extern "C" fn tp_timer_shutdown_ffi(h : TpHandle) -> Unit = "win32_tp_timer_shutdown"

///|
extern "C" fn tp_pop_dropped_slot_ffi() -> UInt64 = "win32_tp_pop_dropped_slot"

///|
fn tp_drain_dropped_slots() -> Unit {
  while true {
    let slot = tp_pop_dropped_slot_ffi()
    if slot == 0UL {
      break
    }
    tp_slots.remove(slot)
  }
}

///|
/// Runs on a pool thread with the GIL held (`op == 0`: run callback).
fn tp_dispatch(slot : UInt64, op : Int32) -> Unit {
  if op < 0 {
    tp_slots.remove(slot)
    return
  }
  match tp_slots.get(slot) {
    Some(f) => f()
    None => ()
  }
}

///|
fn tp_register(f : ThreadpoolCallback) -> UInt64 {
  tp_drain_dropped_slots()
  if !tp_bound.val {
    tp_bound.val = true
    tp_bind_dispatch_ffi(fn(slot, op) { tp_dispatch(slot, op) })
  }
  let id = tp_next_id.val
  tp_next_id.val = id + 1UL
  tp_slots[id] = f
  id
}

///|
/// Registered work/timer closures not yet closed (0 = no leaks).
pub fn live_threadpool_callbacks() -> Int32 {
  tp_drain_dropped_slots()
  tp_slots.length()
}

///|
/// A `TP_WORK` object (default process pool) bound to a MoonBit closure.
/// `submit()` may be called any number of times; each submission runs the
/// closure once on a pool thread. Dropping an unclosed `ThreadpoolWork`
/// cancels and closes the underlying handle via its Perceus finalizer.
pub struct ThreadpoolWork {
  slot : UInt64
  ptr : Ref[UInt64]
  priv handle : TpHandle
}

///|
/// `CreateThreadpoolWork`. Raises `Win32ErrorCode(GetLastError())` on failure
/// (the closure is dropped, never run).
pub fn ThreadpoolWork::new(
  f : ThreadpoolCallback,
) -> ThreadpoolWork raise @Win32Runtime.Win32Failure {
  let slot = tp_register(f)
  let handle = tp_work_create_ffi(slot)
  let ptr = tp_box_raw_ffi(handle)
  if ptr == 0UL {
    let err = @Win32Runtime.get_last_error()
    tp_slots.remove(slot)
    @Win32Runtime.raise_win32_error(err)
  }
  { slot, ptr: { val: ptr, }, handle, }
}

///|
/// `SubmitThreadpoolWork`. Raises `ERROR_INVALID_HANDLE` after `close()`.
pub fn ThreadpoolWork::submit(
  self : ThreadpoolWork,
) -> Unit raise @Win32Runtime.Win32Failure {
  if self.ptr.val == 0UL {
    @Win32Runtime.raise_win32_error(6U)
  }
  tp_work_submit_ffi(self.handle)
}

///|
/// `WaitForThreadpoolWorkCallbacks` with the GIL released: blocks until every
/// submitted callback has finished (`cancel_pending`: drop not-yet-started
/// ones instead). No-op after `close()`.
pub fn ThreadpoolWork::wait(
  self : ThreadpoolWork,
  cancel_pending~ : Bool = false,
) -> Unit {
  if self.ptr.val != 0UL {
    tp_work_wait_ffi(self.handle, if cancel_pending { 1 } else { 0 })
  }
}

///|
/// Wait for outstanding callbacks (GIL released), `CloseThreadpoolWork` and
/// free the registration slot. Idempotent.
pub fn ThreadpoolWork::close(self : ThreadpoolWork) -> Unit {
  if self.ptr.val != 0UL {
    tp_work_close_ffi(self.handle)
    self.ptr.val = 0UL
    tp_slots.remove(self.slot)
  }
}

///|
/// Create a work item for `f` and submit it once. Close the returned item
/// (waits for the callback) when done.
pub fn submit_work(
  f : ThreadpoolCallback,
) -> ThreadpoolWork raise @Win32Runtime.Win32Failure {
  let w = ThreadpoolWork::new(f)
  w.submit()
  w
}

///|
/// A `TP_TIMER` object (default process pool) bound to a MoonBit closure.
/// Dropping an unclosed `ThreadpoolTimer` cancels and closes the underlying
/// handle via its Perceus finalizer.
pub struct ThreadpoolTimer {
  slot : UInt64
  ptr : Ref[UInt64]
  priv handle : TpHandle
}

///|
/// `CreateThreadpoolTimer` + `SetThreadpoolTimer`: first fires `due_ms`
/// from now, then every `period_ms` (`0` = one-shot). Raises on failure.
pub fn ThreadpoolTimer::new(
  f : ThreadpoolCallback,
  due_ms : UInt32,
  period_ms : UInt32,
) -> ThreadpoolTimer raise @Win32Runtime.Win32Failure {
  let slot = tp_register(f)
  let handle = tp_timer_create_ffi(slot)
  let ptr = tp_box_raw_ffi(handle)
  if ptr == 0UL {
    let err = @Win32Runtime.get_last_error()
    tp_slots.remove(slot)
    @Win32Runtime.raise_win32_error(err)
  }
  tp_timer_set_ffi(handle, due_ms, period_ms)
  { slot, ptr: { val: ptr, }, handle, }
}

///|
/// Re-arm the timer (`SetThreadpoolTimer`). Raises `ERROR_INVALID_HANDLE`
/// after `close()`.
pub fn ThreadpoolTimer::reset(
  self : ThreadpoolTimer,
  due_ms : UInt32,
  period_ms : UInt32,
) -> Unit raise @Win32Runtime.Win32Failure {
  if self.ptr.val == 0UL {
    @Win32Runtime.raise_win32_error(6U)
  }
  tp_timer_set_ffi(self.handle, due_ms, period_ms)
}

///|
/// Cancel the timer, wait (GIL released) for running callbacks, drop pending
/// ones, `CloseThreadpoolTimer` and free the slot. Idempotent.
pub fn ThreadpoolTimer::close(self : ThreadpoolTimer) -> Unit {
  if self.ptr.val != 0UL {
    tp_timer_shutdown_ffi(self.handle)
    self.ptr.val = 0UL
    tp_slots.remove(self.slot)
  }
}
