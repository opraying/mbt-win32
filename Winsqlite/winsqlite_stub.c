/*
 * Lazy runtime SQLite3 loader with zero static .lib / -l link flags.
 *
 * - On Windows (_WIN32): loads winsqlite3.dll from System32 via
 *   LoadLibraryExW(..., LOAD_LIBRARY_SEARCH_SYSTEM32) + GetProcAddress.
 * - On macOS / Linux: loads libsqlite3.dylib / libsqlite3.so.0 / libsqlite3.so
 *   via dlopen + dlsym so host `moon test` runs real SQLite tests.
 *
 * Concurrency & Finalizer Safety (WIN32-P1-1):
 * - Database and Statement GC handles wrap heap-allocated refcounted `inner`
 *   structs. A single per-database mutex (`db_inner->mu`) serializes all DB
 *   and prepared-statement operations for that connection (zero lock-order
 *   inversion).
 * - Lock order invariant: NEVER acquire `db_inner->mu` while holding the
 *   MoonBit GIL. Always validate/copy MoonBit inputs under GIL, release GIL,
 *   lock `db_inner->mu`, call SQLite, copy outputs to C buffers, unlock,
 *   release inner ref, restore GIL, then materialize MoonBit return values.
 * - Perceus GC finalizers NEVER release the GIL, acquire `db_inner->mu`, or
 *   call `sqlite3_close_v2` / `sqlite3_finalize` synchronously — they submit
 *   the detached `inner` to the shared background dispose worker.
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

/* Win32Runtime/runtime.c */
extern int32_t win32_gil_release(void);
extern void win32_gil_restore(int32_t token);
extern void win32_bg_dispose_init(void);
extern void win32_bg_dispose_submit(void *ctx, void (*fn)(void *));

#define WIN32_SQLITE_OK 0
#define WIN32_SQLITE_NOMEM 7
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
typedef CRITICAL_SECTION sqlite_mutex_t;
static inline void sqlite_mutex_init(sqlite_mutex_t *m) {
  InitializeCriticalSection(m);
}
static inline void sqlite_mutex_destroy(sqlite_mutex_t *m) {
  DeleteCriticalSection(m);
}
static inline void sqlite_mutex_lock(sqlite_mutex_t *m) {
  EnterCriticalSection(m);
}
static inline void sqlite_mutex_unlock(sqlite_mutex_t *m) {
  LeaveCriticalSection(m);
}
static inline long sqlite_atomic_inc(volatile long *p) {
  return InterlockedIncrement(p);
}
static inline long sqlite_atomic_dec(volatile long *p) {
  return InterlockedDecrement(p);
}
static inline long sqlite_atomic_load(volatile long *p) {
  return InterlockedCompareExchange(p, 0, 0);
}
static inline void sqlite_atomic_store(volatile long *p, long v) {
  InterlockedExchange(p, v);
}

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
typedef pthread_mutex_t sqlite_mutex_t;
static inline void sqlite_mutex_init(sqlite_mutex_t *m) {
  pthread_mutex_init(m, NULL);
}
static inline void sqlite_mutex_destroy(sqlite_mutex_t *m) {
  pthread_mutex_destroy(m);
}
static inline void sqlite_mutex_lock(sqlite_mutex_t *m) {
  pthread_mutex_lock(m);
}
static inline void sqlite_mutex_unlock(sqlite_mutex_t *m) {
  pthread_mutex_unlock(m);
}
static inline long sqlite_atomic_inc(volatile long *p) {
  return __atomic_add_fetch(p, 1, __ATOMIC_ACQ_REL);
}
static inline long sqlite_atomic_dec(volatile long *p) {
  return __atomic_sub_fetch(p, 1, __ATOMIC_ACQ_REL);
}
static inline long sqlite_atomic_load(volatile long *p) {
  return __atomic_load_n(p, __ATOMIC_ACQUIRE);
}
static inline void sqlite_atomic_store(volatile long *p, long v) {
  __atomic_store_n(p, v, __ATOMIC_RELEASE);
}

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

static moonbit_bytes_t buf_to_moonbit_bytes(const void *p, size_t len) {
  if (p == NULL || len == 0) {
    return moonbit_make_bytes_raw(0);
  }
  moonbit_bytes_t out = moonbit_make_bytes_raw((int32_t)len);
  memcpy(out, p, len);
  return out;
}

