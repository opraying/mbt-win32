///|
/// Typed helpers over Combaseapi sys bindings (`ole32.lib`).

///|
#cfg(platform="windows")
pub fn co_init_sta() -> Unit raise @Win32Runtime.Win32Failure {
  let hr = co_initialize_ex(
    @Win32Runtime.null_ptr(),
    COINIT_APARTMENTTHREADED.reinterpret_as_uint(),
  )
  @Win32Runtime.check_hresult(hr)
}

///|
#cfg(not(platform="windows"))
pub fn co_init_sta() -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_hresult(0x80004001U.reinterpret_as_int())
}

///|
#cfg(platform="windows")
pub fn co_init_mta() -> Unit raise @Win32Runtime.Win32Failure {
  let hr = co_initialize_ex(
    @Win32Runtime.null_ptr(),
    COINIT_MULTITHREADED.reinterpret_as_uint(),
  )
  @Win32Runtime.check_hresult(hr)
}

///|
#cfg(not(platform="windows"))
pub fn co_init_mta() -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_hresult(0x80004001U.reinterpret_as_int())
}

///|
#cfg(platform="windows")
pub fn co_uninit() -> Unit {
  co_uninitialize()
}

///|
#cfg(not(platform="windows"))
pub fn co_uninit() -> Unit {
  ()
}

///|
#cfg(platform="windows")
pub fn parse_clsid(
  s : String,
) -> @Win32Runtime.Guid raise @Win32Runtime.Win32Failure {
  let buf = Bytes::make(16, b'\x00')
  let hr = @Win32Runtime.with_wide_cstr(s, fn(ptr) {
    clsid_from_string(ptr, buf)
  })
  @Win32Runtime.check_hresult(hr)
  match @Win32Runtime.Guid::from_bytes(buf) {
    Some(g) => g
    None => {
      @Win32Runtime.check_hresult(0x80004005U.reinterpret_as_int())
      @Win32Runtime.iid_iunknown()
    }
  }
}

///|
#cfg(not(platform="windows"))
pub fn parse_clsid(
  s : String,
) -> @Win32Runtime.Guid raise @Win32Runtime.Win32Failure {
  ignore(s)
  @Win32Runtime.check_hresult(0x80004001U.reinterpret_as_int())
  @Win32Runtime.iid_iunknown()
}

///|
#cfg(platform="windows")
pub fn parse_iid(
  s : String,
) -> @Win32Runtime.Guid raise @Win32Runtime.Win32Failure {
  let buf = Bytes::make(16, b'\x00')
  let hr = @Win32Runtime.with_wide_cstr(s, fn(ptr) { iid_from_string(ptr, buf) })
  @Win32Runtime.check_hresult(hr)
  match @Win32Runtime.Guid::from_bytes(buf) {
    Some(g) => g
    None => {
      @Win32Runtime.check_hresult(0x80004005U.reinterpret_as_int())
      @Win32Runtime.iid_iunknown()
    }
  }
}

///|
#cfg(not(platform="windows"))
pub fn parse_iid(
  s : String,
) -> @Win32Runtime.Guid raise @Win32Runtime.Win32Failure {
  ignore(s)
  @Win32Runtime.check_hresult(0x80004001U.reinterpret_as_int())
  @Win32Runtime.iid_iunknown()
}

///|
#cfg(platform="windows")
pub fn guid_to_string(g : @Win32Runtime.Guid) -> String {
  let buf = FixedArray::make(64 * 2, b'\x00')
  let n = string_from_guid2(
    g.to_bytes(),
    @Win32Runtime.fixed_bytes_ptr(buf),
    64,
  )
  if n <= 1 {
    ""
  } else {
    @Win32Runtime.from_wide_slice(Bytes::from_array(buf), n - 1)
  }
}

///|
#cfg(not(platform="windows"))
pub fn guid_to_string(g : @Win32Runtime.Guid) -> String {
  ignore(g)
  ""
}

///|
/// Read a NUL-terminated UTF-16 string allocated by the COM task allocator
/// (e.g. an `LPWSTR` out-param of `SHGetKnownFolderPath` /
/// `IShellItem::GetDisplayName`) and free it with `CoTaskMemFree`.
/// A null pointer yields `""`.
#cfg(platform="windows")
pub fn take_co_task_wstr(p : UInt64) -> String {
  if p == 0UL {
    return ""
  }
  let s = @Win32Runtime.ptr_read_wide_cstr(p)
  co_task_mem_free(p)
  s
}

///|
#cfg(not(platform="windows"))
pub fn take_co_task_wstr(p : UInt64) -> String {
  ignore(p)
  ""
}

///|
/// `CoCreateInstance(clsid, NULL, ctx, iid)` returning the owned (+1)
/// interface pointer. `ctx` defaults to `CLSCTX_INPROC_SERVER`.
#cfg(platform="windows")
pub fn create_instance(
  clsid : @Win32Runtime.Guid,
  iid : @Win32Runtime.Guid,
  ctx~ : UInt32 = CLSCTX_INPROC_SERVER,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(8, b'\x00')
  let hr = co_create_instance(
    clsid.to_bytes(),
    @Win32Runtime.null_ptr(),
    ctx,
    iid.to_bytes(),
    out,
  )
  @Win32Runtime.check_hresult(hr)
  match @Win32Runtime.ComPtr::from_raw(@Win32Runtime.read_u64_le(out, 0)) {
    Some(p) => p
    None => @Win32Runtime.raise_hresult(0x80004003U.reinterpret_as_int())
  }
}

///|
#cfg(not(platform="windows"))
pub fn create_instance(
  clsid : @Win32Runtime.Guid,
  iid : @Win32Runtime.Guid,
  ctx~ : UInt32 = CLSCTX_INPROC_SERVER,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  ignore(clsid)
  ignore(iid)
  ignore(ctx)
  @Win32Runtime.raise_hresult(0x80004001U.reinterpret_as_int())
}

///|
/// `CoCreateInstance(clsid, NULL, ctx, T::iid())` returning a typed COM interface
/// `T : @Win32Runtime.IsComInterface`. `ctx` defaults to `CLSCTX_INPROC_SERVER`.
pub fn[T : @Win32Runtime.IsComInterface] create_instance_as(
  clsid : @Win32Runtime.Guid,
  ctx~ : UInt32 = CLSCTX_INPROC_SERVER,
) -> T raise @Win32Runtime.Win32Failure {
  T::from_com_ptr(create_instance(clsid, T::iid(), ctx~))
}

///|
/// Initialize COM on the current thread (`co_init_sta` or `co_init_mta` when
/// `multithreaded=true`), run `f()`, and always call `co_uninit()` on exit.
pub fn[R] with_com_apartment(
  multithreaded~ : Bool = false,
  f : () -> R raise @Win32Runtime.Win32Failure,
) -> R raise @Win32Runtime.Win32Failure {
  if multithreaded {
    co_init_mta()
  } else {
    co_init_sta()
  }
  defer co_uninit()
  f()
}
