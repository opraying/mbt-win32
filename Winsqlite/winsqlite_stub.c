/*
 * Lazy runtime SQLite3 loader with zero static .lib / -l link flags.
 *
 * - On Windows (_WIN32): loads winsqlite3.dll from System32 via
 *   LoadLibraryExW(..., LOAD_LIBRARY_SEARCH_SYSTEM32) + GetProcAddress.
 * - On macOS / Linux: loads libsqlite3.dylib / libsqlite3.so.0 / libsqlite3.so
 *   via dlopen + dlsym so host `moon test` runs real SQLite tests.
 *
 * Written in strict C11 (/std:c11 on MSVC, -std=c11 on Clang).
 */
#include <moonbit.h>
#include <stdint.h>
#include <stddef.h>
#include <stdlib.h>
#include <string.h>

#ifdef _WIN32
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>
#else
#include <dlfcn.h>
#include <pthread.h>
#endif

#define WIN32_SQLITE_OK 0
#define WIN32_SQLITE_MISUSE 21
#define WIN32_SQLITE_NULL 5
#define WIN32_SQLITE_UNAVAILABLE (-1)

typedef const char *(*sqlite3_libversion_fn)(void);
typedef int (*sqlite3_open_v2_fn)(const char *, void **, int, const char *);
typedef int (*sqlite3_close_v2_fn)(void *);
typedef int (*sqlite3_exec_fn)(
    void *, const char *, int (*)(void *, int, char **, char **), void *, char **);
typedef int (*sqlite3_prepare_v2_fn)(
    void *, const char *, int, void **, const char **);
typedef int (*sqlite3_step_fn)(void *);
typedef int (*sqlite3_reset_fn)(void *);
typedef int (*sqlite3_finalize_fn)(void *);
typedef int (*sqlite3_bind_null_fn)(void *, int);
typedef int (*sqlite3_bind_int64_fn)(void *, int, int64_t);
typedef int (*sqlite3_bind_double_fn)(void *, int, double);
typedef void (*sqlite3_destructor_fn)(void *);
typedef int (*sqlite3_bind_text_fn)(
    void *, int, const char *, int, sqlite3_destructor_fn);
typedef int (*sqlite3_bind_blob_fn)(
    void *, int, const void *, int, sqlite3_destructor_fn);
typedef int (*sqlite3_column_count_fn)(void *);
typedef const char *(*sqlite3_column_name_fn)(void *, int);
typedef int (*sqlite3_column_type_fn)(void *, int);
typedef int64_t (*sqlite3_column_int64_fn)(void *, int);
typedef double (*sqlite3_column_double_fn)(void *, int);
typedef const unsigned char *(*sqlite3_column_text_fn)(void *, int);
typedef const void *(*sqlite3_column_blob_fn)(void *, int);
typedef int (*sqlite3_column_bytes_fn)(void *, int);
typedef int (*sqlite3_changes_fn)(void *);
typedef int64_t (*sqlite3_last_insert_rowid_fn)(void *);
typedef const char *(*sqlite3_errmsg_fn)(void *);

typedef struct {
  sqlite3_libversion_fn libversion;
  sqlite3_open_v2_fn open_v2;
  sqlite3_close_v2_fn close_v2;
  sqlite3_exec_fn exec;
  sqlite3_prepare_v2_fn prepare_v2;
  sqlite3_step_fn step;
  sqlite3_reset_fn reset;
  sqlite3_finalize_fn finalize;
  sqlite3_bind_null_fn bind_null;
  sqlite3_bind_int64_fn bind_int64;
  sqlite3_bind_double_fn bind_double;
  sqlite3_bind_text_fn bind_text;
  sqlite3_bind_blob_fn bind_blob;
  sqlite3_column_count_fn column_count;
  sqlite3_column_name_fn column_name;
  sqlite3_column_type_fn column_type;
  sqlite3_column_int64_fn column_int64;
  sqlite3_column_double_fn column_double;
  sqlite3_column_text_fn column_text;
  sqlite3_column_blob_fn column_blob;
  sqlite3_column_bytes_fn column_bytes;
  sqlite3_changes_fn changes;
  sqlite3_last_insert_rowid_fn last_insert_rowid;
  sqlite3_errmsg_fn errmsg;
} win32_sqlite_api_t;

