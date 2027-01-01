#include "../kshim.h"

/* a lock that aborts on a second lock, to catch waiting with the lock held */
typedef struct { int locked; } spinlock_t;

static inline void spin_lock_init(spinlock_t *l) { l->locked = 0; }
#define spin_lock_irqsave(l, flags) \
	do { assert(!(l)->locked); (l)->locked = 1; (flags) = 0; } while (0)
#define spin_unlock_irqrestore(l, flags) \
	do { assert((l)->locked); (l)->locked = 0; (void)(flags); } while (0)
