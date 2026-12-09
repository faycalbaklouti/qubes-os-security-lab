#ifndef _KSHIM_LINUX_RANDOM_H
#define _KSHIM_LINUX_RANDOM_H
#include <stddef.h>
void kshim_get_random_bytes(void *buf, size_t len);
int kshim_wait_for_random_bytes(void);
#define get_random_bytes kshim_get_random_bytes
#define wait_for_random_bytes kshim_wait_for_random_bytes
#endif
