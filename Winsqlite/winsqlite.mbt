///|
/// Lazy-loaded Windows `winsqlite3.dll` (and host `libsqlite3`) bindings.
/// Zero static `.lib` link flags required.

///|
pub const SQLITE_OK : Int32 = 0

///|
pub const SQLITE_ERROR : Int32 = 1

///|
pub const SQLITE_BUSY : Int32 = 5

///|
pub const SQLITE_CONSTRAINT : Int32 = 19

///|
pub const SQLITE_MISUSE : Int32 = 21

///|
pub const SQLITE_ROW : Int32 = 100

///|
pub const SQLITE_DONE : Int32 = 101

///|
pub const SQLITE_UNAVAILABLE : Int32 = -1

///|
pub const SQLITE_INTEGER : Int32 = 1

///|
pub const SQLITE_FLOAT : Int32 = 2

///|
pub const SQLITE_TEXT : Int32 = 3

///|
pub const SQLITE_BLOB : Int32 = 4

///|
pub const SQLITE_NULL : Int32 = 5

///|
pub const SQLITE_OPEN_READONLY : Int32 = 0x00000001

///|
pub const SQLITE_OPEN_READWRITE : Int32 = 0x00000002

///|
pub const SQLITE_OPEN_CREATE : Int32 = 0x00000004

///|
pub const SQLITE_OPEN_URI : Int32 = 0x00000040

///|
pub const SQLITE_OPEN_MEMORY : Int32 = 0x00000080

///|
pub const SQLITE_OPEN_FULLMUTEX : Int32 = 0x00010000

///|
#derive(Eq, Debug)
pub(all) suberror SqliteError {
  SqliteError(code~ : Int32, message~ : String)
}

///|
pub extend SqliteError with Eq::{equal, not_equal}

///|
pub extend SqliteError with @debug.Debug::{to_repr}

///|
pub impl Show for SqliteError with fn output(self, logger) {
  match self {
    SqliteError(code~, message~) =>
      logger.write_string("SqliteError(\{code}: \{message})")
  }
}

///|
pub extend SqliteError with Show::{output, to_string}

///|
type DbHandle

///|
type StmtHandle

///|
/// Handle to an open SQLite3 database connection (closed deterministically via
/// `close()` or by the GC finalizer via `sqlite3_close_v2`).
pub struct Database {
  raw : DbHandle
}

///|
/// Compiled SQLite3 prepared statement (finalized deterministically via
/// `finalize()` or by the GC finalizer via `sqlite3_finalize`).
pub struct Statement {
  raw : StmtHandle
  db : Database
}

///|
extern "C" fn win32_sqlite_available_ffi() -> Int32 = "win32_sqlite_available"

///|
extern "C" fn win32_sqlite_libversion_ffi() -> Bytes = "win32_sqlite_libversion"

///|
extern "C" fn win32_sqlite_db_wrap_ffi(raw_db : UInt64) -> DbHandle = "win32_sqlite_db_wrap"

///|
#borrow(path_cstr, out_db, out_err)
extern "C" fn win32_sqlite_open_raw_ffi(
  path_cstr : Bytes,
  flags : Int32,
  out_db : FixedArray[UInt64],
  out_err : FixedArray[Byte],
  out_err_cap : Int32,
) -> Int32 = "win32_sqlite_open_raw"

///|
#borrow(db)
extern "C" fn win32_sqlite_close_ffi(db : DbHandle) -> Int32 = "win32_sqlite_close"

///|
#borrow(db)
extern "C" fn win32_sqlite_is_closed_ffi(db : DbHandle) -> Int32 = "win32_sqlite_is_closed"

///|
#borrow(db)
extern "C" fn win32_sqlite_errmsg_ffi(db : DbHandle) -> Bytes = "win32_sqlite_errmsg"

///|
#borrow(db, sql_cstr)
extern "C" fn win32_sqlite_exec_ffi(db : DbHandle, sql_cstr : Bytes) -> Int32 = "win32_sqlite_exec"

///|
#borrow(db)
extern "C" fn win32_sqlite_changes_ffi(db : DbHandle) -> Int32 = "win32_sqlite_changes"

///|
#borrow(db)
extern "C" fn win32_sqlite_last_insert_rowid_ffi(db : DbHandle) -> Int64 = "win32_sqlite_last_insert_rowid"

///|
#borrow(db, sql_bytes, out_stmt)
extern "C" fn win32_sqlite_prepare_ffi(
  db : DbHandle,
  sql_bytes : Bytes,
  sql_len : Int32,
  out_stmt : FixedArray[UInt64],
) -> Int32 = "win32_sqlite_prepare"

