///|
extern "C" fn win32_wv2_mock_state_new_ffi() -> UInt64 = "win32_wv2_mock_state_new"

///|
extern "C" fn win32_wv2_mock_env_new_ffi(state : UInt64) -> UInt64 = "win32_wv2_mock_env_new"

///|
extern "C" fn win32_wv2_mock_state_live_ffi(state : UInt64) -> Int32 = "win32_wv2_mock_state_live"

///|
extern "C" fn win32_wv2_mock_state_closed_ffi(state : UInt64) -> Int32 = "win32_wv2_mock_state_closed"

///|
extern "C" fn win32_wv2_mock_state_free_ffi(state : UInt64) -> Unit = "win32_wv2_mock_state_free"

///|
test "WebView2 IIDs, rect codecs, and host availability" {
  let iids = [
    (
      "ICoreWebView2Environment",
      iid_icorewebview2_environment(),
      "b96d755e-0319-4e92-a296-23436f46a1fc",
    ),
    (
      "ICoreWebView2Controller",
      iid_icorewebview2_controller(),
      "4d00c0d1-9434-4eb6-8078-8697a560334f",
    ),
    (
      "ICoreWebView2",
      iid_icorewebview2(),
      "76eceacb-0462-4d94-ac83-423a6793775e",
    ),
    (
      "ICoreWebView2Settings",
      iid_icorewebview2_settings(),
      "e562e4f0-d7fa-43ac-8d71-c05150499f00",
    ),
    (
      "ICoreWebView2WebMessageReceivedEventArgs",
      iid_icorewebview2_web_message_received_event_args(),
      "0f99a40c-e962-4207-9e92-e3d542eff849",
    ),
    (
      "ICoreWebView2NavigationStartingEventArgs",
      iid_icorewebview2_navigation_starting_event_args(),
      "5b495469-e119-438a-9b18-7604f25f2e49",
    ),
  ]
  for pair in iids {
    assert_eq(pair.1.to_string(), pair.2)
  }

  let r = WebView2Rect::new(10, 20, 1290, 740)
  let rb = r.to_bytes()
  assert_eq(rb.length(), SIZEOF_WEBVIEW2_RECT)
  assert_eq(WebView2Rect::from_bytes(rb), Some(r))
  assert_eq(WebView2Rect::from_bytes(Bytes::make(8, b'\x00')), None)

  // On macOS host, is_available() is false and discover_runtime_folder() is None;
  // create_environment fails gracefully with E_NOTIMPL.
  assert_eq(is_available(), false)
  assert_eq(discover_runtime_folder(), None)
  let mut env_err : @Win32Runtime.Win32Failure? = None
  create_environment(fn(_) { () }) catch {
    e => env_err = Some(e)
  }
  assert_true(env_err is Some(_))
}

