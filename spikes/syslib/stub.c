#include <string.h>
#include <moonbit.h>

int32_t spike_version_len(void *p) {
  const char *s = (const char *)p;
  return s ? (int32_t)strlen(s) : 0;
}
