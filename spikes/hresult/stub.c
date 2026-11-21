#include <moonbit.h>
#include <stdint.h>

/* Windows HRESULT conventions: S_OK=0, S_FALSE=1, failure has high bit set */
#define S_OK       0
#define S_FALSE    1
#define E_FAIL     0x80004005u

int32_t spike_ok(void)    { return (int32_t)S_OK; }
int32_t spike_false(void) { return (int32_t)S_FALSE; }
int32_t spike_fail(void)  { return (int32_t)E_FAIL; }

/* GetLastError pattern: thread-local error read right after a failure */
static int32_t g_last_error = 0;
int32_t spike_call_failing(void) { g_last_error = 5; return 0; }
int32_t spike_last_error(void)   { return g_last_error; }
