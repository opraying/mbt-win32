#ifndef WIN32_RUNTIME_H
#define WIN32_RUNTIME_H

#include "win32_target.generated.h"
#include <moonbit.h>
#include <stdint.h>

#ifdef _WIN32
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>
#endif

#ifdef __cplusplus
extern "C" {
#endif

/*
 * MoonBit lock ("GIL") — mirrors objc2 `Objc2Runtime/runtime.h` and jni `JniRuntime`.
 *
 * MoonBit's native RC is single-threaded, so at most one thread may execute
 * MoonBit code or touch the MoonBit heap at a time.
 *
 * - Release around blocking Win32/COM calls (`win32_gil_release` / `win32_gil_restore`).
 * - Acquire in foreign-thread Win32 callbacks (WNDPROC, EnumWindowsProc,
 *   threadpool/async completions) via `win32_gil_enter` / `win32_gil_exit`.
 *
 * Uses explicit token/restore functions rather than GNU `__attribute__((cleanup))`
 * so the same C compiles cleanly on both MSVC (Windows) and Clang (macOS host tests).
 */
MOONBIT_FFI_EXPORT int32_t win32_gil_release(void);
/*
 * Fast-path GIL release for short non-blocking leaf calls (AddRef, CloseHandle,
 * WindowsCreateString/DeleteString, D2D1 draw batches): skips unlock/relock
 * when no foreign thread is waiting on the GIL.
 */
MOONBIT_FFI_EXPORT int32_t win32_gil_leaf_release(void);
MOONBIT_FFI_EXPORT void win32_gil_restore(int32_t token);
MOONBIT_FFI_EXPORT int32_t win32_gil_enter(void);
MOONBIT_FFI_EXPORT void win32_gil_exit(int32_t acquired);

#define WIN32_GIL_LEAF_ENTER(tok) int32_t tok = win32_gil_leaf_release()
#define WIN32_GIL_LEAF_EXIT(tok) win32_gil_restore(tok)

/*
 * Real-time audio / MMCSS thread detection.
 * On Windows returns 1 when the calling thread runs at TIME_CRITICAL priority
 * or inside a REALTIME_PRIORITY_CLASS process; 0 otherwise and on non-Windows
 * hosts. Set WIN32_ABORT_ON_RT_GIL=1 to abort if an RT thread enters the GIL.
 */
MOONBIT_FFI_EXPORT int32_t win32_is_realtime_thread(void);

/*
 * Scoped GIL ownership (ARCHITECTURE.md §3 "GIL ownership").
 *
 * A "source" is anything that can run MoonBit on a foreign thread: a spawned
 * thread, a thread-pool work item / timer, a WinRT delegate, or an explicit
 * ThreadScope. While at least one source is live the thread that created the
 * first one (the "home" thread) adopts the GIL: it holds the lock whenever it
 * runs MoonBit, so foreign callbacks only run while it is parked in a
 * GIL-releasing call. When the last source is released the home thread gives
 * the lock back at its next GIL boundary (source_release on that thread,
 * win32_gil_exit, or win32_gil_restore) and runs MoonBit unlocked again.
 *
 * - win32_gil_source_acquire: register a source (adopts on the home thread;
 *   inside a foreign callback it only counts). Call before handing a MoonBit
 *   callback to a foreign thread.
 * - win32_gil_source_release: unregister (any thread). Call only once no
 *   further foreign callback can enter MoonBit for that source.
 * - win32_gil_callback_enter / _exit: like win32_gil_enter / _exit, for
 *   foreign-callback trampolines (marks the thread so sources created inside
 *   never make a pool/worker thread adopt the GIL).
 */
MOONBIT_FFI_EXPORT void win32_gil_source_acquire(void);
MOONBIT_FFI_EXPORT void win32_gil_source_release(void);
MOONBIT_FFI_EXPORT int32_t win32_gil_callback_enter(void);
MOONBIT_FFI_EXPORT void win32_gil_callback_exit(int32_t acquired);
MOONBIT_FFI_EXPORT int64_t win32_gil_sources(void);
MOONBIT_FFI_EXPORT int32_t win32_gil_adopted(void);
MOONBIT_FFI_EXPORT int32_t win32_test_gil_free_elsewhere(void);
MOONBIT_FFI_EXPORT int32_t win32_test_gil_foreign_callback(void);
MOONBIT_FFI_EXPORT int32_t win32_test_gil_restore_race(void);
MOONBIT_FFI_EXPORT int64_t win32_test_gil_stress(int32_t nthreads, int32_t iters);
MOONBIT_FFI_EXPORT int64_t win32_test_now_ns(void);
MOONBIT_FFI_EXPORT int64_t win32_process_rss_kb(void);

/*
 * Keep-alive barriers (Perceus RC): prevent the MoonBit compiler from dropping
 * a ComPtr before a native call consuming its raw pointer returns.
 */
MOONBIT_FFI_EXPORT void win32_keep_alive_com(void *obj);

/*
 * OwnedHandle: MoonBit external object wrapping a Win32 HANDLE.
 * Finalizer closes the handle (`CloseHandle` on Windows; counter-only on host)
 * unless already closed via `win32_handle_close` or transferred via `win32_handle_take`.
 */
MOONBIT_FFI_EXPORT void *win32_handle_wrap(uint64_t raw_handle);
MOONBIT_FFI_EXPORT uint64_t win32_handle_raw(void *obj);
MOONBIT_FFI_EXPORT int32_t win32_handle_is_valid(void *obj);
MOONBIT_FFI_EXPORT int32_t win32_handle_close(void *obj);
MOONBIT_FFI_EXPORT uint64_t win32_handle_take(void *obj);
MOONBIT_FFI_EXPORT int64_t win32_live_handles(void);

/*
 * ComPtr: MoonBit external object wrapping a COM `IUnknown *` (+1 reference).
 * Finalizer invokes vtable slot 2 (`IUnknown::Release`) unless already released.
 * `win32_com_clone` invokes vtable slot 1 (`IUnknown::AddRef`).
 * `win32_com_query_interface` invokes vtable slot 0 (`IUnknown::QueryInterface`).
 */
MOONBIT_FFI_EXPORT void *win32_com_wrap(uint64_t raw_ptr);
MOONBIT_FFI_EXPORT uint64_t win32_com_raw(void *obj);
MOONBIT_FFI_EXPORT int32_t win32_com_is_null(void *obj);
MOONBIT_FFI_EXPORT void *win32_com_clone(void *obj);
MOONBIT_FFI_EXPORT uint32_t win32_com_release(void *obj);
int32_t win32_com_query_interface(void *obj, const uint8_t *iid16, uint64_t *out_ptr);
MOONBIT_FFI_EXPORT int64_t win32_live_com_ptrs(void);
MOONBIT_FFI_EXPORT int32_t win32_co_initialize_ex(uint32_t dw_co_init);
MOONBIT_FFI_EXPORT void win32_co_uninitialize(void);
MOONBIT_FFI_EXPORT int32_t win32_co_create_instance(
    const uint8_t *clsid16, uint32_t clsctx, const uint8_t *iid16, uint64_t *out_ptr);

/*
 * Generic COM vtable invoke trampolines (x64 fastcall / Windows ABI).
 * Releases the GIL for the duration of the COM call.
 * Returns HRESULT (int32_t).
 */
MOONBIT_FFI_EXPORT int32_t win32_com_call_0(void *obj, int32_t slot);
MOONBIT_FFI_EXPORT int32_t win32_com_call_1(void *obj, int32_t slot, uint64_t a0);
MOONBIT_FFI_EXPORT int32_t win32_com_call_2(void *obj, int32_t slot, uint64_t a0, uint64_t a1);
MOONBIT_FFI_EXPORT int32_t win32_com_call_3(void *obj, int32_t slot, uint64_t a0, uint64_t a1, uint64_t a2);
MOONBIT_FFI_EXPORT int32_t win32_com_call_4(void *obj, int32_t slot, uint64_t a0, uint64_t a1, uint64_t a2, uint64_t a3);
MOONBIT_FFI_EXPORT int32_t win32_com_call_5(void *obj, int32_t slot, uint64_t a0, uint64_t a1, uint64_t a2, uint64_t a3, uint64_t a4);
MOONBIT_FFI_EXPORT int32_t win32_com_call_6(void *obj, int32_t slot, uint64_t a0, uint64_t a1, uint64_t a2, uint64_t a3, uint64_t a4, uint64_t a5);
/* Float-capable vtable calls: bit i of fp_mask marks a_i as float/double bits. */
MOONBIT_FFI_EXPORT int64_t win32_com_callf_i64(void *obj, int32_t slot, uint64_t a0, uint64_t a1, uint64_t a2, uint64_t a3, uint64_t a4, uint64_t a5, int32_t fp_mask);
MOONBIT_FFI_EXPORT float win32_com_callf_f32(void *obj, int32_t slot, uint64_t a0, uint64_t a1, uint64_t a2, uint64_t a3, uint64_t a4, uint64_t a5, int32_t fp_mask);
MOONBIT_FFI_EXPORT double win32_com_callf_f64(void *obj, int32_t slot, uint64_t a0, uint64_t a1, uint64_t a2, uint64_t a3, uint64_t a4, uint64_t a5, int32_t fp_mask);
MOONBIT_FFI_EXPORT int32_t win32_com_call_7(void *obj, int32_t slot, uint64_t a0, uint64_t a1, uint64_t a2, uint64_t a3, uint64_t a4, uint64_t a5, uint64_t a6);
MOONBIT_FFI_EXPORT int32_t win32_com_call_8(void *obj, int32_t slot, uint64_t a0, uint64_t a1, uint64_t a2, uint64_t a3, uint64_t a4, uint64_t a5, uint64_t a6, uint64_t a7);
MOONBIT_FFI_EXPORT int32_t win32_com_call_9(void *obj, int32_t slot, uint64_t a0, uint64_t a1, uint64_t a2, uint64_t a3, uint64_t a4, uint64_t a5, uint64_t a6, uint64_t a7, uint64_t a8);
MOONBIT_FFI_EXPORT int32_t win32_com_call_10(void *obj, int32_t slot, uint64_t a0, uint64_t a1, uint64_t a2, uint64_t a3, uint64_t a4, uint64_t a5, uint64_t a6, uint64_t a7, uint64_t a8, uint64_t a9);
MOONBIT_FFI_EXPORT int32_t win32_com_call_11(void *obj, int32_t slot, uint64_t a0, uint64_t a1, uint64_t a2, uint64_t a3, uint64_t a4, uint64_t a5, uint64_t a6, uint64_t a7, uint64_t a8, uint64_t a9, uint64_t a10);
MOONBIT_FFI_EXPORT int32_t win32_com_call_12(void *obj, int32_t slot, uint64_t a0, uint64_t a1, uint64_t a2, uint64_t a3, uint64_t a4, uint64_t a5, uint64_t a6, uint64_t a7, uint64_t a8, uint64_t a9, uint64_t a10, uint64_t a11);
MOONBIT_FFI_EXPORT int64_t win32_com_callf12_i64(void *obj, int32_t slot, uint64_t a0, uint64_t a1, uint64_t a2, uint64_t a3, uint64_t a4, uint64_t a5, uint64_t a6, uint64_t a7, uint64_t a8, uint64_t a9, uint64_t a10, uint64_t a11, int32_t fp_mask);
MOONBIT_FFI_EXPORT float win32_com_callf12_f32(void *obj, int32_t slot, uint64_t a0, uint64_t a1, uint64_t a2, uint64_t a3, uint64_t a4, uint64_t a5, uint64_t a6, uint64_t a7, uint64_t a8, uint64_t a9, uint64_t a10, uint64_t a11, int32_t fp_mask);
MOONBIT_FFI_EXPORT double win32_com_callf12_f64(void *obj, int32_t slot, uint64_t a0, uint64_t a1, uint64_t a2, uint64_t a3, uint64_t a4, uint64_t a5, uint64_t a6, uint64_t a7, uint64_t a8, uint64_t a9, uint64_t a10, uint64_t a11, int32_t fp_mask);

/*
 * WNDPROC callback trampoline.
 *
 * Acquires the MoonBit GIL (`win32_gil_enter`), invokes the bound MoonBit
 * dispatch callback (`win32_mbt_wndproc_dispatch`), releases the GIL
 * (`win32_gil_exit`), and on Windows falls back to `DefWindowProcW` when the
 * dispatch callback is unbound or returns `WIN32_WNDPROC_DEFAULT`.
 */
#define WIN32_WNDPROC_DEFAULT INT64_MIN

typedef int64_t (*win32_wndproc_dispatch_fn)(
    uint64_t hwnd, uint32_t msg, uint64_t wparam, uint64_t lparam);

MOONBIT_FFI_EXPORT void win32_wndproc_bind_dispatch(win32_wndproc_dispatch_fn fn);
MOONBIT_FFI_EXPORT uint64_t win32_wndproc_trampoline_addr(void);

#ifdef _WIN32
MOONBIT_FFI_EXPORT LRESULT CALLBACK win32_wndproc_trampoline(
    HWND hwnd, UINT msg, WPARAM wparam, LPARAM lparam);
#else
MOONBIT_FFI_EXPORT int64_t win32_wndproc_trampoline(
    uint64_t hwnd, uint32_t msg, uint64_t wparam, uint64_t lparam);
#endif

/*
 * SUBCLASSPROC callback trampoline (6 args: hwnd, msg, wparam, lparam, uid, refdata).
 * Falls back to `DefSubclassProc` (comctl32.dll) on Windows when unbound or
 * when the dispatch callback returns `WIN32_WNDPROC_DEFAULT`.
 */
typedef int64_t (*win32_subclassproc_dispatch_fn)(
    uint64_t hwnd, uint32_t msg, uint64_t wparam, uint64_t lparam,
    uint64_t u_id_subclass, uint64_t dw_ref_data);

MOONBIT_FFI_EXPORT void win32_subclassproc_bind_dispatch(win32_subclassproc_dispatch_fn fn);
MOONBIT_FFI_EXPORT uint64_t win32_subclassproc_trampoline_addr(void);
MOONBIT_FFI_EXPORT int32_t win32_is_arm64(void);

#ifdef _WIN32
MOONBIT_FFI_EXPORT LRESULT CALLBACK win32_subclassproc_trampoline(
    HWND hwnd, UINT msg, WPARAM wparam, LPARAM lparam,
    UINT_PTR uIdSubclass, DWORD_PTR dwRefData);
#else
MOONBIT_FFI_EXPORT int64_t win32_subclassproc_trampoline(
    uint64_t hwnd, uint32_t msg, uint64_t wparam, uint64_t lparam,
    uint64_t u_id_subclass, uint64_t dw_ref_data);
#endif

MOONBIT_FFI_EXPORT int64_t win32_test_invoke_subclassproc(
    uint64_t hwnd, uint32_t msg, uint64_t wparam, uint64_t lparam,
    uint64_t u_id_subclass, uint64_t dw_ref_data);

/*
 * Lightweight timer callback (`on_timeout`): SetTimer(NULL, 0, ms, ...) on Windows,
 * synthetic cancellable timer id on host. Re-enters the GIL around dispatch.
 */
typedef void (*win32_timer_dispatch_fn)(uint64_t timer_id);
MOONBIT_FFI_EXPORT void win32_timer_bind_dispatch(win32_timer_dispatch_fn fn);
MOONBIT_FFI_EXPORT uint64_t win32_timer_set(uint32_t elapse_ms);
MOONBIT_FFI_EXPORT int32_t win32_timer_kill(uint64_t timer_id);
MOONBIT_FFI_EXPORT void win32_test_invoke_timer(uint64_t timer_id);

/*
 * Locale & system theme helpers (NSH system.rs).
 */
MOONBIT_FFI_EXPORT int32_t win32_user_default_locale_name(
    uint16_t *buf, int32_t buf_units);
MOONBIT_FFI_EXPORT int32_t win32_system_is_dark_mode(void);
MOONBIT_FFI_EXPORT int32_t win32_is_reduce_motion_enabled(void);

/*
 * Lock-free coalescing MainLoopWaker + multi-runtime dispatcher isolation.
 */
typedef void (*win32_waker_invoke_fn)(void *box);
MOONBIT_FFI_EXPORT void *win32_waker_create(void *box, win32_waker_invoke_fn invoke);
MOONBIT_FFI_EXPORT void win32_waker_wake(void *obj);
MOONBIT_FFI_EXPORT int32_t win32_waker_is_active(void *obj);
MOONBIT_FFI_EXPORT void win32_waker_close(void *obj);
MOONBIT_FFI_EXPORT int32_t win32_waker_drain_pending(void);
MOONBIT_FFI_EXPORT uint64_t win32_runtime_instance_id(void);

/*
 * WNDENUMPROC trampoline (EnumWindows / EnumChildWindows / EnumThreadWindows).
 * LPARAM is a MoonBit registry slot id. Re-enters the GIL around dispatch.
 */
typedef int32_t (*win32_enum_proc_dispatch_fn)(uint64_t hwnd, uint64_t lparam);
MOONBIT_FFI_EXPORT void win32_enum_proc_bind_dispatch(win32_enum_proc_dispatch_fn fn);
MOONBIT_FFI_EXPORT uint64_t win32_enum_proc_trampoline_addr(void);
#ifdef _WIN32
MOONBIT_FFI_EXPORT BOOL CALLBACK win32_enum_proc_trampoline(HWND hwnd, LPARAM lparam);
#else
MOONBIT_FFI_EXPORT int32_t win32_enum_proc_trampoline(uint64_t hwnd, uint64_t lparam);
#endif
MOONBIT_FFI_EXPORT int32_t win32_test_enum_mock(
    uint64_t proc_addr, uint64_t lparam, uint64_t base, int32_t count);

/*
 * THREAD_START_ROUTINE trampoline. The worker acquires the GIL
 * (win32_gil_callback_enter) before dispatching to MoonBit and releases its
 * source + the GIL on return. win32_thread_spawn registers the worker as a GIL
 * source (the spawning thread adopts the GIL until the last source is gone);
 * win32_wait_handle releases it while blocked.
 */
typedef uint32_t (*win32_thread_dispatch_fn)(uint64_t slot);
MOONBIT_FFI_EXPORT void win32_thread_bind_dispatch(win32_thread_dispatch_fn fn);
MOONBIT_FFI_EXPORT uint64_t win32_thread_spawn(uint64_t slot);
MOONBIT_FFI_EXPORT uint32_t win32_wait_handle(uint64_t h, uint32_t timeout_ms);
MOONBIT_FFI_EXPORT int32_t win32_thread_exit_code(uint64_t h, uint32_t *out_code);
MOONBIT_FFI_EXPORT int32_t win32_gil_held(void);
/* Legacy: register a GIL source that is never released (permanent adoption,
 * the pre-Wave-10 behaviour). New code: win32_gil_source_acquire/_release. */
MOONBIT_FFI_EXPORT void win32_gil_adopt(void);

/*
 * Main/UI thread identity (W6).
 * Process startup thread is recorded once via `win32_init_main_thread`;
 * `win32_mark_main_thread` updates it to the thread entering the UI loop.
 */
MOONBIT_FFI_EXPORT void win32_init_main_thread(void);
MOONBIT_FFI_EXPORT void win32_mark_main_thread(void);
MOONBIT_FFI_EXPORT int32_t win32_is_main_thread(void);

/*
 * HString: MoonBit external object wrapping a WinRT `HSTRING`.
 * Finalizer calls `WindowsDeleteString` on Windows (dynamically resolved from
 * `api-ms-win-core-winrt-string-l1-1-0.dll`) or frees the UTF-16 mock buffer
 * on non-Windows hosts unless already deleted via `win32_hstring_delete`.
 */
MOONBIT_FFI_EXPORT int32_t win32_hstring_create_from_utf16(
    moonbit_bytes_t utf16_bytes, int32_t code_units, moonbit_bytes_t out8);
MOONBIT_FFI_EXPORT void *win32_hstring_from_string(moonbit_string_t s);
MOONBIT_FFI_EXPORT void *win32_hstring_from_string_slice(
    moonbit_string_t s, int32_t offset, int32_t len);
MOONBIT_FFI_EXPORT moonbit_string_t win32_wide_bytes_slice_to_string(
    moonbit_bytes_t b, int32_t offset, int32_t byte_len);
int32_t win32_hstring_create_utf16_raw(
    const uint16_t *buf, uint32_t len, uint64_t *out);
MOONBIT_FFI_EXPORT int32_t win32_hstring_last_hr(void);
MOONBIT_FFI_EXPORT moonbit_string_t win32_hstring_to_string(void *obj);
MOONBIT_FFI_EXPORT void *win32_hstring_from_raw(uint64_t raw_hstr);
MOONBIT_FFI_EXPORT void win32_hstring_delete(void *obj);
MOONBIT_FFI_EXPORT uint64_t win32_hstring_raw_ptr(void *obj);
MOONBIT_FFI_EXPORT int32_t win32_hstring_get_utf16_len(void *obj);
MOONBIT_FFI_EXPORT int32_t win32_hstring_copy_utf16(
    void *obj, moonbit_bytes_t dst, int32_t max_units);
MOONBIT_FFI_EXPORT int32_t win32_live_hstrings(void);

/* Host/unit-test helpers. */
MOONBIT_FFI_EXPORT uint64_t win32_test_create_dummy_handle(void);
MOONBIT_FFI_EXPORT uint64_t win32_test_mock_com_new(int32_t tag);
MOONBIT_FFI_EXPORT int32_t win32_test_mock_com_refcount(uint64_t raw_ptr);
MOONBIT_FFI_EXPORT int64_t win32_test_mock_com_live(void);
MOONBIT_FFI_EXPORT int64_t win32_test_invoke_wndproc(
    uint64_t hwnd, uint32_t msg, uint64_t wparam, uint64_t lparam);

#ifdef __cplusplus
}
#endif

#endif /* WIN32_RUNTIME_H */