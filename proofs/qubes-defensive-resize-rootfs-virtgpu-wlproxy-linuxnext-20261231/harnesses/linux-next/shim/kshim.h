/*
 * Minimal userspace stand-ins for the kernel types and helpers that the
 * extracted functions use. Only what the harnesses need, no behaviour that
 * the real kernel would not have.
 */
#ifndef KSHIM_H
#define KSHIM_H

#include <errno.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>

typedef uint8_t u8;
typedef uint16_t u16;
typedef uint32_t u32;
typedef uint64_t u64;
typedef uint32_t uint32_t_k;
typedef unsigned int gfp_t;

#define __user
#define __init
#define unlikely(x) __builtin_expect(!!(x), 0)
#define likely(x) __builtin_expect(!!(x), 1)
#define fallthrough __attribute__((fallthrough))
#define pr_debug(...) do { } while (0)
#define pr_err(...) do { } while (0)
#define lockdep_assert_held(l) do { } while (0)

#define PAGE_SHIFT 12
#define PAGE_SIZE (1UL << PAGE_SHIFT)
#define GFP_KERNEL 1u
#define GFP_ATOMIC 2u
#define __GFP_NOFAIL 4u

#define container_of(ptr, type, member) \
	((type *)((char *)(ptr) - offsetof(type, member)))
#define max_t(t, a, b) ((t)(a) > (t)(b) ? (t)(a) : (t)(b))
#define __ALIGN_MASK(x, mask) (((x) + (mask)) & ~(mask))
#define ALIGN(x, a) __ALIGN_MASK((x), (__typeof__(x))(a) - 1)
#define ALIGN_DOWN(x, a) ALIGN((x) - ((a) - 1), (a))
#define check_add_overflow(a, b, d) __builtin_add_overflow(a, b, d)

#define WARN_ON(c) ({ int __w = !!(c); __w; })
#define WARN_ON_ONCE(c) WARN_ON(c)
#define ZERO_SIZE_PTR ((void *)16)
#define PAGE_MASK (~(PAGE_SIZE - 1))
#define PAGE_ALIGN(x) ALIGN(x, PAGE_SIZE)

#define BUG_ON(c) do { \
	if (c) { \
		fprintf(stderr, "BUG_ON(%s)\n", #c); \
		abort(); \
	} \
} while (0)

#define MAX_ERRNO 4095
#define ERR_PTR(e) ((void *)(long)(e))
#define PTR_ERR(p) ((long)(p))
#define IS_ERR(p) ((unsigned long)(p) >= (unsigned long)-MAX_ERRNO)
#define ERR_CAST(p) ((void *)(p))

/* Allocation helpers. The _obj forms take an expression to size from. */
#define kzalloc_obj(x) calloc(1, sizeof(x))
#define kmalloc_obj(x) malloc(sizeof(x))
static inline void kfree(const void *p) { free((void *)p); }
static inline void kvfree(const void *p) { free((void *)p); }

/* Scope based cleanup, as in linux/cleanup.h. */
static inline void kfree_cleanup(void *p) { free(*(void **)p); }
#define __free(f) __attribute__((cleanup(f##_cleanup)))
#define no_free_ptr(p) ({ __typeof__(p) __p = (p); (p) = NULL; __p; })

struct list_head {
	struct list_head *next, *prev;
};

static inline void INIT_LIST_HEAD(struct list_head *l)
{
	l->next = l->prev = l;
}

static inline void list_add(struct list_head *n, struct list_head *h)
{
	n->next = h->next;
	n->prev = h;
	h->next->prev = n;
	h->next = n;
}

static inline void list_add_tail(struct list_head *n, struct list_head *h)
{
	n->next = h;
	n->prev = h->prev;
	h->prev->next = n;
	h->prev = n;
}

static inline void list_del_init(struct list_head *e)
{
	e->prev->next = e->next;
	e->next->prev = e->prev;
	INIT_LIST_HEAD(e);
}

static inline int list_empty(const struct list_head *h)
{
	return h->next == h;
}

#define list_entry(p, t, m) container_of(p, t, m)
#define list_for_each_entry(pos, head, member) \
	for (pos = list_entry((head)->next, __typeof__(*pos), member); \
	     &pos->member != (head); \
	     pos = list_entry(pos->member.next, __typeof__(*pos), member))
#define list_for_each_entry_safe(pos, n, head, member) \
	for (pos = list_entry((head)->next, __typeof__(*pos), member), \
	     n = list_entry(pos->member.next, __typeof__(*pos), member); \
	     &pos->member != (head); \
	     pos = n, n = list_entry(n->member.next, __typeof__(*n), member))

/* Runs fn in a child process, so that a crash is a failed case and not the end. */
__attribute__((unused)) static int run_case(const char *name, int (*fn)(void))
{
	int status;
	pid_t pid;

	fflush(stdout);
	pid = fork();
	if (pid == 0)
		_exit(fn());
	waitpid(pid, &status, 0);
	if (WIFSIGNALED(status))
		printf("FAIL: %s: killed by signal %d\n", name, WTERMSIG(status));
	else if (WEXITSTATUS(status))
		printf("FAIL: %s\n", name);
	else
		printf("PASS: %s\n", name);
	return WIFSIGNALED(status) || WEXITSTATUS(status);
}

/* The check every harness ends with. */
__attribute__((unused)) static int harness_failures;
#define CHECK(cond, ...) do { \
	if (!(cond)) { \
		harness_failures++; \
		printf("FAIL %s:%d: ", __FILE__, __LINE__); \
		printf(__VA_ARGS__); \
		printf("\n"); \
	} \
} while (0)

#endif
