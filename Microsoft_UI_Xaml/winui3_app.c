/*
 * Pure-code WinUI 3 Application bootstrap (Windows 11+ unpackaged desktop).
 *
 * Implements the minimal COM-aggregated outer object required by WinUI 3's
 * Application::Start:
 *   - delegates IApplication / IUnknown / IInspectable to the WinUI 3 inner;
 *   - implements IApplicationOverrides::OnLaunched;
 *   - forwards IXamlMetadataProvider to XamlControlsXamlMetaDataProvider so
 *     XamlControlsResources loads the built-in Fluent 2 control templates
 *     with zero .xaml files, zero MSIX, and zero external Bootstrap DLL.
 */
#include <moonbit.h>
#include <stdint.h>
#include <stdlib.h>

#ifdef _WIN32
#ifdef _MSC_VER
#pragma comment(lib, "runtimeobject.lib")
#endif
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>
#include <roapi.h>
#include <winstring.h>
#include <inspectable.h>

static const GUID kIidIUnknown           = {0x00000000, 0x0000, 0x0000, {0xC0,0x00,0x00,0x00,0x00,0x00,0x00,0x46}};
static const GUID kIidIInspectable       = {0xAF86E2E0, 0xB12D, 0x4C6A, {0x9C,0x5A,0xD7,0xAA,0x65,0x10,0x1E,0x90}};
static const GUID kIidIApplicationStatics= {0x4e0d09f5, 0x4358, 0x512c, {0xa9,0x87,0x50,0x3b,0x52,0x84,0x8e,0x95}};
static const GUID kIidIApplicationFactory= {0x9fd96657, 0x5294, 0x5a65, {0xa1,0xdb,0x4f,0xea,0x14,0x35,0x97,0xda}};
static const GUID kIidIAppOverrides      = {0xa33e81ef, 0xc665, 0x503b, {0x88,0x27,0xd2,0x7e,0xf1,0x72,0x0a,0x06}};
static const GUID kIidIResourceDict      = {0x1b690975, 0xa710, 0x5783, {0xa6,0xe1,0x15,0x83,0x6f,0x61,0x86,0xc2}};
static const GUID kIidIXamlMetadataProv  = {0xa96251f0, 0x2214, 0x5d53, {0x87,0x46,0xce,0x99,0xa2,0x59,0x3c,0xd7}};
static const GUID kIidXamlMetaStatics    = {0x2d7eb3fd, 0xecdb, 0x5084, {0xb7,0xe0,0x12,0xf9,0x59,0x83,0x81,0xef}};
static const GUID kIidAppInitCb          = {0xd8eef1c9, 0x1234, 0x56f1, {0x99,0x63,0x45,0xdd,0x9c,0x80,0xa6,0x61}};
static const GUID kIidWindowNative       = {0xEECDBF0E, 0xBAE9, 0x4CB6, {0xA6,0x8E,0x95,0x98,0xE1,0xCB,0x57,0xBB}};

static HSTRING mk_hstr(const wchar_t *s) {
  HSTRING hs = NULL;
  WindowsCreateString(s, (UINT32)wcslen(s), &hs);
  return hs;
}

typedef void (*winui3_on_launched_cb)(uint64_t app_raw);
static winui3_on_launched_cb g_winui3_on_launched = NULL;

typedef struct Winui3AppOuter Winui3AppOuter;
typedef struct {
  HRESULT (STDMETHODCALLTYPE *QueryInterface)(void *, REFIID, void **);
  ULONG   (STDMETHODCALLTYPE *AddRef)(void *);
  ULONG   (STDMETHODCALLTYPE *Release)(void *);
  HRESULT (STDMETHODCALLTYPE *GetIids)(void *, ULONG *, IID **);
  HRESULT (STDMETHODCALLTYPE *GetRuntimeClassName)(void *, HSTRING *);
  HRESULT (STDMETHODCALLTYPE *GetTrustLevel)(void *, TrustLevel *);
  HRESULT (STDMETHODCALLTYPE *OnLaunched)(void *, void *);
} Winui3AppOverridesVtbl;

struct Winui3AppOuter {
  const Winui3AppOverridesVtbl *lpVtbl;
  volatile LONG ref;
  IInspectable *inner;
  void *app_iface;
  void *meta_provider;
};

