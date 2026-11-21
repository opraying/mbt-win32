#include <moonbit.h>
#include <stdint.h>

/* moonbit_bytes_t is uint8_t* pointing at the payload (header sits before). */
MOONBIT_FFI_EXPORT
uint64_t win32_bytes_ptr(moonbit_bytes_t b) {
  return (uint64_t)(uintptr_t)b;
}
