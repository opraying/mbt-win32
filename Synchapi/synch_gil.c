// Host (non-Windows) fallback for Typed Synchapi `sleep_ms`.
//
// On Windows every blocking Synchapi wait (`sleep_ms`, `wait_one`, `wait_any`,
// `wait_all`, `wait`, `Event::wait`) goes through the generated `[nogil]`
// trampolines in nogil.generated.c, which release the MoonBit GIL around the
// kernel call. The hand-written Windows stubs that used to live here
// (win32_synch_wait_one / win32_synch_wait_many / Sleep) were equivalent and
// have been removed.

#include <moonbit.h>
#include <stdint.h>

#ifndef _WIN32
#include <time.h>

// Defined in Win32Runtime/runtime.c.
int32_t win32_gil_release(void);
void win32_gil_restore(int32_t token);

MOONBIT_FFI_EXPORT
void win32_synch_sleep(uint32_t ms) {
  int32_t tok = win32_gil_release();
  struct timespec ts;
  ts.tv_sec = (time_t)(ms / 1000u);
  ts.tv_nsec = (long)(ms % 1000u) * 1000000L;
  nanosleep(&ts, NULL);
  win32_gil_restore(tok);
}
#else
typedef int win32_synch_gil_windows_empty_unit;
#endif