static win32_sqlite_api_t g_sqlite;
static int32_t g_sqlite_ready = 0;

#ifdef _WIN32
static INIT_ONCE g_sqlite_once = INIT_ONCE_STATIC_INIT;

static int sqlite_sym(HMODULE mod, const char *name, void *dst, size_t sz) {
  FARPROC p = GetProcAddress(mod, name);
  if (p == NULL) {
    return 0;
  }
  memcpy(dst, &p, sz);
  return 1;
}

static void sqlite_load_impl(void) {
  HMODULE mod = LoadLibraryExW(
      L"winsqlite3.dll", NULL, LOAD_LIBRARY_SEARCH_SYSTEM32);
  if (mod == NULL) {
    g_sqlite_ready = 0;
    return;
  }
  int ok = 1;
  ok = ok && sqlite_sym(mod, "sqlite3_libversion", &g_sqlite.libversion, sizeof(g_sqlite.libversion));
  ok = ok && sqlite_sym(mod, "sqlite3_open_v2", &g_sqlite.open_v2, sizeof(g_sqlite.open_v2));
  ok = ok && sqlite_sym(mod, "sqlite3_close_v2", &g_sqlite.close_v2, sizeof(g_sqlite.close_v2));
  ok = ok && sqlite_sym(mod, "sqlite3_exec", &g_sqlite.exec, sizeof(g_sqlite.exec));
  ok = ok && sqlite_sym(mod, "sqlite3_prepare_v2", &g_sqlite.prepare_v2, sizeof(g_sqlite.prepare_v2));
  ok = ok && sqlite_sym(mod, "sqlite3_step", &g_sqlite.step, sizeof(g_sqlite.step));
  ok = ok && sqlite_sym(mod, "sqlite3_reset", &g_sqlite.reset, sizeof(g_sqlite.reset));
  ok = ok && sqlite_sym(mod, "sqlite3_finalize", &g_sqlite.finalize, sizeof(g_sqlite.finalize));
  ok = ok && sqlite_sym(mod, "sqlite3_bind_null", &g_sqlite.bind_null, sizeof(g_sqlite.bind_null));
  ok = ok && sqlite_sym(mod, "sqlite3_bind_int64", &g_sqlite.bind_int64, sizeof(g_sqlite.bind_int64));
  ok = ok && sqlite_sym(mod, "sqlite3_bind_double", &g_sqlite.bind_double, sizeof(g_sqlite.bind_double));
  ok = ok && sqlite_sym(mod, "sqlite3_bind_text", &g_sqlite.bind_text, sizeof(g_sqlite.bind_text));
  ok = ok && sqlite_sym(mod, "sqlite3_bind_blob", &g_sqlite.bind_blob, sizeof(g_sqlite.bind_blob));
  ok = ok && sqlite_sym(mod, "sqlite3_column_count", &g_sqlite.column_count, sizeof(g_sqlite.column_count));
  ok = ok && sqlite_sym(mod, "sqlite3_column_name", &g_sqlite.column_name, sizeof(g_sqlite.column_name));
  ok = ok && sqlite_sym(mod, "sqlite3_column_type", &g_sqlite.column_type, sizeof(g_sqlite.column_type));
  ok = ok && sqlite_sym(mod, "sqlite3_column_int64", &g_sqlite.column_int64, sizeof(g_sqlite.column_int64));
  ok = ok && sqlite_sym(mod, "sqlite3_column_double", &g_sqlite.column_double, sizeof(g_sqlite.column_double));
  ok = ok && sqlite_sym(mod, "sqlite3_column_text", &g_sqlite.column_text, sizeof(g_sqlite.column_text));
  ok = ok && sqlite_sym(mod, "sqlite3_column_blob", &g_sqlite.column_blob, sizeof(g_sqlite.column_blob));
  ok = ok && sqlite_sym(mod, "sqlite3_column_bytes", &g_sqlite.column_bytes, sizeof(g_sqlite.column_bytes));
  ok = ok && sqlite_sym(mod, "sqlite3_changes", &g_sqlite.changes, sizeof(g_sqlite.changes));
  ok = ok && sqlite_sym(mod, "sqlite3_last_insert_rowid", &g_sqlite.last_insert_rowid, sizeof(g_sqlite.last_insert_rowid));
  ok = ok && sqlite_sym(mod, "sqlite3_errmsg", &g_sqlite.errmsg, sizeof(g_sqlite.errmsg));
  if (!ok) {
    memset(&g_sqlite, 0, sizeof(g_sqlite));
    FreeLibrary(mod);
    g_sqlite_ready = 0;
  } else {
    g_sqlite_ready = 1;
  }
}

