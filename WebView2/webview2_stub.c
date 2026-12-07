/*
 * Lazy runtime Microsoft Edge WebView2 loader and C11 COM ABI helpers.
 * Zero static .lib link flags required.
 *
 * Discovery order:
 *   1. WEBVIEW2_BROWSER_EXECUTABLE_FOLDER environment variable (fixed version).
 *   2. Evergreen WebView2 Runtime registry keys:
 *      - HKLM\SOFTWARE\WOW6432Node\Microsoft\EdgeUpdate\ClientState\{F3017226-...} (EBWebView)
 *      - HKCU\SOFTWARE\Microsoft\EdgeUpdate\ClientState\{F3017226-...} (EBWebView)
 *      - HKLM\SOFTWARE\WOW6432Node\Microsoft\EdgeUpdate\Clients\{F3017226-...} (location / pv)
 *      - HKCU\SOFTWARE\Microsoft\EdgeUpdate\Clients\{F3017226-...} (location / pv)
 *   3. WebView2Loader.dll fallback (next to executable or system DLL search).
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
#define WIN32_WV2_CALL __stdcall
#else
#define WIN32_WV2_CALL
#endif

extern int32_t win32_gil_release(void);
extern void win32_gil_restore(int32_t token);

#define WV2_HR_S_OK ((int32_t)0)
#define WV2_HR_E_NOTIMPL ((int32_t)0x80004001u)
#define WV2_HR_E_NOINTERFACE ((int32_t)0x80004002u)
#define WV2_HR_E_POINTER ((int32_t)0x80004003u)
#define WV2_HR_E_FAIL ((int32_t)0x80004005u)
#define WV2_HR_E_INVALIDARG ((int32_t)0x80070057u)

typedef struct {
  int32_t left;
  int32_t top;
  int32_t right;
  int32_t bottom;
} wv2_rect_t;

_Static_assert(sizeof(wv2_rect_t) == 16, "WebView2 RECT size");
_Static_assert(offsetof(wv2_rect_t, left) == 0, "RECT.left");
_Static_assert(offsetof(wv2_rect_t, top) == 4, "RECT.top");
_Static_assert(offsetof(wv2_rect_t, right) == 8, "RECT.right");
_Static_assert(offsetof(wv2_rect_t, bottom) == 12, "RECT.bottom");

/* ----------------------------------------------------------------------------
 * Wide string / CoTaskMemFree helpers
 * ------------------------------------------------------------------------- */
static size_t wv2_wstrlen(const uint16_t *s) {
  size_t n = 0;
  if (s == NULL) {
    return 0;
  }
  while (s[n] != 0) {
    n += 1;
  }
  return n;
}

#ifdef _WIN32
static uint16_t *wv2_mbt_to_wstr(moonbit_string_t s, int empty_as_null) {
  if (s == NULL) {
    return empty_as_null ? NULL : (uint16_t *)calloc(1, sizeof(uint16_t));
  }
  int32_t n = (int32_t)Moonbit_array_length(s);
  if (n <= 0 && empty_as_null) {
    return NULL;
  }
  uint16_t *buf = (uint16_t *)malloc((size_t)(n + 1) * sizeof(uint16_t));
  if (buf == NULL) {
    return NULL;
  }
  if (n > 0) {
    memcpy(buf, s, (size_t)n * sizeof(uint16_t));
  }
  buf[n] = 0;
  return buf;
}
#endif

static moonbit_string_t wv2_wstr_to_mbt(const uint16_t *s) {
  if (s == NULL) {
    return moonbit_make_string_raw(0);
  }
  size_t n = wv2_wstrlen(s);
  if (n == 0) {
    return moonbit_make_string_raw(0);
  }
  moonbit_string_t out = moonbit_make_string_raw((int32_t)n);
  memcpy(out, s, n * sizeof(uint16_t));
  return out;
}

#ifdef _WIN32
typedef void(WINAPI *pfn_CoTaskMemFree)(void *pv);
static pfn_CoTaskMemFree g_cotaskmemfree = NULL;
static INIT_ONCE g_ole32_once = INIT_ONCE_STATIC_INIT;

static BOOL CALLBACK wv2_ole32_init_cb(
    PINIT_ONCE once, PVOID param, PVOID *ctx) {
  (void)once;
  (void)param;
  (void)ctx;
  HMODULE ole = LoadLibraryExW(L"ole32.dll", NULL, LOAD_LIBRARY_SEARCH_SYSTEM32);
  if (ole != NULL) {
    FARPROC p = GetProcAddress(ole, "CoTaskMemFree");
    if (p != NULL) {
      memcpy(&g_cotaskmemfree, &p, sizeof(g_cotaskmemfree));
    }
  }
  return TRUE;
}
#endif

static void wv2_cotaskmem_free(void *p) {
  if (p == NULL) {
    return;
  }
#ifdef _WIN32
  InitOnceExecuteOnce(&g_ole32_once, wv2_ole32_init_cb, NULL, NULL);
  if (g_cotaskmemfree != NULL) {
    g_cotaskmemfree(p);
  }
#else
  free(p);
#endif
}

/* ----------------------------------------------------------------------------
 * Runtime discovery & lazy loading (EmbeddedBrowserWebView.dll / WebView2Loader.dll)
 * ------------------------------------------------------------------------- */
#ifdef _WIN32
typedef HRESULT(WIN32_WV2_CALL *pfn_CreateWebViewEnvInternal)(
    BOOL check_running, int32_t runtime_type, const WCHAR *user_data_folder,
    void *env_options, void *handler);
typedef HRESULT(WIN32_WV2_CALL *pfn_CreateCoreWebView2EnvWithOptions)(
    const WCHAR *browser_folder, const WCHAR *user_data_folder,
    void *env_options, void *handler);

typedef LONG(WINAPI *pfn_RegOpenKeyExW)(
    HKEY hKey, LPCWSTR lpSubKey, DWORD ulOptions, REGSAM samDesired, PHKEY phkResult);
typedef LONG(WINAPI *pfn_RegQueryValueExW)(
    HKEY hKey, LPCWSTR lpValueName, LPDWORD lpReserved, LPDWORD lpType,
    LPBYTE lpData, LPDWORD lpcbData);
typedef LONG(WINAPI *pfn_RegCloseKey)(HKEY hKey);

typedef struct {
  pfn_RegOpenKeyExW reg_open;
  pfn_RegQueryValueExW reg_query;
  pfn_RegCloseKey reg_close;
  int ready;
} wv2_advapi_t;

static wv2_advapi_t g_advapi;
static INIT_ONCE g_advapi_once = INIT_ONCE_STATIC_INIT;

static int wv2_sym(HMODULE mod, const char *name, void *dst, size_t sz) {
  FARPROC p = GetProcAddress(mod, name);
  if (p == NULL) {
    return 0;
  }
  memcpy(dst, &p, sz);
  return 1;
}