///|
#borrow(db)
extern "C" fn win32_sqlite_stmt_wrap_ffi(
  raw_stmt : UInt64,
  db : DbHandle,
) -> StmtHandle = "win32_sqlite_stmt_wrap"

///|
#borrow(stmt)
extern "C" fn win32_sqlite_stmt_finalize_ffi(stmt : StmtHandle) -> Int32 = "win32_sqlite_stmt_finalize"

///|
#borrow(stmt)
extern "C" fn win32_sqlite_stmt_reset_ffi(stmt : StmtHandle) -> Int32 = "win32_sqlite_stmt_reset"

///|
#borrow(stmt)
extern "C" fn win32_sqlite_stmt_step_ffi(stmt : StmtHandle) -> Int32 = "win32_sqlite_stmt_step"

///|
#borrow(stmt)
extern "C" fn win32_sqlite_bind_null_ffi(
  stmt : StmtHandle,
  index : Int32,
) -> Int32 = "win32_sqlite_bind_null"

///|
#borrow(stmt)
extern "C" fn win32_sqlite_bind_int64_ffi(
  stmt : StmtHandle,
  index : Int32,
  value : Int64,
) -> Int32 = "win32_sqlite_bind_int64"

///|
#borrow(stmt)
extern "C" fn win32_sqlite_bind_double_ffi(
  stmt : StmtHandle,
  index : Int32,
  value : Double,
) -> Int32 = "win32_sqlite_bind_double"

///|
#borrow(stmt, text_bytes)
extern "C" fn win32_sqlite_bind_text_ffi(
  stmt : StmtHandle,
  index : Int32,
  text_bytes : Bytes,
  len : Int32,
) -> Int32 = "win32_sqlite_bind_text"

///|
#borrow(stmt, blob_bytes)
extern "C" fn win32_sqlite_bind_blob_ffi(
  stmt : StmtHandle,
  index : Int32,
  blob_bytes : Bytes,
  len : Int32,
) -> Int32 = "win32_sqlite_bind_blob"

///|
#borrow(stmt)
extern "C" fn win32_sqlite_column_count_ffi(stmt : StmtHandle) -> Int32 = "win32_sqlite_column_count"

///|
#borrow(stmt)
extern "C" fn win32_sqlite_column_name_ffi(
  stmt : StmtHandle,
  col : Int32,
) -> Bytes = "win32_sqlite_column_name"

///|
#borrow(stmt)
extern "C" fn win32_sqlite_column_type_ffi(
  stmt : StmtHandle,
  col : Int32,
) -> Int32 = "win32_sqlite_column_type"

///|
#borrow(stmt)
extern "C" fn win32_sqlite_column_int64_ffi(
  stmt : StmtHandle,
  col : Int32,
) -> Int64 = "win32_sqlite_column_int64"

///|
#borrow(stmt)
extern "C" fn win32_sqlite_column_double_ffi(
  stmt : StmtHandle,
  col : Int32,
) -> Double = "win32_sqlite_column_double"

///|
#borrow(stmt)
extern "C" fn win32_sqlite_column_text_ffi(
  stmt : StmtHandle,
  col : Int32,
) -> Bytes = "win32_sqlite_column_text"

///|
#borrow(stmt)
extern "C" fn win32_sqlite_column_blob_ffi(
  stmt : StmtHandle,
  col : Int32,
) -> Bytes = "win32_sqlite_column_blob"

///|
fn decode_utf8_bytes(b : Bytes) -> String {
  @Win32Runtime.from_cstr_slice(b, b.length())
}

///|
fn encode_utf8_raw(s : String) -> Bytes {
  let out : Array[Byte] = []
  for ch in s {
    let cp = ch.to_int()
    if cp < 0x80 {
      out.push(cp.to_byte())
    } else if cp < 0x800 {
      out.push((0xC0 | (cp >> 6)).to_byte())
      out.push((0x80 | (cp & 0x3F)).to_byte())
    } else if cp < 0x10000 {
      out.push((0xE0 | (cp >> 12)).to_byte())
      out.push((0x80 | ((cp >> 6) & 0x3F)).to_byte())
      out.push((0x80 | (cp & 0x3F)).to_byte())
    } else {
      out.push((0xF0 | (cp >> 18)).to_byte())
      out.push((0x80 | ((cp >> 12) & 0x3F)).to_byte())
      out.push((0x80 | ((cp >> 6) & 0x3F)).to_byte())
      out.push((0x80 | (cp & 0x3F)).to_byte())
    }
  }
  Bytes::from_array(out)
}