static BOOL CALLBACK sqlite_init_once_cb(
    PINIT_ONCE once, PVOID param, PVOID *ctx) {
  (void)once;
  (void)param;
  (void)ctx;
  sqlite_load_impl();
  return TRUE;
}

static int32_t sqlite_ensure_loaded(void) {
  InitOnceExecuteOnce(&g_sqlite_once, sqlite_init_once_cb, NULL, NULL);
  return g_sqlite_ready;
}
#else
static pthread_once_t g_sqlite_once = PTHREAD_ONCE_INIT;

static int sqlite_sym(void *mod, const char *name, void *dst, size_t sz) {
  void *p = dlsym(mod, name);
  if (p == NULL) {
    return 0;
  }
  memcpy(dst, &p, sz);
  return 1;
}

static void sqlite_load_impl(void) {
#ifdef __APPLE__
  void *mod = dlopen("libsqlite3.dylib", RTLD_LAZY | RTLD_LOCAL);
#else
  void *mod = dlopen("libsqlite3.so.0", RTLD_LAZY | RTLD_LOCAL);
  if (mod == NULL) {
    mod = dlopen("libsqlite3.so", RTLD_LAZY | RTLD_LOCAL);
  }
#endif
  if (mod == NULL) {
    g_sqlite_ready = 0;
    return;
  }
  int ok = 1;
  ok = ok && sqlite_sym(mod, "sqlite3_libversion", &g_sqlite.libversion, sizeof(g_sqlite.libversion));
  ok = ok && sqlite_sym(mod, "sqlite3_open_v2", &g_sqlite.open_v2, sizeof(g_sqlite.open_v2));
  ok = ok && sqlite_sym(mod, "sqlite3_close_v2", &g_sqlite.close_v2, sizeof(g_sqlite.close_v2));
  ok = ok && sqlite_sym(mod, "sqlite3_exec", &g_sqlite.exec, sizeof(g_sqlite.exec));
  ok = ok && sqlite_sym(mod, "sqlite3_prepare_v2", &g_sqlite.prepare_v2, sizeof(g_sqlite.prepare_v2));
  ok = ok && sqlite_sym(mod, "sqlite3_step", &g_sqlite.step, sizeof(g_sqlite.step));
  ok = ok && sqlite_sym(mod, "sqlite3_reset", &g_sqlite.reset, sizeof(g_sqlite.reset));
  ok = ok && sqlite_sym(mod, "sqlite3_finalize", &g_sqlite.finalize, sizeof(g_sqlite.finalize));
  ok = ok && sqlite_sym(mod, "sqlite3_bind_null", &g_sqlite.bind_null, sizeof(g_sqlite.bind_null));
  ok = ok && sqlite_sym(mod, "sqlite3_bind_int64", &g_sqlite.bind_int64, sizeof(g_sqlite.bind_int64));
  ok = ok && sqlite_sym(mod, "sqlite3_bind_double", &g_sqlite.bind_double, sizeof(g_sqlite.bind_double));
  ok = ok && sqlite_sym(mod, "sqlite3_bind_text", &g_sqlite.bind_text, sizeof(g_sqlite.bind_text));
  ok = ok && sqlite_sym(mod, "sqlite3_bind_blob", &g_sqlite.bind_blob, sizeof(g_sqlite.bind_blob));
  ok = ok && sqlite_sym(mod, "sqlite3_column_count", &g_sqlite.column_count, sizeof(g_sqlite.column_count));
  ok = ok && sqlite_sym(mod, "sqlite3_column_name", &g_sqlite.column_name, sizeof(g_sqlite.column_name));
  ok = ok && sqlite_sym(mod, "sqlite3_column_type", &g_sqlite.column_type, sizeof(g_sqlite.column_type));
  ok = ok && sqlite_sym(mod, "sqlite3_column_int64", &g_sqlite.column_int64, sizeof(g_sqlite.column_int64));
  ok = ok && sqlite_sym(mod, "sqlite3_column_double", &g_sqlite.column_double, sizeof(g_sqlite.column_double));
  ok = ok && sqlite_sym(mod, "sqlite3_column_text", &g_sqlite.column_text, sizeof(g_sqlite.column_text));
  ok = ok && sqlite_sym(mod, "sqlite3_column_blob", &g_sqlite.column_blob, sizeof(g_sqlite.column_blob));
  ok = ok && sqlite_sym(mod, "sqlite3_column_bytes", &g_sqlite.column_bytes, sizeof(g_sqlite.column_bytes));
  ok = ok && sqlite_sym(mod, "sqlite3_changes", &g_sqlite.changes, sizeof(g_sqlite.changes));
  ok = ok && sqlite_sym(mod, "sqlite3_last_insert_rowid", &g_sqlite.last_insert_rowid, sizeof(g_sqlite.last_insert_rowid));
  ok = ok && sqlite_sym(mod, "sqlite3_errmsg", &g_sqlite.errmsg, sizeof(g_sqlite.errmsg));
  if (!ok) {
    memset(&g_sqlite, 0, sizeof(g_sqlite));
    dlclose(mod);
    g_sqlite_ready = 0;
  } else {
    g_sqlite_ready = 1;
  }
}

