///|
/// Read-only admin / diagnostics smoke:
/// - Service Control Manager: enumerate services, query EventLog status + config
/// - Event log: newest 5 System events (XML + provider / id / time)
/// - PDH: CPU % and available memory MB
/// - Asserts 0 leaked handles (OwnedHandle, SC, EVT, PDH counters).

///|
#cfg(platform="windows")
fn check(cond : Bool, what : String) -> Unit {
  if !cond {
    abort("admin_smoke failed: \{what}")
  }
}

///|
/// `ERROR_ACCESS_DENIED` -> None (logged), any other failure aborts.
#cfg(platform="windows")
fn[T] allow_denied(
  what : String,
  f : () -> T raise @Win32Runtime.Win32Failure,
) -> T? {
  Some(f()) catch {
    @Win32Runtime.Win32ErrorCode(5U) => {
      println("admin_smoke: \{what}: access denied (skipped)")
      None
    }
    e => abort("admin_smoke failed: \{what}: \{e}")
  }
}

///|
#cfg(platform="windows")
fn run_smoke() -> Unit {
  let base_handles = @Win32Runtime.live_handles()

  // 1. Services
  let mut svc_summary = "services=denied"
  match
    allow_denied("services", fn() raise @Win32Runtime.Win32Failure {
      let scm = @Winsvc.ServiceManager::open()
      defer (scm.close() catch { _ => () })
      let services = scm.list_services()
      let status = scm.query_service("EventLog")
      (services, status)
    }) {
    Some((services, status)) => {
      check(services.length() > 10, "list_services count \{services.length()}")
      let mut running = ""
      for s in services {
        if (s.name == "EventLog" || s.name == "Winmgmt") &&
          s.state == @Winsvc.SERVICE_RUNNING &&
          s.pid > 0U &&
          running != "EventLog" {
          running = s.name
        }
      }
      check(running != "", "EventLog/Winmgmt RUNNING with pid > 0 not found")
      check(
        status.state == @Winsvc.SERVICE_RUNNING,
        "EventLog state \{status.state}",
      )
      check(status.pid > 0U, "EventLog pid")
      check(status.binary_path.length() > 0, "EventLog binary path empty")
      check(status.display_name.length() > 0, "EventLog display name empty")
      let start = @Winsvc.service_start_type_name(status.start_type)
      check(
        !start.has_prefix("UNKNOWN"),
        "EventLog start type \{status.start_type}",
      )
      // Missing service surfaces as ERROR_SERVICE_DOES_NOT_EXIST (1060).
      let missing = try {
        ignore(@Winsvc.query_service("mbt-no-such-service-xyz"))
        0U
      } catch {
        @Win32Runtime.Win32ErrorCode(c) => c
        _ => 1U
      }
      check(missing == 1060U, "missing service error \{missing}")
      svc_summary = "services=\{services.length()} \{running}=\{@Winsvc.service_state_name(@Winsvc.SERVICE_RUNNING)} eventlog_pid=\{status.pid} start=\{start} bin=\{status.binary_path.length() > 0}"
    }
    None => ()
  }
  check(
    @Winsvc.live_sc_handles() == 0L,
    "leaked SC handles \{@Winsvc.live_sc_handles()}",
  )

  // 2. Event log
  let mut evt_summary = "events=denied"
  match
    allow_denied("events", fn() raise @Win32Runtime.Win32Failure {
      @Winevt.query_events("System", max=5)
    }) {
    Some(events) => {
      check(events.length() == 5, "System events \{events.length()}")
      let mut prev = 0xFFFFFFFFFFFFFFFFUL
      for e in events {
        check(e.provider.length() > 0, "event provider empty")
        check(e.xml.has_prefix("<Event "), "event xml prefix")
        check(e.xml.has_suffix("</Event>"), "event xml suffix")
        check(e.xml.contains(e.provider), "xml lacks provider \{e.provider}")
        check(e.xml.contains("<EventID"), "xml lacks EventID")
        check(e.time_created > 0UL, "time_created")
        check(e.record_id < prev, "reverse order \{e.record_id} !< \{prev}")
        prev = e.record_id
      }
      let first = events[0]
      evt_summary = "events=\{events.length()} newest=\{first.provider}#\{first.event_id} rec=\{first.record_id}"
    }
    None => ()
  }
  check(
    @Winevt.live_evt_handles() == 0L,
    "leaked EVT handles \{@Winevt.live_evt_handles()}",
  )

  // 3. Performance counters
  let (cpu, avail_mb) = try {
    let q = @Pdh.PdhQuery::open()
    defer (q.close() catch { _ => () })
    let cpu_c = q.add_english_counter("\\Processor(_Total)\\% Processor Time")
    let mem_c = q.add_english_counter("\\Memory\\Available MBytes")
    q.sample(interval_ms=300U)
    (cpu_c.value_double(), mem_c.value_double())
  } catch {
    e => abort("admin_smoke failed: pdh: \{e}")
  }
  check(cpu >= 0.0 && cpu <= 100.0, "cpu% \{cpu}")
  check(avail_mb > 0.0, "available MB \{avail_mb}")
  check(@Pdh.live_pdh_queries() == 0L, "leaked PDH queries")

  let leaked = @Win32Runtime.live_handles() - base_handles
  check(leaked == 0L, "leaked handles \{leaked}")
  println(
    "admin_smoke ok: \{svc_summary} \{evt_summary} cpu=\{cpu.to_int()}% avail_mb=\{avail_mb.to_int()} live_handles=\{@Win32Runtime.live_handles()}",
  )
}

///|
#cfg(not(platform="windows"))
fn run_smoke() -> Unit {
  let _ = @Win32Runtime.null_ptr()
  let _ = @Winsvc.SERVICE_RUNNING
  let _ = @Winsvc.service_state_name(@Winsvc.SERVICE_RUNNING)
  let _ = @Winsvc.live_sc_handles()
  let _ = @Winevt.EvtQueryReverseDirection
  let _ = @Winevt.live_evt_handles()
  let _ = @Pdh.PDH_FMT_DOUBLE
  let _ = @Pdh.live_pdh_queries()
  println(
    "admin_smoke: run on Windows (MSVC + vcvars64) for services / event log / PDH",
  )
}

///|
fn main {
  run_smoke()
}