///|
fn check_db_rc(db : Database, rc : Int32) -> Unit raise SqliteError {
  if rc != SQLITE_OK {
    raise SqliteError(code=rc, message=db.errmsg())
  }
}

///|
fn open_with_flags(path : String, flags : Int32) -> Database raise SqliteError {
  let path_cstr = @Win32Runtime.to_cstr(path)
  let out_db : FixedArray[UInt64] = FixedArray::make(1, 0UL)
  let out_err : FixedArray[Byte] = FixedArray::make(512, b'\x00')
  let rc = win32_sqlite_open_raw_ffi(path_cstr, flags, out_db, out_err, 512)
  if rc != SQLITE_OK {
    raise SqliteError(code=rc, message=@Win32Runtime.from_cstr_fixed(out_err))
  }
  { raw: win32_sqlite_db_wrap_ffi(out_db[0]), }
}

///|
/// Return `true` when the platform SQLite3 shared library (`winsqlite3.dll` on
/// Windows, `libsqlite3` on macOS/Linux) was loaded and all symbols resolved.
pub fn is_available() -> Bool {
  win32_sqlite_available_ffi() != 0
}

///|
/// Return the runtime SQLite3 version string (e.g. `"3.43.2"`), or `""` if the
/// SQLite3 shared library is unavailable.
pub fn sqlite_version() -> String {
  decode_utf8_bytes(win32_sqlite_libversion_ffi())
}

///|
/// Open or create a SQLite database at `path` (`READWRITE | CREATE`).
pub fn Database::open(path : String) -> Database raise SqliteError {
  open_with_flags(path, SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE)
}

///|
/// Open an existing SQLite database at `path` in read-only mode.
pub fn Database::open_readonly(path : String) -> Database raise SqliteError {
  open_with_flags(path, SQLITE_OPEN_READONLY)
}

///|
/// Open a fresh private in-memory SQLite database (`":memory:"`).
pub fn Database::open_memory() -> Database raise SqliteError {
  open_with_flags(":memory:", SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE)
}

///|
/// Return `true` if `close()` has been called on this `Database`.
pub fn Database::is_closed(self : Database) -> Bool {
  win32_sqlite_is_closed_ffi(self.raw) != 0
}

///|
/// Return the most recent error message on this connection.
pub fn Database::errmsg(self : Database) -> String {
  decode_utf8_bytes(win32_sqlite_errmsg_ffi(self.raw))
}

///|
/// Close the database connection (`sqlite3_close_v2`). Idempotent.
pub fn Database::close(self : Database) -> Unit raise SqliteError {
  let rc = win32_sqlite_close_ffi(self.raw)
  if rc != SQLITE_OK {
    raise SqliteError(code=rc, message=self.errmsg())
  }
}

///|
/// Execute one or more semicolon-separated SQL statements without results.
pub fn Database::exec(self : Database, sql : String) -> Unit raise SqliteError {
  let sql_cstr = @Win32Runtime.to_cstr(sql)
  let rc = win32_sqlite_exec_ffi(self.raw, sql_cstr)
  check_db_rc(self, rc)
}

///|
/// Compile a SQL statement into a `Statement` (`sqlite3_prepare_v2`).
pub fn Database::prepare(
  self : Database,
  sql : String,
) -> Statement raise SqliteError {
  let sql_bytes = encode_utf8_raw(sql)
  let out_stmt : FixedArray[UInt64] = FixedArray::make(1, 0UL)
  let rc = win32_sqlite_prepare_ffi(
    self.raw,
    sql_bytes,
    sql_bytes.length(),
    out_stmt,
  )
  check_db_rc(self, rc)
  if out_stmt[0] == 0UL {
    raise SqliteError(code=SQLITE_MISUSE, message="empty SQL statement")
  }
  { raw: win32_sqlite_stmt_wrap_ffi(out_stmt[0], self.raw), db: self, }
}

///|
/// Number of rows modified by the most recent `INSERT`, `UPDATE`, or `DELETE`.
pub fn Database::changes(self : Database) -> Int32 {
  win32_sqlite_changes_ffi(self.raw)
}

///|
/// Rowid of the most recent successful `INSERT` on this connection.
pub fn Database::last_insert_rowid(self : Database) -> Int64 {
  win32_sqlite_last_insert_rowid_ffi(self.raw)
}

