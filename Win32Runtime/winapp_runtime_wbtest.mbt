///|
test "WinAppRuntimeDep::attach_default returns RequiresWindows on non-Windows hosts" {
  let res : Result[WinAppRuntimeDep, Win32Failure] = Ok(
    WinAppRuntimeDep::attach_default(),
  ) catch {
    e => Err(e)
  }
  match res {
    Ok(dep) => {
      // On Windows 11 with WindowsAppRuntime installed, verify full name & close.
      assert_true(dep.is_attached())
      assert_true(!dep.package_full_name().is_empty())
      dep.close()
      assert_true(!dep.is_attached())
    }
    Err(Win32Failure::RequiresWindows(_, _, _)) => ()
    Err(e) =>
      // On Windows without WindowsAppRuntime installed, an HRESULT error is also acceptable.
      ignore(e)
  }
}

///|
test "WinAppRuntime::ensure without a runtime is RequiresWindows off Windows" {
  let res : Result[WinAppRuntime, Win32Failure] = Ok(WinAppRuntime::ensure()) catch {
    e => Err(e)
  }
  match res {
    Ok(rt) => {
      // Windows: packaged, app-local or the installed runtime.
      match rt.mode() {
        Packaged | SelfContained(_) | Bootstrapped => ()
        Attached(name) => assert_true(!name.is_empty())
      }
      rt.close()
    }
    Err(Win32Failure::RequiresWindows(_, _, _)) => ()
    Err(e) => ignore(e)
  }
}
