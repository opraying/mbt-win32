///|
#cfg(not(platform="windows"))
fn check_dcomp_create_factory_as() -> Unit raise {
  let r0 = try {
    let d : IDCompositionDevice = create_factory_as()
    ignore(d.release())
    false
  } catch {
    _ => true
  }
  let r1 = try {
    let d : IDCompositionDevice = create_device_as(0UL)
    ignore(d.release())
    false
  } catch {
    _ => true
  }
  let r2 = try {
    let d : IDCompositionDesktopDevice = create_device2_as()
    ignore(d.release())
    false
  } catch {
    _ => true
  }
  let r3 = try {
    let d : IDCompositionDevice3 = create_device3_as()
    ignore(d.release())
    false
  } catch {
    _ => true
  }
  assert_true(r0 && r1 && r2 && r3)
}

///|
#cfg(platform="windows")
fn check_dcomp_create_factory_as() -> Unit raise {
  // In non-interactive SSH sessions without a DWM desktop or DXGI device,
  // DCompositionCreateDevice(0) may return E_ACCESSDENIED (0x80070005) or E_INVALIDARG (0x80070057).
  let d0 : Result[IDCompositionDevice, @Win32Runtime.Win32Failure] = Ok(
    create_factory_as(),
  ) catch {
    e => Err(e)
  }
  match d0 {
    Ok(d) => {
      assert_false(d.as_com_ptr().is_null())
      ignore(d.release())
    }
    Err(@Win32Runtime.HResultError(-2147024891))
    | Err(@Win32Runtime.HResultError(-2147024809)) => ()
    Err(e) =>
      abort(
        "DirectComposition::create_factory_as[IDCompositionDevice] failed: \{e}",
      )
  }
  let d2 : Result[IDCompositionDesktopDevice, @Win32Runtime.Win32Failure] = Ok(
    create_device2_as(),
  ) catch {
    e => Err(e)
  }
  match d2 {
    Ok(d) => {
      assert_false(d.as_com_ptr().is_null())
      ignore(d.release())
    }
    Err(@Win32Runtime.HResultError(-2147024891))
    | Err(@Win32Runtime.HResultError(-2147024809)) => ()
    Err(e) =>
      abort(
        "DirectComposition::create_device2_as[IDCompositionDesktopDevice] failed: \{e}",
      )
  }
}

///|
test "DirectComposition IsComInterface + create_factory_as" {
  assert_eq(IDCompositionDevice::iid(), iid_id_composition_device())
  assert_eq(
    IDCompositionDesktopDevice::iid(),
    iid_id_composition_desktop_device(),
  )
  assert_eq(IDCompositionDevice3::iid(), iid_id_composition_device3())
  check_dcomp_create_factory_as()
}
