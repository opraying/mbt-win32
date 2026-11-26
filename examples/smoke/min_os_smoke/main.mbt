///|
/// Minimum-OS target (BUILD.md "Minimum OS target"; windows-target.toml).
///
/// On Windows 11 x64 + MSVC:
/// - `os_build()` (RtlGetVersion, cached) is at least the floor
///   `min_os_build()` (17763 by default)
/// - `require_os_build` above the running build raises `RequiresWindows`
///   (code 1150, ERROR_OLD_WIN_VERSION) with a readable message
/// - `export_available`: a real export, a fake export and a missing DLL
/// - the lazily bound `GetNetworkConnectivityHint` (Windows 10 2004, newer
///   than the floor, so never imported statically) resolves and runs
/// - `ApiInformation.IsApiContractPresent` (vtable slot 14) for present,
///   absent and unknown contracts, and the generated WinRT guard in
///   `storage_file_statics2()` (UniversalApiContract v10)
/// - per-call cost of each guard
///
/// On other hosts: guards never raise (`os_build() == 99999`).

///|
#cfg(platform="windows")
fn ns_per_op(t0 : Int64, t1 : Int64, n : Int32) -> Int64 {
  (t1 - t0) / n.to_int64()
}

///|
#cfg(platform="windows")
fn run() -> Unit raise @Win32Runtime.Win32Failure {
  let build = @Win32Runtime.os_build()
  let floor = @Win32Runtime.min_os_build()
  if build < floor {
    abort("running build \{build} is below the floor \{floor}")
  }
  // A guard above the running build raises RequiresWindows.
  let msg = try {
    @Win32Runtime.require_os_build(build + 1, api="FutureApi")
    "no raise"
  } catch {
    @Win32Runtime.RequiresWindows(api, need, have) as e => {
      if api != "FutureApi" ||
        need != build + 1 ||
        have != build ||
        e.code() != 1150U {
        abort("RequiresWindows fields: \{e}")
      }
      e.to_string()
    }
    e => abort("unexpected: \{e}")
  }
  if !msg.contains("needs Windows build") {
    abort("require_os_build: \{msg}")
  }
  @Win32Runtime.require_os_build(floor, api="FloorApi")
  // Export probes (the same GetProcAddress path the lazy bindings use).
  if !@Win32Runtime.export_available("kernel32.dll", "GetTickCount64") ||
    @Win32Runtime.export_available("kernel32.dll", "Win32NoSuchExportForTest") ||
    @Win32Runtime.export_available("no-such-dll-for-test.dll", "Foo") ||
    !@Win32Runtime.export_available(
      "iphlpapi.dll", "GetNetworkConnectivityHint",
    ) {
    abort("export_available mismatch")
  }
  // Lazily bound Win32 API newer than the floor.
  let hint = Bytes::make(16, b'\x00')
  @Netioapi.get_network_connectivity_hint(hint)
  // WinRT contract checks.
  let uac = "Windows.Foundation.UniversalApiContract"
  // Before RoInitialize: the query joins the MTA by itself.
  let got = [
    @Win32Runtime.api_contract_present(uac, 7),
    @Win32Runtime.api_contract_present(uac, 10),
    @Win32Runtime.api_contract_present(uac, 999),
    @Win32Runtime.api_contract_present("Contoso.NoSuchContract", 1),
  ]
  if got != [true, true, false, false] {
    abort(
      "api_contract_present mismatch: \{got.map(b => b.to_string()).join(",")}",
    )
  }
  let contract_msg = try {
    @Win32Runtime.require_api_contract(uac, 999, 99999, api="Test.IFuture")
    "no raise"
  } catch {
    e => e.to_string()
  }
  if !contract_msg.contains("Test.IFuture") {
    abort("require_api_contract: \{contract_msg}")
  }
  // Generated WinRT guard (IStorageFileStatics2 is UniversalApiContract v10).
  @Roapi.ro_init_mta()
  let st = @Windows_Storage.storage_file_statics2()
  st.release()
  @Roapi.ro_uninit()
  // Guard costs.
  let n = 1_000_000
  let t0 = @Win32Runtime.monotonic_now_ns()
  let mut acc = 0
  for _ in 0..<n {
    acc += @Win32Runtime.os_build() & 1
  }
  let t1 = @Win32Runtime.monotonic_now_ns()
  for _ in 0..<n {
    if @Win32Runtime.api_contract_present(uac, 10) {
      acc += 1
    }
  }
  let t2 = @Win32Runtime.monotonic_now_ns()
  let m = 20_000
  for _ in 0..<m {
    @Netioapi.get_network_connectivity_hint(hint)
  }
  let t3 = @Win32Runtime.monotonic_now_ns()
  for _ in 0..<m {
    acc += @Netioapi.get_current_thread_compartment_id().reinterpret_as_int() &
      1
  }
  let t4 = @Win32Runtime.monotonic_now_ns()
  println(
    "min_os_smoke ok: os_build=\{build} floor=\{floor} requires=\"\{msg.split("\n").next().unwrap_or("")}\" lazy GetNetworkConnectivityHint ok contracts ok storage_file_statics2 ok | os_build_ns=\{ns_per_op(t0, t1, n)} contract_cached_ns=\{ns_per_op(t1, t2, n)} lazy_hint_ns=\{ns_per_op(t2, t3, m)} static_iphlpapi_ns=\{ns_per_op(t3, t4, m)} (acc=\{acc % 2})",
  )
}

///|
#cfg(not(platform="windows"))
fn run() -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.require_os_build(26100, api="HostApi")
  if @Win32Runtime.export_available("kernel32.dll", "GetTickCount64") {
    abort("export_available on host")
  }
  println(
    "min_os_smoke: run on Windows (MSVC + vcvars64); host guards pass (os_build=\{@Win32Runtime.os_build()} floor=\{@Win32Runtime.min_os_build()})",
  )
}

///|
fn main {
  run() catch {
    e => abort("min_os_smoke failed: \{e}")
  }
}
