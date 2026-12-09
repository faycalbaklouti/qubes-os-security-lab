#ifndef _KSHIM_LINUX_SIPHASH_H
#define _KSHIM_LINUX_SIPHASH_H
#include <stddef.h>
#include <linux/types.h>
#define SIPHASH_ALIGNMENT 8
typedef struct {
    u64 key[2];
} siphash_key_t;
u64 kshim_siphash(const void *data, size_t len, const siphash_key_t *key);
u64 kshim_siphash_4u32(u32 first, u32 second, u32 third, u32 forth, const siphash_key_t *key);
#define siphash kshim_siphash
#define siphash_4u32 kshim_siphash_4u32
#endif
