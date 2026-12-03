/*
 * Lazy user32.dll icon & popup context-menu helpers for Shellapi TrayIcon.
 * Resolved via GetModuleHandleW / LoadLibraryExW(..., LOAD_LIBRARY_SEARCH_SYSTEM32)
 * + GetProcAddress so Shellapi adds no static user32.lib link dependency.
 *
 * Written in strict C11 (/std:c11 on MSVC, -std=c11 on Clang).
 */
#include <moonbit.h>
#include <stdint.h>
#include <stddef.h>
#include <string.h>

extern int32_t win32_gil_release(void);
extern void win32_gil_restore(int32_t token);

#ifdef _WIN32
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>

typedef HICON(WINAPI *u32_load_icon_w_fn)(HINSTANCE, LPCWSTR);
typedef HANDLE(WINAPI *u32_load_image_w_fn)(HINSTANCE, LPCWSTR, UINT, int, int, UINT);
typedef BOOL(WINAPI *u32_destroy_icon_fn)(HICON);
typedef HMENU(WINAPI *u32_create_popup_menu_fn)(void);
typedef BOOL(WINAPI *u32_destroy_menu_fn)(HMENU);
typedef BOOL(WINAPI *u32_append_menu_w_fn)(HMENU, UINT, UINT_PTR, LPCWSTR);
typedef BOOL(WINAPI *u32_track_popup_menu_ex_fn)(HMENU, UINT, int, int, HWND, LPTPMPARAMS);
typedef BOOL(WINAPI *u32_get_cursor_pos_fn)(LPPOINT);
typedef BOOL(WINAPI *u32_set_foreground_window_fn)(HWND);
typedef BOOL(WINAPI *u32_post_message_w_fn)(HWND, UINT, WPARAM, LPARAM);

typedef struct {
  u32_load_icon_w_fn load_icon_w;
  u32_load_image_w_fn load_image_w;
  u32_destroy_icon_fn destroy_icon;
  u32_create_popup_menu_fn create_popup_menu;
  u32_destroy_menu_fn destroy_menu;
  u32_append_menu_w_fn append_menu_w;
  u32_track_popup_menu_ex_fn track_popup_menu_ex;
  u32_get_cursor_pos_fn get_cursor_pos;
  u32_set_foreground_window_fn set_foreground_window;
  u32_post_message_w_fn post_message_w;
} shell_user32_t;

static shell_user32_t g_u32;
static INIT_ONCE g_u32_once = INIT_ONCE_STATIC_INIT;

static void u32_sym(HMODULE mod, const char *name, void *dst, size_t sz) {
  FARPROC p = GetProcAddress(mod, name);
  if (p != NULL) {
    memcpy(dst, &p, sz);
  }
}

static BOOL CALLBACK u32_init_cb(PINIT_ONCE once, PVOID param, PVOID *ctx) {
  (void)once;
  (void)param;
  (void)ctx;
  HMODULE mod = GetModuleHandleW(L"user32.dll");
  if (mod == NULL) {
    mod = LoadLibraryExW(L"user32.dll", NULL, LOAD_LIBRARY_SEARCH_SYSTEM32);
  }
  if (mod != NULL) {
    u32_sym(mod, "LoadIconW", &g_u32.load_icon_w, sizeof(g_u32.load_icon_w));
    u32_sym(mod, "LoadImageW", &g_u32.load_image_w, sizeof(g_u32.load_image_w));
    u32_sym(mod, "DestroyIcon", &g_u32.destroy_icon, sizeof(g_u32.destroy_icon));
    u32_sym(mod, "CreatePopupMenu", &g_u32.create_popup_menu, sizeof(g_u32.create_popup_menu));
    u32_sym(mod, "DestroyMenu", &g_u32.destroy_menu, sizeof(g_u32.destroy_menu));
    u32_sym(mod, "AppendMenuW", &g_u32.append_menu_w, sizeof(g_u32.append_menu_w));
    u32_sym(mod, "TrackPopupMenuEx", &g_u32.track_popup_menu_ex, sizeof(g_u32.track_popup_menu_ex));
    u32_sym(mod, "GetCursorPos", &g_u32.get_cursor_pos, sizeof(g_u32.get_cursor_pos));
    u32_sym(mod, "SetForegroundWindow", &g_u32.set_foreground_window, sizeof(g_u32.set_foreground_window));
    u32_sym(mod, "PostMessageW", &g_u32.post_message_w, sizeof(g_u32.post_message_w));
  }
  return TRUE;
}

