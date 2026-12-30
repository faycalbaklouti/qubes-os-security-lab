#ifndef KMOCK_MUTEX_H
#define KMOCK_MUTEX_H
#include <linux/kernel.h>
struct mutex { pthread_mutex_t m; };
#define DEFINE_MUTEX(name) struct mutex name = { PTHREAD_ERRORCHECK_MUTEX_INITIALIZER_NP }
/* An error checking mutex: locking it twice in one thread aborts. */
static inline void mutex_lock(struct mutex *m)
{
	if (pthread_mutex_lock(&m->m))
		abort();
	kmock_locks_held++;
}
static inline void mutex_unlock(struct mutex *m)
{
	kmock_locks_held--;
	if (pthread_mutex_unlock(&m->m))
		abort();
}
#endif