static HRESULT STDMETHODCALLTYPE outer_qi(void *self, REFIID riid, void **ppv) {
  Winui3AppOuter *o = (Winui3AppOuter *)self;
  if (IsEqualIID(riid, &kIidIUnknown) || IsEqualIID(riid, &kIidIInspectable) || IsEqualIID(riid, &kIidIAppOverrides)) {
    *ppv = o;
    InterlockedIncrement(&o->ref);
    return S_OK;
  }
  if (IsEqualIID(riid, &kIidIXamlMetadataProv) && o->meta_provider) {
    *ppv = o->meta_provider;
    ((IUnknown *)o->meta_provider)->lpVtbl->AddRef((IUnknown *)o->meta_provider);
    return S_OK;
  }
  if (o->inner) {
    return o->inner->lpVtbl->QueryInterface(o->inner, riid, ppv);
  }
  *ppv = NULL;
  return E_NOINTERFACE;
}

static ULONG STDMETHODCALLTYPE outer_addref(void *self) {
  return (ULONG)InterlockedIncrement(&((Winui3AppOuter *)self)->ref);
}

static ULONG STDMETHODCALLTYPE outer_release(void *self) {
  Winui3AppOuter *o = (Winui3AppOuter *)self;
  ULONG r = (ULONG)InterlockedDecrement(&o->ref);
  if (r == 0) {
    if (o->meta_provider) ((IUnknown *)o->meta_provider)->lpVtbl->Release((IUnknown *)o->meta_provider);
    if (o->inner) o->inner->lpVtbl->Release(o->inner);
    free(o);
  }
  return r;
}

static HRESULT STDMETHODCALLTYPE outer_get_iids(void *s, ULONG *c, IID **iids) {
  (void)s; *c = 0; *iids = NULL; return S_OK;
}
static HRESULT STDMETHODCALLTYPE outer_get_rcn(void *s, HSTRING *n) {
  (void)s; *n = mk_hstr(L"Microsoft.UI.Xaml.Application"); return S_OK;
}
static HRESULT STDMETHODCALLTYPE outer_get_tl(void *s, TrustLevel *tl) {
  (void)s; *tl = BaseTrust; return S_OK;
}

static void merge_xaml_controls_resources(void *app_iface) {
  if (!app_iface) return;
  typedef HRESULT (STDMETHODCALLTYPE *pfn_get_ptr)(void *, void **);
  void *res = NULL;
  if (SUCCEEDED(((pfn_get_ptr)(*(void ***)app_iface)[6])(app_iface, &res)) && res) {
    void *merged = NULL;
    if (SUCCEEDED(((pfn_get_ptr)(*(void ***)res)[8])(res, &merged)) && merged) {
      IInspectable *xcr = NULL;
      HSTRING hXcr = mk_hstr(L"Microsoft.UI.Xaml.Controls.XamlControlsResources");
      if (SUCCEEDED(RoActivateInstance(hXcr, &xcr)) && xcr) {
        void *xcr_rd = NULL;
        if (SUCCEEDED(xcr->lpVtbl->QueryInterface(xcr, &kIidIResourceDict, &xcr_rd)) && xcr_rd) {
          typedef HRESULT (STDMETHODCALLTYPE *pfn_append)(void *, void *);
          ((pfn_append)(*(void ***)merged)[13])(merged, xcr_rd);
          ((IUnknown *)xcr_rd)->lpVtbl->Release((IUnknown *)xcr_rd);
        }
        xcr->lpVtbl->Release(xcr);
      }
      WindowsDeleteString(hXcr);
      ((IUnknown *)merged)->lpVtbl->Release((IUnknown *)merged);
    }
    ((IUnknown *)res)->lpVtbl->Release((IUnknown *)res);
  }
}

static HRESULT STDMETHODCALLTYPE outer_on_launched(void *self, void *args) {
  (void)args;
  Winui3AppOuter *o = (Winui3AppOuter *)self;
  merge_xaml_controls_resources(o->app_iface);
  if (g_winui3_on_launched) {
    g_winui3_on_launched((uint64_t)(uintptr_t)o->app_iface);
  }
  return S_OK;
}

