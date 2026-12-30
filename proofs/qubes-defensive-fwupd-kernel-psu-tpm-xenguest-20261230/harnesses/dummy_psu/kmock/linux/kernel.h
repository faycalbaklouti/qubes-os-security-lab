/* Userspace stand-ins for the kernel interfaces that dummy_psu.c uses. */
#ifndef KMOCK_KERNEL_H
#define KMOCK_KERNEL_H
#define _GNU_SOURCE
#include <errno.h>
#include <pthread.h>
#include <stdarg.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>
#include <sys/types.h>

#define __user
#define __init
#define __exit
#define MAX_ERRNO 4095
#define IS_ERR(p) ((unsigned long)(p) >= (unsigned long)-MAX_ERRNO)
#define PTR_ERR(p) ((long)(p))
#define ERR_PTR(e) ((void *)(long)(e))
#define GFP_KERNEL 0
#define S_IRWXUGO 0777

static inline int kstrtoint(const char *s, unsigned int base, int *res)
{
	char *end;
	long v;

	errno = 0;
	v = strtol(s, &end, base);
	if (end == s || errno || (*end && strcmp(end, "\n")) || v != (int)v)
		return -EINVAL;
	*res = (int)v;
	return 0;
}

/* Number of mutexes held now: a kernel mutex has no owner to compare. */
extern int kmock_locks_held;

/* pr_debug() formats its arguments like the kernel does, so a string
 * without a terminating NUL is read past its end. */
static inline void kmock_log(const char *fmt, ...)
{
	char line[8192];
	va_list ap;

	va_start(ap, fmt);
	vsnprintf(line, sizeof(line), fmt, ap);
	va_end(ap);
	if (getenv("KMOCK_VERBOSE"))
		fputs(line, stderr);
}
#define pr_err kmock_log
#define pr_info kmock_log
#define pr_debug kmock_log

static inline bool strstarts(const char *str, const char *prefix)
{
	return strncmp(str, prefix, strlen(prefix)) == 0;
}

/* Like the kernel's strscpy(): reads at most count bytes, always terminates. */
static inline long kmock_strscpy(char *dest, const char *src, size_t count)
{
	size_t len = strnlen(src, count);
	size_t copy = len < count ? len : count - 1;

	memcpy(dest, src, copy);
	dest[copy] = '\0';
	return len < count ? (long)len : -E2BIG;
}
#define KMOCK_SEL(_1, _2, _3, N, ...) N
#define strscpy(...) KMOCK_SEL(__VA_ARGS__, kmock_strscpy3, kmock_strscpy2)(__VA_ARGS__)
#define kmock_strscpy2(d, s) kmock_strscpy(d, s, sizeof(d))
#define kmock_strscpy3(d, s, n) kmock_strscpy(d, s, n)
#endif
