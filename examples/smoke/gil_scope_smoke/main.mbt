///|
/// Scoped GIL ownership smoke. The lock is held while callback sources are live.
///
/// On Windows 11 x64 + MSVC, after each stage the main thread must no longer
/// own the GIL (`gil_held() == false`, `gil_sources() == 0`):
/// 1. `spawn_thread` worker -> `join_thread` (adopted while live).
/// 2. Thread pool batch (8 `submit_work` items + Event) and a one-shot
///    `ThreadpoolTimer`, each closed.
/// 3. `PropertySet` MapChanged delegate (synchronous Invoke) -> `remove()`.
/// 4. `with_threads`: ownership kept across two workers + a pool item, given
///    back on exit (nested scope included).
/// 5. Plain Sys `@Synchapi.sleep` while unowned.
/// Asserts 0 leaked handles / threads / pool callbacks / COM / delegates.

///|
#cfg(platform="windows")
fn check_released(stage : String) -> Unit {
  let held = @Win32Runtime.gil_held()
  let adopted = @Win32Runtime.gil_adopted()
  let sources = @Win32Runtime.gil_sources()
  if held || adopted || sources != 0L {
    abort(
      "\{stage}: GIL still owned (held=\{held} adopted=\{adopted} sources=\{sources})",
    )
  }
}

///|
#cfg(platform="windows")
fn expect(cond : Bool, what : String) -> Unit {
  if !cond {
    abort("check failed: " + what)
  }
}

///|
#cfg(platform="windows")
fn stage_worker() -> UInt32 raise @Win32Runtime.Win32Failure {
  check_released("start")
  let saw_gil : Ref[Bool] = { val: false, }
  let t = @Win32Runtime.spawn_thread(fn() {
    saw_gil.val = @Win32Runtime.gil_held()
    41U + 1U
  })
  expect(@Win32Runtime.gil_held(), "spawn_thread adopts the GIL")
  expect(@Win32Runtime.gil_sources() == 1L, "worker is one source")
  let code = @Win32Runtime.join_thread(t)
  ignore(t.close())
  expect(saw_gil.val, "worker ran with the GIL held")
  check_released("after join_thread")
  code
}

///|
#cfg(platform="windows")
fn stage_threadpool() -> (Int32, Int32) raise @Win32Runtime.Win32Failure {
  let done = @Synchapi.Event::new(true, false)
  defer done.close()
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
  expect(@Win32Runtime.gil_held(), "submit_work adopts the GIL")
  expect(@Win32Runtime.gil_sources() == 8L, "8 work sources")
  let signaled = done.wait(5000U)
  for i, w in works {
    w.close()
    if i < 7 {
      expect(@Win32Runtime.gil_held(), "still owned while items remain")
    }
  }
  expect(signaled && counter.val == 8, "work batch ran: \{counter.val}")
  check_released("after thread pool batch")
  let ticks : Ref[Int32] = { val: 0, }
  let timer = @Threadpoolapiset.ThreadpoolTimer::new(
    fn() { ticks.val += 1 },
    5U,
    0U,
  )
  let mut spins = 0
  while ticks.val == 0 && spins < 250 {
    @Synchapi.sleep_ms(10U)
    spins += 1
  }
  timer.close()
  expect(ticks.val == 1, "one-shot timer fired once: \{ticks.val}")
  check_released("after thread pool timer")
  (counter.val, ticks.val)
}

///|
#cfg(platform="windows")
fn stage_delegate() -> Int32 raise @Win32Runtime.Win32Failure {
  @Roapi.ro_init_mta()
  defer @Roapi.ro_uninit()
  let ps = @WinRT.PropertySet::new()
  defer ps.release()
  let events : Array[@WinRT.MapChangedEvent] = []
  let reg = ps.add_map_changed(ev => events.push(ev))
  expect(@Win32Runtime.gil_held(), "delegate adopts the GIL")
  expect(@Win32Runtime.gil_sources() == 1L, "delegate is one source")
  ignore(ps.insert_int32("a", 1))
  ignore(ps.insert_int32("b", 2))
  ignore(ps.remove("a"))
  reg.remove()
  check_released("after MapChanged remove")
  // Events after removal never reach MoonBit; ownership stays released.
  ignore(ps.insert_int32("late", 3))
  check_released("after late insert")
  expect(events.length() == 3, "3 MapChanged events: \{events.length()}")
  events.length()
}

