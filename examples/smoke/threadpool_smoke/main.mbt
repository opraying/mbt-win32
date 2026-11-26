///|
/// Thread pool, timers & GIL-aware waits smoke:
/// - 8 `@Threadpoolapiset.submit_work` items increment a shared counter; the
///   8th signals an `@Synchapi.Event`; main waits GIL-released (5 s timeout).
/// - A periodic `ThreadpoolTimer` (20 ms) fires >= 3 times while main
///   `sleep_ms(200)`s (GIL released).
/// - `sleep_ms` while a `spawn_thread` worker runs no longer deadlocks;
///   `wait_any` / `wait_all` / timeouts decode correctly.
/// - Asserts 0 live callbacks, threads and handles.

///|
#cfg(platform="windows")
fn run_smoke() -> Unit raise @Win32Runtime.Win32Failure {
  // 1. Thread pool work items + Event.
  let done = @Synchapi.Event::new(true, false)
  let counter : Ref[Int32] = { val: 0, }
  let works : Array[@Threadpoolapiset.ThreadpoolWork] = []
  for _ in 0..<8 {
    works.push(
      @Threadpoolapiset.submit_work(fn() {
        counter.val += 1
        if counter.val == 8 {
          done.set() catch {
            e => abort("Event::set in work item: \{e}")
          }
        }
      }),
    )
  }
  if !@Win32Runtime.gil_held() {
    abort("submit_work did not adopt the GIL")
  }
  let signaled = done.wait(5000U)
  for w in works {
    w.close()
  }
  if !signaled || counter.val != 8 {
    abort("work items: signaled=\{signaled} counter=\{counter.val}")
  }

  // Reused work object: submit 3x, wait for all callbacks.
  let reuse : Ref[Int32] = { val: 0, }
  let rw = @Threadpoolapiset.ThreadpoolWork::new(fn() { reuse.val += 1 })
  rw.submit()
  rw.submit()
  rw.submit()
  rw.wait()
  rw.close()
  rw.close() // idempotent
  if reuse.val != 3 {
    abort("reused work: \{reuse.val}")
  }

  // 2. Periodic thread pool timer.
  let ticks : Ref[Int32] = { val: 0, }
  let timer = @Threadpoolapiset.ThreadpoolTimer::new(
    fn() { ticks.val += 1 },
    10U,
    20U,
  )
  @Synchapi.sleep_ms(200U)
  timer.close()
  let after_close = ticks.val
  @Synchapi.sleep_ms(60U)
  if ticks.val < 3 || ticks.val != after_close {
    abort("timer: ticks=\{ticks.val} after_close=\{after_close}")
  }

  // 3. sleep_ms while a spawn_thread worker runs (used to deadlock).
  let flag : Ref[Bool] = { val: false, }
  let t = @Win32Runtime.spawn_thread(fn() {
    @Synchapi.sleep_ms(5U) // workers may sleep GIL-released too
    flag.val = true
    7U
  })
  let mut spins = 0
  while !flag.val && spins < 250 {
    @Synchapi.sleep_ms(20U)
    spins += 1
  }
  let code = @Win32Runtime.join_thread(t)
  ignore(t.close())
  if !flag.val || code != 7U {
    abort("sleep_ms vs spawn_thread: flag=\{flag.val} code=\{code}")
  }

  // 4. wait_any / wait_all / timeouts.
  let e1 = @Synchapi.Event::new(true, false)
  let e2 = @Synchapi.Event::new(false, false)
  let hs = [e1.handle(), e2.handle()]
  let r_timeout = @Synchapi.wait_any(hs, 10U)
  e2.set()
  let r_any = @Synchapi.wait_any(hs, 1000U) // auto-reset e2 consumed
  let r_one = @Synchapi.wait_one(e2.handle(), 0U)
  e1.set()
  e2.set()
  let r_all = @Synchapi.wait_all(hs, 1000U)
  e1.reset()
  let r_reset = e1.wait(0U)
  // Worker signals e1 while main blocks in wait_one.
  let t2 = @Win32Runtime.spawn_thread(fn() {
    e1.set() catch {
      _ => return 1U
    }
    0U
  })
  let r_cross = @Synchapi.wait_one(e1.handle(), 5000U)
  let code2 = @Win32Runtime.join_thread(t2)
  ignore(t2.close())
  let bad = try {
    let _ = @Synchapi.wait_any([], 0U)
    false
  } catch {
    @Win32Runtime.Win32ErrorCode(87U) => true
    _ => false
  }
  e1.close()
  e2.close()
  done.close()
  done.close() // idempotent
  if r_timeout != @Synchapi.TimedOut ||
    r_any != @Synchapi.Signaled(1) ||
    r_one != @Synchapi.TimedOut ||
    r_all != @Synchapi.Signaled(0) ||
    r_reset ||
    r_cross != @Synchapi.Signaled(0) ||
    code2 != 0U ||
    !bad {
    abort(
      "waits: timeout=\{r_timeout} any=\{r_any} one=\{r_one} all=\{r_all} reset=\{r_reset} cross=\{r_cross} code2=\{code2} bad=\{bad}",
    )
  }

  // 5. Leak counters.
  let cbs = @Threadpoolapiset.live_threadpool_callbacks()
  let threads = @Win32Runtime.live_threads()
  let handles = @Win32Runtime.live_handles()
  if cbs != 0 || threads != 0 || handles != 0L {
    abort("leaks: callbacks=\{cbs} threads=\{threads} handles=\{handles}")
  }
  println(
    "threadpool_smoke ok: work=\{counter.val} reuse=\{reuse.val} timer_ticks=\{ticks.val} sleep_spins=\{spins} waits=ok callbacks=\{cbs} threads=\{threads} handles=\{handles}",
  )
}

///|
#cfg(platform="windows")
fn main {
  run_smoke() catch {
    e => abort("threadpool_smoke failed: \{e}")
  }
}

///|
#cfg(not(platform="windows"))
fn main {
  let _ = @Win32Runtime.null_ptr()
  let _ = @Synchapi.INFINITE_WAIT
  let _ = @Synchapi.TimedOut
  let _ = @Threadpoolapiset.WIN32_PACKAGE
  let _ = @Threadpoolapiset.live_threadpool_callbacks()
  println(
    "threadpool_smoke: run on Windows (MSVC + vcvars64) for thread pool work/timers + GIL-aware waits",
  )
}
