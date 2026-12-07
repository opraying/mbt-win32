/*
 * Pure-code Windows App Runtime dynamic dependency loader (Windows 11+).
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
#endif
