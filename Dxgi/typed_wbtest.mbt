///|
#cfg(not(platform="windows"))
fn check_dxgi_create_factory_as() -> Unit raise {
  let r0 = try {
    let f : IDXGIFactory = create_factory_as()
    ignore(f.release())
    false
  } catch {
    _ => true
  }
  let r1 = try {
    let f : IDXGIFactory1 = create_factory1_as()
    ignore(f.release())
    false
  } catch {
    _ => true
  }
  let r2 = try {
    let f : IDXGIFactory2 = create_factory2_as(0U)
    ignore(f.release())
    false
  } catch {
    _ => true
  }
  assert_true(r0 && r1 && r2)
}

///|
#cfg(platform="windows")
fn check_dxgi_create_factory_as() -> Unit raise {
  let f0 : IDXGIFactory = create_factory_as() catch {
    e => abort("Dxgi::create_factory_as[IDXGIFactory] failed: \{e}")
  }
  assert_false(f0.as_com_ptr().is_null())
  ignore(f0.release())
  let f1 : IDXGIFactory1 = create_factory1_as() catch {
    e => abort("Dxgi::create_factory1_as[IDXGIFactory1] failed: \{e}")
  }
  assert_false(f1.as_com_ptr().is_null())
  ignore(f1.release())
  let f2 : IDXGIFactory2 = create_factory2_as(0U) catch {
    e => abort("Dxgi::create_factory2_as[IDXGIFactory2] failed: \{e}")
  }
  assert_false(f2.as_com_ptr().is_null())
  ignore(f2.release())
}

///|
test "Dxgi IsComInterface + create_factory*_as" {
  assert_eq(IDXGIFactory::iid(), iid_idxgi_factory())
  assert_eq(IDXGIFactory1::iid(), iid_idxgi_factory1())
  assert_eq(IDXGIFactory2::iid(), iid_idxgi_factory2())
  check_dxgi_create_factory_as()
}