static BOOL CALLBACK wv2_advapi_init_cb(
    PINIT_ONCE once, PVOID param, PVOID *ctx) {
  (void)once;
  (void)param;
  (void)ctx;
  HMODULE mod = LoadLibraryExW(L"advapi32.dll", NULL, LOAD_LIBRARY_SEARCH_SYSTEM32);
  if (mod != NULL) {
    int ok = 1;
    ok = ok && wv2_sym(mod, "RegOpenKeyExW", &g_advapi.reg_open, sizeof(g_advapi.reg_open));
    ok = ok && wv2_sym(mod, "RegQueryValueExW", &g_advapi.reg_query, sizeof(g_advapi.reg_query));
    ok = ok && wv2_sym(mod, "RegCloseKey", &g_advapi.reg_close, sizeof(g_advapi.reg_close));
    if (!ok) {
      memset(&g_advapi, 0, sizeof(g_advapi));
      FreeLibrary(mod);
    } else {
      g_advapi.ready = 1;
    }
  }
  return TRUE;
}

static const WCHAR *wv2_arch_subdir(void) {
#if defined(_M_ARM64) || defined(__aarch64__)
  return L"arm64";
#elif defined(_M_X64) || defined(__x86_64__)
  return L"x64";
#else
  return L"x86";
#endif
}

static int wv2_file_exists(const WCHAR *path) {
  DWORD attr = GetFileAttributesW(path);
  return (attr != INVALID_FILE_ATTRIBUTES) && ((attr & FILE_ATTRIBUTE_DIRECTORY) == 0);
}

static int wv2_resolve_client_dll(const WCHAR *folder, WCHAR *dll_out, size_t cap) {
  if (folder == NULL || folder[0] == 0) {
    return 0;
  }
  size_t flen = wcslen(folder);
  const WCHAR *arch = wv2_arch_subdir();
  size_t need = flen + 1 + 10 + wcslen(arch) + 1 + 28 + 1;
  if (need > cap) {
    return 0;
  }
  /* Prefer <folder>\EBWebView\<arch>\EmbeddedBrowserWebView.dll when msedgewebview2.exe is present. */
  WCHAR exe_path[MAX_PATH * 2];
  if (flen + 1 + 19 < MAX_PATH * 2) {
    wcscpy(exe_path, folder);
    if (exe_path[flen - 1] != L'\\' && exe_path[flen - 1] != L'/') {
      wcscat(exe_path, L"\\");
    }
    wcscat(exe_path, L"msedgewebview2.exe");
    if (wv2_file_exists(exe_path)) {
      wcscpy(dll_out, folder);
      if (dll_out[flen - 1] != L'\\' && dll_out[flen - 1] != L'/') {
        wcscat(dll_out, L"\\");
      }
      wcscat(dll_out, L"EBWebView\\");
      wcscat(dll_out, arch);
      wcscat(dll_out, L"\\EmbeddedBrowserWebView.dll");
      if (wv2_file_exists(dll_out)) {
        return 1;
      }
    }
  }
  /* Fallback: <folder>\EmbeddedBrowserWebView.dll directly. */
  wcscpy(dll_out, folder);
  if (dll_out[flen - 1] != L'\\' && dll_out[flen - 1] != L'/') {
    wcscat(dll_out, L"\\");
  }
  wcscat(dll_out, L"EmbeddedBrowserWebView.dll");
  return wv2_file_exists(dll_out);
}

static int wv2_reg_read_str(HKEY root, const WCHAR *subkey, REGSAM extra_sam,
                            const WCHAR *value_name, WCHAR *out, DWORD out_chars) {
  if (out == NULL || out_chars == 0) {
    return 0;
  }
  InitOnceExecuteOnce(&g_advapi_once, wv2_advapi_init_cb, NULL, NULL);
  if (!g_advapi.ready) {
    return 0;
  }
  HKEY key = NULL;
  if (g_advapi.reg_open(root, subkey, 0, KEY_QUERY_VALUE | extra_sam, &key) != ERROR_SUCCESS) {
    return 0;
  }
  DWORD typ = 0;
  DWORD sz = out_chars * (DWORD)sizeof(WCHAR);
  LONG rc = g_advapi.reg_query(key, value_name, NULL, &typ, (LPBYTE)out, &sz);
  g_advapi.reg_close(key);
  if (rc != ERROR_SUCCESS || (typ != REG_SZ && typ != REG_EXPAND_SZ) || sz < sizeof(WCHAR)) {
    return 0;
  }
  DWORD n_chars = sz / (DWORD)sizeof(WCHAR);
  if (n_chars >= out_chars) {
    n_chars = out_chars - 1;
  }
  out[n_chars] = 0;
  return out[0] != 0;
}

static int wv2_try_clients_pv(HKEY root, const WCHAR *clients_key, REGSAM extra_sam,
                              int is_machine, WCHAR *folder_out, size_t cap,
                              WCHAR *dll_out, size_t dll_cap) {
  WCHAR val[MAX_PATH * 2];
  if (wv2_reg_read_str(root, clients_key, extra_sam, L"location", val, MAX_PATH * 2)) {
    if (wv2_resolve_client_dll(val, dll_out, dll_cap) && wcslen(val) < cap) {
      wcscpy(folder_out, val);
      return 1;
    }
  }
  if (wv2_reg_read_str(root, clients_key, extra_sam, L"pv", val, MAX_PATH * 2)) {
    WCHAR base[MAX_PATH];
    DWORD n = GetEnvironmentVariableW(
        is_machine ? L"ProgramFiles(x86)" : L"LOCALAPPDATA", base, MAX_PATH);
    if (n == 0 || n >= MAX_PATH) {
      if (is_machine) {
        n = GetEnvironmentVariableW(L"ProgramFiles", base, MAX_PATH);
      }
    }
    if (n > 0 && n < MAX_PATH && wcslen(base) + wcslen(val) + 40 < cap) {
      wcscpy(folder_out, base);
      wcscat(folder_out, L"\\Microsoft\\EdgeWebView\\Application\\");
      wcscat(folder_out, val);
      if (wv2_resolve_client_dll(folder_out, dll_out, dll_cap)) {
        return 1;
      }
    }
  }
  return 0;
}

