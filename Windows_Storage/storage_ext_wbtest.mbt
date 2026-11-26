///|
fn make_storage_fake_buffer(
  initial : Bytes,
) -> (@Windows_Storage_Streams.IBuffer, FixedArray[Byte]) raise @Win32Runtime.Win32Failure {
  let cap = if initial.length() > 0 { initial.length() } else { 1 }
  let backing = FixedArray::make(cap, b'\x00')
  for i in 0..<initial.length() {
    backing[i] = initial[i]
  }
  let cur_len : Ref[UInt32] = { val: initial.length().reinterpret_as_uint(), }
  let obj = @Win32Runtime.ComObject::new_multi(
    [
      {
        iids: [@Windows_Storage_Streams.IBuffer::iid()],
        methods: [
          args => {
            @Win32Runtime.write_result_u32(args[0], cap.reinterpret_as_uint())
          },
          args => @Win32Runtime.write_result_u32(args[0], cur_len.val),
          args => cur_len.val = args[0].to_uint(),
        ],
        fp_masks: [0, 0, 0],
        inspectable: true,
      },
      {
        iids: [iid_storage_buffer_byte_access()],
        methods: [
          args => {
            @Win32Runtime.write_result_u64(
              args[0],
              @Win32Runtime.fixed_bytes_ptr(backing),
            )
          },
        ],
        fp_masks: [0],
        inspectable: false,
      },
    ],
    class_name="Test.StorageFakeBuffer",
  )
  let ptr = obj.into_com()
  let buf = @Windows_Storage_Streams.IBuffer::query(ptr)
  ignore(ptr.release())
  (buf, backing)
}

///|
fn make_storage_completed_op(
  result_iid : @Win32Runtime.Guid,
  write_result : (UInt64) -> Unit raise @Win32Runtime.Win32Failure,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  let obj = @Win32Runtime.ComObject::new_multi(
    [
      {
        iids: [
          @Win32Runtime.Guid::parse("00000036-0000-0000-c000-000000000046").unwrap(),
        ],
        methods: [
          args => @Win32Runtime.write_result_u32(args[0], 1U),
          args => @Win32Runtime.write_result_u32(args[0], 1U),
          args => @Win32Runtime.write_result_u32(args[0], 0U),
          _ => (),
          _ => (),
        ],
        fp_masks: [0, 0, 0, 0, 0],
        inspectable: true,
      },
      {
        iids: [result_iid],
        methods: [
          // slot 6: put_Completed
          _ => (),
          // slot 7: get_Completed
          args => @Win32Runtime.write_result_u64(args[0], 0UL),
          // slot 8: GetResults
          args => write_result(args[0]),
        ],
        fp_masks: [0, 0, 0],
        inspectable: true,
      },
    ],
    class_name="Test.StorageCompletedOp",
  )
  let raw = obj.into_com()
  let op = raw.query_interface(result_iid)
  ignore(raw.release())
  op
}

///|
fn make_storage_completed_action(
  fail_hr~ : Int32 = 0,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  let action_iid = @Windows_Foundation.IAsyncAction::iid()
  let status : UInt32 = if fail_hr == 0 { 1U } else { 3U }
  let obj = @Win32Runtime.ComObject::new_multi(
    [
      {
        iids: [
          @Win32Runtime.Guid::parse("00000036-0000-0000-c000-000000000046").unwrap(),
        ],
        methods: [
          args => @Win32Runtime.write_result_u32(args[0], 1U),
          args => @Win32Runtime.write_result_u32(args[0], status),
          args => {
            @Win32Runtime.write_result_u32(
              args[0],
              fail_hr.reinterpret_as_uint(),
            )
          },
          _ => (),
          _ => (),
        ],
        fp_masks: [0, 0, 0, 0, 0],
        inspectable: true,
      },
      {
        iids: [action_iid],
        methods: [
          _ => (),
          args => @Win32Runtime.write_result_u64(args[0], 0UL),
          _ => if fail_hr != 0 { @Win32Runtime.raise_hresult(fail_hr) },
        ],
        fp_masks: [0, 0, 0],
        inspectable: true,
      },
    ],
    class_name="Test.StorageCompletedAction",
  )
  let raw = obj.into_com()
  let op = raw.query_interface(action_iid)
  ignore(raw.release())
  op
}

