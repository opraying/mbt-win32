/*
 * Minimum-OS availability helpers (BUILD.md "Minimum OS target").
 *
 * - win32_os_build: the running Windows build (RtlGetVersion, cached; not
 *   subject to the GetVersionEx manifest lie). Host builds return a large
 *   number so guards never raise in host unit tests.
 * - win32_min_os_build: the floor from windows-target.toml
 *   (win32_target.generated.h).
 * - win32_lazy_resolve: GetProcAddress binding cache used by the generated
 *   lazy.generated.c trampolines for exports newer than the floor, so the
 *   EXE never imports them statically (a missing static import stops the
 *   loader before main runs).
 * - win32_api_contract_present: ApiInformation.IsApiContractPresent(name,
 *   major) for WinRT types newer than the floor.
 */
#include "win32_target.generated.h"
#include <moonbit.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#ifdef _WIN32
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>
#endif

#define WIN32_HOST_OS_BUILD 99999


static volatile int32_t g_os_build = 0;

int32_t win32_min_os_build(void) { return WIN32_MIN_OS_BUILD; }

#ifdef _WIN32
typedef LONG (WINAPI *win32_rtl_get_version_fn)(OSVERSIONINFOW *);

int32_t win32_os_build(void) {
  int32_t b = (int32_t)InterlockedCompareExchange((volatile LONG *)&g_os_build, 0, 0);
  if (b == 0) {
    OSVERSIONINFOW vi;
    HMODULE ntdll = GetModuleHandleW(L"ntdll.dll");
    win32_rtl_get_version_fn fn =
        ntdll ? (win32_rtl_get_version_fn)(void *)GetProcAddress(ntdll, "RtlGetVersion") : NULL;
    memset(&vi, 0, sizeof vi);
    vi.dwOSVersionInfoSize = sizeof vi;
    if (fn != NULL && fn(&vi) == 0) b = (int32_t)vi.dwBuildNumber;
    if (b <= 0) b = 1;
    InterlockedExchange((volatile LONG *)&g_os_build, (LONG)b);
  }
  return b;
}

/* Sentinel for "looked up, missing" (never a valid code address). */
#define WIN32_LAZY_MISSING ((void *)(uintptr_t)1)

/* Resolve `name` from `dll` (System32 only, no DLL planting) into *slot once.
 * Returns the export or NULL. Racing first calls resolve the same address. */
void *win32_lazy_resolve(void *volatile *slot, const wchar_t *dll, const char *name) {
  void *p = InterlockedCompareExchangePointer((PVOID volatile *)slot, NULL, NULL);
  if (p == NULL) {
    HMODULE h = GetModuleHandleW(dll);
    if (h == NULL) h = LoadLibraryExW(dll, NULL, LOAD_LIBRARY_SEARCH_SYSTEM32);
    p = h != NULL ? (void *)GetProcAddress(h, name) : NULL;
    if (p == NULL) p = WIN32_LAZY_MISSING;
    InterlockedExchangePointer((PVOID volatile *)slot, p);
  }
  return p == WIN32_LAZY_MISSING ? NULL : p;
}

/* 1 when `dll` (System32) exports `name` (ASCII), else 0. Uncached; the
 * generated lazy bindings cache through win32_lazy_resolve instead. */
int32_t win32_export_available(moonbit_string_t dll, moonbit_string_t name) {
  if (dll == NULL || name == NULL) return 0;
  int32_t dn = (int32_t)Moonbit_array_length(dll);
  int32_t nn = (int32_t)Moonbit_array_length(name);
  wchar_t wdll_stack[260];
  char aname_stack[256];
  wchar_t *wdll = wdll_stack;
  char *aname = aname_stack;
  void *volatile slot = NULL;
  int32_t i;
  void *p = NULL;
  if (dn <= 0 || nn <= 0) return 0;
  if (dn >= (int32_t)(sizeof(wdll_stack) / sizeof(wdll_stack[0]))) {
    wdll = (wchar_t *)malloc(((size_t)dn + 1) * sizeof(wchar_t));
    if (wdll == NULL) return 0;
  }
  if (nn >= (int32_t)sizeof(aname_stack)) {
    aname = (char *)malloc((size_t)nn + 1);
    if (aname == NULL) {
      if (wdll != wdll_stack) free(wdll);
      return 0;
    }
  }
  memcpy(wdll, dll, (size_t)dn * sizeof(wchar_t));
  wdll[dn] = 0;
  for (i = 0; i < nn; i++) {
    if (name[i] == 0 || name[i] > 0x7F) {
      if (wdll != wdll_stack) free(wdll);
      if (aname != aname_stack) free(aname);
      return 0;
    }
    aname[i] = (char)name[i];
  }
  aname[nn] = 0;
  p = win32_lazy_resolve(&slot, wdll, aname);
  if (wdll != wdll_stack) free(wdll);
  if (aname != aname_stack) free(aname);
  return p != NULL ? 1 : 0;
}

/* Windows.Foundation.Metadata.IApiInformationStatics (slot 14:
 * IsApiContractPresentByMajor(HSTRING, UINT16, boolean*)). */
