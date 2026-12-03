#include <moonbit.h>
#include <stdint.h>
#include <string.h>

/* moonbit_bytes_t is uint8_t* pointing at the payload (header sits before). */
MOONBIT_FFI_EXPORT
uint64_t win32_bytes_ptr(moonbit_bytes_t b) {
  return (uint64_t)(uintptr_t)b;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t win32_ptr_read_bytes(uint64_t src, int32_t len) {
  if (src == 0 || len <= 0) {
    return moonbit_make_bytes(0, 0);
  }
  moonbit_bytes_t out = moonbit_make_bytes(len, 0);
  memcpy(out, (const void *)(uintptr_t)src, (size_t)len);
  return out;
}

MOONBIT_FFI_EXPORT
void win32_ptr_copy_from_bytes_slice(
    uint64_t dst, moonbit_bytes_t data, int32_t offset, int32_t len) {
  if (dst == 0 || data == NULL || offset < 0 || len <= 0) {
    return;
  }
  int32_t total = (int32_t)Moonbit_array_length(data);
  if (offset > total || len > total - offset) {
    return;
  }
  memcpy((void *)(uintptr_t)dst, data + offset, (size_t)len);
}

MOONBIT_FFI_EXPORT
void win32_ptr_copy_to_bytes_slice(
    uint64_t src, moonbit_bytes_t dst, int32_t offset, int32_t len) {
  if (src == 0 || dst == NULL || offset < 0 || len <= 0) {
    return;
  }
  int32_t total = (int32_t)Moonbit_array_length(dst);
  if (offset > total || len > total - offset) {
    return;
  }
  memcpy(dst + offset, (const void *)(uintptr_t)src, (size_t)len);
}