static int32_t sqlite_ensure_loaded(void) {
  pthread_once(&g_sqlite_once, sqlite_load_impl);
  return g_sqlite_ready;
}
#endif

static sqlite3_destructor_fn sqlite_transient_destructor(void) {
  intptr_t v = -1;
  sqlite3_destructor_fn fn = NULL;
  memcpy(&fn, &v, sizeof(fn));
  return fn;
}

static moonbit_bytes_t cstr_to_moonbit_bytes(const char *s) {
  if (s == NULL) {
    return moonbit_make_bytes_raw(0);
  }
  size_t len = strlen(s);
  if (len == 0) {
    return moonbit_make_bytes_raw(0);
  }
  moonbit_bytes_t out = moonbit_make_bytes_raw((int32_t)len);
  memcpy(out, s, len);
  return out;
}

static void copy_cstr_to_buf(const char *s, uint8_t *buf, int32_t cap) {
  if (buf == NULL || cap <= 0) {
    return;
  }
  if (s == NULL) {
    buf[0] = 0;
    return;
  }
  size_t len = strlen(s);
  if (len >= (size_t)cap) {
    len = (size_t)cap - 1;
  }
  if (len > 0) {
    memcpy(buf, s, len);
  }
  buf[len] = 0;
}

typedef struct {
  void *db;
  int32_t closed;
} win32_sqlite_db_t;

typedef struct {
  void *stmt;
  int32_t finalized;
} win32_sqlite_stmt_t;

static void win32_sqlite_db_finalize_gc(void *p) {
  if (p == NULL) {
    return;
  }
  win32_sqlite_db_t *d = (win32_sqlite_db_t *)p;
  if (!d->closed && d->db != NULL) {
    d->closed = 1;
    void *db = d->db;
    d->db = NULL;
    if (sqlite_ensure_loaded() && g_sqlite.close_v2 != NULL) {
      (void)g_sqlite.close_v2(db);
    }
  }
}

static void win32_sqlite_stmt_finalize_gc(void *p) {
  if (p == NULL) {
    return;
  }
  win32_sqlite_stmt_t *s = (win32_sqlite_stmt_t *)p;
  if (!s->finalized && s->stmt != NULL) {
    s->finalized = 1;
    void *stmt = s->stmt;
    s->stmt = NULL;
    if (sqlite_ensure_loaded() && g_sqlite.finalize != NULL) {
      (void)g_sqlite.finalize(stmt);
    }
  }
}