///|
/// Bind SQL `NULL` to 1-based parameter `index`.
pub fn Statement::bind_null(
  self : Statement,
  index : Int32,
) -> Unit raise SqliteError {
  let rc = win32_sqlite_bind_null_ffi(self.raw, index)
  check_db_rc(self.db, rc)
}

///|
/// Bind a 64-bit signed integer to 1-based parameter `index`.
pub fn Statement::bind_int64(
  self : Statement,
  index : Int32,
  value : Int64,
) -> Unit raise SqliteError {
  let rc = win32_sqlite_bind_int64_ffi(self.raw, index, value)
  check_db_rc(self.db, rc)
}

///|
/// Bind a 64-bit IEEE-754 floating-point number to 1-based parameter `index`.
pub fn Statement::bind_double(
  self : Statement,
  index : Int32,
  value : Double,
) -> Unit raise SqliteError {
  let rc = win32_sqlite_bind_double_ffi(self.raw, index, value)
  check_db_rc(self.db, rc)
}

///|
/// Bind a UTF-8 `String` to 1-based parameter `index`.
pub fn Statement::bind_text(
  self : Statement,
  index : Int32,
  value : String,
) -> Unit raise SqliteError {
  let bytes = encode_utf8_raw(value)
  let rc = win32_sqlite_bind_text_ffi(self.raw, index, bytes, bytes.length())
  check_db_rc(self.db, rc)
}

///|
/// Bind raw `Bytes` as a `BLOB` to 1-based parameter `index`.
pub fn Statement::bind_blob(
  self : Statement,
  index : Int32,
  value : Bytes,
) -> Unit raise SqliteError {
  let rc = win32_sqlite_bind_blob_ffi(self.raw, index, value, value.length())
  check_db_rc(self.db, rc)
}

///|
/// Advance the statement by one step. Returns `true` when a row is available
/// (`SQLITE_ROW`), `false` when execution finished (`SQLITE_DONE`), or raises
/// `SqliteError` on failure.
pub fn Statement::step(self : Statement) -> Bool raise SqliteError {
  let rc = win32_sqlite_stmt_step_ffi(self.raw)
  if rc == SQLITE_ROW {
    true
  } else if rc == SQLITE_DONE {
    false
  } else {
    raise SqliteError(code=rc, message=self.db.errmsg())
  }
}

///|
/// Reset the prepared statement so it can be re-executed (bindings are preserved).
pub fn Statement::reset(self : Statement) -> Unit raise SqliteError {
  let rc = win32_sqlite_stmt_reset_ffi(self.raw)
  check_db_rc(self.db, rc)
}

///|
/// Finalize and release the prepared statement (`sqlite3_finalize`). Idempotent.
pub fn Statement::finalize(self : Statement) -> Unit raise SqliteError {
  let rc = win32_sqlite_stmt_finalize_ffi(self.raw)
  check_db_rc(self.db, rc)
}

///|
/// Number of columns in the statement's result set.
pub fn Statement::column_count(self : Statement) -> Int32 {
  win32_sqlite_column_count_ffi(self.raw)
}

///|
/// Name of 0-based result column `col`.
pub fn Statement::column_name(self : Statement, col : Int32) -> String {
  decode_utf8_bytes(win32_sqlite_column_name_ffi(self.raw, col))
}

///|
/// SQLite datatype code (`SQLITE_INTEGER`, `SQLITE_FLOAT`, `SQLITE_TEXT`,
/// `SQLITE_BLOB`, `SQLITE_NULL`) of 0-based result column `col`.
pub fn Statement::column_type(self : Statement, col : Int32) -> Int32 {
  win32_sqlite_column_type_ffi(self.raw, col)
}

///|
/// Read 0-based result column `col` as `Int64`.
pub fn Statement::column_int64(self : Statement, col : Int32) -> Int64 {
  win32_sqlite_column_int64_ffi(self.raw, col)
}

///|
/// Read 0-based result column `col` as `Double`.
pub fn Statement::column_double(self : Statement, col : Int32) -> Double {
  win32_sqlite_column_double_ffi(self.raw, col)
}

///|
/// Read 0-based result column `col` as UTF-8 `String`.
pub fn Statement::column_text(self : Statement, col : Int32) -> String {
  decode_utf8_bytes(win32_sqlite_column_text_ffi(self.raw, col))
}

///|
/// Read 0-based result column `col` as `Bytes`.
pub fn Statement::column_blob(self : Statement, col : Int32) -> Bytes {
  win32_sqlite_column_blob_ffi(self.raw, col)
}