static moonbit_bytes_t cstr_to_moonbit_bytes(const char *s) {
  if (s == NULL) {
    return moonbit_make_bytes_raw(0);
  }
  return buf_to_moonbit_bytes(s, strlen(s));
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

/* Safely copy a NUL-terminated C string from a MoonBit Bytes buffer without
 * ever reading past Moonbit_array_length(b). */
static const char *sqlite_copy_cstr(
    moonbit_bytes_t b, char *stack_buf, size_t stack_cap, char **heap_out) {
  *heap_out = NULL;
  if (b == NULL) {
    return "";
  }
  int32_t raw_len = (int32_t)Moonbit_array_length(b);
  if (raw_len <= 0) {
    return "";
  }
  const uint8_t *src = (const uint8_t *)b;
  const uint8_t *nul = (const uint8_t *)memchr(src, 0, (size_t)raw_len);
  size_t len = (nul != NULL) ? (size_t)(nul - src) : (size_t)raw_len;
  if (len == 0) {
    return "";
  }
  if (len + 1u <= stack_cap) {
    memcpy(stack_buf, src, len);
    stack_buf[len] = '\0';
    return stack_buf;
  }
  char *copy = (char *)malloc(len + 1u);
  if (copy == NULL) {
    return NULL;
  }
  memcpy(copy, src, len);
  copy[len] = '\0';
  *heap_out = copy;
  return copy;
}

/* Safely copy `len` bytes (+ NUL sentinel) from a MoonBit Bytes buffer.
 * Returns 0 on invalid/OOB length or allocation failure, 1 on success. */
static int sqlite_copy_sized_bytes(
    moonbit_bytes_t b, int32_t len, uint8_t *stack_buf, size_t stack_cap,
    const uint8_t **out_ptr, uint8_t **heap_out) {
  *out_ptr = (const uint8_t *)"";
  *heap_out = NULL;
  if (len < 0) {
    return 0;
  }
  if (len == 0) {
    return 1;
  }
  if (b == NULL || len > (int32_t)Moonbit_array_length(b)) {
    return 0;
  }
  size_t ulen = (size_t)len;
  if (ulen + 1u <= stack_cap) {
    memcpy(stack_buf, b, ulen);
    stack_buf[ulen] = 0;
    *out_ptr = stack_buf;
    return 1;
  }
  uint8_t *copy = (uint8_t *)malloc(ulen + 1u);
  if (copy == NULL) {
    return 0;
  }
  memcpy(copy, b, ulen);
  copy[ulen] = 0;
  *heap_out = copy;
  *out_ptr = copy;
  return 1;
}

/* Copy a C byte slice into either stack_buf or a heap buffer while holding the
 * connection mutex (outside the MoonBit GIL). */
static int sqlite_capture_bytes(
    const void *src, size_t len, uint8_t *stack_buf, size_t stack_cap,
    uint8_t **heap_out, size_t *out_len) {
  *heap_out = NULL;
  *out_len = 0;
  if (src == NULL || len == 0) {
    return 1;
  }
  if (len <= stack_cap) {
    memcpy(stack_buf, src, len);
    *out_len = len;
    return 1;
  }
  uint8_t *copy = (uint8_t *)malloc(len);
  if (copy == NULL) {
    return 0;
  }
  memcpy(copy, src, len);
  *heap_out = copy;
  *out_len = len;
  return 1;
}

typedef struct {
  sqlite_mutex_t mu;
  volatile long refcount;
  volatile long closed;
  void *db;
} win32_sqlite_db_inner_t;

typedef struct {
  win32_sqlite_db_inner_t *db_inner; /* retained parent connection (may be NULL) */
  sqlite_mutex_t fallback_mu;        /* used only if db_inner == NULL */
  volatile long refcount;
  void *stmt;
  int32_t finalized;
} win32_sqlite_stmt_inner_t;

typedef struct {
  win32_sqlite_db_inner_t *inner;
} win32_sqlite_db_t;

typedef struct {
  win32_sqlite_stmt_inner_t *inner;
} win32_sqlite_stmt_t;

static void db_inner_retain(win32_sqlite_db_inner_t *inner) {
  if (inner != NULL) {
    sqlite_atomic_inc(&inner->refcount);
  }
}

static void db_inner_release(win32_sqlite_db_inner_t *inner) {
  if (inner == NULL) {
    return;
  }
  if (sqlite_atomic_dec(&inner->refcount) == 0) {
    if (inner->db != NULL) {
      void *db = inner->db;
      inner->db = NULL;
      sqlite_atomic_store(&inner->closed, 1);
      if (sqlite_ensure_loaded() && g_sqlite.close_v2 != NULL) {
        (void)g_sqlite.close_v2(db);
      }
    }
    sqlite_mutex_destroy(&inner->mu);
    free(inner);
  }
}

static void db_bg_dispose_cb(void *ctx) {
  win32_sqlite_db_inner_t *inner = (win32_sqlite_db_inner_t *)ctx;
  if (inner == NULL) {
    return;
  }
  sqlite_mutex_lock(&inner->mu);
  void *db = inner->db;
  inner->db = NULL;
  sqlite_atomic_store(&inner->closed, 1);
  if (db != NULL && sqlite_ensure_loaded() && g_sqlite.close_v2 != NULL) {
    (void)g_sqlite.close_v2(db);
  }
  sqlite_mutex_unlock(&inner->mu);
  db_inner_release(inner);
}

static void stmt_inner_retain(win32_sqlite_stmt_inner_t *inner) {
  if (inner != NULL) {
    sqlite_atomic_inc(&inner->refcount);
  }
}

static void stmt_inner_release(win32_sqlite_stmt_inner_t *inner) {
  if (inner == NULL) {
    return;
  }
  if (sqlite_atomic_dec(&inner->refcount) == 0) {
    if (inner->stmt != NULL && !inner->finalized) {
      void *stmt = inner->stmt;
      inner->stmt = NULL;
      inner->finalized = 1;
      if (sqlite_ensure_loaded() && g_sqlite.finalize != NULL) {
        (void)g_sqlite.finalize(stmt);
      }
    }
    win32_sqlite_db_inner_t *di = inner->db_inner;
    inner->db_inner = NULL;
    sqlite_mutex_destroy(&inner->fallback_mu);
    free(inner);
    db_inner_release(di);
  }
}

static inline sqlite_mutex_t *stmt_lock_for(win32_sqlite_stmt_inner_t *si) {
  return (si->db_inner != NULL) ? &si->db_inner->mu : &si->fallback_mu;
}

static void stmt_bg_dispose_cb(void *ctx) {
  win32_sqlite_stmt_inner_t *si = (win32_sqlite_stmt_inner_t *)ctx;
  if (si == NULL) {
    return;
  }
  sqlite_mutex_t *m = stmt_lock_for(si);
  sqlite_mutex_lock(m);
  void *stmt = (!si->finalized) ? si->stmt : NULL;
  si->finalized = 1;
  si->stmt = NULL;
  if (stmt != NULL && sqlite_ensure_loaded() && g_sqlite.finalize != NULL) {
    (void)g_sqlite.finalize(stmt);
  }
  sqlite_mutex_unlock(m);
  stmt_inner_release(si);
}

static void win32_sqlite_db_finalize_gc(void *p) {
  if (p == NULL) {
    return;
  }
  win32_sqlite_db_t *d = (win32_sqlite_db_t *)p;
  win32_sqlite_db_inner_t *inner = d->inner;
  d->inner = NULL;
  if (inner != NULL) {
    win32_bg_dispose_submit(inner, db_bg_dispose_cb);
  }
}

static void win32_sqlite_stmt_finalize_gc(void *p) {
  if (p == NULL) {
    return;
  }
  win32_sqlite_stmt_t *s = (win32_sqlite_stmt_t *)p;
  win32_sqlite_stmt_inner_t *inner = s->inner;
  s->inner = NULL;
  if (inner != NULL) {
    win32_bg_dispose_submit(inner, stmt_bg_dispose_cb);
  }
}

static win32_sqlite_db_inner_t *db_borrow_inner(void *db_obj) {
  if (db_obj == NULL) {
    return NULL;
  }
  win32_sqlite_db_t *d = (win32_sqlite_db_t *)db_obj;
  win32_sqlite_db_inner_t *inner = d->inner;
  if (inner != NULL) {
    db_inner_retain(inner);
  }
  return inner;
}

static win32_sqlite_stmt_inner_t *stmt_borrow_inner(void *stmt_obj) {
  if (stmt_obj == NULL) {
    return NULL;
  }
  win32_sqlite_stmt_t *s = (win32_sqlite_stmt_t *)stmt_obj;
  win32_sqlite_stmt_inner_t *inner = s->inner;
  if (inner != NULL) {
    stmt_inner_retain(inner);
  }
  return inner;
}

int32_t win32_sqlite_available(void) {
  return sqlite_ensure_loaded();
}

moonbit_bytes_t win32_sqlite_libversion(void) {
  if (!sqlite_ensure_loaded()) {
    return moonbit_make_bytes_raw(0);
  }
  return cstr_to_moonbit_bytes(g_sqlite.libversion());
}

void *win32_sqlite_db_wrap(uint64_t raw_db) {
  win32_bg_dispose_init();
  win32_sqlite_db_inner_t *inner =
      (win32_sqlite_db_inner_t *)calloc(1, sizeof(win32_sqlite_db_inner_t));
  if (inner != NULL) {
    sqlite_mutex_init(&inner->mu);
    inner->refcount = 1;
    inner->db = (void *)(uintptr_t)raw_db;
    inner->closed = (raw_db == 0) ? 1 : 0;
  } else if (raw_db != 0 && sqlite_ensure_loaded() && g_sqlite.close_v2 != NULL) {
    (void)g_sqlite.close_v2((void *)(uintptr_t)raw_db);
  }
  win32_sqlite_db_t *d = (win32_sqlite_db_t *)moonbit_make_external_object(
      win32_sqlite_db_finalize_gc, sizeof(win32_sqlite_db_t));
  d->inner = inner;
  return d;
}

int32_t win32_sqlite_open_raw(
    moonbit_bytes_t path_cstr,
    int32_t flags,
    uint64_t *out_db,
    uint8_t *out_err,
    int32_t out_err_cap) {
  int32_t eff_err_cap = 0;
  if (out_err != NULL && out_err_cap > 0) {
    int32_t actual = (int32_t)Moonbit_array_length(out_err);
    eff_err_cap = (out_err_cap < actual) ? out_err_cap : actual;
    if (eff_err_cap > 0) {
      out_err[0] = 0;
    }
  }
  if (out_db == NULL || Moonbit_array_length(out_db) < 1) {
    copy_cstr_to_buf("invalid out_db buffer", out_err, eff_err_cap);
    return WIN32_SQLITE_MISUSE;
  }
  *out_db = 0;

  if (!sqlite_ensure_loaded()) {
#ifdef _WIN32
    copy_cstr_to_buf("winsqlite3.dll is unavailable in System32", out_err, eff_err_cap);
#else
    copy_cstr_to_buf("libsqlite3 shared library is unavailable", out_err, eff_err_cap);
#endif
    return WIN32_SQLITE_UNAVAILABLE;
  }

  char path_stack[512];
  char *path_heap = NULL;
  const char *path = sqlite_copy_cstr(
      path_cstr, path_stack, sizeof(path_stack), &path_heap);
  if (path == NULL) {
    copy_cstr_to_buf("out of memory", out_err, eff_err_cap);
    return WIN32_SQLITE_NOMEM;
  }

  void *db = NULL;
  char err_stack[512];
  err_stack[0] = '\0';

  int32_t tok = win32_gil_release();
  int rc = g_sqlite.open_v2(path, &db, (int)flags, NULL);
  if (rc != WIN32_SQLITE_OK) {
    const char *msg = (db != NULL) ? g_sqlite.errmsg(db) : "sqlite3_open_v2 failed";
    copy_cstr_to_buf(msg, (uint8_t *)err_stack, (int32_t)sizeof(err_stack));
    if (db != NULL) {
      (void)g_sqlite.close_v2(db);
      db = NULL;
    }
  }
  win32_gil_restore(tok);

  if (path_heap != NULL) {
    free(path_heap);
  }
  if (rc != WIN32_SQLITE_OK) {
    copy_cstr_to_buf(err_stack, out_err, eff_err_cap);
    return (int32_t)rc;
  }
  *out_db = (uint64_t)(uintptr_t)db;
  return WIN32_SQLITE_OK;
}

int32_t win32_sqlite_close(void *db_obj) {
  win32_sqlite_db_inner_t *inner = db_borrow_inner(db_obj);
  if (inner == NULL) {
    return WIN32_SQLITE_OK;
  }
  if (!sqlite_ensure_loaded()) {
    db_inner_release(inner);
    return WIN32_SQLITE_UNAVAILABLE;
  }
  int32_t tok = win32_gil_release();
  sqlite_mutex_lock(&inner->mu);
  int32_t rc = WIN32_SQLITE_OK;
  void *db = inner->db;
  inner->db = NULL;
  sqlite_atomic_store(&inner->closed, 1);
  if (db != NULL) {
    rc = (int32_t)g_sqlite.close_v2(db);
  }
  sqlite_mutex_unlock(&inner->mu);
  db_inner_release(inner);
  win32_gil_restore(tok);
  return rc;
}

int32_t win32_sqlite_is_closed(void *db_obj) {
  if (db_obj == NULL) {
    return 1;
  }
  win32_sqlite_db_t *d = (win32_sqlite_db_t *)db_obj;
  if (d->inner == NULL) {
    return 1;
  }
  return sqlite_atomic_load(&d->inner->closed) != 0 ? 1 : 0;
}

moonbit_bytes_t win32_sqlite_errmsg(void *db_obj) {
  if (!sqlite_ensure_loaded()) {
#ifdef _WIN32
    return cstr_to_moonbit_bytes("winsqlite3.dll is unavailable in System32");
#else
    return cstr_to_moonbit_bytes("libsqlite3 shared library is unavailable");
#endif
  }
  win32_sqlite_db_inner_t *inner = db_borrow_inner(db_obj);
  if (inner == NULL) {
    return cstr_to_moonbit_bytes("database is closed");
  }

  uint8_t stack_buf[512];
  uint8_t *heap_buf = NULL;
  size_t out_len = 0;
  int closed = 0;

  int32_t tok = win32_gil_release();
  sqlite_mutex_lock(&inner->mu);
  if (sqlite_atomic_load(&inner->closed) != 0 || inner->db == NULL) {
    closed = 1;
  } else {
    const char *msg = g_sqlite.errmsg(inner->db);
    if (msg != NULL) {
      (void)sqlite_capture_bytes(
          msg, strlen(msg), stack_buf, sizeof(stack_buf), &heap_buf, &out_len);
    }
  }
  sqlite_mutex_unlock(&inner->mu);
  db_inner_release(inner);
  win32_gil_restore(tok);

  if (closed) {
    if (heap_buf != NULL) {
      free(heap_buf);
    }
    return cstr_to_moonbit_bytes("database is closed");
  }
  moonbit_bytes_t res = buf_to_moonbit_bytes(
      heap_buf != NULL ? (const void *)heap_buf : (const void *)stack_buf,
      out_len);
  if (heap_buf != NULL) {
    free(heap_buf);
  }
  return res;
}

int32_t win32_sqlite_exec(void *db_obj, moonbit_bytes_t sql_cstr) {
  if (!sqlite_ensure_loaded()) {
    return WIN32_SQLITE_UNAVAILABLE;
  }
  win32_sqlite_db_inner_t *inner = db_borrow_inner(db_obj);
  if (inner == NULL) {
    return WIN32_SQLITE_MISUSE;
  }

  char sql_stack[512];
  char *sql_heap = NULL;
  const char *sql = sqlite_copy_cstr(
      sql_cstr, sql_stack, sizeof(sql_stack), &sql_heap);
  if (sql == NULL) {
    db_inner_release(inner);
    return WIN32_SQLITE_NOMEM;
  }

  int32_t tok = win32_gil_release();
  sqlite_mutex_lock(&inner->mu);
  int32_t rc = WIN32_SQLITE_MISUSE;
  if (sqlite_atomic_load(&inner->closed) == 0 && inner->db != NULL) {
    rc = (int32_t)g_sqlite.exec(inner->db, sql, NULL, NULL, NULL);
  }
  sqlite_mutex_unlock(&inner->mu);
  db_inner_release(inner);
  win32_gil_restore(tok);

  if (sql_heap != NULL) {
    free(sql_heap);
  }
  return rc;
}

int32_t win32_sqlite_changes(void *db_obj) {
  if (!sqlite_ensure_loaded()) {
    return 0;
  }
  win32_sqlite_db_inner_t *inner = db_borrow_inner(db_obj);
  if (inner == NULL) {
    return 0;
  }
  int32_t tok = win32_gil_release();
  sqlite_mutex_lock(&inner->mu);
  int32_t n = 0;
  if (sqlite_atomic_load(&inner->closed) == 0 && inner->db != NULL) {
    n = (int32_t)g_sqlite.changes(inner->db);
  }
  sqlite_mutex_unlock(&inner->mu);
  db_inner_release(inner);
  win32_gil_restore(tok);
  return n;
}

int64_t win32_sqlite_last_insert_rowid(void *db_obj) {
  if (!sqlite_ensure_loaded()) {
    return 0;
  }
  win32_sqlite_db_inner_t *inner = db_borrow_inner(db_obj);
  if (inner == NULL) {
    return 0;
  }
  int32_t tok = win32_gil_release();
  sqlite_mutex_lock(&inner->mu);
  int64_t id = 0;
  if (sqlite_atomic_load(&inner->closed) == 0 && inner->db != NULL) {
    id = (int64_t)g_sqlite.last_insert_rowid(inner->db);
  }
  sqlite_mutex_unlock(&inner->mu);
  db_inner_release(inner);
  win32_gil_restore(tok);
  return id;
}

int32_t win32_sqlite_prepare(
    void *db_obj,
    moonbit_bytes_t sql_bytes,
    int32_t sql_len,
    uint64_t *out_stmt) {
  if (out_stmt == NULL || Moonbit_array_length(out_stmt) < 1) {
    return WIN32_SQLITE_MISUSE;
  }
  *out_stmt = 0;
  if (!sqlite_ensure_loaded()) {
    return WIN32_SQLITE_UNAVAILABLE;
  }
  if (sql_len < 0) {
    return WIN32_SQLITE_MISUSE;
  }
  win32_sqlite_db_inner_t *inner = db_borrow_inner(db_obj);
  if (inner == NULL) {
    return WIN32_SQLITE_MISUSE;
  }

  uint8_t sql_stack[512];
  const uint8_t *sql_ptr = NULL;
  uint8_t *sql_heap = NULL;
  if (!sqlite_copy_sized_bytes(
          sql_bytes, sql_len, sql_stack, sizeof(sql_stack), &sql_ptr, &sql_heap)) {
    db_inner_release(inner);
    return WIN32_SQLITE_MISUSE;
  }

  void *stmt = NULL;
  int32_t tok = win32_gil_release();
  sqlite_mutex_lock(&inner->mu);
  int32_t rc = WIN32_SQLITE_MISUSE;
  if (sqlite_atomic_load(&inner->closed) == 0 && inner->db != NULL) {
    rc = (int32_t)g_sqlite.prepare_v2(
        inner->db, (const char *)sql_ptr, (int)sql_len, &stmt, NULL);
    if (rc != WIN32_SQLITE_OK && stmt != NULL) {
      (void)g_sqlite.finalize(stmt);
      stmt = NULL;
    }
  }
  sqlite_mutex_unlock(&inner->mu);
  db_inner_release(inner);
  win32_gil_restore(tok);

  if (sql_heap != NULL) {
    free(sql_heap);
  }
  if (rc == WIN32_SQLITE_OK) {
    *out_stmt = (uint64_t)(uintptr_t)stmt;
  }
  return rc;
}

void *win32_sqlite_stmt_wrap(uint64_t raw_stmt, void *db_obj) {
  win32_bg_dispose_init();
  win32_sqlite_db_inner_t *di = db_borrow_inner(db_obj);
  win32_sqlite_stmt_inner_t *inner =
      (win32_sqlite_stmt_inner_t *)calloc(1, sizeof(win32_sqlite_stmt_inner_t));
  if (inner != NULL) {
    sqlite_mutex_init(&inner->fallback_mu);
    inner->db_inner = di; /* takes ownership of retained ref */
    inner->refcount = 1;
    inner->stmt = (void *)(uintptr_t)raw_stmt;
    inner->finalized = (raw_stmt == 0) ? 1 : 0;
  } else {
    if (raw_stmt != 0 && sqlite_ensure_loaded() && g_sqlite.finalize != NULL) {
      if (di != NULL) {
        int32_t tok = win32_gil_release();
        sqlite_mutex_lock(&di->mu);
        (void)g_sqlite.finalize((void *)(uintptr_t)raw_stmt);
        sqlite_mutex_unlock(&di->mu);
        db_inner_release(di);
        win32_gil_restore(tok);
      } else {
        (void)g_sqlite.finalize((void *)(uintptr_t)raw_stmt);
      }
    } else if (di != NULL) {
      db_inner_release(di);
    }
  }
  win32_sqlite_stmt_t *s = (win32_sqlite_stmt_t *)moonbit_make_external_object(
      win32_sqlite_stmt_finalize_gc, sizeof(win32_sqlite_stmt_t));
  s->inner = inner;
  return s;
}

int32_t win32_sqlite_stmt_finalize(void *stmt_obj) {
  win32_sqlite_stmt_inner_t *si = stmt_borrow_inner(stmt_obj);
  if (si == NULL) {
    return WIN32_SQLITE_OK;
  }
  if (!sqlite_ensure_loaded()) {
    stmt_inner_release(si);
    return WIN32_SQLITE_UNAVAILABLE;
  }
  int32_t tok = win32_gil_release();
  sqlite_mutex_t *m = stmt_lock_for(si);
  sqlite_mutex_lock(m);
  int32_t rc = WIN32_SQLITE_OK;
  void *stmt = (!si->finalized) ? si->stmt : NULL;
  si->finalized = 1;
  si->stmt = NULL;
  if (stmt != NULL) {
    rc = (int32_t)g_sqlite.finalize(stmt);
  }
  sqlite_mutex_unlock(m);
  stmt_inner_release(si);
  win32_gil_restore(tok);
  return rc;
}

int32_t win32_sqlite_stmt_reset(void *stmt_obj) {
  if (!sqlite_ensure_loaded()) {
    return WIN32_SQLITE_UNAVAILABLE;
  }
  win32_sqlite_stmt_inner_t *si = stmt_borrow_inner(stmt_obj);
  if (si == NULL) {
    return WIN32_SQLITE_MISUSE;
  }
  int32_t tok = win32_gil_release();
  sqlite_mutex_t *m = stmt_lock_for(si);
  sqlite_mutex_lock(m);
  int32_t rc = WIN32_SQLITE_MISUSE;
  if (!si->finalized && si->stmt != NULL) {
    rc = (int32_t)g_sqlite.reset(si->stmt);
  }
  sqlite_mutex_unlock(m);
  stmt_inner_release(si);
  win32_gil_restore(tok);
  return rc;
}

int32_t win32_sqlite_stmt_step(void *stmt_obj) {
  if (!sqlite_ensure_loaded()) {
    return WIN32_SQLITE_UNAVAILABLE;
  }
  win32_sqlite_stmt_inner_t *si = stmt_borrow_inner(stmt_obj);
  if (si == NULL) {
    return WIN32_SQLITE_MISUSE;
  }
  int32_t tok = win32_gil_release();
  sqlite_mutex_t *m = stmt_lock_for(si);
  sqlite_mutex_lock(m);
  int32_t rc = WIN32_SQLITE_MISUSE;
  if (!si->finalized && si->stmt != NULL) {
    rc = (int32_t)g_sqlite.step(si->stmt);
  }
  sqlite_mutex_unlock(m);
  stmt_inner_release(si);
  win32_gil_restore(tok);
  return rc;
}

int32_t win32_sqlite_bind_null(void *stmt_obj, int32_t index) {
  if (!sqlite_ensure_loaded()) {
    return WIN32_SQLITE_UNAVAILABLE;
  }
  win32_sqlite_stmt_inner_t *si = stmt_borrow_inner(stmt_obj);
  if (si == NULL) {
    return WIN32_SQLITE_MISUSE;
  }
  int32_t tok = win32_gil_release();
  sqlite_mutex_t *m = stmt_lock_for(si);
  sqlite_mutex_lock(m);
  int32_t rc = WIN32_SQLITE_MISUSE;
  if (!si->finalized && si->stmt != NULL) {
    rc = (int32_t)g_sqlite.bind_null(si->stmt, (int)index);
  }
  sqlite_mutex_unlock(m);
  stmt_inner_release(si);
  win32_gil_restore(tok);
  return rc;
}

int32_t win32_sqlite_bind_int64(void *stmt_obj, int32_t index, int64_t value) {
  if (!sqlite_ensure_loaded()) {
    return WIN32_SQLITE_UNAVAILABLE;
  }
  win32_sqlite_stmt_inner_t *si = stmt_borrow_inner(stmt_obj);
  if (si == NULL) {
    return WIN32_SQLITE_MISUSE;
  }
  int32_t tok = win32_gil_release();
  sqlite_mutex_t *m = stmt_lock_for(si);
  sqlite_mutex_lock(m);
  int32_t rc = WIN32_SQLITE_MISUSE;
  if (!si->finalized && si->stmt != NULL) {
    rc = (int32_t)g_sqlite.bind_int64(si->stmt, (int)index, value);
  }
  sqlite_mutex_unlock(m);
  stmt_inner_release(si);
  win32_gil_restore(tok);
  return rc;
}

int32_t win32_sqlite_bind_double(void *stmt_obj, int32_t index, double value) {
  if (!sqlite_ensure_loaded()) {
    return WIN32_SQLITE_UNAVAILABLE;
  }
  win32_sqlite_stmt_inner_t *si = stmt_borrow_inner(stmt_obj);
  if (si == NULL) {
    return WIN32_SQLITE_MISUSE;
  }
  int32_t tok = win32_gil_release();
  sqlite_mutex_t *m = stmt_lock_for(si);
  sqlite_mutex_lock(m);
  int32_t rc = WIN32_SQLITE_MISUSE;
  if (!si->finalized && si->stmt != NULL) {
    rc = (int32_t)g_sqlite.bind_double(si->stmt, (int)index, value);
  }
  sqlite_mutex_unlock(m);
  stmt_inner_release(si);
  win32_gil_restore(tok);
  return rc;
}

int32_t win32_sqlite_bind_text(
    void *stmt_obj, int32_t index, moonbit_bytes_t text_bytes, int32_t len) {
  if (!sqlite_ensure_loaded()) {
    return WIN32_SQLITE_UNAVAILABLE;
  }
  win32_sqlite_stmt_inner_t *si = stmt_borrow_inner(stmt_obj);
  if (si == NULL) {
    return WIN32_SQLITE_MISUSE;
  }
  uint8_t stack_buf[512];
  const uint8_t *ptr = NULL;
  uint8_t *heap_buf = NULL;
  if (!sqlite_copy_sized_bytes(
          text_bytes, len, stack_buf, sizeof(stack_buf), &ptr, &heap_buf)) {
    stmt_inner_release(si);
    return WIN32_SQLITE_MISUSE;
  }

  int32_t tok = win32_gil_release();
  sqlite_mutex_t *m = stmt_lock_for(si);
  sqlite_mutex_lock(m);
  int32_t rc = WIN32_SQLITE_MISUSE;
  if (!si->finalized && si->stmt != NULL) {
    rc = (int32_t)g_sqlite.bind_text(
        si->stmt, (int)index, (const char *)ptr, (int)len,
        sqlite_transient_destructor());
  }
  sqlite_mutex_unlock(m);
  stmt_inner_release(si);
  win32_gil_restore(tok);

  if (heap_buf != NULL) {
    free(heap_buf);
  }
  return rc;
}

int32_t win32_sqlite_bind_blob(
    void *stmt_obj, int32_t index, moonbit_bytes_t blob_bytes, int32_t len) {
  if (!sqlite_ensure_loaded()) {
    return WIN32_SQLITE_UNAVAILABLE;
  }
  win32_sqlite_stmt_inner_t *si = stmt_borrow_inner(stmt_obj);
  if (si == NULL) {
    return WIN32_SQLITE_MISUSE;
  }
  uint8_t stack_buf[512];
  const uint8_t *ptr = NULL;
  uint8_t *heap_buf = NULL;
  if (!sqlite_copy_sized_bytes(
          blob_bytes, len, stack_buf, sizeof(stack_buf), &ptr, &heap_buf)) {
    stmt_inner_release(si);
    return WIN32_SQLITE_MISUSE;
  }

  int32_t tok = win32_gil_release();
  sqlite_mutex_t *m = stmt_lock_for(si);
  sqlite_mutex_lock(m);
  int32_t rc = WIN32_SQLITE_MISUSE;
  if (!si->finalized && si->stmt != NULL) {
    rc = (int32_t)g_sqlite.bind_blob(
        si->stmt, (int)index, (const void *)ptr, (int)len,
        sqlite_transient_destructor());
  }
  sqlite_mutex_unlock(m);
  stmt_inner_release(si);
  win32_gil_restore(tok);

  if (heap_buf != NULL) {
    free(heap_buf);
  }
  return rc;
}

int32_t win32_sqlite_column_count(void *stmt_obj) {
  if (!sqlite_ensure_loaded()) {
    return 0;
  }
  win32_sqlite_stmt_inner_t *si = stmt_borrow_inner(stmt_obj);
  if (si == NULL) {
    return 0;
  }
  int32_t tok = win32_gil_release();
  sqlite_mutex_t *m = stmt_lock_for(si);
  sqlite_mutex_lock(m);
  int32_t n = 0;
  if (!si->finalized && si->stmt != NULL) {
    n = (int32_t)g_sqlite.column_count(si->stmt);
  }
  sqlite_mutex_unlock(m);
  stmt_inner_release(si);
  win32_gil_restore(tok);
  return n;
}

moonbit_bytes_t win32_sqlite_column_name(void *stmt_obj, int32_t col) {
  if (!sqlite_ensure_loaded()) {
    return moonbit_make_bytes_raw(0);
  }
  win32_sqlite_stmt_inner_t *si = stmt_borrow_inner(stmt_obj);
  if (si == NULL) {
    return moonbit_make_bytes_raw(0);
  }
  uint8_t stack_buf[256];
  uint8_t *heap_buf = NULL;
  size_t out_len = 0;

  int32_t tok = win32_gil_release();
  sqlite_mutex_t *m = stmt_lock_for(si);
  sqlite_mutex_lock(m);
  if (!si->finalized && si->stmt != NULL) {
    const char *name = g_sqlite.column_name(si->stmt, (int)col);
    if (name != NULL) {
      (void)sqlite_capture_bytes(
          name, strlen(name), stack_buf, sizeof(stack_buf), &heap_buf, &out_len);
    }
  }
  sqlite_mutex_unlock(m);
  stmt_inner_release(si);
  win32_gil_restore(tok);

  moonbit_bytes_t res = buf_to_moonbit_bytes(
      heap_buf != NULL ? (const void *)heap_buf : (const void *)stack_buf,
      out_len);
  if (heap_buf != NULL) {
    free(heap_buf);
  }
  return res;
}

int32_t win32_sqlite_column_type(void *stmt_obj, int32_t col) {
  if (!sqlite_ensure_loaded()) {
    return WIN32_SQLITE_NULL;
  }
  win32_sqlite_stmt_inner_t *si = stmt_borrow_inner(stmt_obj);
  if (si == NULL) {
    return WIN32_SQLITE_NULL;
  }
  int32_t tok = win32_gil_release();
  sqlite_mutex_t *m = stmt_lock_for(si);
  sqlite_mutex_lock(m);
  int32_t ty = WIN32_SQLITE_NULL;
  if (!si->finalized && si->stmt != NULL) {
    ty = (int32_t)g_sqlite.column_type(si->stmt, (int)col);
  }
  sqlite_mutex_unlock(m);
  stmt_inner_release(si);
  win32_gil_restore(tok);
  return ty;
}

int64_t win32_sqlite_column_int64(void *stmt_obj, int32_t col) {
  if (!sqlite_ensure_loaded()) {
    return 0;
  }
  win32_sqlite_stmt_inner_t *si = stmt_borrow_inner(stmt_obj);
  if (si == NULL) {
    return 0;
  }
  int32_t tok = win32_gil_release();
  sqlite_mutex_t *m = stmt_lock_for(si);
  sqlite_mutex_lock(m);
  int64_t v = 0;
  if (!si->finalized && si->stmt != NULL) {
    v = (int64_t)g_sqlite.column_int64(si->stmt, (int)col);
  }
  sqlite_mutex_unlock(m);
  stmt_inner_release(si);
  win32_gil_restore(tok);
  return v;
}

double win32_sqlite_column_double(void *stmt_obj, int32_t col) {
  if (!sqlite_ensure_loaded()) {
    return 0.0;
  }
  win32_sqlite_stmt_inner_t *si = stmt_borrow_inner(stmt_obj);
  if (si == NULL) {
    return 0.0;
  }
  int32_t tok = win32_gil_release();
  sqlite_mutex_t *m = stmt_lock_for(si);
  sqlite_mutex_lock(m);
  double v = 0.0;
  if (!si->finalized && si->stmt != NULL) {
    v = g_sqlite.column_double(si->stmt, (int)col);
  }
  sqlite_mutex_unlock(m);
  stmt_inner_release(si);
  win32_gil_restore(tok);
  return v;
}

moonbit_bytes_t win32_sqlite_column_text(void *stmt_obj, int32_t col) {
  if (!sqlite_ensure_loaded()) {
    return moonbit_make_bytes_raw(0);
  }
  win32_sqlite_stmt_inner_t *si = stmt_borrow_inner(stmt_obj);
  if (si == NULL) {
    return moonbit_make_bytes_raw(0);
  }
  uint8_t stack_buf[512];
  uint8_t *heap_buf = NULL;
  size_t out_len = 0;

  int32_t tok = win32_gil_release();
  sqlite_mutex_t *m = stmt_lock_for(si);
  sqlite_mutex_lock(m);
  if (!si->finalized && si->stmt != NULL) {
    const unsigned char *ptr = g_sqlite.column_text(si->stmt, (int)col);
    int len = g_sqlite.column_bytes(si->stmt, (int)col);
    if (ptr != NULL && len > 0) {
      (void)sqlite_capture_bytes(
          ptr, (size_t)len, stack_buf, sizeof(stack_buf), &heap_buf, &out_len);
    }
  }
  sqlite_mutex_unlock(m);
  stmt_inner_release(si);
  win32_gil_restore(tok);

  moonbit_bytes_t res = buf_to_moonbit_bytes(
      heap_buf != NULL ? (const void *)heap_buf : (const void *)stack_buf,
      out_len);
  if (heap_buf != NULL) {
    free(heap_buf);
  }
  return res;
}

moonbit_bytes_t win32_sqlite_column_blob(void *stmt_obj, int32_t col) {
  if (!sqlite_ensure_loaded()) {
    return moonbit_make_bytes_raw(0);
  }
  win32_sqlite_stmt_inner_t *si = stmt_borrow_inner(stmt_obj);
  if (si == NULL) {
    return moonbit_make_bytes_raw(0);
  }
  uint8_t stack_buf[512];
  uint8_t *heap_buf = NULL;
  size_t out_len = 0;

  int32_t tok = win32_gil_release();
  sqlite_mutex_t *m = stmt_lock_for(si);
  sqlite_mutex_lock(m);
  if (!si->finalized && si->stmt != NULL) {
    const void *ptr = g_sqlite.column_blob(si->stmt, (int)col);
    int len = g_sqlite.column_bytes(si->stmt, (int)col);
    if (ptr != NULL && len > 0) {
      (void)sqlite_capture_bytes(
          ptr, (size_t)len, stack_buf, sizeof(stack_buf), &heap_buf, &out_len);
    }
  }
  sqlite_mutex_unlock(m);
  stmt_inner_release(si);
  win32_gil_restore(tok);

  moonbit_bytes_t res = buf_to_moonbit_bytes(
      heap_buf != NULL ? (const void *)heap_buf : (const void *)stack_buf,
      out_len);
  if (heap_buf != NULL) {
    free(heap_buf);
  }
  return res;
}