static int wv2_discover_folder_and_dll(WCHAR *folder_out, size_t folder_cap,
                                       WCHAR *dll_out, size_t dll_cap,
                                       int *is_fixed) {
  static const WCHAR *const k_clients_hklm =
      L"SOFTWARE\\WOW6432Node\\Microsoft\\EdgeUpdate\\Clients\\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}";
  static const WCHAR *const k_clients_hkcu =
      L"SOFTWARE\\Microsoft\\EdgeUpdate\\Clients\\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}";
  static const WCHAR *const k_state_hklm =
      L"SOFTWARE\\WOW6432Node\\Microsoft\\EdgeUpdate\\ClientState\\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}";
  static const WCHAR *const k_state_hkcu =
      L"SOFTWARE\\Microsoft\\EdgeUpdate\\ClientState\\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}";

  WCHAR env_buf[MAX_PATH * 2];
  DWORD env_n = GetEnvironmentVariableW(
      L"WEBVIEW2_BROWSER_EXECUTABLE_FOLDER", env_buf, MAX_PATH * 2);
  if (env_n > 0 && env_n < MAX_PATH * 2) {
    if (wv2_resolve_client_dll(env_buf, dll_out, dll_cap) && wcslen(env_buf) < folder_cap) {
      wcscpy(folder_out, env_buf);
      if (is_fixed) *is_fixed = 1;
      return 1;
    }
  }

  /* Evergreen WebView2 Runtime: ClientState EBWebView (HKLM WOW6432Node -> HKCU) */
  if (wv2_reg_read_str(HKEY_LOCAL_MACHINE, k_state_hklm, 0, L"EBWebView", folder_out, (DWORD)folder_cap) &&
      wv2_resolve_client_dll(folder_out, dll_out, dll_cap)) {
    if (is_fixed) *is_fixed = 0;
    return 1;
  }
  if (wv2_reg_read_str(HKEY_CURRENT_USER, k_state_hkcu, KEY_WOW64_32KEY, L"EBWebView", folder_out, (DWORD)folder_cap) &&
      wv2_resolve_client_dll(folder_out, dll_out, dll_cap)) {
    if (is_fixed) *is_fixed = 0;
    return 1;
  }

  /* Evergreen WebView2 Runtime: Clients\{F3017226-...} (HKLM WOW6432Node -> HKCU fallback) */
  if (wv2_try_clients_pv(HKEY_LOCAL_MACHINE, k_clients_hklm, 0, 1, folder_out, folder_cap, dll_out, dll_cap)) {
    if (is_fixed) *is_fixed = 0;
    return 1;
  }
  if (wv2_try_clients_pv(HKEY_CURRENT_USER, k_clients_hkcu, KEY_WOW64_32KEY, 0, folder_out, folder_cap, dll_out, dll_cap)) {
    if (is_fixed) *is_fixed = 0;
    return 1;
  }
  if (wv2_try_clients_pv(HKEY_CURRENT_USER, k_clients_hklm, 0, 0, folder_out, folder_cap, dll_out, dll_cap)) {
    if (is_fixed) *is_fixed = 0;
    return 1;
  }
  return 0;
}

static HMODULE wv2_try_load_loader(void) {
  WCHAR exe_dir[MAX_PATH * 2];
  DWORD n = GetModuleFileNameW(NULL, exe_dir, MAX_PATH * 2);
  if (n > 0 && n < MAX_PATH * 2) {
    WCHAR *slash = wcsrchr(exe_dir, L'\\');
    if (slash != NULL && (size_t)(slash - exe_dir) + 20 < MAX_PATH * 2) {
      wcscpy(slash + 1, L"WebView2Loader.dll");
      if (wv2_file_exists(exe_dir)) {
        HMODULE m = LoadLibraryExW(
            exe_dir, NULL,
            LOAD_LIBRARY_SEARCH_DLL_LOAD_DIR | LOAD_LIBRARY_SEARCH_DEFAULT_DIRS);
        if (m != NULL) return m;
      }
    }
  }
  return LoadLibraryExW(
      L"WebView2Loader.dll", NULL,
      LOAD_LIBRARY_SEARCH_APPLICATION_DIR | LOAD_LIBRARY_SEARCH_SYSTEM32);
}

static INIT_ONCE g_wv2_loader_once = INIT_ONCE_STATIC_INIT;
static pfn_CreateCoreWebView2EnvWithOptions g_wv2_loader_fn = NULL;

static BOOL CALLBACK wv2_loader_init_cb(
    PINIT_ONCE once, PVOID param, PVOID *ctx) {
  (void)once;
  (void)param;
  (void)ctx;
  HMODULE loader = wv2_try_load_loader();
  if (loader != NULL) {
    pfn_CreateCoreWebView2EnvWithOptions fn = NULL;
    if (wv2_sym(loader, "CreateCoreWebView2EnvironmentWithOptions", &fn, sizeof(fn))) {
      g_wv2_loader_fn = fn;
    } else {
      FreeLibrary(loader);
    }
  }
  return TRUE;
}

static pfn_CreateCoreWebView2EnvWithOptions wv2_get_loader_fn(void) {
  InitOnceExecuteOnce(&g_wv2_loader_once, wv2_loader_init_cb, NULL, NULL);
  return g_wv2_loader_fn;
}

static INIT_ONCE g_wv2_evergreen_once = INIT_ONCE_STATIC_INIT;
static pfn_CreateWebViewEnvInternal g_wv2_evergreen_fn = NULL;
static int g_wv2_evergreen_is_fixed = 0;

static BOOL CALLBACK wv2_evergreen_init_cb(
    PINIT_ONCE once, PVOID param, PVOID *ctx) {
  (void)once;
  (void)param;
  (void)ctx;
  WCHAR folder[MAX_PATH * 2];
  WCHAR dll[MAX_PATH * 2];
  int is_fixed = 0;
  if (wv2_discover_folder_and_dll(folder, MAX_PATH * 2, dll, MAX_PATH * 2, &is_fixed)) {
    HMODULE mod = LoadLibraryExW(
        dll, NULL,
        LOAD_LIBRARY_SEARCH_DLL_LOAD_DIR | LOAD_LIBRARY_SEARCH_DEFAULT_DIRS);
    if (mod != NULL) {
      pfn_CreateWebViewEnvInternal fn = NULL;
      if (wv2_sym(mod, "CreateWebViewEnvironmentWithOptionsInternal", &fn, sizeof(fn))) {
        g_wv2_evergreen_fn = fn;
        g_wv2_evergreen_is_fixed = is_fixed;
      } else {
        FreeLibrary(mod);
      }
    }
  }
  return TRUE;
}

static pfn_CreateWebViewEnvInternal wv2_get_evergreen_fn(int *out_is_fixed) {
  InitOnceExecuteOnce(&g_wv2_evergreen_once, wv2_evergreen_init_cb, NULL, NULL);
  if (out_is_fixed != NULL) {
    *out_is_fixed = g_wv2_evergreen_is_fixed;
  }
  return g_wv2_evergreen_fn;
}
#endif

moonbit_string_t win32_wv2_discover_runtime_folder(void) {
#ifdef _WIN32
  WCHAR folder[MAX_PATH * 2];
  WCHAR dll[MAX_PATH * 2];
  int is_fixed = 0;
  if (wv2_discover_folder_and_dll(folder, MAX_PATH * 2, dll, MAX_PATH * 2, &is_fixed)) {
    return wv2_wstr_to_mbt((const uint16_t *)folder);
  }
#endif
  return moonbit_make_string_raw(0);
}

int32_t win32_wv2_is_available(void) {
#ifdef _WIN32
  WCHAR folder[MAX_PATH * 2];
  WCHAR dll[MAX_PATH * 2];
  int is_fixed = 0;
  if (wv2_discover_folder_and_dll(folder, MAX_PATH * 2, dll, MAX_PATH * 2, &is_fixed)) {
    return 1;
  }
  if (wv2_get_loader_fn() != NULL) {
    return 1;
  }
#endif
  return 0;
}

