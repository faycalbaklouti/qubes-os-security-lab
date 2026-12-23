#pragma once
#define _GNU_SOURCE 1
#include <assert.h>
#include <errno.h>
#include <inttypes.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/queue.h>
#include <sys/resource.h>
#include <unistd.h>
#include <glib.h>
#include <pthread.h>

#define HOST_LONG_BITS 64
typedef uint64_t hwaddr;
typedef uint64_t ram_addr_t;
#define RAM_ADDR_INVALID (~(ram_addr_t)0)
#define HWADDR_FMT_plx "%016" PRIx64
#define coroutine_mixed_fn

typedef pthread_mutex_t QemuMutex;
static inline void qemu_mutex_init(QemuMutex *m) { pthread_mutex_init(m, NULL); }
static inline void qemu_mutex_lock(QemuMutex *m) { pthread_mutex_lock(m); }
static inline void qemu_mutex_unlock(QemuMutex *m) { pthread_mutex_unlock(m); }

#define QTAILQ_HEAD(name, type) TAILQ_HEAD(name, type)
#define QTAILQ_ENTRY(type) TAILQ_ENTRY(type)
#define QTAILQ_INIT(head) TAILQ_INIT(head)
#define QTAILQ_INSERT_HEAD(head, elm, field) TAILQ_INSERT_HEAD(head, elm, field)
#define QTAILQ_REMOVE(head, elm, field) TAILQ_REMOVE(head, elm, field)
#define QTAILQ_FOREACH(var, head, field) TAILQ_FOREACH(var, head, field)

typedef struct Coroutine Coroutine;
typedef struct AioContext AioContext;
typedef struct MemoryRegion MemoryRegion;
typedef void (*QEMUBHFunc)(void *opaque);
static inline bool qemu_in_coroutine(void) { return false; }
static inline Coroutine *qemu_coroutine_self(void) { return NULL; }
static inline void qemu_coroutine_yield(void) {}
static inline void aio_co_wake(Coroutine *co) { (void)co; }
static inline AioContext *qemu_get_current_aio_context(void) { return NULL; }
static inline void aio_bh_schedule_oneshot(AioContext *ctx, QEMUBHFunc cb, void *opaque) {
    (void)ctx; cb(opaque);
}