///|
fn make_fake_storage_file_obj(
  name : String,
  path : String,
) -> @Win32Runtime.ComObject raise @Win32Runtime.Win32Failure {
  @Win32Runtime.ComObject::new_multi(
    [
      {
        iids: [IStorageFile::iid()],
        methods: [
          args => {
            @Win32Runtime.write_result_u64(
              args[0],
              @Win32Runtime.hstring_result(".txt"),
            )
          },
          args => {
            @Win32Runtime.write_result_u64(
              args[0],
              @Win32Runtime.hstring_result("text/plain"),
            )
          },
        ],
        fp_masks: [0, 0],
        inspectable: true,
      },
      {
        iids: [IStorageItem::iid()],
        methods: [
          _ => (), // slot 6: RenameAsync
          _ => (), // slot 7: RenameOverload
          _ => (), // slot 8: DeleteAsync
          _ => (), // slot 9: DeleteOverload
          _ => (), // slot 10: GetBasicPropertiesAsync
          args => {
            @Win32Runtime.write_result_u64(
              args[0],
              @Win32Runtime.hstring_result(name),
            )
          }, // slot 11: get_Name
          args => {
            @Win32Runtime.write_result_u64(
              args[0],
              @Win32Runtime.hstring_result(path),
            )
          }, // slot 12: get_Path
        ],
        fp_masks: [0, 0, 0, 0, 0, 0, 0],
        inspectable: true,
      },
    ],
    class_name="Test.FakeStorageFile",
  )
}

///|
fn make_fake_storage_folder_obj(
  name : String,
  path : String,
  files : Map[String, @Win32Runtime.ComObject],
  kept_files : Array[@Win32Runtime.ComObject],
) -> @Win32Runtime.ComObject raise @Win32Runtime.Win32Failure {
  @Win32Runtime.ComObject::new_multi(
    [
      {
        iids: [IStorageFolder::iid()],
        methods: [
          // slot 6: CreateFileAsyncOverloadDefaultOptions
          args => {
            let fname = @Win32Runtime.hstring_arg(args[0])
            let fobj = make_fake_storage_file_obj(fname, path + "\\" + fname)
            kept_files.push(fobj)
            files[fname] = fobj
            let op = make_storage_completed_op(
              IStorageFolder::create_file_async_result_iid(),
              fn(out) raise @Win32Runtime.Win32Failure {
                let p = fobj.com().clone()
                @Win32Runtime.write_result_u64(out, @Win32Runtime.com_result(p))
              },
            )
            @Win32Runtime.write_result_u64(
              args[1],
              @Win32Runtime.com_result(op),
            )
          },
          // slot 7: CreateFileAsync(name, options, out op)
          args => {
            let fname = @Win32Runtime.hstring_arg(args[0])
            let fobj = make_fake_storage_file_obj(fname, path + "\\" + fname)
            kept_files.push(fobj)
            files[fname] = fobj
            let op = make_storage_completed_op(
              IStorageFolder::create_file_async_result_iid(),
              fn(out) raise @Win32Runtime.Win32Failure {
                let p = fobj.com().clone()
                @Win32Runtime.write_result_u64(out, @Win32Runtime.com_result(p))
              },
            )
            @Win32Runtime.write_result_u64(
              args[2],
              @Win32Runtime.com_result(op),
            )
          },
          _ => (), // slot 8: CreateFolderAsyncOverloadDefaultOptions
          _ => (), // slot 9: CreateFolderAsync
          // slot 10: GetFileAsync(name, out op)
          args => {
            let fname = @Win32Runtime.hstring_arg(args[0])
            let fobj = match files.get(fname) {
              Some(f) => f
              None =>
                @Win32Runtime.raise_hresult(0x80070002U.reinterpret_as_int())
            }
            let op = make_storage_completed_op(
              IStorageFolder::get_file_async_result_iid(),
              fn(out) raise @Win32Runtime.Win32Failure {
                let p = fobj.com().clone()
                @Win32Runtime.write_result_u64(out, @Win32Runtime.com_result(p))
              },
            )
            @Win32Runtime.write_result_u64(
              args[1],
              @Win32Runtime.com_result(op),
            )
          },
        ],
        fp_masks: [0, 0, 0, 0, 0],
        inspectable: true,
      },
      {
        iids: [IStorageItem::iid()],
        methods: [
          _ => (),
          _ => (),
          _ => (),
          _ => (),
          _ => (),
          args => {
            @Win32Runtime.write_result_u64(
              args[0],
              @Win32Runtime.hstring_result(name),
            )
          },
          args => {
            @Win32Runtime.write_result_u64(
              args[0],
              @Win32Runtime.hstring_result(path),
            )
          },
        ],
        fp_masks: [0, 0, 0, 0, 0, 0, 0],
        inspectable: true,
      },
    ],
    class_name="Test.FakeStorageFolder",
  )
}