static const Winui3AppOverridesVtbl kWinui3OuterVtbl = {
  outer_qi, outer_addref, outer_release,
  outer_get_iids, outer_get_rcn, outer_get_tl,
  outer_on_launched
};

typedef struct {
  HRESULT (STDMETHODCALLTYPE *QueryInterface)(void *, REFIID, void **);
  ULONG   (STDMETHODCALLTYPE *AddRef)(void *);
  ULONG   (STDMETHODCALLTYPE *Release)(void *);
  HRESULT (STDMETHODCALLTYPE *Invoke)(void *, void *);
} Winui3InitCbVtbl;

typedef struct {
  const Winui3InitCbVtbl *lpVtbl;
  volatile LONG ref;
} Winui3InitCb;

static HRESULT STDMETHODCALLTYPE cb_qi(void *s, REFIID riid, void **ppv) {
  if (IsEqualIID(riid, &kIidIUnknown) || IsEqualIID(riid, &kIidAppInitCb)) {
    *ppv = s; InterlockedIncrement(&((Winui3InitCb *)s)->ref); return S_OK;
  }
  *ppv = NULL; return E_NOINTERFACE;
}
static ULONG STDMETHODCALLTYPE cb_addref(void *s) {
  return (ULONG)InterlockedIncrement(&((Winui3InitCb *)s)->ref);
}
static ULONG STDMETHODCALLTYPE cb_release(void *s) {
  ULONG r = (ULONG)InterlockedDecrement(&((Winui3InitCb *)s)->ref);
  if (r == 0) free(s);
  return r;
}

static HRESULT STDMETHODCALLTYPE cb_invoke(void *s, void *params) {
  (void)s; (void)params;
  void *app_fac = NULL;
  HSTRING hApp = mk_hstr(L"Microsoft.UI.Xaml.Application");
  HRESULT hr = RoGetActivationFactory(hApp, &kIidIApplicationFactory, &app_fac);
  WindowsDeleteString(hApp);
  if (FAILED(hr) || !app_fac) return hr;

  Winui3AppOuter *outer = (Winui3AppOuter *)calloc(1, sizeof(Winui3AppOuter));
  if (!outer) {
    ((IUnknown *)app_fac)->lpVtbl->Release((IUnknown *)app_fac);
    return E_OUTOFMEMORY;
  }
  outer->lpVtbl = &kWinui3OuterVtbl;
  outer->ref = 1;

  HSTRING hMeta = mk_hstr(L"Microsoft.UI.Xaml.XamlTypeInfo.XamlControlsXamlMetaDataProvider");
  void *meta_statics = NULL;
  if (SUCCEEDED(RoGetActivationFactory(hMeta, &kIidXamlMetaStatics, &meta_statics)) && meta_statics) {
    typedef HRESULT (STDMETHODCALLTYPE *pfn_init)(void *);
    ((pfn_init)(*(void ***)meta_statics)[6])(meta_statics);
    ((IUnknown *)meta_statics)->lpVtbl->Release((IUnknown *)meta_statics);
  }
  IInspectable *meta_insp = NULL;
  if (SUCCEEDED(RoActivateInstance(hMeta, &meta_insp)) && meta_insp) {
    meta_insp->lpVtbl->QueryInterface(meta_insp, &kIidIXamlMetadataProv, &outer->meta_provider);
    meta_insp->lpVtbl->Release(meta_insp);
  }
  WindowsDeleteString(hMeta);

  typedef HRESULT (STDMETHODCALLTYPE *pfn_create_inst)(void *, IInspectable *, IInspectable **, void **);
  hr = ((pfn_create_inst)(*(void ***)app_fac)[6])(app_fac, (IInspectable *)outer, &outer->inner, &outer->app_iface);
  ((IUnknown *)app_fac)->lpVtbl->Release((IUnknown *)app_fac);
  return hr;
}

static const Winui3InitCbVtbl kWinui3InitCbVtbl = { cb_qi, cb_addref, cb_release, cb_invoke };

static Winui3AppOuter *g_island_app_outer = NULL;

