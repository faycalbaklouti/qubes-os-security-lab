#ifndef _KSHIM_LINUX_KERNEL_H
#define _KSHIM_LINUX_KERNEL_H
#include <stdarg.h>
#include <stddef.h>
#include <stdio.h>
#include <linux/types.h>
#ifndef READ_ONCE
#define READ_ONCE(x) (*(const volatile __typeof__(x) *)&(x))
#endif
#ifndef IS_ENABLED
#define CONFIG_IPV6 1
#define IS_ENABLED(option) (option)
#endif
#ifndef offsetofend
#define offsetofend(TYPE, MEMBER) (offsetof(TYPE, MEMBER) + sizeof((((TYPE *)0)->MEMBER)))
#endif
int kshim_vprintk(const char *fmt, va_list ap);
#define vprintk kshim_vprintk
#endif