static void u32_ensure(void) {
  InitOnceExecuteOnce(&g_u32_once, u32_init_cb, NULL, NULL);
}

MOONBIT_FFI_EXPORT uint64_t win32_shell_load_system_icon(uint32_t res_id) {
  u32_ensure();
  if (g_u32.load_icon_w == NULL) {
    return 0;
  }
  HICON h = g_u32.load_icon_w(NULL, MAKEINTRESOURCEW((ULONG_PTR)res_id));
  return (uint64_t)(uintptr_t)h;
}

MOONBIT_FFI_EXPORT uint64_t win32_shell_load_resource_icon(
    uint64_t hinst, uint32_t res_id) {
  u32_ensure();
  if (g_u32.load_image_w == NULL) {
    return 0;
  }
  HANDLE h = g_u32.load_image_w(
      (HINSTANCE)(uintptr_t)hinst, MAKEINTRESOURCEW((ULONG_PTR)res_id),
      IMAGE_ICON, 0, 0, LR_DEFAULTSIZE | LR_SHARED);
  return (uint64_t)(uintptr_t)h;
}

MOONBIT_FFI_EXPORT uint64_t win32_shell_load_icon_file(
    moonbit_string_t path, int32_t cx, int32_t cy) {
  u32_ensure();
  if (g_u32.load_image_w == NULL || path == NULL) {
    return 0;
  }
  moonbit_incref(path);
  int32_t tok = win32_gil_release();
  HANDLE h = g_u32.load_image_w(
      NULL, (LPCWSTR)path, IMAGE_ICON, (int)cx, (int)cy,
      LR_LOADFROMFILE | LR_DEFAULTSIZE);
  DWORD err = h == NULL ? GetLastError() : 0u;
  win32_gil_restore(tok);
  moonbit_decref(path);
  if (h == NULL) {
    SetLastError(err);
  }
  return (uint64_t)(uintptr_t)h;
}

MOONBIT_FFI_EXPORT int32_t win32_shell_destroy_icon(uint64_t hicon) {
  u32_ensure();
  if (g_u32.destroy_icon == NULL || hicon == 0) {
    return 0;
  }
  return g_u32.destroy_icon((HICON)(uintptr_t)hicon) ? 1 : 0;
}

MOONBIT_FFI_EXPORT uint64_t win32_shell_create_popup_menu(void) {
  u32_ensure();
  if (g_u32.create_popup_menu == NULL) {
    return 0;
  }
  return (uint64_t)(uintptr_t)g_u32.create_popup_menu();
}

MOONBIT_FFI_EXPORT int32_t win32_shell_destroy_menu(uint64_t hmenu) {
  u32_ensure();
  if (g_u32.destroy_menu == NULL || hmenu == 0) {
    return 0;
  }
  return g_u32.destroy_menu((HMENU)(uintptr_t)hmenu) ? 1 : 0;
}

