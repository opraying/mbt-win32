///|
/// Minimum-OS availability (BUILD.md "Minimum OS target").
///
/// The floor is `windows-target.toml` `min_build` (default 17763, Windows 10
/// 1809). Generated bindings newer than the floor carry a `/// - Since:` doc
/// line and guard themselves: Win32 exports are bound lazily through
/// `GetProcAddress` (never imported statically, so the EXE still loads on the
/// floor) and WinRT types check `ApiInformation.IsApiContractPresent`; both
/// raise `RequiresWindows` instead of crashing.

///|
extern "C" fn win32_os_build_ffi() -> Int32 = "win32_os_build"

///|
extern "C" fn win32_min_os_build_ffi() -> Int32 = "win32_min_os_build"

///|
#borrow(name)
extern "C" fn win32_api_contract_present_ffi(
  name : String,
  major : Int32,
) -> Int32 = "win32_api_contract_present"

///|
#borrow(dll, name)
extern "C" fn win32_export_available_ffi(dll : String, name : String) -> Int32 = "win32_export_available"

///|
/// Whether System32 `dll` exports `name` on the running Windows (the
/// Win32 counterpart of `ApiInformation.IsMethodPresent`; uncached, one
/// `GetModuleHandle`/`LoadLibraryEx` + `GetProcAddress`). Always `false`
/// off Windows.
pub fn export_available(dll : String, name : String) -> Bool {
  win32_export_available_ffi(dll, name) == 1
}

///|
/// The running Windows build number (`RtlGetVersion`, cached after the
/// first call: one C call + load afterwards). On non-Windows hosts it is
/// 99999, so availability guards never raise in host tests.
pub fn os_build() -> Int32 {
  win32_os_build_ffi()
}

///|
/// The configured minimum Windows build (`windows-target.toml`).
pub fn min_os_build() -> Int32 {
  win32_min_os_build_ffi()
}

///|
/// The failure availability guards raise: `api` needs Windows build
/// `build` and this is `os_build()`.
pub fn requires_windows(api : String, build : Int32) -> Win32Failure {
  RequiresWindows(api, build, os_build())
}

///|
/// Raise `RequiresWindows(api, build, os_build())` when the running Windows
/// is older than `build`. Cached: one C call and a compare.
pub fn require_os_build(
  build : Int32,
  api~ : String,
) -> Unit raise Win32Failure {
  if os_build() < build {
    raise requires_windows(api, build)
  }
}

///|
let contract_cache : Ref[Map[String, Bool]?] = { val: None, }

///|
/// Hot cache for generated guards: their `contract` argument is the same
/// string literal object on every call, so a physical-equality scan skips
/// building and hashing the `Map` key (~390 ns → a few ns per guarded call).
priv struct ContractMemo {
  contract : String
  major : Int32
  present : Bool
}

///|
let contract_memo : Array[ContractMemo] = []

///|
/// `ApiInformation.IsApiContractPresent(contract, major)`, cached per
/// (contract, major) for the process. Works before `RoInitialize` (joins
/// the MTA for the query). `false` when WinRT is unavailable (not cached,
/// so a later call can still succeed).
pub fn api_contract_present(contract : String, major : Int32) -> Bool {
  for m in contract_memo {
    if physical_equal(m.contract, contract) && m.major == major {
      return m.present
    }
  }
  let key = "\{contract}#\{major}"
  let cached = match contract_cache.val {
    Some(m) => m.get(key)
    None => None
  }
  match cached {
    Some(v) => {
      if contract_memo.length() < 64 {
        contract_memo.push({ contract, major, present: v, })
      }
      v
    }
    None => {
      let r = win32_api_contract_present_ffi(contract, major)
      if r == 0 || r == 1 {
        let m = match contract_cache.val {
          Some(existing) => existing
          None => {
            let created : Map[String, Bool] = Map([])
            contract_cache.val = Some(created)
            created
          }
        }
        m.set(key, r == 1)
        if contract_memo.length() < 64 {
          contract_memo.push({ contract, major, present: r == 1, })
        }
      }
      r == 1
    }
  }
}

///|
/// Guard generated in front of WinRT types newer than the floor: raise
/// `RequiresWindows(api, build, os_build())` unless `contract` v`major` is
/// present (`build` is the first Windows build that ships it).
pub fn require_api_contract(
  contract : String,
  major : Int32,
  build : Int32,
  api~ : String,
) -> Unit raise Win32Failure {
  if !api_contract_present(contract, major) {
    raise requires_windows("\{api} (\{contract} v\{major})", build)
  }
}