///|
#cfg(platform="windows")
fn stage_scope() -> Int32 raise @Win32Runtime.Win32Failure {
  let total : Ref[Int32] = { val: 0, }
  let n = @Win32Runtime.with_threads(fn() raise @Win32Runtime.Win32Failure {
    for i in 1..<=2 {
      let t = @Win32Runtime.spawn_thread(fn() {
        total.val += i
        0U
      })
      ignore(@Win32Runtime.join_thread(t))
      ignore(t.close())
      expect(@Win32Runtime.gil_held(), "scope keeps the GIL after a worker")
    }
    let w = @Threadpoolapiset.submit_work(fn() { total.val += 10 })
    w.close()
    let inner = @Win32Runtime.with_threads(fn() { @Win32Runtime.gil_sources() })
    expect(inner == 2L, "nested scope counted: \{inner}")
    expect(@Win32Runtime.gil_sources() == 1L, "only the outer scope left")
    total.val
  })
  expect(n == 13, "scope work total: \{n}")
  check_released("after with_threads")
  n
}

///|
#cfg(platform="windows")
fn run_smoke() -> Unit raise @Win32Runtime.Win32Failure {
  let code = stage_worker()
  let (work, ticks) = stage_threadpool()
  let events = stage_delegate()
  let scope_total = stage_scope()
  // Plain Sys Sleep while nobody owns the GIL.
  let t0 = @Sysinfoapi.get_tick_count64()
  @Synchapi.sleep(20U)
  let slept = @Sysinfoapi.get_tick_count64() - t0
  check_released("after Sys sleep")
  let handles = @Win32Runtime.live_handles()
  let threads = @Win32Runtime.live_threads()
  let cbs = @Threadpoolapiset.live_threadpool_callbacks()
  let com = @Win32Runtime.live_com_ptrs()
  let delegates = @WinRT.live_event_delegates()
  let slots = @WinRT.live_event_handlers()
  if handles != 0L ||
    threads != 0 ||
    cbs != 0 ||
    com != 0L ||
    delegates != 0L ||
    slots != 0 {
    abort(
      "leaks: handles=\{handles} threads=\{threads} callbacks=\{cbs} com=\{com} delegates=\{delegates} slots=\{slots}",
    )
  }
  println(
    "gil_scope_smoke ok: worker=\{code} work=\{work} timer=\{ticks} map_changed=\{events} scope_total=\{scope_total} sys_sleep=\{slept >= 10UL} held=false sources=0 handles=0 threads=0 callbacks=0 com=0 delegates=0",
  )
}

///|
#cfg(platform="windows")
fn main {
  run_smoke() catch {
    e => abort("gil_scope_smoke failed: \{e}")
  }
}

///|
#cfg(not(platform="windows"))
fn main {
  let _ = @Synchapi.INFINITE_WAIT
  let _ = @Threadpoolapiset.live_threadpool_callbacks()
  let _ = @WinRT.live_event_handlers()
  let _ = @Roapi.ro_uninit
  let _ = @Sysinfoapi.WIN32_PACKAGE
  let scoped = @Win32Runtime.with_threads(fn() { @Win32Runtime.gil_held() })
  println(
    "gil_scope_smoke: run on Windows (MSVC + vcvars64); host scope check held_inside=\{scoped} held_after=\{@Win32Runtime.gil_held()} sources=\{@Win32Runtime.gil_sources()}",
  )
}
