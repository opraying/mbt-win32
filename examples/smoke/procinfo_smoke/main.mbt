///|
/// Process / system / environment / token introspection smoke:
/// - Toolhelp32 process + module walk, image path, memory counters
/// - GlobalMemoryStatusEx, registry OS version, host/user name, times, drives
/// - Environment set/get/expand/vars, current dir, argv split
/// - Token elevation + user SID string; asserts 0 leaked handles.

///|
#cfg(platform="windows")
fn ends_with_ci(s : String, suffix : String) -> Bool {
  let a = s.to_lower()
  let b = suffix.to_lower()
  a.length() >= b.length() && a.has_suffix(b)
}

///|
#cfg(platform="windows")
fn check(cond : Bool, what : String) -> Unit {
  if !cond {
    abort("procinfo_smoke failed: \{what}")
  }
}

///|
#cfg(platform="windows")
fn run_smoke() -> Unit {
  try {
    let base_handles = @Win32Runtime.live_handles()
    // 1. Processes
    let pid = @Processthreadsapi.current_process_id()
    let procs = @Tlhelp32.list_processes()
    check(procs.length() > 1, "list_processes returned \{procs.length()}")
    let image = @Psapi.process_image_path(pid)
    check(ends_with_ci(image, ".exe"), "image path \{image}")
    let mut me : @Tlhelp32.ProcessInfo? = None
    for p in procs {
      if p.pid == pid {
        me = Some(p)
      }
    }
    let me = match me {
      Some(p) => p
      None => abort("procinfo_smoke failed: pid \{pid} not in list_processes")
    }
    check(me.threads >= 1U, "thread count")
    check(
      ends_with_ci(image, "\\" + me.exe_name),
      "exe_name \{me.exe_name} vs image \{image}",
    )
    let mem = @Psapi.process_memory(pid)
    check(mem.working_set > 0UL, "working_set")
    let mods = @Tlhelp32.list_modules(pid)
    let mut ntdll = false
    let mut kernel32 = false
    for m in mods {
      let n = m.name.to_lower()
      if n == "ntdll.dll" {
        ntdll = true
      }
      if n == "kernel32.dll" {
        kernel32 = true
      }
    }
    check(ntdll && kernel32, "modules ntdll=\{ntdll} kernel32=\{kernel32}")

    // 2. System
    let ms = @Sysinfoapi.memory_status()
    check(
      ms.total_phys > 0UL &&
      ms.avail_phys <= ms.total_phys &&
      ms.load_percent <= 100U,
      "memory_status",
    )
    let os = @Sysinfoapi.os_version()
    check(os.major >= 10U, "os major \{os.major}")
    let host = @Sysinfoapi.computer_name()
    check(host.length() > 0, "computer_name")
    let user = @Winbase.user_name()
    check(user.length() > 0, "user_name")
    let times = @Processthreadsapi.system_times()
    check(times.kernel >= times.idle, "system_times")
    check(@Sysinfoapi.uptime_ms() > 0UL, "uptime_ms")
    let drives = @Fileapi.logical_drives()
    check(drives.length() > 0, "logical_drives")
    check(@Fileapi.logical_drive_mask() != 0U, "logical_drive_mask")
    let disk = @Fileapi.disk_free(drives[0])
    check(disk.total > 0UL && disk.total_free <= disk.total, "disk_free")

    // 3. Environment
    @Processenv.env_set("MBT_PROCINFO_SMOKE", "hello-env")
    check(
      @Processenv.env_get("MBT_PROCINFO_SMOKE") == Some("hello-env"),
      "env_get after env_set",
    )
    let expanded = @Processenv.expand_env("<%MBT_PROCINFO_SMOKE%>")
    check(expanded == "<hello-env>", "expand_env -> \{expanded}")
    let mut seen = false
    for kv in @Processenv.env_vars() {
      if kv.0 == "MBT_PROCINFO_SMOKE" && kv.1 == "hello-env" {
        seen = true
      }
    }
    check(seen, "env_vars contains MBT_PROCINFO_SMOKE")
    @Processenv.env_remove("MBT_PROCINFO_SMOKE")
    check(@Processenv.env_get("MBT_PROCINFO_SMOKE") is None, "env_remove")
    let cwd = @Processenv.current_dir()
    @Processenv.set_current_dir(cwd)
    check(@Processenv.current_dir() == cwd, "current_dir roundtrip")
    check(@Processenv.command_line().length() > 0, "command_line")
    let argv = @Shellapi.command_line_args()
    check(argv.length() >= 1 && argv[0].length() > 0, "argv[0]")
    let split = @Shellapi.split_command_line("prog.exe \"a b\" c")
    check(
      split.length() == 3 && split[1] == "a b" && split[2] == "c",
      "split_command_line",
    )

    // 4. Token
    let elevated = @Securitybaseapi.is_elevated()
    let sid = @Securitybaseapi.current_user_sid()
    check(sid.has_prefix("S-1-"), "sid \{sid}")

    let leaked = @Win32Runtime.live_handles() - base_handles
    check(leaked == 0L, "leaked handles \{leaked}")
    println(
      "procinfo_smoke ok: procs=\{procs.length()} exe=\{me.exe_name} modules=\{mods.length()} ws_kb=\{mem.working_set / 1024UL} os=\{os.major}.\{os.minor}.\{os.build}.\{os.ubr} mem_load=\{ms.load_percent}% drives=\{drives.length()} argc=\{argv.length()} elevated=\{elevated} sid_prefix=\{sid.has_prefix("S-1-5-")} live_handles=\{@Win32Runtime.live_handles()}",
    )
  } catch {
    e => abort("procinfo_smoke failed: \{e}")
  }
}

///|
#cfg(not(platform="windows"))
fn run_smoke() -> Unit {
  let _ = @Win32Runtime.null_ptr()
  let _ = @Tlhelp32.WIN32_PACKAGE
  let _ = @Psapi.WIN32_PACKAGE
  let _ = @Processthreadsapi.WIN32_PACKAGE
  let _ = @Sysinfoapi.WIN32_PACKAGE
  let _ = @Winbase.WIN32_PACKAGE
  let _ = @Fileapi.WIN32_PACKAGE
  let _ = @Processenv.WIN32_PACKAGE
  let _ = @Shellapi.WIN32_PACKAGE
  let _ = @Securitybaseapi.WIN32_PACKAGE
  println(
    "procinfo_smoke: run on Windows (MSVC + vcvars64) for process/system/env/token introspection",
  )
}

///|
fn main {
  run_smoke()
}