int32_t win32_wv2_create_environment(
    moonbit_string_t browser_folder,
    moonbit_string_t user_data_folder,
    uint64_t handler_raw) {
  if (handler_raw == 0) {
    return WV2_HR_E_POINTER;
  }
#ifdef _WIN32
  uint16_t *bf = wv2_mbt_to_wstr(browser_folder, 1);
  uint16_t *udf = wv2_mbt_to_wstr(user_data_folder, 1);
  pfn_CreateWebViewEnvInternal make_fn = NULL;
  int is_fixed = 0;

  if (bf != NULL) {
    WCHAR dll[MAX_PATH * 2];
    if (wv2_resolve_client_dll((const WCHAR *)bf, dll, MAX_PATH * 2)) {
      is_fixed = 1;
      HMODULE mod = GetModuleHandleW(dll);
      int newly_loaded = 0;
      if (mod == NULL) {
        mod = LoadLibraryExW(
            dll, NULL,
            LOAD_LIBRARY_SEARCH_DLL_LOAD_DIR | LOAD_LIBRARY_SEARCH_DEFAULT_DIRS);
        newly_loaded = (mod != NULL);
      }
      if (mod != NULL) {
        if (!wv2_sym(mod, "CreateWebViewEnvironmentWithOptionsInternal", &make_fn, sizeof(make_fn))) {
          make_fn = NULL;
          if (newly_loaded) {
            FreeLibrary(mod);
          }
        }
      }
    }
  } else {
    make_fn = wv2_get_evergreen_fn(&is_fixed);
  }

  if (make_fn != NULL) {
    int32_t tok = win32_gil_release();
    HRESULT hr = make_fn(
        TRUE, is_fixed ? 1 : 0, (const WCHAR *)udf, NULL,
        (void *)(uintptr_t)handler_raw);
    win32_gil_restore(tok);
    free(bf);
    free(udf);
    return (int32_t)hr;
  }

  pfn_CreateCoreWebView2EnvWithOptions loader_fn = wv2_get_loader_fn();
  if (loader_fn != NULL) {
    int32_t tok = win32_gil_release();
    HRESULT hr = loader_fn(
        (const WCHAR *)bf, (const WCHAR *)udf, NULL,
        (void *)(uintptr_t)handler_raw);
    win32_gil_restore(tok);
    free(bf);
    free(udf);
    return (int32_t)hr;
  }

  free(bf);
  free(udf);
  return WV2_HR_E_NOTIMPL;
#else
  (void)browser_folder;
  (void)user_data_folder;
  return WV2_HR_E_NOTIMPL;
#endif
}

/* ----------------------------------------------------------------------------
 * COM vtable dispatch helpers (shared by Windows runtime & host mock tests)
 * ------------------------------------------------------------------------- */
typedef int32_t(WIN32_WV2_CALL *wv2_fn_0)(void *self);
typedef int32_t(WIN32_WV2_CALL *wv2_fn_ptr)(void *self, void *a0);
typedef int32_t(WIN32_WV2_CALL *wv2_fn_i32)(void *self, int32_t a0);
typedef int32_t(WIN32_WV2_CALL *wv2_fn_i64)(void *self, int64_t a0);
typedef int32_t(WIN32_WV2_CALL *wv2_fn_f64)(void *self, double a0);
typedef int32_t(WIN32_WV2_CALL *wv2_fn_rect)(void *self, wv2_rect_t r);
typedef int32_t(WIN32_WV2_CALL *wv2_fn_ptr_ptr)(void *self, void *a0, void *a1);

static void *wv2_slot(uint64_t raw, int32_t slot) {
  void *obj = (void *)(uintptr_t)raw;
  void **vtbl = *(void ***)obj;
  return vtbl[slot];
}

int32_t win32_wv2_env_create_controller(
    uint64_t env_raw, uint64_t parent_hwnd, uint64_t handler_raw) {
  if (env_raw == 0 || handler_raw == 0) {
    return WV2_HR_E_POINTER;
  }
  wv2_fn_ptr_ptr fn;
  void *slot_fn = wv2_slot(env_raw, 3);
  memcpy(&fn, &slot_fn, sizeof(fn));
  int32_t tok = win32_gil_release();
  int32_t hr = fn(
      (void *)(uintptr_t)env_raw,
      (void *)(uintptr_t)parent_hwnd,
      (void *)(uintptr_t)handler_raw);
  win32_gil_restore(tok);
  return hr;
}

int32_t win32_wv2_controller_put_bounds(
    uint64_t ctl_raw, int32_t left, int32_t top, int32_t right, int32_t bottom) {
  if (ctl_raw == 0) {
    return WV2_HR_E_POINTER;
  }
  wv2_rect_t r;
  r.left = left;
  r.top = top;
  r.right = right;
  r.bottom = bottom;
  wv2_fn_rect fn;
  void *slot_fn = wv2_slot(ctl_raw, 6);
  memcpy(&fn, &slot_fn, sizeof(fn));
  int32_t tok = win32_gil_release();
  int32_t hr = fn((void *)(uintptr_t)ctl_raw, r);
  win32_gil_restore(tok);
  return hr;
}

int32_t win32_wv2_controller_get_bounds(
    uint64_t ctl_raw, moonbit_bytes_t out_rect16) {
  if (ctl_raw == 0 || out_rect16 == NULL) {
    return WV2_HR_E_POINTER;
  }
  if (Moonbit_array_length(out_rect16) < (int32_t)sizeof(wv2_rect_t)) {
    return WV2_HR_E_INVALIDARG;
  }
  wv2_rect_t r;
  memset(&r, 0, sizeof(r));
  wv2_fn_ptr fn;
  void *slot_fn = wv2_slot(ctl_raw, 5);
  memcpy(&fn, &slot_fn, sizeof(fn));
  int32_t tok = win32_gil_release();
  int32_t hr = fn((void *)(uintptr_t)ctl_raw, &r);
  win32_gil_restore(tok);
  memcpy(out_rect16, &r, sizeof(r));
  return hr;
}

int32_t win32_wv2_controller_put_zoom_factor(uint64_t ctl_raw, double zoom) {
  if (ctl_raw == 0) {
    return WV2_HR_E_POINTER;
  }
  wv2_fn_f64 fn;
  void *slot_fn = wv2_slot(ctl_raw, 8);
  memcpy(&fn, &slot_fn, sizeof(fn));
  int32_t tok = win32_gil_release();
  int32_t hr = fn((void *)(uintptr_t)ctl_raw, zoom);
  win32_gil_restore(tok);
  return hr;
}

int32_t win32_wv2_controller_get_zoom_factor(
    uint64_t ctl_raw, moonbit_bytes_t out_f64_8) {
  if (ctl_raw == 0 || out_f64_8 == NULL) {
    return WV2_HR_E_POINTER;
  }
  if (Moonbit_array_length(out_f64_8) < 8) {
    return WV2_HR_E_INVALIDARG;
  }
  double z = 1.0;
  wv2_fn_ptr fn;
  void *slot_fn = wv2_slot(ctl_raw, 7);
  memcpy(&fn, &slot_fn, sizeof(fn));
  int32_t tok = win32_gil_release();
  int32_t hr = fn((void *)(uintptr_t)ctl_raw, &z);
  win32_gil_restore(tok);
  memcpy(out_f64_8, &z, sizeof(z));
  return hr;
}

int32_t win32_wv2_com_call0(uint64_t obj_raw, int32_t slot) {
  if (obj_raw == 0) {
    return WV2_HR_E_POINTER;
  }
  wv2_fn_0 fn;
  void *slot_fn = wv2_slot(obj_raw, slot);
  memcpy(&fn, &slot_fn, sizeof(fn));
  int32_t tok = win32_gil_release();
  int32_t hr = fn((void *)(uintptr_t)obj_raw);
  win32_gil_restore(tok);
  return hr;
}