typedef HRESULT (WINAPI *win32_ro_get_af_fn)(void *, const IID *, void **);
typedef HRESULT (WINAPI *win32_create_string_fn)(const wchar_t *, UINT32, void **);
typedef HRESULT (WINAPI *win32_delete_string_fn)(void *);
typedef HRESULT (STDMETHODCALLTYPE *win32_contract_present_fn)(void *, void *, UINT16, unsigned char *);
typedef ULONG (STDMETHODCALLTYPE *win32_release_fn)(void *);
typedef HRESULT (WINAPI *win32_ro_init_fn)(int);
typedef void (WINAPI *win32_ro_uninit_fn)(void);

static const IID WIN32_IID_IApiInformationStatics = {
    0x997439FE, 0xF681, 0x4A11, {0xB4, 0x16, 0xC1, 0x3A, 0x47, 0xE8, 0xBA, 0x36}};

static INIT_ONCE g_winrt_contract_once = INIT_ONCE_STATIC_INIT;
static win32_ro_get_af_fn g_contract_ro_get_af = NULL;
static win32_create_string_fn g_contract_create_string = NULL;
static win32_delete_string_fn g_contract_delete_string = NULL;
static win32_ro_init_fn g_contract_ro_init = NULL;
static win32_ro_uninit_fn g_contract_ro_uninit = NULL;

static BOOL CALLBACK winrt_contract_init_cb(
    PINIT_ONCE once, PVOID param, PVOID *ctx) {
  (void)once;
  (void)param;
  (void)ctx;
  HMODULE combase = LoadLibraryExW(L"combase.dll", NULL, LOAD_LIBRARY_SEARCH_SYSTEM32);
  if (combase == NULL) return TRUE;
  win32_create_string_fn cs =
      (win32_create_string_fn)(void *)GetProcAddress(combase, "WindowsCreateString");
  win32_delete_string_fn ds =
      (win32_delete_string_fn)(void *)GetProcAddress(combase, "WindowsDeleteString");
  win32_ro_init_fn ri =
      (win32_ro_init_fn)(void *)GetProcAddress(combase, "RoInitialize");
  win32_ro_uninit_fn ru =
      (win32_ro_uninit_fn)(void *)GetProcAddress(combase, "RoUninitialize");
  win32_ro_get_af_fn af =
      (win32_ro_get_af_fn)(void *)GetProcAddress(combase, "RoGetActivationFactory");
  if (cs != NULL && ds != NULL && af != NULL && ri != NULL && ru != NULL) {
    g_contract_create_string = cs;
    g_contract_delete_string = ds;
    g_contract_ro_init = ri;
    g_contract_ro_uninit = ru;
    g_contract_ro_get_af = af;
  }
  return TRUE;
}

/* 1 present, 0 absent, negative HRESULT-ish failure (no WinRT, no ApiInformation). */
int32_t win32_api_contract_present(moonbit_string_t name, int32_t major) {
  void *cls = NULL, *hname = NULL, *statics = NULL;
  int uninit = 0;
  unsigned char present = 0;
  HRESULT hr;
  if (name == NULL) return -1;
  int32_t n = (int32_t)Moonbit_array_length(name);
  InitOnceExecuteOnce(&g_winrt_contract_once, winrt_contract_init_cb, NULL, NULL);
  if (g_contract_ro_get_af == NULL) {
    return -1;
  }
  {
    static const wchar_t cls_name[] = L"Windows.Foundation.Metadata.ApiInformation";
    hr = g_contract_create_string(
        cls_name, (UINT32)(sizeof cls_name / sizeof cls_name[0] - 1), &cls);
    if (FAILED(hr)) return (int32_t)hr;
  }
  hr = g_contract_ro_get_af(cls, &WIN32_IID_IApiInformationStatics, &statics);
  if (hr == (HRESULT)0x800401F0L /* CO_E_NOTINITIALIZED */) {
    /* Called before RoInitialize: join the MTA just for this query. */
    HRESULT ihr = g_contract_ro_init(1 /* RO_INIT_MULTITHREADED */);
    if (SUCCEEDED(ihr)) {
      uninit = 1;
      hr = g_contract_ro_get_af(cls, &WIN32_IID_IApiInformationStatics, &statics);
    }
  }
  g_contract_delete_string(cls);
  if (FAILED(hr) || statics == NULL) {
    if (uninit) g_contract_ro_uninit();
    return FAILED(hr) ? (int32_t)hr : -1;
  }
  hr = g_contract_create_string((const wchar_t *)name, (UINT32)n, &hname);
  if (SUCCEEDED(hr)) {
    void **vtbl = *(void ***)statics;
    hr = ((win32_contract_present_fn)vtbl[14])(statics, hname, (UINT16)major, &present);
    g_contract_delete_string(hname);
  }
  ((win32_release_fn)(*(void ***)statics)[2])(statics);
  if (uninit) g_contract_ro_uninit();
  if (FAILED(hr)) return (int32_t)hr;
  return present ? 1 : 0;
}
#else
int32_t win32_os_build(void) { return WIN32_HOST_OS_BUILD; }

void *win32_lazy_resolve(void *volatile *slot, const void *dll, const char *name) {
  (void)slot; (void)dll; (void)name;
  return NULL;
}

int32_t win32_export_available(moonbit_string_t dll, moonbit_string_t name) {
  (void)dll; (void)name;
  return 0;
}

/* Host: every contract is "present" (guards never raise in host unit tests). */
int32_t win32_api_contract_present(moonbit_string_t name, int32_t major) {
  (void)name; (void)major;
  return 1;
}
#endif