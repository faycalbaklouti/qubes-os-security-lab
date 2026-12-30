#ifndef KMOCK_UACCESS_H
#define KMOCK_UACCESS_H
#include <linux/kernel.h>
extern int kmock_unlocked_copies;
/* The ioctls of dummy_psu.c change shared state: they must run with a lock. */
static inline unsigned long copy_from_user(void *to, const void *from, unsigned long n)
{
	if (kmock_locks_held <= 0)
		kmock_unlocked_copies++;
	if (!from)
		return n;
	memcpy(to, from, n);
	return 0;
}
#endif