int32_t win32_winui3_ensure_island_app(void) {
  if (g_island_app_outer) return (int32_t)S_OK;
  void *app_fac = NULL;
  HSTRING hApp = mk_hstr(L"Microsoft.UI.Xaml.Application");
  HRESULT hr = RoGetActivationFactory(hApp, &kIidIApplicationFactory, &app_fac);
  WindowsDeleteString(hApp);
  if (FAILED(hr) || !app_fac) return (int32_t)hr;

  Winui3AppOuter *outer = (Winui3AppOuter *)calloc(1, sizeof(Winui3AppOuter));
  if (!outer) {
    ((IUnknown *)app_fac)->lpVtbl->Release((IUnknown *)app_fac);
    return (int32_t)E_OUTOFMEMORY;
  }
  outer->lpVtbl = &kWinui3OuterVtbl;
  outer->ref = 1;

  HSTRING hMeta = mk_hstr(L"Microsoft.UI.Xaml.XamlTypeInfo.XamlControlsXamlMetaDataProvider");
  void *meta_statics = NULL;
  if (SUCCEEDED(RoGetActivationFactory(hMeta, &kIidXamlMetaStatics, &meta_statics)) && meta_statics) {
    typedef HRESULT (STDMETHODCALLTYPE *pfn_init)(void *);
    ((pfn_init)(*(void ***)meta_statics)[6])(meta_statics);
    ((IUnknown *)meta_statics)->lpVtbl->Release((IUnknown *)meta_statics);
  }
  IInspectable *meta_insp = NULL;
  if (SUCCEEDED(RoActivateInstance(hMeta, &meta_insp)) && meta_insp) {
    meta_insp->lpVtbl->QueryInterface(meta_insp, &kIidIXamlMetadataProv, &outer->meta_provider);
    meta_insp->lpVtbl->Release(meta_insp);
  }
  WindowsDeleteString(hMeta);

  typedef HRESULT (STDMETHODCALLTYPE *pfn_create_inst)(void *, IInspectable *, IInspectable **, void **);
  hr = ((pfn_create_inst)(*(void ***)app_fac)[6])(app_fac, (IInspectable *)outer, &outer->inner, &outer->app_iface);
  ((IUnknown *)app_fac)->lpVtbl->Release((IUnknown *)app_fac);
  if (SUCCEEDED(hr)) {
    g_island_app_outer = outer;
  } else {
    free(outer);
  }
  return (int32_t)hr;
}

void win32_winui3_merge_island_resources(void) {
  if (g_island_app_outer && g_island_app_outer->app_iface) {
    merge_xaml_controls_resources(g_island_app_outer->app_iface);
  }
}

int32_t win32_winui3_run_app(winui3_on_launched_cb on_launched) {
  g_winui3_on_launched = on_launched;
  void *app_statics = NULL;
  HSTRING hApp = mk_hstr(L"Microsoft.UI.Xaml.Application");
  HRESULT hr = RoGetActivationFactory(hApp, &kIidIApplicationStatics, &app_statics);
  WindowsDeleteString(hApp);
  if (FAILED(hr) || !app_statics) {
    g_winui3_on_launched = NULL;
    return (int32_t)hr;
  }

  Winui3InitCb *cb = (Winui3InitCb *)calloc(1, sizeof(Winui3InitCb));
  if (!cb) {
    ((IUnknown *)app_statics)->lpVtbl->Release((IUnknown *)app_statics);
    g_winui3_on_launched = NULL;
    return (int32_t)E_OUTOFMEMORY;
  }
  cb->lpVtbl = &kWinui3InitCbVtbl;
  cb->ref = 1;

  typedef HRESULT (STDMETHODCALLTYPE *pfn_start)(void *, void *);
  hr = ((pfn_start)(*(void ***)app_statics)[7])(app_statics, cb);
  cb_release(cb);
  ((IUnknown *)app_statics)->lpVtbl->Release((IUnknown *)app_statics);
  g_winui3_on_launched = NULL;
  return (int32_t)hr;
}

uint64_t win32_winui3_window_hwnd(uint64_t win_com_raw) {
  IUnknown *unk = (IUnknown *)(uintptr_t)win_com_raw;
  if (!unk) return 0;
  void *wn = NULL;
  if (FAILED(unk->lpVtbl->QueryInterface(unk, &kIidWindowNative, &wn)) || !wn) return 0;
  HWND hwnd = NULL;
  typedef HRESULT (STDMETHODCALLTYPE *pfn_get_hwnd)(void *, HWND *);
  ((pfn_get_hwnd)(*(void ***)wn)[3])(wn, &hwnd);
  ((IUnknown *)wn)->lpVtbl->Release((IUnknown *)wn);
  return (uint64_t)(uintptr_t)hwnd;
}

