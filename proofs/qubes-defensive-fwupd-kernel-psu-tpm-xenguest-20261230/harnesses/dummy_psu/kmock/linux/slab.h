#ifndef KMOCK_SLAB_H
#define KMOCK_SLAB_H
#include <linux/kernel.h>
/* Allocations fail once kmock_allocs_left reaches 0; -1 never fails. */
extern int kmock_allocs_left;
static inline int kmock_alloc_allowed(void)
{
	if (kmock_allocs_left < 0)
		return 1;
	return kmock_allocs_left-- > 0;
}
static inline void *kzalloc(size_t size, int flags)
{
	(void)flags;
	return kmock_alloc_allowed() ? calloc(1, size) : NULL;
}
static inline char *kstrndup(const char *s, size_t max, int flags)
{
	(void)flags;
	return kmock_alloc_allowed() ? strndup(s, max) : NULL;
}
static inline void kfree(const void *p) { free((void *)p); }
#endif
