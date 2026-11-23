///|
test "Winsqlite version and availability" {
  assert_true(@Winsqlite.is_available())
  let ver = @Winsqlite.sqlite_version()
  assert_true(ver.length() > 0)
  assert_true(ver.has_prefix("3."))
}

///|
test "Winsqlite memory database CRUD, types, blob, null, reset, and metadata" {
  let db = @Winsqlite.Database::open_memory()
  db.exec(
    "CREATE TABLE items (id INTEGER PRIMARY KEY, name TEXT, score REAL, payload BLOB, note TEXT);",
  )

  let ins = db.prepare(
    "INSERT INTO items (name, score, payload, note) VALUES (?1, ?2, ?3, ?4);",
  )
  let blob1 = Bytes::from_array([b'\x00', b'\x01', b'\xFE', b'\xFF'])
  ins.bind_text(1, "alpha-中文-🚀")
  ins.bind_double(2, 42.5)
  ins.bind_blob(3, blob1)
  ins.bind_null(4)
  assert_true(!ins.step())
  assert_eq(db.changes(), 1)
  assert_eq(db.last_insert_rowid(), 1L)

  // Re-bind and re-execute after reset()
  ins.reset()
  ins.bind_text(1, "")
  ins.bind_double(2, -3.25)
  ins.bind_blob(3, b"")
  ins.bind_text(4, "second")
  assert_true(!ins.step())
  assert_eq(db.last_insert_rowid(), 2L)
  ins.finalize()
  // Idempotent finalize
  ins.finalize()

  // Big int64 roundtrip
  let big : Int64 = 9_000_000_000_123L
  let ins_big = db.prepare("INSERT INTO items (id, name) VALUES (?1, ?2);")
  ins_big.bind_int64(1, big)
  ins_big.bind_text(2, "big")
  assert_true(!ins_big.step())
  assert_eq(db.last_insert_rowid(), big)
  ins_big.finalize()

  // Query and verify columns, names, types, values
  let q = db.prepare(
    "SELECT id, name, score, payload, note FROM items ORDER BY id;",
  )
  assert_eq(q.column_count(), 5)
  assert_eq(q.column_name(0), "id")
  assert_eq(q.column_name(1), "name")
  assert_eq(q.column_name(2), "score")
  assert_eq(q.column_name(3), "payload")
  assert_eq(q.column_name(4), "note")

  assert_true(q.step())
  assert_eq(q.column_type(0), @Winsqlite.SQLITE_INTEGER)
  assert_eq(q.column_int64(0), 1L)
  assert_eq(q.column_type(1), @Winsqlite.SQLITE_TEXT)
  assert_eq(q.column_text(1), "alpha-中文-🚀")
  assert_eq(q.column_type(2), @Winsqlite.SQLITE_FLOAT)
  assert_eq(q.column_double(2), 42.5)
  assert_eq(q.column_type(3), @Winsqlite.SQLITE_BLOB)
  assert_eq(q.column_blob(3), blob1)
  assert_eq(q.column_type(4), @Winsqlite.SQLITE_NULL)
  assert_eq(q.column_text(4), "")

  assert_true(q.step())
  assert_eq(q.column_int64(0), 2L)
  assert_eq(q.column_type(1), @Winsqlite.SQLITE_TEXT)
  assert_eq(q.column_text(1), "")
  assert_eq(q.column_double(2), -3.25)
  assert_eq(q.column_type(3), @Winsqlite.SQLITE_BLOB)
  assert_eq(q.column_blob(3), b"")
  assert_eq(q.column_text(4), "second")

  assert_true(q.step())
  assert_eq(q.column_int64(0), big)
  assert_eq(q.column_text(1), "big")
  assert_eq(q.column_type(2), @Winsqlite.SQLITE_NULL)

  assert_true(!q.step())
  q.finalize()

  assert_true(!db.is_closed())
  db.close()
  assert_true(db.is_closed())
  // Idempotent close
  db.close()
}

///|
test "Winsqlite file persistence and open_readonly" {
  let db_path = "_build/winsqlite_test_persist.db"
  // Clean up any leftover file via SQLite overwrite / DROP
  let db1 = @Winsqlite.Database::open(db_path)
  db1.exec("DROP TABLE IF EXISTS kv;")
  db1.exec("CREATE TABLE kv (k TEXT PRIMARY KEY, v INTEGER);")
  let ins = db1.prepare("INSERT INTO kv (k, v) VALUES (?1, ?2);")
  ins.bind_text(1, "answer")
  ins.bind_int64(2, 42L)
  assert_true(!ins.step())
  ins.finalize()
  db1.close()

  let ro = @Winsqlite.Database::open_readonly(db_path)
  let q = ro.prepare("SELECT v FROM kv WHERE k = ?1;")
  q.bind_text(1, "answer")
  assert_true(q.step())
  assert_eq(q.column_int64(0), 42L)
  assert_true(!q.step())
  q.finalize()

  // Writing to a readonly connection must raise SqliteError
  let write_failed = try {
    ro.exec("INSERT INTO kv (k, v) VALUES ('x', 1);")
    false
  } catch {
    @Winsqlite.SqliteError(code~, message~) =>
      code != @Winsqlite.SQLITE_OK && message.length() > 0
  }
  assert_true(write_failed)
  ro.close()
}

///|
test "Winsqlite error handling and closed/finalized guards" {
  // Opening a missing file in readonly mode raises SqliteError
  let missing_failed = try {
    let _ = @Winsqlite.Database::open_readonly(
      "_build/nonexistent_winsqlite_12345.db",
    )
    false
  } catch {
    @Winsqlite.SqliteError(code~, message~) =>
      code != @Winsqlite.SQLITE_OK && message.length() > 0
  }
  assert_true(missing_failed)

  let db = @Winsqlite.Database::open_memory()
  // Syntax error
  let syntax_failed = try {
    db.exec("NOT VALID SQL AT ALL;")
    false
  } catch {
    @Winsqlite.SqliteError(code~, message~) =>
      code == @Winsqlite.SQLITE_ERROR && message.length() > 0
  }
  assert_true(syntax_failed)

  // Constraint violation
  db.exec("CREATE TABLE u (id INTEGER PRIMARY KEY); INSERT INTO u VALUES (1);")
  let constraint_failed = try {
    db.exec("INSERT INTO u VALUES (1);")
    false
  } catch {
    @Winsqlite.SqliteError(code~, message~) =>
      code != @Winsqlite.SQLITE_OK && message.length() > 0
  }
  assert_true(constraint_failed)

  // Empty prepare raises SqliteError
  let empty_prep = try {
    let _ = db.prepare("   ")
    false
  } catch {
    @Winsqlite.SqliteError(code~, message~) =>
      code == @Winsqlite.SQLITE_MISUSE && message.length() > 0
  }
  assert_true(empty_prep)

  // Finalized statement guard
  let s = db.prepare("SELECT 1;")
  s.finalize()
  let fin_err = try {
    let _ = s.step()
    false
  } catch {
    @Winsqlite.SqliteError(code~, ..) => code == @Winsqlite.SQLITE_MISUSE
  }
  assert_true(fin_err)

  // Closed database guard
  db.close()
  let closed_err = try {
    db.exec("SELECT 1;")
    false
  } catch {
    @Winsqlite.SqliteError(code~, ..) => code == @Winsqlite.SQLITE_MISUSE
  }
  assert_true(closed_err)
}