int32_t win32_wv2_com_put_i32(uint64_t obj_raw, int32_t slot, int32_t val) {
  if (obj_raw == 0) {
    return WV2_HR_E_POINTER;
  }
  wv2_fn_i32 fn;
  void *slot_fn = wv2_slot(obj_raw, slot);
  memcpy(&fn, &slot_fn, sizeof(fn));
  int32_t tok = win32_gil_release();
  int32_t hr = fn((void *)(uintptr_t)obj_raw, val);
  win32_gil_restore(tok);
  return hr;
}

int32_t win32_wv2_com_get_i32(
    uint64_t obj_raw, int32_t slot, moonbit_bytes_t out_i32_4) {
  if (obj_raw == 0 || out_i32_4 == NULL) {
    return WV2_HR_E_POINTER;
  }
  if (Moonbit_array_length(out_i32_4) < 4) {
    return WV2_HR_E_INVALIDARG;
  }
  int32_t val = 0;
  wv2_fn_ptr fn;
  void *slot_fn = wv2_slot(obj_raw, slot);
  memcpy(&fn, &slot_fn, sizeof(fn));
  int32_t tok = win32_gil_release();
  int32_t hr = fn((void *)(uintptr_t)obj_raw, &val);
  win32_gil_restore(tok);
  memcpy(out_i32_4, &val, sizeof(val));
  return hr;
}

int32_t win32_wv2_com_get_u64(
    uint64_t obj_raw, int32_t slot, moonbit_bytes_t out_u64_8) {
  if (obj_raw == 0 || out_u64_8 == NULL) {
    return WV2_HR_E_POINTER;
  }
  if (Moonbit_array_length(out_u64_8) < 8) {
    return WV2_HR_E_INVALIDARG;
  }
  uint64_t val = 0;
  wv2_fn_ptr fn;
  void *slot_fn = wv2_slot(obj_raw, slot);
  memcpy(&fn, &slot_fn, sizeof(fn));
  int32_t tok = win32_gil_release();
  int32_t hr = fn((void *)(uintptr_t)obj_raw, &val);
  win32_gil_restore(tok);
  memcpy(out_u64_8, &val, sizeof(val));
  return hr;
}

int32_t win32_wv2_com_get_ptr(
    uint64_t obj_raw, int32_t slot, moonbit_bytes_t out_ptr8) {
  if (obj_raw == 0 || out_ptr8 == NULL) {
    return WV2_HR_E_POINTER;
  }
  if (Moonbit_array_length(out_ptr8) < 8) {
    return WV2_HR_E_INVALIDARG;
  }
  void *ptr = NULL;
  wv2_fn_ptr fn;
  void *slot_fn = wv2_slot(obj_raw, slot);
  memcpy(&fn, &slot_fn, sizeof(fn));
  int32_t tok = win32_gil_release();
  int32_t hr = fn((void *)(uintptr_t)obj_raw, &ptr);
  win32_gil_restore(tok);
  uint64_t raw = (uint64_t)(uintptr_t)ptr;
  memcpy(out_ptr8, &raw, sizeof(raw));
  return hr;
}

int32_t win32_wv2_com_call_wstr(
    uint64_t obj_raw, int32_t slot, moonbit_string_t s) {
  if (obj_raw == 0) {
    return WV2_HR_E_POINTER;
  }
  static const uint16_t k_empty_wstr[1] = {0};
  const uint16_t *wstr = s != NULL ? (const uint16_t *)s : k_empty_wstr;
  wv2_fn_ptr fn;
  void *slot_fn = wv2_slot(obj_raw, slot);
  memcpy(&fn, &slot_fn, sizeof(fn));
  if (s != NULL) {
    moonbit_incref(s);
  }
  int32_t tok = win32_gil_release();
  int32_t hr = fn((void *)(uintptr_t)obj_raw, (void *)wstr);
  win32_gil_restore(tok);
  if (s != NULL) {
    moonbit_decref(s);
  }
  return hr;
}

int32_t win32_wv2_com_call_wstr_handler(
    uint64_t obj_raw, int32_t slot, moonbit_string_t s, uint64_t handler_raw) {
  if (obj_raw == 0) {
    return WV2_HR_E_POINTER;
  }
  static const uint16_t k_empty_wstr[1] = {0};
  const uint16_t *wstr = s != NULL ? (const uint16_t *)s : k_empty_wstr;
  wv2_fn_ptr_ptr fn;
  void *slot_fn = wv2_slot(obj_raw, slot);
  memcpy(&fn, &slot_fn, sizeof(fn));
  if (s != NULL) {
    moonbit_incref(s);
  }
  int32_t tok = win32_gil_release();
  int32_t hr = fn((void *)(uintptr_t)obj_raw, (void *)wstr, (void *)(uintptr_t)handler_raw);
  win32_gil_restore(tok);
  if (s != NULL) {
    moonbit_decref(s);
  }
  return hr;
}

moonbit_string_t win32_wv2_com_get_wstr(
    uint64_t obj_raw, int32_t slot, moonbit_bytes_t out_hr4) {
  if (obj_raw == 0 || out_hr4 == NULL) {
    int32_t hr = WV2_HR_E_POINTER;
    if (out_hr4 != NULL && Moonbit_array_length(out_hr4) >= 4) {
      memcpy(out_hr4, &hr, sizeof(hr));
    }
    return moonbit_make_string_raw(0);
  }
  if (Moonbit_array_length(out_hr4) < 4) {
    return moonbit_make_string_raw(0);
  }
  uint16_t *wstr = NULL;
  wv2_fn_ptr fn;
  void *slot_fn = wv2_slot(obj_raw, slot);
  memcpy(&fn, &slot_fn, sizeof(fn));
  int32_t tok = win32_gil_release();
  int32_t hr = fn((void *)(uintptr_t)obj_raw, &wstr);
  win32_gil_restore(tok);
  memcpy(out_hr4, &hr, sizeof(hr));
  if (hr < 0 || wstr == NULL) {
    wv2_cotaskmem_free(wstr);
    return moonbit_make_string_raw(0);
  }
  moonbit_string_t out = wv2_wstr_to_mbt(wstr);
  wv2_cotaskmem_free(wstr);
  return out;
}

int32_t win32_wv2_com_add_event(
    uint64_t obj_raw, int32_t slot, uint64_t handler_raw, moonbit_bytes_t out_tok8) {
  if (obj_raw == 0 || handler_raw == 0 || out_tok8 == NULL) {
    return WV2_HR_E_POINTER;
  }
  if (Moonbit_array_length(out_tok8) < 8) {
    return WV2_HR_E_INVALIDARG;
  }
  int64_t event_tok = 0;
  wv2_fn_ptr_ptr fn;
  void *slot_fn = wv2_slot(obj_raw, slot);
  memcpy(&fn, &slot_fn, sizeof(fn));
  int32_t tok = win32_gil_release();
  int32_t hr = fn((void *)(uintptr_t)obj_raw, (void *)(uintptr_t)handler_raw, &event_tok);
  win32_gil_restore(tok);
  memcpy(out_tok8, &event_tok, sizeof(event_tok));
  return hr;
}