///|
test "WebView2 mock COM lifecycle, callbacks, ComInterface/IsComInterface, and zero leaks" {
  let base_com_ptrs = @Win32Runtime.live_com_ptrs()
  let base_com_objs = @Win32Runtime.live_com_objects()
  let st = win32_wv2_mock_state_new_ffi()
  defer win32_wv2_mock_state_free_ffi(st)

  let env = WebView2Environment::from_raw(win32_wv2_mock_env_new_ffi(st)).unwrap()
  assert_eq(env.browser_version_string(), "124.0.2478.80")

  // Verify ComInterface & IsComInterface interop via ComPtr::query_as / query_interface_as
  let env_as_com : @Win32Runtime.ComPtr = @Win32Runtime.AsComPtr::as_com_ptr(
    env,
  )
  let env2 : WebView2Environment = env_as_com.query_as()
  let env3 : WebView2Environment = env_as_com.query_interface_as()
  ignore(env2.release())
  ignore(env3.release())

  let ctl_ref : Ref[WebView2Controller?] = { val: None, }
  env.create_controller(0x1234UL, fn(res) {
    match res {
      Ok(c) => ctl_ref.val = Some(c)
      Err(_) => ()
    }
  })
  let ctl = ctl_ref.val.unwrap()

  put_bounds(ctl, WebView2Rect::new(0, 0, 800, 600))
  assert_eq(ctl.bounds(), WebView2Rect::new(0, 0, 800, 600))
  put_is_visible(ctl, true)
  assert_eq(ctl.is_visible(), true)
  ctl.put_zoom_factor(1.25)
  assert_eq(ctl.zoom_factor(), 1.25)

  let wv = ctl.core_webview2()
  let settings = wv.settings()
  assert_eq(settings.is_script_enabled(), true)
  settings.put_is_script_enabled(false)
  assert_eq(settings.is_script_enabled(), false)
  settings.put_are_dev_tools_enabled(true)
  assert_eq(settings.are_dev_tools_enabled(), true)

  let nav_uris : Array[String] = []
  let nav_user : Ref[Bool] = { val: false, }
  let nav_id : Ref[UInt64] = { val: 0UL, }
  let nav_canceled : Ref[Bool] = { val: false, }
  let nav_sub = wv.add_navigation_starting(fn(_sender, args) {
    let uri = args.uri() catch { _ => "" }
    nav_uris.push(uri)
    nav_user.val = args.is_user_initiated() catch { _ => false }
    nav_id.val = args.navigation_id() catch { _ => 0UL }
    args.put_cancel(true) catch {
      _ => ()
    }
    nav_canceled.val = args.cancel() catch { _ => false }
  })
  navigate(wv, "https://moonbitlang.com/")
  assert_eq(nav_uris, ["https://moonbitlang.com/"])
  assert_eq(nav_user.val, true)
  assert_eq(nav_id.val, 42UL)
  assert_eq(nav_canceled.val, true)
  assert_eq(wv.source(), "https://moonbitlang.com/")

  navigate_to_string(wv, "<h1>Hello</h1>")

  let exec_results : Array[String] = []
  execute_script(
    wv,
    "1+1",
    on_completed=Some(fn(res) {
      match res {
        Ok(s) => exec_results.push(s)
        Err(_) => ()
      }
    }),
  )
  assert_eq(exec_results, ["42"])

  let doc_ids : Array[String] = []
  add_script_to_execute_on_document_created(
    wv,
    "window.x=1;",
    on_completed=Some(fn(res) {
      match res {
        Ok(id) => doc_ids.push(id)
        Err(_) => ()
      }
    }),
  )
  assert_eq(doc_ids, ["script-1"])

  let recv_msgs : Array[String] = []
  let msg_sub = wv.add_web_message_received(fn(_sender, args) {
    let src = args.source() catch { _ => "" }
    let s = args.try_get_web_message_as_string() catch { _ => "" }
    let j = args.web_message_as_json() catch { _ => "" }
    recv_msgs.push("\{src}|\{s}|\{j}")
  })
  post_web_message_as_string(wv, "ping")
  post_web_message_as_json(wv, "{\"ok\":true}")
  assert_eq(recv_msgs.length(), 2)
  assert_eq(recv_msgs[0], "https://app.example/index.html|ping|\"hello\"")
  assert_eq(recv_msgs[1], "https://app.example/index.html|ping|{\"ok\":true}")

  assert_eq(wv.can_go_back(), true)

  nav_sub.unsubscribe()
  msg_sub.unsubscribe()
  close(ctl)
  assert_eq(win32_wv2_mock_state_closed_ffi(st), 1)

  ignore(settings.release())
  ignore(wv.release())
  ignore(ctl.release())
  ignore(env.release())

  assert_eq(win32_wv2_mock_state_live_ffi(st), 0)
  assert_eq(@Win32Runtime.live_com_ptrs(), base_com_ptrs)
  assert_eq(@Win32Runtime.live_com_objects(), base_com_objs)
}

///|
test "WebView2 hardening: short output buffers rejected with E_INVALIDARG" {
  let e_invalidarg = 0x80070057U.reinterpret_as_int()
  let short2 = FixedArray::make(2, b'\x00')
  let short4 = FixedArray::make(4, b'\x00')
  assert_eq(win32_wv2_controller_get_bounds_ffi(1UL, short4), e_invalidarg)
  assert_eq(win32_wv2_controller_get_zoom_factor_ffi(1UL, short4), e_invalidarg)
  assert_eq(win32_wv2_com_get_i32_ffi(1UL, 3, short2), e_invalidarg)
  assert_eq(win32_wv2_com_get_u64_ffi(1UL, 9, short4), e_invalidarg)
  assert_eq(win32_wv2_com_get_ptr_ffi(1UL, 3, short4), e_invalidarg)
  assert_eq(win32_wv2_com_get_wstr_ffi(1UL, 5, short2), "")
  assert_eq(win32_wv2_com_add_event_ffi(1UL, 7, 1UL, short4), e_invalidarg)
}
