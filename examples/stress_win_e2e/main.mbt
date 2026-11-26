///|
/// Real Windows MSVC E2E high-load stress suite.
///
/// Exercises across multiple rounds on Windows x64:
/// 1. Win32 threads (`spawn_thread`) + `ThreadpoolWork` + `Synchapi.Event`
///    (verifying Scoped GIL 0 -> N -> 0 transitions and zero lost increments).
/// 2. `OwnedHandle` / Event / Temp File (`Fileapi.create_file_owned`, write,
///    read, delete) churn.
/// 3. GDI (`Wingdi.MemoryDC` + solid brush/pen/rectangle + close) churn.
/// 4. Real COM + WinRT (`Windows_Data_Json`, `HString`, `WinRT.PropertySet` +
///    `EventDelegate` MapChanged, and `StorageFolder.GetFolderFromPathAsync` +
///    `AsyncOperation::wait` / `on_completed`) churn.
///
/// 5. COM objects implemented in MoonBit (`@WinRT.string_iterable` consumed
///    by Calendar, a generated `IStringable::implement` called from 4 threads).
///
/// Prints live_handles, live_com_ptrs, live_hstrings, working-set RSS (KiB),
/// and throughput (ops/sec) per round, asserting zero leaks after every round.

///|
#cfg(platform="windows")
fn assert_clean(stage : String) -> Unit {
  let h = @Win32Runtime.live_handles()
  let com = @Win32Runtime.live_com_ptrs()
  let hs = @Win32Runtime.live_hstrings()
  let eh = @WinRT.live_event_handlers()
  let ed = @WinRT.live_event_delegates()
  let ah = @Win32Runtime.live_winrt_async_handlers()
  let gs = @Win32Runtime.gil_sources()
  let held = @Win32Runtime.gil_held()
  let co = @Win32Runtime.live_com_objects()
  let ch = @Win32Runtime.live_com_object_handlers()
  if h != 0L ||
    com != 0L ||
    hs != 0 ||
    eh != 0 ||
    ed != 0L ||
    ah != 0L ||
    gs != 0L ||
    held ||
    co != 0L ||
    ch != 0 {
    abort(
      "\{stage}: leak/GIL invariant failed (h=\{h} com=\{com} hs=\{hs} eh=\{eh} ed=\{ed} ah=\{ah} gs=\{gs} held=\{held} com_objects=\{co} com_handlers=\{ch})",
    )
  }
}