int32_t win32_wv2_com_remove_event(
    uint64_t obj_raw, int32_t slot, int64_t event_tok) {
  if (obj_raw == 0) {
    return WV2_HR_E_POINTER;
  }
  wv2_fn_i64 fn;
  void *slot_fn = wv2_slot(obj_raw, slot);
  memcpy(&fn, &slot_fn, sizeof(fn));
  int32_t tok = win32_gil_release();
  int32_t hr = fn((void *)(uintptr_t)obj_raw, event_tok);
  win32_gil_restore(tok);
  return hr;
}

/* ----------------------------------------------------------------------------
 * Host & Windows mock COM ABI self-test objects (zero external dependencies)
 * ------------------------------------------------------------------------- */
typedef int32_t(WIN32_WV2_CALL *wv2_handler_invoke_fn)(
    void *self, uint64_t arg0, uint64_t arg1);

typedef struct wv2_mock_state_t {
  int32_t live;
  int32_t visible;
  int32_t closed;
  wv2_rect_t bounds;
  double zoom;
  int32_t script_enabled;
  int32_t web_message_enabled;
  int32_t dev_tools_enabled;
  int32_t nav_cancel;
  uint16_t *last_nav;
  uint16_t *last_html;
  uint16_t *last_msg_str;
  uint16_t *last_msg_json;
  uint16_t *last_script;
  uint16_t *last_doc_script;
  void *msg_handler;
  void *nav_handler;
} wv2_mock_state_t;

typedef struct wv2_mock_obj_t {
  void **vtbl;
  int32_t refs;
  int32_t kind; /* 0=env, 1=ctl, 2=wv, 3=settings, 4=msg_args, 5=nav_args */
  wv2_mock_state_t *st;
} wv2_mock_obj_t;

static uint16_t *wv2_dup_ascii_w(const char *s) {
  size_t n = s ? strlen(s) : 0;
  uint16_t *out = (uint16_t *)malloc((n + 1) * sizeof(uint16_t));
  if (out == NULL) return NULL;
  for (size_t i = 0; i < n; i++) {
    out[i] = (uint16_t)(unsigned char)s[i];
  }
  out[n] = 0;
  return out;
}

static uint16_t *wv2_dup_w(const uint16_t *s) {
  size_t n = wv2_wstrlen(s);
  uint16_t *out = (uint16_t *)malloc((n + 1) * sizeof(uint16_t));
  if (out == NULL) return NULL;
  if (n > 0) memcpy(out, s, n * sizeof(uint16_t));
  out[n] = 0;
  return out;
}

static uint32_t WIN32_WV2_CALL mock_wv2_addref(void *self) {
  wv2_mock_obj_t *o = (wv2_mock_obj_t *)self;
  o->refs += 1;
  return (uint32_t)o->refs;
}

static uint32_t WIN32_WV2_CALL mock_wv2_release(void *self) {
  wv2_mock_obj_t *o = (wv2_mock_obj_t *)self;
  o->refs -= 1;
  uint32_t r = (uint32_t)o->refs;
  if (o->refs == 0) {
    o->st->live -= 1;
    free(o->vtbl);
    free(o);
  }
  return r;
}

static int32_t WIN32_WV2_CALL mock_wv2_qi(void *self, const uint8_t *iid, void **out) {
  (void)iid;
  if (out == NULL) return WV2_HR_E_POINTER;
  mock_wv2_addref(self);
  *out = self;
  return WV2_HR_S_OK;
}

static wv2_mock_obj_t *mock_wv2_alloc(int32_t kind, size_t slots, wv2_mock_state_t *st) {
  wv2_mock_obj_t *o = (wv2_mock_obj_t *)calloc(1, sizeof(wv2_mock_obj_t));
  void **vt = (void **)calloc(slots, sizeof(void *));
  vt[0] = (void *)mock_wv2_qi;
  vt[1] = (void *)mock_wv2_addref;
  vt[2] = (void *)mock_wv2_release;
  o->vtbl = vt;
  o->refs = 1;
  o->kind = kind;
  o->st = st;
  st->live += 1;
  return o;
}

static void mock_invoke_handler(void *handler, uint64_t a0, uint64_t a1) {
  if (handler == NULL) return;
  void **vtbl = *(void ***)handler;
  wv2_handler_invoke_fn inv;
  memcpy(&inv, &vtbl[3], sizeof(inv));
  (void)inv(handler, a0, a1);
}

static void mock_release_com(void *obj) {
  if (obj == NULL) return;
  void **vtbl = *(void ***)obj;
  uint32_t(WIN32_WV2_CALL *rel)(void *);
  memcpy(&rel, &vtbl[2], sizeof(rel));
  rel(obj);
}

static void mock_addref_com(void *obj) {
  if (obj == NULL) return;
  void **vtbl = *(void ***)obj;
  uint32_t(WIN32_WV2_CALL *ar)(void *);
  memcpy(&ar, &vtbl[1], sizeof(ar));
  ar(obj);
}

/* Mock Settings */
static int32_t WIN32_WV2_CALL mock_set_get_script(void *self, int32_t *out) {
  *out = ((wv2_mock_obj_t *)self)->st->script_enabled;
  return WV2_HR_S_OK;
}
static int32_t WIN32_WV2_CALL mock_set_put_script(void *self, int32_t v) {
  ((wv2_mock_obj_t *)self)->st->script_enabled = v ? 1 : 0;
  return WV2_HR_S_OK;
}
static int32_t WIN32_WV2_CALL mock_set_get_msg(void *self, int32_t *out) {
  *out = ((wv2_mock_obj_t *)self)->st->web_message_enabled;
  return WV2_HR_S_OK;
}
static int32_t WIN32_WV2_CALL mock_set_put_msg(void *self, int32_t v) {
  ((wv2_mock_obj_t *)self)->st->web_message_enabled = v ? 1 : 0;
  return WV2_HR_S_OK;
}
static int32_t WIN32_WV2_CALL mock_set_get_dev(void *self, int32_t *out) {
  *out = ((wv2_mock_obj_t *)self)->st->dev_tools_enabled;
  return WV2_HR_S_OK;
}
static int32_t WIN32_WV2_CALL mock_set_put_dev(void *self, int32_t v) {
  ((wv2_mock_obj_t *)self)->st->dev_tools_enabled = v ? 1 : 0;
  return WV2_HR_S_OK;
}

/* Mock EventArgs */
static int32_t WIN32_WV2_CALL mock_msg_get_source(void *self, uint16_t **out) {
  (void)self;
  *out = wv2_dup_ascii_w("https://app.example/index.html");
  return WV2_HR_S_OK;
}
static int32_t WIN32_WV2_CALL mock_msg_get_json(void *self, uint16_t **out) {
  wv2_mock_obj_t *o = (wv2_mock_obj_t *)self;
  *out = o->st->last_msg_json ? wv2_dup_w(o->st->last_msg_json) : wv2_dup_ascii_w("\"hello\"");
  return WV2_HR_S_OK;
}
static int32_t WIN32_WV2_CALL mock_msg_try_str(void *self, uint16_t **out) {
  wv2_mock_obj_t *o = (wv2_mock_obj_t *)self;
  *out = o->st->last_msg_str ? wv2_dup_w(o->st->last_msg_str) : wv2_dup_ascii_w("hello");
  return WV2_HR_S_OK;
}