int32_t win32_winui3_ivector_append(uint64_t vec_raw, uint64_t item_raw) {
  void *vec = (void *)(uintptr_t)vec_raw;
  void *item = (void *)(uintptr_t)item_raw;
  if (!vec || !item) return (int32_t)E_POINTER;
  typedef HRESULT (STDMETHODCALLTYPE *pfn_append)(void *, void *);
  return (int32_t)((pfn_append)(*(void ***)vec)[13])(vec, item);
}

int32_t win32_winui3_ivector_insert_at(uint64_t vec_raw, uint32_t index, uint64_t item_raw) {
  void *vec = (void *)(uintptr_t)vec_raw;
  void *item = (void *)(uintptr_t)item_raw;
  if (!vec || !item) return (int32_t)E_POINTER;
  typedef HRESULT (STDMETHODCALLTYPE *pfn_ins)(void *, uint32_t, void *);
  return (int32_t)((pfn_ins)(*(void ***)vec)[11])(vec, index, item);
}

int32_t win32_winui3_ivector_remove_at(uint64_t vec_raw, uint32_t index) {
  void *vec = (void *)(uintptr_t)vec_raw;
  if (!vec) return (int32_t)E_POINTER;
  typedef HRESULT (STDMETHODCALLTYPE *pfn_rem)(void *, uint32_t);
  return (int32_t)((pfn_rem)(*(void ***)vec)[12])(vec, index);
}

int32_t win32_winui3_ivector_index_of(uint64_t vec_raw, uint64_t item_raw, uint32_t *out_idx, uint8_t *out_found) {
  void *vec = (void *)(uintptr_t)vec_raw;
  void *item = (void *)(uintptr_t)item_raw;
  if (!vec || !item) return (int32_t)E_POINTER;
  typedef HRESULT (STDMETHODCALLTYPE *pfn_idx)(void *, void *, uint32_t *, uint8_t *);
  return (int32_t)((pfn_idx)(*(void ***)vec)[9])(vec, item, out_idx, out_found);
}

int32_t win32_winui3_ivector_clear(uint64_t vec_raw) {
  void *vec = (void *)(uintptr_t)vec_raw;
  if (!vec) return (int32_t)E_POINTER;
  typedef HRESULT (STDMETHODCALLTYPE *pfn_clr)(void *);
  return (int32_t)((pfn_clr)(*(void ***)vec)[15])(vec);
}
#else
int32_t win32_winui3_run_app(void *on_launched) {
  (void)on_launched;
  return (int32_t)0x80004001; /* E_NOTIMPL */
}

int32_t win32_winui3_ensure_island_app(void) {
  return (int32_t)0x80004001;
}

void win32_winui3_merge_island_resources(void) {}

uint64_t win32_winui3_window_hwnd(uint64_t win_com_raw) {
  (void)win_com_raw;
  return 0;
}

int32_t win32_winui3_ivector_append(uint64_t vec_raw, uint64_t item_raw) {
  (void)vec_raw;
  (void)item_raw;
  return (int32_t)0x80004001;
}

int32_t win32_winui3_ivector_insert_at(uint64_t vec_raw, uint32_t index, uint64_t item_raw) {
  (void)vec_raw; (void)index; (void)item_raw; return (int32_t)0x80004001;
}

int32_t win32_winui3_ivector_remove_at(uint64_t vec_raw, uint32_t index) {
  (void)vec_raw; (void)index; return (int32_t)0x80004001;
}

int32_t win32_winui3_ivector_index_of(uint64_t vec_raw, uint64_t item_raw, uint32_t *out_idx, uint8_t *out_found) {
  (void)vec_raw; (void)item_raw; *out_idx = 0; *out_found = 0; return (int32_t)0x80004001;
}

int32_t win32_winui3_ivector_clear(uint64_t vec_raw) {
  (void)vec_raw; return (int32_t)0x80004001;
}
#endif