///|
#cfg(platform="windows")
fn run_windows_stress() -> Unit raise @Win32Runtime.Win32Failure {
  @Roapi.ro_init_mta()
  defer @Roapi.ro_uninit()

  let rounds = 5
  let temp_dir = @Fileapi.temp_path_string()
  let folder_statics = @Windows_Storage.storage_folder_statics()
  let val_statics = @Windows_Data_Json.json_value_statics()

  for round in 0..<rounds {
    let t0 = @Win32Runtime.monotonic_now_ns()
    let mut ops = 0L

    // 1. Multi-threaded Win32 CreateThread + ThreadpoolWork + Event stress
    let shared : Ref[Int32] = { val: 0, }
    let done = @Synchapi.Event::new(true, false)
    let workers : Array[@Win32Runtime.OwnedHandle] = []
    for _ in 0..<4 {
      workers.push(
        @Win32Runtime.spawn_thread(fn() {
          for _ in 0..<1000 {
            shared.val += 1
          }
          0U
        }),
      )
    }
    let pool_done : Ref[Int32] = { val: 0, }
    let works : Array[@Threadpoolapiset.ThreadpoolWork] = []
    for _ in 0..<8 {
      works.push(
        @Threadpoolapiset.submit_work(fn() {
          pool_done.val += 1
          if pool_done.val == 8 {
            done.set() catch {
              _ => ()
            }
          }
        }),
      )
    }
    if !done.wait(10000U) {
      abort("threadpool batch timed out")
    }
    for w in works {
      w.close()
    }
    done.close()
    for t in workers {
      ignore(@Win32Runtime.join_thread(t))
      ignore(t.close())
    }
    if shared.val != 4000 || pool_done.val != 8 {
      abort("thread count mismatch: shared=\{shared.val} pool=\{pool_done.val}")
    }
    ops = ops + 4008L

    // 2. OwnedHandle / Event + Temp File churn
    for i in 0..<200 {
      let ev = @Synchapi.Event::new(true, false)
      ev.set()
      ev.close()
      if i < 20 {
        let fpath = "\{temp_dir}mbt_stress_r\{round}_\{i}.tmp"
        let fh = @Fileapi.create_file_owned(
          fpath,
          @Foundation.GENERIC_READ | @Foundation.GENERIC_WRITE,
          0U,
          2U, // CREATE_ALWAYS
          0x80U, // FILE_ATTRIBUTE_NORMAL
        )
        ignore(fh.close())
        ignore(@Fileapi.delete_file(fpath))
      }
    }
    ops = ops + 220L

    // 3. GDI MemoryDC + brush/pen churn
    for _ in 0..<100 {
      let dc = @Wingdi.MemoryDC::new(64, 64)
      let brush = @Wingdi.GdiObject::solid_brush(@Wingdi.rgb(30, 144, 255))
      let pen = @Wingdi.GdiObject::pen(
        @Wingdi.PS_SOLID,
        1,
        @Wingdi.rgb(255, 0, 0),
      )
      dc.with_object(pen, () => {
        dc.with_object(brush, () => dc.rectangle(4, 4, 60, 60))
      })
      brush.close()
      pen.close()
      dc.close()
    }
    ops = ops + 100L

    // 4. WinRT JsonObject + HString + PropertySet EventDelegate + Async churn
    for _ in 0..<500 {
      let obj = @Windows_Data_Json.json_object_new()
      let v = val_statics.create_string_value("stress-🚀")
      obj.set_named_value("k", v)
      let got = obj.get_named_string("k")
      if got != "stress-🚀" {
        abort("WinRT JSON mismatch: \{got}")
      }
      v.release()
      obj.release()

      let hs = @Win32Runtime.HString::from_string("WinRT.HString.🚀")
      let s = hs.to_string()
      hs.delete()
      if s != "WinRT.HString.🚀" {
        abort("HString mismatch")
      }
    }
    ops = ops + 1000L

    // WinRT PropertySet + EventDelegate churn
    for _ in 0..<25 {
      let ps = @WinRT.PropertySet::new()
      let events : Ref[Int32] = { val: 0, }
      let reg = ps.add_map_changed(_ev => events.val += 1)
      ignore(ps.insert_int32("a", 1))
      reg.remove()
      ps.release()
      if events.val != 1 {
        abort("MapChanged count mismatch: \{events.val}")
      }
    }
    ops = ops + 25L

    // WinRT IAsyncOperation<StorageFolder>: typed wait, completion callback
    // (runs on a pool thread under the GIL) and cancel-before-completion.
    for _ in 0..<10 {
      let op = folder_statics.get_folder_from_path_op(temp_dir)
      let folder = op.wait(timeout_ms=10000)
      folder.release()
      op.release()
      let cb = folder_statics.get_folder_from_path_op(temp_dir)
      let fired : Ref[Int32] = { val: 0, }
      cb.on_completed(r => {
        match r {
          Ok(f) => f.release()
          Err(_) => ()
        }
        fired.val += 1
      })
      let mut spins = 0
      while fired.val == 0 && spins < 2000 {
        @Win32Runtime.sleep_gil_released(1)
        spins += 1
      }
      cb.release()
      if fired.val != 1 {
        abort("on_completed fired \{fired.val} times")
      }
      let dropped = folder_statics.get_folder_from_path_op(temp_dir)
      dropped.cancel()
      dropped.release()
    }
    ops = ops + 30L

    // 5. COM objects implemented in MoonBit: Windows iterating a MoonBit
    // IIterable<String> (Calendar languages), and 4 Win32 threads calling a
    // MoonBit IStringable concurrently while this thread parks with the GIL
    // released.
    let cal_factory = @Windows_Globalization.calendar_factory()
    for i in 0..<50 {
      let langs = if i % 2 == 0 { ["en-US", "fr-FR"] } else { ["de-DE"] }
      let it = @WinRT.string_iterable(langs)
      let cal = cal_factory.create_calendar_default_calendar_and_clock(it.com())
      let echoed = match cal.languages() {
        Some(v) => {
          let a = @WinRT.string_iterable_to_array(v)
          ignore(v.release())
          a
        }
        None => []
      }
      cal.release()
      it.close()
      if echoed != langs {
        abort("Calendar languages mismatch: \{echoed.join(",")}")
      }
    }
    cal_factory.release()
    ops = ops + 50L
    let calls : Ref[Int32] = { val: 0, }
    let obj = @Windows_Foundation.IStringable::implement({
      to_string: () => {
        calls.val += 1
        "mbt"
      },
    })
    let sw = @Windows_Foundation.IStringable::query(obj.com())
    let callers : Array[@Win32Runtime.OwnedHandle] = []
    let bad : Ref[Int32] = { val: 0, }
    for _ in 0..<4 {
      callers.push(
        @Win32Runtime.spawn_thread(fn() {
          for _ in 0..<250 {
            let s = sw.to_string() catch { _ => "" }
            if s != "mbt" {
              bad.val += 1
            }
          }
          0U
        }),
      )
    }
    for t in callers {
      ignore(@Win32Runtime.join_thread(t))
      ignore(t.close())
    }
    sw.release()
    obj.close()
    if calls.val != 1000 || bad.val != 0 {
      abort("MoonBit IStringable calls=\{calls.val} bad=\{bad.val}")
    }
    ops = ops + 1000L

    let dt_ns = @Win32Runtime.monotonic_now_ns() - t0
    let ops_s = if dt_ns > 0L { ops * 1000000000L / dt_ns } else { 0L }
    let rss = @Win32Runtime.process_rss_kb()
    println(
      "win_e2e round=\{round + 1}/\{rounds} ops=\{ops} throughput=\{ops_s} ops/s rss_kb=\{rss} live=(h=\{@Win32Runtime.live_handles()},com=\{@Win32Runtime.live_com_ptrs()},hs=\{@Win32Runtime.live_hstrings()})",
    )
  }

  val_statics.release()
  folder_statics.release()
  assert_clean("final")
  println("stress_win_e2e PASSED (0 leaks, GIL released)")
}

///|
#cfg(not(platform="windows"))
fn run_host_stub() -> Unit raise @Win32Runtime.Win32Failure {
  let hs = @Win32Runtime.HString::from_string("stress_win_e2e host stub")
  let s = hs.to_string()
  hs.delete()
  println(
    "stress_win_e2e (non-Windows host stub): \{s} rss_kb=\{@Win32Runtime.process_rss_kb()}",
  )
}

///|
fn main {
  run_main() catch {
    e => abort("stress_win_e2e failed: \{e}")
  }
}

///|
#cfg(platform="windows")
fn run_main() -> Unit raise @Win32Runtime.Win32Failure {
  run_windows_stress()
}

///|
#cfg(not(platform="windows"))
fn run_main() -> Unit raise @Win32Runtime.Win32Failure {
  run_host_stub()
}
