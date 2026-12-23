#pragma once
#include <stdint.h>
#include <string.h>
#define BITS_PER_LONG (sizeof(unsigned long) * 8)
#define BITS_TO_LONGS(nr) (((nr) + BITS_PER_LONG - 1) / BITS_PER_LONG)
static inline void bitmap_zero(unsigned long *dst, long nbits) {
    memset(dst, 0, BITS_TO_LONGS(nbits) * sizeof(unsigned long));
}
static inline void bitmap_set(unsigned long *map, long start, long nr) {
    for (long i = start; i < start + nr; i++) {
        map[i / BITS_PER_LONG] |= (1UL << (i % BITS_PER_LONG));
    }
}
static inline unsigned long find_next_zero_bit(const unsigned long *addr, unsigned long size, unsigned long offset) {
    for (unsigned long i = offset; i < size; i++) {
        if (!(addr[i / BITS_PER_LONG] & (1UL << (i % BITS_PER_LONG))))
            return i;
    }
    return size;
}