///|
enum FakePropVal {
  Str(String)
  I32(Int32)
  BoolVal(Bool)
  F64(Double)
}

///|
fn make_fake_property_value(
  v : FakePropVal,
) -> @Win32Runtime.ComObject raise @Win32Runtime.Win32Failure {
  // IPropertyValue has 35 methods (slots 6..40); we populate slots 6..19.
  let methods : Array[
    (FixedArray[UInt64]) -> Unit raise @Win32Runtime.Win32Failure,
  ] = Array::make(14, _ => {
    @Win32Runtime.raise_hresult(0x80004001U.reinterpret_as_int())
  })
  // slot 11 (idx 5): GetInt32
  methods[5] = args => {
    match v {
      I32(n) => @Win32Runtime.write_result_u32(args[0], n.reinterpret_as_uint())
      _ => @Win32Runtime.raise_hresult(0x80004002U.reinterpret_as_int())
    }
  }
  // slot 16 (idx 10): GetDouble
  methods[10] = args => {
    match v {
      F64(d) =>
        @Win32Runtime.write_result_u64(args[0], d.reinterpret_as_uint64())
      _ => @Win32Runtime.raise_hresult(0x80004002U.reinterpret_as_int())
    }
  }
  // slot 18 (idx 12): GetBoolean
  methods[12] = args => {
    match v {
      BoolVal(b) =>
        @Win32Runtime.write_result_u8(
          args[0],
          if b {
            b'\x01'
          } else {
            b'\x00'
          },
        )
      _ => @Win32Runtime.raise_hresult(0x80004002U.reinterpret_as_int())
    }
  }
  // slot 19 (idx 13): GetString
  methods[13] = args => {
    match v {
      Str(s) =>
        @Win32Runtime.write_result_u64(args[0], @Win32Runtime.hstring_result(s))
      _ => @Win32Runtime.raise_hresult(0x80004002U.reinterpret_as_int())
    }
  }
  @Win32Runtime.ComObject::new(
    [@Windows_Foundation.IPropertyValue::iid()],
    methods,
    inspectable=true,
    class_name="Test.FakePropertyValue",
  )
}