static int32_t WIN32_WV2_CALL mock_nav_get_uri(void *self, uint16_t **out) {
  wv2_mock_obj_t *o = (wv2_mock_obj_t *)self;
  *out = o->st->last_nav ? wv2_dup_w(o->st->last_nav) : wv2_dup_ascii_w("https://example.org/");
  return WV2_HR_S_OK;
}
static int32_t WIN32_WV2_CALL mock_nav_get_user(void *self, int32_t *out) {
  (void)self;
  *out = 1;
  return WV2_HR_S_OK;
}
static int32_t WIN32_WV2_CALL mock_nav_get_cancel(void *self, int32_t *out) {
  *out = ((wv2_mock_obj_t *)self)->st->nav_cancel;
  return WV2_HR_S_OK;
}
static int32_t WIN32_WV2_CALL mock_nav_put_cancel(void *self, int32_t v) {
  ((wv2_mock_obj_t *)self)->st->nav_cancel = v ? 1 : 0;
  return WV2_HR_S_OK;
}
static int32_t WIN32_WV2_CALL mock_nav_get_id(void *self, uint64_t *out) {
  (void)self;
  *out = 42ULL;
  return WV2_HR_S_OK;
}

/* Mock ICoreWebView2 */
static int32_t WIN32_WV2_CALL mock_wv_get_settings(void *self, void **out) {
  wv2_mock_obj_t *o = mock_wv2_alloc(3, 24, ((wv2_mock_obj_t *)self)->st);
  o->vtbl[3] = (void *)mock_set_get_script;
  o->vtbl[4] = (void *)mock_set_put_script;
  o->vtbl[5] = (void *)mock_set_get_msg;
  o->vtbl[6] = (void *)mock_set_put_msg;
  o->vtbl[11] = (void *)mock_set_get_dev;
  o->vtbl[12] = (void *)mock_set_put_dev;
  *out = o;
  return WV2_HR_S_OK;
}
static int32_t WIN32_WV2_CALL mock_wv_get_source(void *self, uint16_t **out) {
  wv2_mock_obj_t *o = (wv2_mock_obj_t *)self;
  *out = o->st->last_nav ? wv2_dup_w(o->st->last_nav) : wv2_dup_ascii_w("about:blank");
  return WV2_HR_S_OK;
}
static int32_t WIN32_WV2_CALL mock_wv_navigate(void *self, const uint16_t *uri) {
  wv2_mock_state_t *st = ((wv2_mock_obj_t *)self)->st;
  free(st->last_nav);
  st->last_nav = wv2_dup_w(uri);
  if (st->nav_handler != NULL) {
    wv2_mock_obj_t *args = mock_wv2_alloc(5, 12, st);
    args->vtbl[3] = (void *)mock_nav_get_uri;
    args->vtbl[4] = (void *)mock_nav_get_user;
    args->vtbl[7] = (void *)mock_nav_get_cancel;
    args->vtbl[8] = (void *)mock_nav_put_cancel;
    args->vtbl[9] = (void *)mock_nav_get_id;
    mock_invoke_handler(st->nav_handler, (uint64_t)(uintptr_t)self, (uint64_t)(uintptr_t)args);
    mock_wv2_release(args);
  }
  return WV2_HR_S_OK;
}
static int32_t WIN32_WV2_CALL mock_wv_navigate_to_string(void *self, const uint16_t *html) {
  wv2_mock_state_t *st = ((wv2_mock_obj_t *)self)->st;
  free(st->last_html);
  st->last_html = wv2_dup_w(html);
  return WV2_HR_S_OK;
}
static int32_t WIN32_WV2_CALL mock_wv_add_nav_starting(void *self, void *handler, int64_t *tok) {
  wv2_mock_state_t *st = ((wv2_mock_obj_t *)self)->st;
  if (st->nav_handler != NULL) mock_release_com(st->nav_handler);
  mock_addref_com(handler);
  st->nav_handler = handler;
  *tok = 101;
  return WV2_HR_S_OK;
}
static int32_t WIN32_WV2_CALL mock_wv_rem_nav_starting(void *self, int64_t tok) {
  (void)tok;
  wv2_mock_state_t *st = ((wv2_mock_obj_t *)self)->st;
  if (st->nav_handler != NULL) {
    mock_release_com(st->nav_handler);
    st->nav_handler = NULL;
  }
  return WV2_HR_S_OK;
}
static int32_t WIN32_WV2_CALL mock_wv_add_script_doc(void *self, const uint16_t *js, void *handler) {
  wv2_mock_state_t *st = ((wv2_mock_obj_t *)self)->st;
  free(st->last_doc_script);
  st->last_doc_script = wv2_dup_w(js);
  if (handler != NULL) {
    uint16_t *id = wv2_dup_ascii_w("script-1");
    mock_invoke_handler(handler, 0ULL, (uint64_t)(uintptr_t)id);
    free(id);
  }
  return WV2_HR_S_OK;
}
static int32_t WIN32_WV2_CALL mock_wv_exec_script(void *self, const uint16_t *js, void *handler) {
  wv2_mock_state_t *st = ((wv2_mock_obj_t *)self)->st;
  free(st->last_script);
  st->last_script = wv2_dup_w(js);
  if (handler != NULL) {
    uint16_t *res = wv2_dup_ascii_w("42");
    mock_invoke_handler(handler, 0ULL, (uint64_t)(uintptr_t)res);
    free(res);
  }
  return WV2_HR_S_OK;
}
static int32_t WIN32_WV2_CALL mock_wv_post_json(void *self, const uint16_t *json) {
  wv2_mock_state_t *st = ((wv2_mock_obj_t *)self)->st;
  free(st->last_msg_json);
  st->last_msg_json = wv2_dup_w(json);
  if (st->msg_handler != NULL) {
    wv2_mock_obj_t *args = mock_wv2_alloc(4, 8, st);
    args->vtbl[3] = (void *)mock_msg_get_source;
    args->vtbl[4] = (void *)mock_msg_get_json;
    args->vtbl[5] = (void *)mock_msg_try_str;
    mock_invoke_handler(st->msg_handler, (uint64_t)(uintptr_t)self, (uint64_t)(uintptr_t)args);
    mock_wv2_release(args);
  }
  return WV2_HR_S_OK;
}
static int32_t WIN32_WV2_CALL mock_wv_post_str(void *self, const uint16_t *s) {
  wv2_mock_state_t *st = ((wv2_mock_obj_t *)self)->st;
  free(st->last_msg_str);
  st->last_msg_str = wv2_dup_w(s);
  if (st->msg_handler != NULL) {
    wv2_mock_obj_t *args = mock_wv2_alloc(4, 8, st);
    args->vtbl[3] = (void *)mock_msg_get_source;
    args->vtbl[4] = (void *)mock_msg_get_json;
    args->vtbl[5] = (void *)mock_msg_try_str;
    mock_invoke_handler(st->msg_handler, (uint64_t)(uintptr_t)self, (uint64_t)(uintptr_t)args);
    mock_wv2_release(args);
  }
  return WV2_HR_S_OK;
}
static int32_t WIN32_WV2_CALL mock_wv_add_msg(void *self, void *handler, int64_t *tok) {
  wv2_mock_state_t *st = ((wv2_mock_obj_t *)self)->st;
  if (st->msg_handler != NULL) mock_release_com(st->msg_handler);
  mock_addref_com(handler);
  st->msg_handler = handler;
  *tok = 202;
  return WV2_HR_S_OK;
}
static int32_t WIN32_WV2_CALL mock_wv_rem_msg(void *self, int64_t tok) {
  (void)tok;
  wv2_mock_state_t *st = ((wv2_mock_obj_t *)self)->st;
  if (st->msg_handler != NULL) {
    mock_release_com(st->msg_handler);
    st->msg_handler = NULL;
  }
  return WV2_HR_S_OK;
}
static int32_t WIN32_WV2_CALL mock_wv_can_go_back(void *self, int32_t *out) {
  (void)self;
  *out = 1;
  return WV2_HR_S_OK;
}

