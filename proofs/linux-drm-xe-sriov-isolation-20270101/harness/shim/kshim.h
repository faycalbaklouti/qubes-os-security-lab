/* Minimal userspace stand-ins for the kernel primitives used by the extracted xe code. */
#ifndef KSHIM_H
#define KSHIM_H

#include <assert.h>
#include <errno.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef uint8_t u8;
typedef uint16_t u16;
typedef uint32_t u32;
typedef uint64_t u64;
typedef int64_t s64;
typedef int32_t s32;

#define __packed		__attribute__((packed))
#define REG_GENMASK(h, l)	GENMASK(h, l)
#define ULL(x)			x##ULL
#define BIT(n)			(1U << (n))
#define BIT_ULL(n)		(1ULL << (n))
#define GENMASK(h, l)		(((~0U) << (l)) & (~0U >> (31 - (h))))
#define GENMASK_ULL(h, l)	(((~0ULL) << (l)) & (~0ULL >> (63 - (h))))
#define ilog2(x)		(63 - __builtin_clzll(x))
#define SZ_4K			0x00001000
#define SZ_8K			0x00002000
#define SZ_64K			0x00010000
#define SZ_16K			0x00004000
#define SZ_2M			0x00200000
#define SZ_32G			0x800000000ULL
#define UNUSED			__attribute__((unused))
#define IS_ALIGNED(x, a)	(((x) & ((__typeof__(x))(a) - 1)) == 0)
#define BUILD_BUG_ON(c)		_Static_assert(!(c), #c)
#define BUILD_BUG_ON_NOT_POWER_OF_2(n)	_Static_assert(((n) & ((n) - 1)) == 0, #n)
#define XE_WARN_ON(c)		do { if (c) fprintf(stderr, "WARN_ON(%s)\n", #c); } while (0)
#define FIELD_FIT(mask, val)	((((u64)(val) << __builtin_ctzll(mask)) & ~(u64)(mask)) == 0)
#define PAGE_SIZE		4096UL
#define PAGE_ALIGN(x)		(((x) + PAGE_SIZE - 1) & ~(PAGE_SIZE - 1))
#define XE_PAGE_SIZE		4096
#define ALIGN(x, a)		(((x) + (a) - 1) & ~((typeof(x))(a) - 1))
#define round_up(x, y)		((((x) - 1) | ((typeof(x))(y) - 1)) + 1)
#define min(a, b)		((a) < (b) ? (a) : (b))
#define likely(x)		__builtin_expect(!!(x), 1)
#define unlikely(x)		__builtin_expect(!!(x), 0)
#define container_of(ptr, type, member) ((type *)((char *)(ptr) - offsetof(type, member)))
#define ARRAY_SIZE(a)		(sizeof(a) / sizeof((a)[0]))
#define FIELD_GET(mask, val)	(((val) & (mask)) >> __builtin_ctzll(mask))
#define FIELD_PREP(mask, val)	(((u64)(val) << __builtin_ctzll(mask)) & (mask))

#define MAX_ERRNO	4095
static inline void *ERR_PTR(long err) { return (void *)err; }
static inline long PTR_ERR(const void *p) { return (long)p; }
static inline bool IS_ERR(const void *p) { return (unsigned long)p >= (unsigned long)-MAX_ERRNO; }

#define kzalloc_flex(ptr, member, n) \
	calloc(1, sizeof(ptr) + (n) * sizeof(((typeof(ptr) *)0)->member[0]))
#define kfree(p)		free(p)

#endif
