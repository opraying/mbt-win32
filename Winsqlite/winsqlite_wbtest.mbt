///|
/// Whitebox boundary & multi-threaded concurrency stress tests for Winsqlite (WIN32-P1-1).

///|
test "Winsqlite FFI boundary validation (negative/OOB lengths, non-NUL path, short outputs)" {
  if !is_available() {
    return
  }

  // 1. Short out_db (len 0) must be rejected with SQLITE_MISUSE without OOB write.
  let empty_db : FixedArray[UInt64] = FixedArray::make(0, 0UL)
  let short_err : FixedArray[Byte] = FixedArray::make(4, b'\x00')
  assert_eq(
    win32_sqlite_open_raw_ffi(
      b":memory:",
      SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE,
      empty_db,
      short_err,
      512, // intentionally larger than short_err.length() -> must clamp!
    ),
    SQLITE_MISUSE,
  )

  // 2. Non-NUL-terminated path_cstr + oversized out_err_cap opens cleanly.
  let out_db : FixedArray[UInt64] = FixedArray::make(1, 0UL)
  assert_eq(
    win32_sqlite_open_raw_ffi(
      b":memory:",
      SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE,
      out_db,
      short_err,
      4096,
    ),
    SQLITE_OK,
  )
  assert_true(out_db[0] != 0UL)
  let db : Database = { raw: win32_sqlite_db_wrap_ffi(out_db[0]), }

  // 3. prepare: negative sql_len and sql_len > buffer length rejected with SQLITE_MISUSE.
  let out_stmt : FixedArray[UInt64] = FixedArray::make(1, 0UL)
  assert_eq(
    win32_sqlite_prepare_ffi(db.raw, b"SELECT 1;", -1, out_stmt),
    SQLITE_MISUSE,
  )
  assert_eq(
    win32_sqlite_prepare_ffi(db.raw, b"SELECT 1;", 9999, out_stmt),
    SQLITE_MISUSE,
  )
  let empty_stmt : FixedArray[UInt64] = FixedArray::make(0, 0UL)
  assert_eq(
    win32_sqlite_prepare_ffi(db.raw, b"SELECT 1;", 9, empty_stmt),
    SQLITE_MISUSE,
  )

  // 4. bind_text / bind_blob: negative & OOB lengths rejected with SQLITE_MISUSE.
  let s = db.prepare("SELECT ?1, ?2;")
  assert_eq(win32_sqlite_bind_text_ffi(s.raw, 1, b"abc", -1), SQLITE_MISUSE)
  assert_eq(win32_sqlite_bind_text_ffi(s.raw, 1, b"abc", 100), SQLITE_MISUSE)
  assert_eq(win32_sqlite_bind_blob_ffi(s.raw, 2, b"xyz", -5), SQLITE_MISUSE)
  assert_eq(win32_sqlite_bind_blob_ffi(s.raw, 2, b"xyz", 100), SQLITE_MISUSE)
  s.finalize()
  db.close()
}

///|
test "Winsqlite concurrent multi-threaded queries vs close and GC finalizer stress" {
  if !is_available() {
    return
  }

  let db = Database::open_memory()
  db.exec("CREATE TABLE t (id INTEGER PRIMARY KEY, val TEXT);")
  db.exec("INSERT INTO t (val) VALUES ('seed');")
  let shared_stmt = db.prepare("SELECT count(*) FROM t;")

  let ops_done : Ref[Int32] = { val: 0, }
  @Win32Runtime.with_threads(fn() raise {
    let workers : Array[@Win32Runtime.OwnedHandle] = []
    for tid in 0..<4 {
      workers.push(
        @Win32Runtime.spawn_thread(fn() {
          for i in 0..<40 {
            if tid % 2 == 0 {
              // Concurrent inserts + metadata queries racing with close()
              db.exec("INSERT INTO t (val) VALUES ('w\{tid}_\{i}');") catch {
                _ => ()
              }
              ignore(db.changes())
              ignore(db.last_insert_rowid())
              ignore(db.errmsg())
            } else {
              // Concurrent statement step/reset/column reads racing with finalize()/close()
              let stepped = shared_stmt.step() catch { _ => false }
              if stepped {
                ignore(shared_stmt.column_count())
                ignore(shared_stmt.column_int64(0))
              }
              shared_stmt.reset() catch {
                _ => ()
              }
            }
            ops_done.val += 1
          }
          1U
        }),
      )
    }

    // Halfway through, close statement and DB concurrently with running workers.
    @Win32Runtime.sleep_gil_released(2U)
    shared_stmt.finalize() catch {
      _ => ()
    }
    db.close() catch {
      _ => ()
    }

    for w in workers {
      assert_eq(@Win32Runtime.join_thread(w), 1U)
      assert_true(w.close() is Ok(_))
    }
  })

  assert_eq(ops_done.val, 160)
  assert_true(db.is_closed())

  // Drop unclosed databases & statements to exercise async background dispose finalizers.
  for _ in 0..<24 {
    let d = Database::open_memory()
    d.exec("CREATE TABLE tmp (x INT);")
    let st = d.prepare("SELECT x FROM tmp;")
    ignore(st.step())
  }
  assert_eq(@Win32Runtime.gil_sources(), 0L)
}