/* Mock ICoreWebView2Controller */
static int32_t WIN32_WV2_CALL mock_ctl_get_visible(void *self, int32_t *out) {
  *out = ((wv2_mock_obj_t *)self)->st->visible;
  return WV2_HR_S_OK;
}
static int32_t WIN32_WV2_CALL mock_ctl_put_visible(void *self, int32_t v) {
  ((wv2_mock_obj_t *)self)->st->visible = v ? 1 : 0;
  return WV2_HR_S_OK;
}
static int32_t WIN32_WV2_CALL mock_ctl_get_bounds(void *self, wv2_rect_t *out) {
  *out = ((wv2_mock_obj_t *)self)->st->bounds;
  return WV2_HR_S_OK;
}
static int32_t WIN32_WV2_CALL mock_ctl_put_bounds(void *self, wv2_rect_t r) {
  ((wv2_mock_obj_t *)self)->st->bounds = r;
  return WV2_HR_S_OK;
}
static int32_t WIN32_WV2_CALL mock_ctl_get_zoom(void *self, double *out) {
  *out = ((wv2_mock_obj_t *)self)->st->zoom;
  return WV2_HR_S_OK;
}
static int32_t WIN32_WV2_CALL mock_ctl_put_zoom(void *self, double z) {
  ((wv2_mock_obj_t *)self)->st->zoom = z;
  return WV2_HR_S_OK;
}
static int32_t WIN32_WV2_CALL mock_ctl_close(void *self) {
  wv2_mock_state_t *st = ((wv2_mock_obj_t *)self)->st;
  st->closed = 1;
  if (st->msg_handler != NULL) {
    mock_release_com(st->msg_handler);
    st->msg_handler = NULL;
  }
  if (st->nav_handler != NULL) {
    mock_release_com(st->nav_handler);
    st->nav_handler = NULL;
  }
  return WV2_HR_S_OK;
}
static int32_t WIN32_WV2_CALL mock_ctl_get_wv(void *self, void **out) {
  wv2_mock_obj_t *wv = mock_wv2_alloc(2, 56, ((wv2_mock_obj_t *)self)->st);
  wv->vtbl[3] = (void *)mock_wv_get_settings;
  wv->vtbl[4] = (void *)mock_wv_get_source;
  wv->vtbl[5] = (void *)mock_wv_navigate;
  wv->vtbl[6] = (void *)mock_wv_navigate_to_string;
  wv->vtbl[7] = (void *)mock_wv_add_nav_starting;
  wv->vtbl[8] = (void *)mock_wv_rem_nav_starting;
  wv->vtbl[27] = (void *)mock_wv_add_script_doc;
  wv->vtbl[29] = (void *)mock_wv_exec_script;
  wv->vtbl[32] = (void *)mock_wv_post_json;
  wv->vtbl[33] = (void *)mock_wv_post_str;
  wv->vtbl[34] = (void *)mock_wv_add_msg;
  wv->vtbl[35] = (void *)mock_wv_rem_msg;
  wv->vtbl[38] = (void *)mock_wv_can_go_back;
  *out = wv;
  return WV2_HR_S_OK;
}

/* Mock ICoreWebView2Environment */
static int32_t WIN32_WV2_CALL mock_env_create_ctl(
    void *self, void *hwnd, void *handler) {
  (void)hwnd;
  wv2_mock_state_t *st = ((wv2_mock_obj_t *)self)->st;
  wv2_mock_obj_t *ctl = mock_wv2_alloc(1, 28, st);
  ctl->vtbl[3] = (void *)mock_ctl_get_visible;
  ctl->vtbl[4] = (void *)mock_ctl_put_visible;
  ctl->vtbl[5] = (void *)mock_ctl_get_bounds;
  ctl->vtbl[6] = (void *)mock_ctl_put_bounds;
  ctl->vtbl[7] = (void *)mock_ctl_get_zoom;
  ctl->vtbl[8] = (void *)mock_ctl_put_zoom;
  ctl->vtbl[24] = (void *)mock_ctl_close;
  ctl->vtbl[25] = (void *)mock_ctl_get_wv;
  mock_invoke_handler(handler, 0ULL, (uint64_t)(uintptr_t)ctl);
  mock_wv2_release(ctl);
  return WV2_HR_S_OK;
}

static int32_t WIN32_WV2_CALL mock_env_browser_ver(void *self, uint16_t **out) {
  (void)self;
  *out = wv2_dup_ascii_w("124.0.2478.80");
  return WV2_HR_S_OK;
}

uint64_t win32_wv2_mock_state_new(void) {
  wv2_mock_state_t *st = (wv2_mock_state_t *)calloc(1, sizeof(wv2_mock_state_t));
  st->zoom = 1.0;
  st->script_enabled = 1;
  st->web_message_enabled = 1;
  return (uint64_t)(uintptr_t)st;
}

uint64_t win32_wv2_mock_env_new(uint64_t state_raw) {
  wv2_mock_state_t *st = (wv2_mock_state_t *)(uintptr_t)state_raw;
  wv2_mock_obj_t *env = mock_wv2_alloc(0, 8, st);
  env->vtbl[3] = (void *)mock_env_create_ctl;
  env->vtbl[5] = (void *)mock_env_browser_ver;
  return (uint64_t)(uintptr_t)env;
}

int32_t win32_wv2_mock_state_live(uint64_t state_raw) {
  wv2_mock_state_t *st = (wv2_mock_state_t *)(uintptr_t)state_raw;
  return st ? st->live : -1;
}

int32_t win32_wv2_mock_state_closed(uint64_t state_raw) {
  wv2_mock_state_t *st = (wv2_mock_state_t *)(uintptr_t)state_raw;
  return st ? st->closed : -1;
}

void win32_wv2_mock_state_free(uint64_t state_raw) {
  wv2_mock_state_t *st = (wv2_mock_state_t *)(uintptr_t)state_raw;
  if (st == NULL) return;
  if (st->msg_handler != NULL) mock_release_com(st->msg_handler);
  if (st->nav_handler != NULL) mock_release_com(st->nav_handler);
  free(st->last_nav);
  free(st->last_html);
  free(st->last_msg_str);
  free(st->last_msg_json);
  free(st->last_script);
  free(st->last_doc_script);
  free(st);
}