MOONBIT_FFI_EXPORT int32_t win32_shell_append_menu_w(
    uint64_t hmenu, uint32_t flags, uint64_t id_or_sub,
    moonbit_string_t label) {
  u32_ensure();
  if (g_u32.append_menu_w == NULL || hmenu == 0) {
    return 0;
  }
  LPCWSTR wlabel = ((flags & 0x0800u) != 0u || label == NULL)
                       ? NULL
                       : (LPCWSTR)label;
  if (label != NULL) {
    moonbit_incref(label);
  }
  int32_t tok = win32_gil_release();
  BOOL ok = g_u32.append_menu_w(
      (HMENU)(uintptr_t)hmenu, (UINT)flags, (UINT_PTR)id_or_sub, wlabel);
  DWORD err = ok ? 0u : GetLastError();
  win32_gil_restore(tok);
  if (label != NULL) {
    moonbit_decref(label);
  }
  if (!ok) {
    SetLastError(err);
  }
  return ok ? 1 : 0;
}

MOONBIT_FFI_EXPORT uint32_t win32_shell_track_tray_popup(
    uint64_t hwnd, uint64_t hmenu, int32_t use_cursor, int32_t x, int32_t y,
    uint32_t flags) {
  u32_ensure();
  if (g_u32.track_popup_menu_ex == NULL || hwnd == 0 || hmenu == 0) {
    return 0u;
  }
  if (use_cursor != 0 && g_u32.get_cursor_pos != NULL) {
    POINT pt;
    pt.x = 0;
    pt.y = 0;
    if (g_u32.get_cursor_pos(&pt)) {
      x = (int32_t)pt.x;
      y = (int32_t)pt.y;
    }
  }
  if (g_u32.set_foreground_window != NULL) {
    g_u32.set_foreground_window((HWND)(uintptr_t)hwnd);
  }
  UINT eff_flags = (UINT)(flags | 0x0100u | 0x0080u); /* TPM_RETURNCMD | TPM_NONOTIFY */
  int32_t tok = win32_gil_release();
  BOOL cmd = g_u32.track_popup_menu_ex(
      (HMENU)(uintptr_t)hmenu, eff_flags, (int)x, (int)y,
      (HWND)(uintptr_t)hwnd, NULL);
  win32_gil_restore(tok);
  if (g_u32.post_message_w != NULL) {
    g_u32.post_message_w((HWND)(uintptr_t)hwnd, 0u /* WM_NULL */, 0u, 0);
  }
  return cmd > 0 ? (uint32_t)cmd : 0u;
}

#else

MOONBIT_FFI_EXPORT uint64_t win32_shell_load_system_icon(uint32_t res_id) {
  (void)res_id;
  return 0;
}

MOONBIT_FFI_EXPORT uint64_t win32_shell_load_resource_icon(
    uint64_t hinst, uint32_t res_id) {
  (void)hinst;
  (void)res_id;
  return 0;
}

MOONBIT_FFI_EXPORT uint64_t win32_shell_load_icon_file(
    moonbit_string_t path, int32_t cx, int32_t cy) {
  (void)path;
  (void)cx;
  (void)cy;
  return 0;
}

MOONBIT_FFI_EXPORT int32_t win32_shell_destroy_icon(uint64_t hicon) {
  (void)hicon;
  return 0;
}

MOONBIT_FFI_EXPORT uint64_t win32_shell_create_popup_menu(void) {
  return 0;
}

MOONBIT_FFI_EXPORT int32_t win32_shell_destroy_menu(uint64_t hmenu) {
  (void)hmenu;
  return 0;
}

MOONBIT_FFI_EXPORT int32_t win32_shell_append_menu_w(
    uint64_t hmenu, uint32_t flags, uint64_t id_or_sub,
    moonbit_string_t label) {
  (void)hmenu;
  (void)flags;
  (void)id_or_sub;
  (void)label;
  return 0;
}

MOONBIT_FFI_EXPORT uint32_t win32_shell_track_tray_popup(
    uint64_t hwnd, uint64_t hmenu, int32_t use_cursor, int32_t x, int32_t y,
    uint32_t flags) {
  (void)hwnd;
  (void)hmenu;
  (void)use_cursor;
  (void)x;
  (void)y;
  (void)flags;
  return 0u;
}

#endif