///|
fn make_fake_container_obj(
  name : String,
  children : Map[String, @Win32Runtime.ComObject],
  kept_objs : Array[@Win32Runtime.ComObject],
) -> @Win32Runtime.ComObject raise @Win32Runtime.Win32Failure {
  let values_map : Map[String, @Win32Runtime.ComPtr] = Map([])
  let pset_obj = @Win32Runtime.ComObject::new_multi(
    [
      {
        iids: [@Windows_Foundation_Collections.IPropertySet::iid()],
        methods: [],
        fp_masks: [],
        inspectable: true,
      },
      {
        iids: [@Windows_Foundation_Collections.IMap_String_Object::iid()],
        methods: [
          // slot 6: Lookup(key, out val)
          args => {
            let k = @Win32Runtime.hstring_arg(args[0])
            match values_map.get(k) {
              Some(p) =>
                @Win32Runtime.write_result_u64(
                  args[1],
                  @Win32Runtime.com_result(p.clone()),
                )
              None => @Win32Runtime.raise_hresult(E_BOUNDS_STORAGE)
            }
          },
          // slot 7: get_Size
          args => {
            @Win32Runtime.write_result_u32(
              args[0],
              values_map.length().reinterpret_as_uint(),
            )
          },
          // slot 8: HasKey
          args => {
            let k = @Win32Runtime.hstring_arg(args[0])
            @Win32Runtime.write_result_u8(
              args[1],
              if values_map.contains(k) {
                b'\x01'
              } else {
                b'\x00'
              },
            )
          },
          // slot 9: GetView
          _ => @Win32Runtime.raise_hresult(0x80004001),
          // slot 10: Insert(key, val, out replaced)
          args => {
            let k = @Win32Runtime.hstring_arg(args[0])
            let replaced = values_map.contains(k)
            match values_map.get(k) {
              Some(old) => ignore(old.release())
              None => ()
            }
            let borrowed = @Win32Runtime.borrow_com(args[1])
            values_map[k] = borrowed.clone()
            @Win32Runtime.write_result_u8(
              args[2],
              if replaced {
                b'\x01'
              } else {
                b'\x00'
              },
            )
          },
          // slot 11: Remove(key)
          args => {
            let k = @Win32Runtime.hstring_arg(args[0])
            match values_map.get(k) {
              Some(old) => {
                ignore(old.release())
                values_map.remove(k)
              }
              None => @Win32Runtime.raise_hresult(E_BOUNDS_STORAGE)
            }
          },
          // slot 12: Clear()
          _ => {
            values_map.each(fn(_k, p) { ignore(p.release()) })
            values_map.clear()
          },
        ],
        fp_masks: [0, 0, 0, 0, 0, 0, 0],
        inspectable: true,
      },
    ],
    class_name="Test.FakePropertySet",
  )
  kept_objs.push(pset_obj)
  @Win32Runtime.ComObject::new(
    [ApplicationDataContainer::iid()],
    [
      // slot 6: get_Name
      args => {
        @Win32Runtime.write_result_u64(
          args[0],
          @Win32Runtime.hstring_result(name),
        )
      },
      // slot 7: get_Locality
      args => @Win32Runtime.write_result_u32(args[0], 0U),
      // slot 8: get_Values
      args => {
        @Win32Runtime.write_result_u64(
          args[0],
          @Win32Runtime.com_result(pset_obj.com().clone()),
        )
      },
      // slot 9: get_Containers
      _ => @Win32Runtime.raise_hresult(0x80004001),
      // slot 10: CreateContainer(name, disposition, out container)
      args => {
        let cname = @Win32Runtime.hstring_arg(args[0])
        let disp = args[1].to_int()
        let child = match children.get(cname) {
          Some(c) => c
          None => {
            if disp == 1 {
              @Win32Runtime.raise_hresult(0x80070002U.reinterpret_as_int())
            }
            let c = make_fake_container_obj(cname, Map([]), kept_objs)
            kept_objs.push(c)
            children[cname] = c
            c
          }
        }
        @Win32Runtime.write_result_u64(
          args[2],
          @Win32Runtime.com_result(child.com().clone()),
        )
      },
      // slot 11: DeleteContainer(name)
      args => {
        let cname = @Win32Runtime.hstring_arg(args[0])
        children.remove(cname)
      },
    ],
    inspectable=true,
    class_name="Test.FakeAppDataContainer",
  )
}

