#ifndef KMOCK_MODULE_H
#define KMOCK_MODULE_H
#include <linux/kernel.h>
#define module_init(fn) static int (*kmock_init_fn)(void) __attribute__((unused)) = fn
#define module_exit(fn) static void (*kmock_exit_fn)(void) __attribute__((unused)) = fn
#define MODULE_AUTHOR(x)
#define MODULE_DESCRIPTION(x)
#define MODULE_LICENSE(x)
#endif