MOONBIT_FFI_EXPORT
int32_t win32_sqlite_available(void) {
  return sqlite_ensure_loaded();
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t win32_sqlite_libversion(void) {
  if (!sqlite_ensure_loaded()) {
    return moonbit_make_bytes_raw(0);
  }
  return cstr_to_moonbit_bytes(g_sqlite.libversion());
}

MOONBIT_FFI_EXPORT
void *win32_sqlite_db_wrap(uint64_t raw_db) {
  win32_sqlite_db_t *d = (win32_sqlite_db_t *)moonbit_make_external_object(
      win32_sqlite_db_finalize_gc, sizeof(win32_sqlite_db_t));
  d->db = (void *)(uintptr_t)raw_db;
  d->closed = (raw_db == 0) ? 1 : 0;
  return d;
}

MOONBIT_FFI_EXPORT
int32_t win32_sqlite_open_raw(
    moonbit_bytes_t path_cstr,
    int32_t flags,
    uint64_t *out_db,
    uint8_t *out_err,
    int32_t out_err_cap) {
  if (out_db != NULL) {
    *out_db = 0;
  }
  if (out_err != NULL && out_err_cap > 0) {
    out_err[0] = 0;
  }
  if (!sqlite_ensure_loaded()) {
#ifdef _WIN32
    copy_cstr_to_buf("winsqlite3.dll is unavailable in System32", out_err, out_err_cap);
#else
    copy_cstr_to_buf("libsqlite3 shared library is unavailable", out_err, out_err_cap);
#endif
    return WIN32_SQLITE_UNAVAILABLE;
  }
  void *db = NULL;
  const char *path = (path_cstr != NULL) ? (const char *)path_cstr : "";
  int rc = g_sqlite.open_v2(path, &db, (int)flags, NULL);
  if (rc != WIN32_SQLITE_OK) {
    const char *msg = (db != NULL) ? g_sqlite.errmsg(db) : "sqlite3_open_v2 failed";
    copy_cstr_to_buf(msg, out_err, out_err_cap);
    if (db != NULL) {
      (void)g_sqlite.close_v2(db);
    }
    return (int32_t)rc;
  }
  if (out_db != NULL) {
    *out_db = (uint64_t)(uintptr_t)db;
  }
  return WIN32_SQLITE_OK;
}

MOONBIT_FFI_EXPORT
int32_t win32_sqlite_close(void *db_obj) {
  if (db_obj == NULL) {
    return WIN32_SQLITE_OK;
  }
  win32_sqlite_db_t *d = (win32_sqlite_db_t *)db_obj;
  if (d->closed || d->db == NULL) {
    d->closed = 1;
    d->db = NULL;
    return WIN32_SQLITE_OK;
  }
  if (!sqlite_ensure_loaded()) {
    return WIN32_SQLITE_UNAVAILABLE;
  }
  void *db = d->db;
  d->closed = 1;
  d->db = NULL;
  return (int32_t)g_sqlite.close_v2(db);
}

MOONBIT_FFI_EXPORT
int32_t win32_sqlite_is_closed(void *db_obj) {
  if (db_obj == NULL) {
    return 1;
  }
  win32_sqlite_db_t *d = (win32_sqlite_db_t *)db_obj;
  return (d->closed || d->db == NULL) ? 1 : 0;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t win32_sqlite_errmsg(void *db_obj) {
  if (!sqlite_ensure_loaded()) {
#ifdef _WIN32
    return cstr_to_moonbit_bytes("winsqlite3.dll is unavailable in System32");
#else
    return cstr_to_moonbit_bytes("libsqlite3 shared library is unavailable");
#endif
  }
  if (db_obj == NULL) {
    return cstr_to_moonbit_bytes("database is closed");
  }
  win32_sqlite_db_t *d = (win32_sqlite_db_t *)db_obj;
  if (d->closed || d->db == NULL) {
    return cstr_to_moonbit_bytes("database is closed");
  }
  return cstr_to_moonbit_bytes(g_sqlite.errmsg(d->db));
}

MOONBIT_FFI_EXPORT
int32_t win32_sqlite_exec(void *db_obj, moonbit_bytes_t sql_cstr) {
  if (!sqlite_ensure_loaded()) {
    return WIN32_SQLITE_UNAVAILABLE;
  }
  if (db_obj == NULL) {
    return WIN32_SQLITE_MISUSE;
  }
  win32_sqlite_db_t *d = (win32_sqlite_db_t *)db_obj;
  if (d->closed || d->db == NULL) {
    return WIN32_SQLITE_MISUSE;
  }
  const char *sql = (sql_cstr != NULL) ? (const char *)sql_cstr : "";
  return (int32_t)g_sqlite.exec(d->db, sql, NULL, NULL, NULL);
}

MOONBIT_FFI_EXPORT
int32_t win32_sqlite_changes(void *db_obj) {
  if (!sqlite_ensure_loaded() || db_obj == NULL) {
    return 0;
  }
  win32_sqlite_db_t *d = (win32_sqlite_db_t *)db_obj;
  if (d->closed || d->db == NULL) {
    return 0;
  }
  return (int32_t)g_sqlite.changes(d->db);
}

MOONBIT_FFI_EXPORT
int64_t win32_sqlite_last_insert_rowid(void *db_obj) {
  if (!sqlite_ensure_loaded() || db_obj == NULL) {
    return 0;
  }
  win32_sqlite_db_t *d = (win32_sqlite_db_t *)db_obj;
  if (d->closed || d->db == NULL) {
    return 0;
  }
  return (int64_t)g_sqlite.last_insert_rowid(d->db);
}

MOONBIT_FFI_EXPORT
int32_t win32_sqlite_prepare(
    void *db_obj,
    moonbit_bytes_t sql_bytes,
    int32_t sql_len,
    uint64_t *out_stmt) {
  if (out_stmt != NULL) {
    *out_stmt = 0;
  }
  if (!sqlite_ensure_loaded()) {
    return WIN32_SQLITE_UNAVAILABLE;
  }
  if (db_obj == NULL) {
    return WIN32_SQLITE_MISUSE;
  }
  win32_sqlite_db_t *d = (win32_sqlite_db_t *)db_obj;
  if (d->closed || d->db == NULL) {
    return WIN32_SQLITE_MISUSE;
  }
  void *stmt = NULL;
  const char *sql = (sql_bytes != NULL && sql_len > 0) ? (const char *)sql_bytes : "";
  int rc = g_sqlite.prepare_v2(d->db, sql, (int)sql_len, &stmt, NULL);
  if (rc == WIN32_SQLITE_OK && out_stmt != NULL) {
    *out_stmt = (uint64_t)(uintptr_t)stmt;
  } else if (stmt != NULL) {
    (void)g_sqlite.finalize(stmt);
  }
  return (int32_t)rc;
}

MOONBIT_FFI_EXPORT
void *win32_sqlite_stmt_wrap(uint64_t raw_stmt) {
  win32_sqlite_stmt_t *s = (win32_sqlite_stmt_t *)moonbit_make_external_object(
      win32_sqlite_stmt_finalize_gc, sizeof(win32_sqlite_stmt_t));
  s->stmt = (void *)(uintptr_t)raw_stmt;
  s->finalized = (raw_stmt == 0) ? 1 : 0;
  return s;
}

MOONBIT_FFI_EXPORT
int32_t win32_sqlite_stmt_finalize(void *stmt_obj) {
  if (stmt_obj == NULL) {
    return WIN32_SQLITE_OK;
  }
  win32_sqlite_stmt_t *s = (win32_sqlite_stmt_t *)stmt_obj;
  if (s->finalized || s->stmt == NULL) {
    s->finalized = 1;
    s->stmt = NULL;
    return WIN32_SQLITE_OK;
  }
  if (!sqlite_ensure_loaded()) {
    return WIN32_SQLITE_UNAVAILABLE;
  }
  void *stmt = s->stmt;
  s->finalized = 1;
  s->stmt = NULL;
  return (int32_t)g_sqlite.finalize(stmt);
}

MOONBIT_FFI_EXPORT
int32_t win32_sqlite_stmt_reset(void *stmt_obj) {
  if (!sqlite_ensure_loaded()) {
    return WIN32_SQLITE_UNAVAILABLE;
  }
  if (stmt_obj == NULL) {
    return WIN32_SQLITE_MISUSE;
  }
  win32_sqlite_stmt_t *s = (win32_sqlite_stmt_t *)stmt_obj;
  if (s->finalized || s->stmt == NULL) {
    return WIN32_SQLITE_MISUSE;
  }
  return (int32_t)g_sqlite.reset(s->stmt);
}

MOONBIT_FFI_EXPORT
int32_t win32_sqlite_stmt_step(void *stmt_obj) {
  if (!sqlite_ensure_loaded()) {
    return WIN32_SQLITE_UNAVAILABLE;
  }
  if (stmt_obj == NULL) {
    return WIN32_SQLITE_MISUSE;
  }
  win32_sqlite_stmt_t *s = (win32_sqlite_stmt_t *)stmt_obj;
  if (s->finalized || s->stmt == NULL) {
    return WIN32_SQLITE_MISUSE;
  }
  return (int32_t)g_sqlite.step(s->stmt);
}

MOONBIT_FFI_EXPORT
int32_t win32_sqlite_bind_null(void *stmt_obj, int32_t index) {
  if (!sqlite_ensure_loaded()) {
    return WIN32_SQLITE_UNAVAILABLE;
  }
  if (stmt_obj == NULL) {
    return WIN32_SQLITE_MISUSE;
  }
  win32_sqlite_stmt_t *s = (win32_sqlite_stmt_t *)stmt_obj;
  if (s->finalized || s->stmt == NULL) {
    return WIN32_SQLITE_MISUSE;
  }
  return (int32_t)g_sqlite.bind_null(s->stmt, (int)index);
}

MOONBIT_FFI_EXPORT
int32_t win32_sqlite_bind_int64(void *stmt_obj, int32_t index, int64_t value) {
  if (!sqlite_ensure_loaded()) {
    return WIN32_SQLITE_UNAVAILABLE;
  }
  if (stmt_obj == NULL) {
    return WIN32_SQLITE_MISUSE;
  }
  win32_sqlite_stmt_t *s = (win32_sqlite_stmt_t *)stmt_obj;
  if (s->finalized || s->stmt == NULL) {
    return WIN32_SQLITE_MISUSE;
  }
  return (int32_t)g_sqlite.bind_int64(s->stmt, (int)index, value);
}

MOONBIT_FFI_EXPORT
int32_t win32_sqlite_bind_double(void *stmt_obj, int32_t index, double value) {
  if (!sqlite_ensure_loaded()) {
    return WIN32_SQLITE_UNAVAILABLE;
  }
  if (stmt_obj == NULL) {
    return WIN32_SQLITE_MISUSE;
  }
  win32_sqlite_stmt_t *s = (win32_sqlite_stmt_t *)stmt_obj;
  if (s->finalized || s->stmt == NULL) {
    return WIN32_SQLITE_MISUSE;
  }
  return (int32_t)g_sqlite.bind_double(s->stmt, (int)index, value);
}

MOONBIT_FFI_EXPORT
int32_t win32_sqlite_bind_text(
    void *stmt_obj, int32_t index, moonbit_bytes_t text_bytes, int32_t len) {
  if (!sqlite_ensure_loaded()) {
    return WIN32_SQLITE_UNAVAILABLE;
  }
  if (stmt_obj == NULL) {
    return WIN32_SQLITE_MISUSE;
  }
  win32_sqlite_stmt_t *s = (win32_sqlite_stmt_t *)stmt_obj;
  if (s->finalized || s->stmt == NULL) {
    return WIN32_SQLITE_MISUSE;
  }
  const char *ptr = (text_bytes != NULL && len > 0) ? (const char *)text_bytes : "";
  return (int32_t)g_sqlite.bind_text(
      s->stmt, (int)index, ptr, (int)len, sqlite_transient_destructor());
}

MOONBIT_FFI_EXPORT
int32_t win32_sqlite_bind_blob(
    void *stmt_obj, int32_t index, moonbit_bytes_t blob_bytes, int32_t len) {
  if (!sqlite_ensure_loaded()) {
    return WIN32_SQLITE_UNAVAILABLE;
  }
  if (stmt_obj == NULL) {
    return WIN32_SQLITE_MISUSE;
  }
  win32_sqlite_stmt_t *s = (win32_sqlite_stmt_t *)stmt_obj;
  if (s->finalized || s->stmt == NULL) {
    return WIN32_SQLITE_MISUSE;
  }
  const void *ptr = (blob_bytes != NULL && len > 0) ? (const void *)blob_bytes : "";
  return (int32_t)g_sqlite.bind_blob(
      s->stmt, (int)index, ptr, (int)len, sqlite_transient_destructor());
}

MOONBIT_FFI_EXPORT
int32_t win32_sqlite_column_count(void *stmt_obj) {
  if (!sqlite_ensure_loaded() || stmt_obj == NULL) {
    return 0;
  }
  win32_sqlite_stmt_t *s = (win32_sqlite_stmt_t *)stmt_obj;
  if (s->finalized || s->stmt == NULL) {
    return 0;
  }
  return (int32_t)g_sqlite.column_count(s->stmt);
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t win32_sqlite_column_name(void *stmt_obj, int32_t col) {
  if (!sqlite_ensure_loaded() || stmt_obj == NULL) {
    return moonbit_make_bytes_raw(0);
  }
  win32_sqlite_stmt_t *s = (win32_sqlite_stmt_t *)stmt_obj;
  if (s->finalized || s->stmt == NULL) {
    return moonbit_make_bytes_raw(0);
  }
  return cstr_to_moonbit_bytes(g_sqlite.column_name(s->stmt, (int)col));
}

MOONBIT_FFI_EXPORT
int32_t win32_sqlite_column_type(void *stmt_obj, int32_t col) {
  if (!sqlite_ensure_loaded() || stmt_obj == NULL) {
    return WIN32_SQLITE_NULL;
  }
  win32_sqlite_stmt_t *s = (win32_sqlite_stmt_t *)stmt_obj;
  if (s->finalized || s->stmt == NULL) {
    return WIN32_SQLITE_NULL;
  }
  return (int32_t)g_sqlite.column_type(s->stmt, (int)col);
}

MOONBIT_FFI_EXPORT
int64_t win32_sqlite_column_int64(void *stmt_obj, int32_t col) {
  if (!sqlite_ensure_loaded() || stmt_obj == NULL) {
    return 0;
  }
  win32_sqlite_stmt_t *s = (win32_sqlite_stmt_t *)stmt_obj;
  if (s->finalized || s->stmt == NULL) {
    return 0;
  }
  return (int64_t)g_sqlite.column_int64(s->stmt, (int)col);
}

MOONBIT_FFI_EXPORT
double win32_sqlite_column_double(void *stmt_obj, int32_t col) {
  if (!sqlite_ensure_loaded() || stmt_obj == NULL) {
    return 0.0;
  }
  win32_sqlite_stmt_t *s = (win32_sqlite_stmt_t *)stmt_obj;
  if (s->finalized || s->stmt == NULL) {
    return 0.0;
  }
  return g_sqlite.column_double(s->stmt, (int)col);
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t win32_sqlite_column_text(void *stmt_obj, int32_t col) {
  if (!sqlite_ensure_loaded() || stmt_obj == NULL) {
    return moonbit_make_bytes_raw(0);
  }
  win32_sqlite_stmt_t *s = (win32_sqlite_stmt_t *)stmt_obj;
  if (s->finalized || s->stmt == NULL) {
    return moonbit_make_bytes_raw(0);
  }
  const unsigned char *ptr = g_sqlite.column_text(s->stmt, (int)col);
  int len = g_sqlite.column_bytes(s->stmt, (int)col);
  if (ptr == NULL || len <= 0) {
    return moonbit_make_bytes_raw(0);
  }
  moonbit_bytes_t out = moonbit_make_bytes_raw((int32_t)len);
  memcpy(out, ptr, (size_t)len);
  return out;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t win32_sqlite_column_blob(void *stmt_obj, int32_t col) {
  if (!sqlite_ensure_loaded() || stmt_obj == NULL) {
    return moonbit_make_bytes_raw(0);
  }
  win32_sqlite_stmt_t *s = (win32_sqlite_stmt_t *)stmt_obj;
  if (s->finalized || s->stmt == NULL) {
    return moonbit_make_bytes_raw(0);
  }
  const void *ptr = g_sqlite.column_blob(s->stmt, (int)col);
  int len = g_sqlite.column_bytes(s->stmt, (int)col);
  if (ptr == NULL || len <= 0) {
    return moonbit_make_bytes_raw(0);
  }
  moonbit_bytes_t out = moonbit_make_bytes_raw((int32_t)len);
  memcpy(out, ptr, (size_t)len);
  return out;
}