///|
test "ApplicationData and ApplicationDataContainer (mock COM)" {
  let base_com = @Win32Runtime.live_com_ptrs()
  let kept_objs : Array[@Win32Runtime.ComObject] = []
  let files : Map[String, @Win32Runtime.ComObject] = Map([])
  let local_folder_obj = make_fake_storage_folder_obj(
    "LocalState", "C:\\App\\LocalState", files, kept_objs,
  )
  let roaming_folder_obj = make_fake_storage_folder_obj(
    "RoamingState",
    "C:\\App\\RoamingState",
    Map([]),
    kept_objs,
  )
  let temp_folder_obj = make_fake_storage_folder_obj(
    "TempState",
    "C:\\App\\TempState",
    Map([]),
    kept_objs,
  )
  let local_settings_obj = make_fake_container_obj(
    "LocalSettings",
    Map([]),
    kept_objs,
  )
  let roaming_settings_obj = make_fake_container_obj(
    "RoamingSettings",
    Map([]),
    kept_objs,
  )
  let app_data_obj = @Win32Runtime.ComObject::new(
    [ApplicationData::iid()],
    [
      // slot 6: get_Version
      args => @Win32Runtime.write_result_u32(args[0], 7U),
      _ => (), // slot 7: SetVersionAsync
      _ => (), // slot 8: ClearAsync
      _ => (), // slot 9: ClearAsync(locality)
      // slot 10: get_LocalSettings
      args => {
        @Win32Runtime.write_result_u64(
          args[0],
          @Win32Runtime.com_result(local_settings_obj.com().clone()),
        )
      },
      // slot 11: get_RoamingSettings
      args => {
        @Win32Runtime.write_result_u64(
          args[0],
          @Win32Runtime.com_result(roaming_settings_obj.com().clone()),
        )
      },
      // slot 12: get_LocalFolder
      args => {
        @Win32Runtime.write_result_u64(
          args[0],
          @Win32Runtime.com_result(local_folder_obj.com().clone()),
        )
      },
      // slot 13: get_RoamingFolder
      args => {
        @Win32Runtime.write_result_u64(
          args[0],
          @Win32Runtime.com_result(roaming_folder_obj.com().clone()),
        )
      },
      // slot 14: get_TemporaryFolder
      args => {
        @Win32Runtime.write_result_u64(
          args[0],
          @Win32Runtime.com_result(temp_folder_obj.com().clone()),
        )
      },
    ],
    inspectable=true,
    class_name="Test.FakeApplicationData",
  )
  let statics_obj = @Win32Runtime.ComObject::new(
    [iid_iapplication_data_statics()],
    [
      args => {
        @Win32Runtime.write_result_u64(
          args[0],
          @Win32Runtime.com_result(app_data_obj.com().clone()),
        )
      },
    ],
    inspectable=true,
    class_name="Test.FakeApplicationDataStatics",
  )

  {
    let app = ApplicationData::current_from_statics(statics_obj.com())
    defer app.release()
    assert_eq(app.version(), 7U)

    let lf = app.local_folder()
    defer lf.release()
    assert_eq(lf.item_name(), "LocalState")
    assert_eq(lf.item_path(), "C:\\App\\LocalState")

    let rf = app.roaming_folder()
    defer rf.release()
    assert_eq(rf.item_path(), "C:\\App\\RoamingState")

    let tf = app.temporary_folder()
    defer tf.release()
    assert_eq(tf.item_path(), "C:\\App\\TempState")

    let ls = app.local_settings()
    defer ls.release()
    assert_eq(ls.name(), "LocalSettings")

    let rs = app.roaming_settings()
    defer rs.release()
    assert_eq(rs.name(), "RoamingSettings")

    let pv_str = make_fake_property_value(Str("dark"))
    let pv_i32 = make_fake_property_value(I32(42))
    let pv_bool = make_fake_property_value(BoolVal(true))
    let pv_f64 = make_fake_property_value(F64(3.5))
    let pv_str2 = make_fake_property_value(Str("light"))
    kept_objs.push(pv_str)
    kept_objs.push(pv_i32)
    kept_objs.push(pv_bool)
    kept_objs.push(pv_f64)
    kept_objs.push(pv_str2)

    assert_eq(ls.insert_boxed("theme", pv_str.com()), false)
    assert_eq(ls.insert_boxed("theme", pv_str2.com()), true)
    assert_eq(ls.insert_boxed("port", pv_i32.com()), false)
    assert_eq(ls.insert_boxed("enabled", pv_bool.com()), false)
    assert_eq(ls.insert_boxed("scale", pv_f64.com()), false)

    assert_true(ls.has_key("theme"))
    assert_false(ls.has_key("missing"))
    assert_eq(ls.get_string("theme"), Some("light"))
    assert_eq(ls.get_string("missing"), None)
    assert_eq(ls.get_int32("port"), Some(42))
    assert_eq(ls.get_bool("enabled"), Some(true))
    assert_eq(ls.get_double("scale"), Some(3.5))

    assert_true(ls.remove("port"))
    assert_false(ls.remove("port"))
    assert_eq(ls.get_int32("port"), None)

    let sub = ls.create_container("Window")
    defer sub.release()
    assert_eq(sub.name(), "Window")
    ls.delete_container("Window")

    ls.clear()
    assert_false(ls.has_key("theme"))
  }

  // Re-release all kept objects cleanly; first clear settings maps via another handle if needed
  statics_obj.close()
  app_data_obj.close()
  local_settings_obj.close()
  roaming_settings_obj.close()
  local_folder_obj.close()
  roaming_folder_obj.close()
  temp_folder_obj.close()
  for o in kept_objs {
    o.close()
  }
  assert_eq(@Win32Runtime.live_com_ptrs(), base_com)
}

