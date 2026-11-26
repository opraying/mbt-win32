///|
/// Number of CPU samples kept for the sparkline.
const HISTORY : Int32 = 60

///|
/// Number of rows in the "top processes" table.
const TOP_N : Int32 = 5

///|
/// One row of the top-processes table.
struct TopProc {
  pid : UInt32
  name : String
  working_set : UInt64
}

///|
/// System sampler: CPU % from `GetSystemTimes` deltas, memory load from
/// `GlobalMemoryStatusEx`, top-N processes by working set (Toolhelp32 walk
/// + `GetProcessMemoryInfo`).
struct Sampler {
  mut prev : @Processthreadsapi.SystemTimes?
  history : Array[Double]
  mut mem : @Sysinfoapi.MemoryStatus?
  mut top : Array[TopProc]
  mut samples : Int32
}

///|
fn Sampler::new() -> Sampler {
  { prev: None, history: [], mem: None, top: [], samples: 0, }
}

///|
fn Sampler::cpu(self : Sampler) -> Double {
  match self.history.last() {
    Some(v) => v
    None => 0.0
  }
}

///|
fn Sampler::mem_load(self : Sampler) -> UInt32 {
  match self.mem {
    Some(m) => m.load_percent
    None => 0U
  }
}

///|
fn sat_sub(a : UInt64, b : UInt64) -> UInt64 {
  if a > b {
    a - b
  } else {
    0UL
  }
}

///|
/// Take one sample. The first call only records the CPU time baseline.
fn Sampler::sample(self : Sampler) -> Unit raise @Win32Runtime.Win32Failure {
  let t = @Processthreadsapi.system_times()
  match self.prev {
    Some(p) => {
      let idle = sat_sub(t.idle, p.idle)
      // kernel time includes idle time.
      let total = sat_sub(t.kernel, p.kernel) + sat_sub(t.user, p.user)
      let cpu = if total == 0UL {
        self.cpu()
      } else {
        let busy = sat_sub(total, idle)
        busy.to_double() * 100.0 / total.to_double()
      }
      self.history.push(if cpu > 100.0 { 100.0 } else { cpu })
      if self.history.length() > HISTORY {
        self.history.remove(0) |> ignore
      }
      self.samples += 1
    }
    None => ()
  }
  self.prev = Some(t)
  self.mem = Some(@Sysinfoapi.memory_status())
  self.top = top_processes(TOP_N)
}

///|
/// Top `n` processes by working set. Processes we may not open (protected,
/// other sessions, exited meanwhile) are skipped.
fn top_processes(n : Int32) -> Array[TopProc] raise @Win32Runtime.Win32Failure {
  let rows : Array[TopProc] = []
  for p in @Tlhelp32.list_processes() {
    if p.pid == 0U {
      continue
    }
    let ws = @Psapi.process_memory(p.pid).working_set catch { _ => continue }
    rows.push({ pid: p.pid, name: p.exe_name, working_set: ws, })
  }
  rows.sort_by((a, b) => b.working_set.compare(a.working_set))
  if rows.length() > n {
    rows.truncate(n)
  }
  rows
}

///|
/// `12.3` (one decimal, rounded).
fn fmt1(d : Double) -> String {
  let t = (d * 10.0 + 0.5).to_int()
  "\{t / 10}.\{t % 10}"
}

///|
/// Human-readable byte size (`MB` below 1 GiB, else `GB` with one decimal).
fn fmt_bytes(b : UInt64) -> String {
  let mib = b / 1048576UL
  if mib < 1024UL {
    "\{mib} MB"
  } else {
    fmt1(b.to_double() / 1073741824.0) + " GB"
  }
}
