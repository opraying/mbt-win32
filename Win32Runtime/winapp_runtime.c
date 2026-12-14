/*
 * Windows App Runtime loading for unpackaged WinUI 3 apps: the app-local
 * (self-contained) runtime next to the exe, package identity detection, and
 * the system-installed runtime via dynamic dependencies (Windows 11+).
 *
 * Uses kernelbase.dll!TryCreatePackageDependency + AddPackageDependency via
 * GetProcAddress so unpackaged native executables can activate WinUI 3
 * (Microsoft.UI.Xaml.*) with zero .xaml files, zero MSIX packaging, and zero
 * external Microsoft.WindowsAppRuntime.Bootstrap.dll.
 */
#include <moonbit.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#ifdef _WIN32
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>
#include <appmodel.h>

typedef HRESULT (WINAPI *pfn_try_create_pkg_dep)(
    PSID, PCWSTR, PACKAGE_VERSION, PackageDependencyProcessorArchitectures,
    PackageDependencyLifetimeKind, PCWSTR, CreatePackageDependencyOptions, PWSTR *);
typedef HRESULT (WINAPI *pfn_add_pkg_dep)(
    PCWSTR, INT32, AddPackageDependencyOptions, PACKAGEDEPENDENCY_CONTEXT *, PWSTR *);
typedef HRESULT (WINAPI *pfn_remove_pkg_dep)(PACKAGEDEPENDENCY_CONTEXT);
typedef HRESULT (WINAPI *pfn_delete_pkg_dep)(PCWSTR);

typedef struct {
  PWSTR dep_id;
  PACKAGEDEPENDENCY_CONTEXT ctx;
  PWSTR pkg_full_name;
} winapp_dep_state;

static wchar_t *utf8_to_wide_alloc(const uint8_t *utf8, int32_t len) {
  int wlen = MultiByteToWideChar(CP_UTF8, 0, (const char *)utf8, len, NULL, 0);
  if (wlen <= 0) return NULL;
  wchar_t *w = (wchar_t *)HeapAlloc(GetProcessHeap(), 0, (size_t)(wlen + 1) * sizeof(wchar_t));
  if (!w) return NULL;
  MultiByteToWideChar(CP_UTF8, 0, (const char *)utf8, len, w, wlen);
  w[wlen] = 0;
  return w;
}

uint64_t win32_winapp_dep_attach(
    const uint8_t *family_utf8,
    int32_t family_len,
    uint16_t min_major,
    int32_t *out_hr) {
  HMODULE kb = GetModuleHandleW(L"kernelbase.dll");
  if (!kb) {
    *out_hr = (int32_t)E_NOTIMPL;
    return 0;
  }
  pfn_try_create_pkg_dep pTryCreate =
      (pfn_try_create_pkg_dep)(void *)GetProcAddress(kb, "TryCreatePackageDependency");
  pfn_add_pkg_dep pAdd =
      (pfn_add_pkg_dep)(void *)GetProcAddress(kb, "AddPackageDependency");
  pfn_delete_pkg_dep pDelete =
      (pfn_delete_pkg_dep)(void *)GetProcAddress(kb, "DeletePackageDependency");
  if (!pTryCreate || !pAdd) {
    *out_hr = (int32_t)E_NOTIMPL;
    return 0;
  }

  wchar_t *wfamily = utf8_to_wide_alloc(family_utf8, family_len);
  if (!wfamily) {
    *out_hr = (int32_t)E_INVALIDARG;
    return 0;
  }

  PACKAGE_VERSION ver;
  ZeroMemory(&ver, sizeof(ver));
  ver.Major = min_major;

  PWSTR dep_id = NULL;
  HRESULT hr = pTryCreate(
      NULL,
      wfamily,
      ver,
      PackageDependencyProcessorArchitectures_X64,
      PackageDependencyLifetimeKind_Process,
      NULL,
      CreatePackageDependencyOptions_None,
      &dep_id);
  HeapFree(GetProcessHeap(), 0, wfamily);
  if (FAILED(hr)) {
    *out_hr = (int32_t)hr;
    return 0;
  }

  PACKAGEDEPENDENCY_CONTEXT ctx = NULL;
  PWSTR full_name = NULL;
  hr = pAdd(dep_id, 0, AddPackageDependencyOptions_None, &ctx, &full_name);
  if (FAILED(hr)) {
    if (pDelete) pDelete(dep_id);
    HeapFree(GetProcessHeap(), 0, dep_id);
    *out_hr = (int32_t)hr;
    return 0;
  }

  winapp_dep_state *st = (winapp_dep_state *)calloc(1, sizeof(winapp_dep_state));
  if (!st) {
    pfn_remove_pkg_dep pRemove =
        (pfn_remove_pkg_dep)(void *)GetProcAddress(kb, "RemovePackageDependency");
    if (pRemove) pRemove(ctx);
    if (pDelete) pDelete(dep_id);
    HeapFree(GetProcessHeap(), 0, dep_id);
    if (full_name) HeapFree(GetProcessHeap(), 0, full_name);
    *out_hr = (int32_t)E_OUTOFMEMORY;
    return 0;
  }
  st->dep_id = dep_id;
  st->ctx = ctx;
  st->pkg_full_name = full_name;
  *out_hr = 0;
  return (uint64_t)(uintptr_t)st;
}

int32_t win32_winapp_dep_full_name(uint64_t handle, uint8_t *buf, int32_t cap) {
  winapp_dep_state *st = (winapp_dep_state *)(uintptr_t)handle;
  if (!st || !st->pkg_full_name || cap <= 0) return 0;
  int n = WideCharToMultiByte(CP_UTF8, 0, st->pkg_full_name, -1, (char *)buf, cap, NULL, NULL);
  return (n > 0) ? (n - 1) : 0;
}