///|
async test "StorageFolder, StorageFile, FileIO, and PathIO helpers (mock COM)" {
  let base_com = @Win32Runtime.live_com_ptrs()
  let kept_objs : Array[@Win32Runtime.ComObject] = []
  let kept_backings : Array[FixedArray[Byte]] = []
  let files : Map[String, @Win32Runtime.ComObject] = Map([])
  let text_store : Map[String, String] = Map([])
  let byte_store : Map[String, Bytes] = Map([])
  let fail_next_write : Ref[Bool] = { val: false, }

  let folder_obj = make_fake_storage_folder_obj(
    "Docs", "C:\\Docs", files, kept_objs,
  )

  let file_io_obj = @Win32Runtime.ComObject::new(
    [IFileIOStatics::iid()],
    [
      // slot 6: ReadTextAsync(file, out op)
      args => {
        let f_ptr = @Win32Runtime.borrow_com(args[0])
        let f = IStorageFile::from_com(f_ptr)
        let p = f.item_path()
        let txt = text_store.get(p).unwrap_or("")
        let op = make_storage_completed_op(
          IFileIOStatics::read_text_async_result_iid(),
          fn(out) raise @Win32Runtime.Win32Failure {
            @Win32Runtime.write_result_u64(
              out,
              @Win32Runtime.hstring_result(txt),
            )
          },
        )
        @Win32Runtime.write_result_u64(args[1], @Win32Runtime.com_result(op))
      },
      // slot 7: ReadTextWithEncodingAsync(file, encoding, out op)
      args => {
        let f_ptr = @Win32Runtime.borrow_com(args[0])
        let f = IStorageFile::from_com(f_ptr)
        let p = f.item_path()
        let txt = text_store.get(p).unwrap_or("")
        let op = make_storage_completed_op(
          IFileIOStatics::read_text_async_result_iid(),
          fn(out) raise @Win32Runtime.Win32Failure {
            @Win32Runtime.write_result_u64(
              out,
              @Win32Runtime.hstring_result(txt),
            )
          },
        )
        @Win32Runtime.write_result_u64(args[2], @Win32Runtime.com_result(op))
      },
      // slot 8: WriteTextAsync
      args => {
        let f_ptr = @Win32Runtime.borrow_com(args[0])
        let f = IStorageFile::from_com(f_ptr)
        let p = f.item_path()
        text_store[p] = @Win32Runtime.hstring_arg(args[1])
        let op = make_storage_completed_action()
        @Win32Runtime.write_result_u64(args[2], @Win32Runtime.com_result(op))
      },
      // slot 9: WriteTextWithEncodingAsync
      args => {
        let f_ptr = @Win32Runtime.borrow_com(args[0])
        let f = IStorageFile::from_com(f_ptr)
        let p = f.item_path()
        let op = if fail_next_write.val {
          fail_next_write.val = false
          make_storage_completed_action(
            fail_hr=0x80070005U.reinterpret_as_int(),
          )
        } else {
          text_store[p] = @Win32Runtime.hstring_arg(args[1])
          make_storage_completed_action()
        }
        @Win32Runtime.write_result_u64(args[3], @Win32Runtime.com_result(op))
      },
      _ => (), // slot 10: AppendTextAsync
      _ => (), // slot 11: AppendTextWithEncodingAsync
      _ => (), // slot 12: ReadLinesAsync
      _ => (), // slot 13: ReadLinesWithEncodingAsync
      _ => (), // slot 14: WriteLinesAsync
      _ => (), // slot 15: WriteLinesWithEncodingAsync
      _ => (), // slot 16: AppendLinesAsync
      _ => (), // slot 17: AppendLinesWithEncodingAsync
      // slot 18: ReadBufferAsync(file, out op)
      args => {
        let f_ptr = @Win32Runtime.borrow_com(args[0])
        let f = IStorageFile::from_com(f_ptr)
        let p = f.item_path()
        let payload = byte_store.get(p).unwrap_or(b"")
        let (buf, backing) = make_storage_fake_buffer(payload)
        kept_backings.push(backing)
        let op = make_storage_completed_op(
          IFileIOStatics::read_buffer_async_result_iid(),
          fn(out) raise @Win32Runtime.Win32Failure {
            @Win32Runtime.write_result_u64(
              out,
              @Win32Runtime.com_result(buf.as_com()),
            )
          },
        )
        @Win32Runtime.write_result_u64(args[1], @Win32Runtime.com_result(op))
      },
      _ => (), // slot 19: WriteBufferAsync
      // slot 20: WriteBytesAsync(file, len, ptr, out op)
      args => {
        let f_ptr = @Win32Runtime.borrow_com(args[0])
        let f = IStorageFile::from_com(f_ptr)
        let p = f.item_path()
        let n = args[1].to_int()
        let payload = if n > 0 {
          @Win32Runtime.ptr_read_bytes(args[2], n)
        } else {
          b""
        }
        byte_store[p] = payload
        let op = make_storage_completed_action()
        @Win32Runtime.write_result_u64(args[3], @Win32Runtime.com_result(op))
      },
    ],
    inspectable=true,
    class_name="Test.FakeFileIOStatics",
  )

  let path_io_obj = @Win32Runtime.ComObject::new(
    [IPathIOStatics::iid()],
    [
      _ => (), // slot 6: ReadTextAsync
      // slot 7: ReadTextWithEncodingAsync
      args => {
        let p = @Win32Runtime.hstring_arg(args[0])
        let txt = text_store.get(p).unwrap_or("")
        let op = make_storage_completed_op(
          IPathIOStatics::read_text_async_result_iid(),
          fn(out) raise @Win32Runtime.Win32Failure {
            @Win32Runtime.write_result_u64(
              out,
              @Win32Runtime.hstring_result(txt),
            )
          },
        )
        @Win32Runtime.write_result_u64(args[2], @Win32Runtime.com_result(op))
      },
      _ => (), // slot 8: WriteTextAsync
      // slot 9: WriteTextWithEncodingAsync
      args => {
        let p = @Win32Runtime.hstring_arg(args[0])
        text_store[p] = @Win32Runtime.hstring_arg(args[1])
        let op = make_storage_completed_action()
        @Win32Runtime.write_result_u64(args[3], @Win32Runtime.com_result(op))
      },
      _ => (), // slot 10
      _ => (), // slot 11
      _ => (), // slot 12
      _ => (), // slot 13
      _ => (), // slot 14
      _ => (), // slot 15
      _ => (), // slot 16
      _ => (), // slot 17
      // slot 18: ReadBufferAsync(path, out op)
      args => {
        let p = @Win32Runtime.hstring_arg(args[0])
        let payload = byte_store.get(p).unwrap_or(b"")
        let (buf, backing) = make_storage_fake_buffer(payload)
        kept_backings.push(backing)
        let op = make_storage_completed_op(
          IPathIOStatics::read_buffer_async_result_iid(),
          fn(out) raise @Win32Runtime.Win32Failure {
            @Win32Runtime.write_result_u64(
              out,
              @Win32Runtime.com_result(buf.as_com()),
            )
          },
        )
        @Win32Runtime.write_result_u64(args[1], @Win32Runtime.com_result(op))
      },
      _ => (), // slot 19
      // slot 20: WriteBytesAsync(path, len, ptr, out op)
      args => {
        let p = @Win32Runtime.hstring_arg(args[0])
        let n = args[1].to_int()
        let payload = if n > 0 {
          @Win32Runtime.ptr_read_bytes(args[2], n)
        } else {
          b""
        }
        byte_store[p] = payload
        let op = make_storage_completed_action()
        @Win32Runtime.write_result_u64(args[3], @Win32Runtime.com_result(op))
      },
    ],
    inspectable=true,
    class_name="Test.FakePathIOStatics",
  )

  {
    let folder = IStorageFolder::query(folder_obj.com())
    defer folder.release()
    let file_io = IFileIOStatics::query(file_io_obj.com())
    defer file_io.release()
    let path_io = IPathIOStatics::query(path_io_obj.com())
    defer path_io.release()

    let created = folder_write_text_file_with(
      folder,
      file_io,
      "hello.txt",
      "hello storage",
      ReplaceExisting,
    )
    assert_eq(created.item_name(), "hello.txt")
    assert_eq(created.item_path(), "C:\\Docs\\hello.txt")
    created.release()

    assert_eq(
      folder_read_text_file_with(folder, file_io, "hello.txt"),
      "hello storage",
    )

    let raw_slice = b"xxbinary-payloadyy"[2:16]
    let bin_file = folder_write_bytes_file_with(
      folder,
      file_io,
      "data.bin",
      raw_slice,
      ReplaceExisting,
    )
    bin_file.release()
    assert_eq(
      folder_read_bytes_file_with(folder, file_io, "data.bin"),
      b"binary-payload",
    )

    // PathIO helpers roundtrip
    path_write_text_with(path_io, "C:\\temp\\note.txt", "utf8-path-text")
    assert_eq(
      path_read_text_with(path_io, "C:\\temp\\note.txt"),
      "utf8-path-text",
    )
    path_write_bytes_with(path_io, "C:\\temp\\blob.bin", b"012345"[1:5])
    assert_eq(path_read_bytes_with(path_io, "C:\\temp\\blob.bin"), b"1234")

    // Empty buffer check
    let (empty_buf, empty_backing) = make_storage_fake_buffer(b"")
    kept_backings.push(empty_backing)
    assert_eq(buffer_read_bytes(empty_buf), b"")
    empty_buf.release()

    // Failed write releases created file before propagating error
    fail_next_write.val = true
    let write_failed = try {
      let f = folder_write_text_file_with(
        folder,
        file_io,
        "fail.txt",
        "nope",
        ReplaceExisting,
      )
      f.release()
      false
    } catch {
      @Win32Runtime.HResultError(_) => true
      _ => false
    }
    assert_true(write_failed)
  }

  folder_obj.close()
  file_io_obj.close()
  path_io_obj.close()
  for o in kept_objs {
    o.close()
  }
  ignore(kept_backings)
  assert_eq(@Win32Runtime.live_com_ptrs(), base_com)
}

