#include "../kshim.h"

struct completion { unsigned int done; };

static inline void init_completion(struct completion *c) { c->done = 0; }
static inline void reinit_completion(struct completion *c) { c->done = 0; }
static inline void complete_all(struct completion *c) { c->done = 1; }