void win32_winapp_dep_close(uint64_t handle) {
  winapp_dep_state *st = (winapp_dep_state *)(uintptr_t)handle;
  if (!st) return;
  HMODULE kb = GetModuleHandleW(L"kernelbase.dll");
  if (kb) {
    pfn_remove_pkg_dep pRemove =
        (pfn_remove_pkg_dep)(void *)GetProcAddress(kb, "RemovePackageDependency");
    pfn_delete_pkg_dep pDelete =
        (pfn_delete_pkg_dep)(void *)GetProcAddress(kb, "DeletePackageDependency");
    if (st->ctx && pRemove) pRemove(st->ctx);
    if (st->dep_id && pDelete) pDelete(st->dep_id);
  }
  if (st->dep_id) HeapFree(GetProcessHeap(), 0, st->dep_id);
  if (st->pkg_full_name) HeapFree(GetProcessHeap(), 0, st->pkg_full_name);
  free(st);
}
/* ---- App-local (self-contained) runtime and packaged-process detection ---- */

typedef HRESULT (WINAPI *pfn_ensure_is_loaded)(void);
typedef LONG (WINAPI *pfn_get_current_package_full_name)(UINT32 *, PWSTR);

/* 1 when the process has package identity (MSIX), 0 otherwise. */
int32_t win32_winapp_is_packaged(void) {
  HMODULE kb = GetModuleHandleW(L"kernel32.dll");
  pfn_get_current_package_full_name pGet = kb
      ? (pfn_get_current_package_full_name)(void *)GetProcAddress(kb, "GetCurrentPackageFullName")
      : NULL;
  if (!pGet) return 0;
  UINT32 len = 0;
  LONG rc = pGet(&len, NULL);
  return rc == ERROR_INSUFFICIENT_BUFFER ? 1 : 0;
}

/* Directory of the running exe (UTF-8, no trailing separator); bytes written. */
int32_t win32_winapp_exe_dir(uint8_t *buf, int32_t cap) {
  wchar_t path[MAX_PATH * 4];
  DWORD n = GetModuleFileNameW(NULL, path, (DWORD)(sizeof(path) / sizeof(path[0])));
  if (n == 0 || n >= (DWORD)(sizeof(path) / sizeof(path[0]))) return 0;
  while (n > 0 && path[n - 1] != L'\\' && path[n - 1] != L'/') n--;
  if (n > 0) n--;
  path[n] = 0;
  int w = WideCharToMultiByte(CP_UTF8, 0, path, -1, (char *)buf, cap, NULL, NULL);
  return w > 0 ? w - 1 : 0;
}

/*
 * Load Microsoft.WindowsAppRuntime.dll from the exe's directory and call
 * WindowsAppRuntime_EnsureIsLoaded (reg-free WinRT activation for the
 * app-local runtime). Returns 0 when the exe directory has no runtime,
 * 1 when it is loaded, -1 on failure (*out_hr set).
 */
int32_t win32_winapp_load_local(int32_t *out_hr) {
  wchar_t path[MAX_PATH * 4];
  DWORD n = GetModuleFileNameW(NULL, path, (DWORD)(sizeof(path) / sizeof(path[0])));
  *out_hr = 0;
  if (n == 0 || n >= (DWORD)(sizeof(path) / sizeof(path[0]))) return 0;
  while (n > 0 && path[n - 1] != L'\\' && path[n - 1] != L'/') n--;
  static const wchar_t kDll[] = L"Microsoft.WindowsAppRuntime.dll";
  size_t dll_len = sizeof(kDll) / sizeof(kDll[0]);
  if ((size_t)n + dll_len > sizeof(path) / sizeof(path[0])) return 0;
  memcpy(path + n, kDll, dll_len * sizeof(wchar_t));
  if (GetFileAttributesW(path) == INVALID_FILE_ATTRIBUTES) return 0;
  HMODULE mod = LoadLibraryExW(path, NULL, LOAD_WITH_ALTERED_SEARCH_PATH);
  if (!mod) {
    *out_hr = (int32_t)HRESULT_FROM_WIN32(GetLastError());
    return -1;
  }
  pfn_ensure_is_loaded pEnsure =
      (pfn_ensure_is_loaded)(void *)GetProcAddress(mod, "WindowsAppRuntime_EnsureIsLoaded");
  if (!pEnsure) {
    *out_hr = (int32_t)HRESULT_FROM_WIN32(ERROR_PROC_NOT_FOUND);
    return -1;
  }
  HRESULT hr = pEnsure();
  if (FAILED(hr)) {
    *out_hr = (int32_t)hr;
    return -1;
  }
  return 1;
}
#else
uint64_t win32_winapp_dep_attach(
    const uint8_t *family_utf8,
    int32_t family_len,
    uint16_t min_major,
    int32_t *out_hr) {
  (void)family_utf8;
  (void)family_len;
  (void)min_major;
  *out_hr = (int32_t)0x80004001; /* E_NOTIMPL */
  return 0;
}

int32_t win32_winapp_dep_full_name(uint64_t handle, uint8_t *buf, int32_t cap) {
  (void)handle;
  (void)buf;
  (void)cap;
  return 0;
}

void win32_winapp_dep_close(uint64_t handle) { (void)handle; }
int32_t win32_winapp_is_packaged(void) { return 0; }

int32_t win32_winapp_exe_dir(uint8_t *buf, int32_t cap) {
  (void)buf;
  (void)cap;
  return 0;
}

int32_t win32_winapp_load_local(int32_t *out_hr) {
  *out_hr = 0;
  return 0;
}
#endif