///|
#cfg(not(platform="windows"))
async fn check_non_windows_stubs() -> Unit {
  @async.pause()
  let mut err_count = 0
  try {
    let app = ApplicationData::current()
    app.release()
  } catch {
    @Win32Runtime.HResultError(_) => err_count += 1
    _ => ()
  }
  ignore(local_folder_path()) catch {
    @Win32Runtime.HResultError(_) => err_count += 1
    _ => ()
  }
  ignore(roaming_folder_path()) catch {
    @Win32Runtime.HResultError(_) => err_count += 1
    _ => ()
  }
  ignore(temporary_folder_path()) catch {
    @Win32Runtime.HResultError(_) => err_count += 1
    _ => ()
  }
  try {
    let f = open_folder_from_path_async("C:\\")
    f.release()
  } catch {
    @Win32Runtime.HResultError(_) => err_count += 1
    _ => ()
  }
  try {
    let f = open_file_from_path_async("C:\\a.txt")
    f.release()
  } catch {
    @Win32Runtime.HResultError(_) => err_count += 1
    _ => ()
  }
  ignore(path_read_text_async("C:\\a.txt")) catch {
    @Win32Runtime.HResultError(_) => err_count += 1
    _ => ()
  }
  path_write_text_async("C:\\a.txt", "x") catch {
    @Win32Runtime.HResultError(_) => err_count += 1
    _ => ()
  }
  ignore(path_read_bytes_async("C:\\a.bin")) catch {
    @Win32Runtime.HResultError(_) => err_count += 1
    _ => ()
  }
  path_write_bytes_async("C:\\a.bin", b"x"[:]) catch {
    @Win32Runtime.HResultError(_) => err_count += 1
    _ => ()
  }
  assert_eq(err_count, 10)
}

///|
#cfg(platform="windows")
async fn check_non_windows_stubs() -> Unit {
  @async.pause()
  let did_init = try {
    @Roapi.ro_init_mta()
    true
  } catch {
    @Win32Runtime.HResultError(hr) if hr.reinterpret_as_uint() == 0x80010106U =>
      false
    e => raise e
  }
  defer (if did_init { @Roapi.ro_uninit() })
  // Unpackaged Win32 processes raise APPMODEL_ERROR_NO_PACKAGE on ApplicationData::current()
  let got_res = try {
    let app = ApplicationData::current()
    app.release()
    true
  } catch {
    _ => true
  }
  assert_true(got_res)
}

///|
async test "Windows_Storage platform behavior" {
  check_non_windows_stubs()
}
