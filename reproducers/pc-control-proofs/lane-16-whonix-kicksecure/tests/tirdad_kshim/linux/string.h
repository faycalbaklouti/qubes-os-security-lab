#ifndef _KSHIM_LINUX_STRING_H
#define _KSHIM_LINUX_STRING_H
#include <string.h>
static inline void memzero_explicit(void *s, size_t count) {
    volatile unsigned char *p = (volatile unsigned char *)s;
    while (count--) {
        *p++ = 0;
    }
    __asm__ __volatile__("" : : "r"(s) : "memory");
}
#endif
