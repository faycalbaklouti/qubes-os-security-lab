/*
 * Qubes OS 4.3.2 Multi-Step Kernel Slab-Reclaim, refcount_t, & Data-Only -> PC
 * Chain Verification Suite
 * Lane 20 (lane-20-chain-blkback-slub-reclaim-dom0)
 *
 * Strictly non-weaponized defensive architectural & patch-verification harness:
 *   - Zero shellcode, zero ROP chains, zero exploit payloads, zero live VM calls.
 *   - Uses common/pc_guard.h (pc_canary_observer, pc_guard_run_forked) and
 *     asserts msg_valid == 1 && pc_unknown == 0 on every forked report.
 *   - Models exact DWARF layouts from Qubes OS 4.3.2 Linux 6.18 (.ko / .o):
 *       * Chain C2-A (#11315 guest -> dom0 struct xenbus_device 984B kmalloc-1k UAF):
 *           - Step 2a: W2 (atomic_dec at +960) vs Linux 6.18 saturating refcount_t
 *             (1 or 0 -> REFCOUNT_SATURATED 0xc0000000, no free, no .release() call,
 *             PC_CONTROLLED = 0) contrasted honestly against a synthetic unhardened
 *             raw atomic_dec_and_test model bypassing both CONFIG_RANDOM_KMALLOC_CACHES
 *             (16 buckets) and refcount_t (canary_hits = 1 pre-fix -> 0 post-fix
 *             when #11315 pins get_device()).
 *           - Step 2b: W1 (atomic_inc at +964) wrapping 0xffffffff81XXXXXX ->
 *             0x0000000081XXXXXX in 64-bit Xen PV dom0 (CPL 3, NO hardware CR4.SMEP!)
 *             across (i) kernel thread context (xenwatch/irq kthread mm == NULL,
 *             lower-half unmapped -> deterministic #PF, PC_CONTROLLED = 0) and
 *             (ii) uncompromised dom0 64-bit PIE user process context (external guest
 *             VM across Xen has no mmap syscall channel inside dom0 processes).
 *           - Step 2c: W1 (atomic_inc at +964) on a hypothetical uint32_t length /
 *             capacity field -> secondary bounds check pre-fix vs 0 post-free writes
 *             post-fix (#11315).
 *       * Chain C2-B (#11328a guest -> NetVM xen-netback xenvif_mcast_addr kmalloc-64):
 *           - Step 1: CONFIG_LIST_HARDENED=y traps on ud2 in list_del_rcu before the
 *             second kfree_rcu is reached (SIGILL in r-xp .text, PC_CONTROLLED = 0).
 *           - Step 2: Even with LIST_HARDENED hypothetically bypassed, Linux 6.18
 *             kfree_rcu never invokes rcu.func (+24) and CONFIG_SLAB_FREELIST_HARDENED=y
 *             set_freepointer() BUG_ON(object == fp) traps duplicate frees on ud2
 *             (SIGILL in r-xp .text, PC_CONTROLLED = 0); post-fix 11328a fe_mcast_lock
 *             closes Step 1 cleanly (exit = 0, PC_CONTROLLED = 0).
 *       * Chain C2-C (#11331 intra-VM /dev/xen/{gntalloc,gntdev,evtchn} 3-ioctl chain):
 *           - Class B local 0660 root:qubes boundary gate (0 cross-qube ioctl access)
 *             + 3-ioctl gntalloc_gref (64B) -> gntdev_grant_map (272B) / pages (64B) ->
 *             user_evtchn (40B) / irq_info (136B) sequence -> post-fix exit = 0,
 *             PC_CONTROLLED = 0.
 */

#if defined(__has_include)
#if __has_include("pc_guard.h")
#include "pc_guard.h"
#elif __has_include("../../common/pc_guard.h")
#include "../../common/pc_guard.h"
#else
#error "pc_guard.h not found; compile with -I<path/to/common>"
#endif
#else
#include "pc_guard.h"
#endif

#include <assert.h>
#include <errno.h>
#include <inttypes.h>
#include <limits.h>
#include <pthread.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static volatile uint64_t g_data_sink = 0;

/* ============================================================================
 * 1. Exact Linux 6.18 refcount_t Saturation Implementation
 *    Mirrors /srv/qubes-lab/tcb/linux-6.18/include/linux/refcount.h & lib/refcount.c
 *      REFCOUNT_SATURATED = (INT_MIN / 2) == -1073741824 == 0xc0000000U
 * ============================================================================ */

typedef struct refcount_struct {
    atomic_int refs;
} refcount_t;

#define K_REFCOUNT_MAX       INT_MAX
#define K_REFCOUNT_SATURATED (INT_MIN / 2)
#define K_REFCOUNT_SAT_U32   ((uint32_t)0xc0000000U)

_Static_assert((uint32_t)K_REFCOUNT_SATURATED == K_REFCOUNT_SAT_U32,
               "Linux 6.18 REFCOUNT_SATURATED must equal 0xc0000000");

enum k_refcount_saturation_type {
    K_REFCOUNT_ADD_NOT_ZERO_OVF = 0,
    K_REFCOUNT_ADD_OVF          = 1,
    K_REFCOUNT_ADD_UAF          = 2,
    K_REFCOUNT_SUB_UAF          = 3,
    K_REFCOUNT_DEC_LEAK         = 4,
};

static atomic_int g_refcount_saturate_warns = 0;

__attribute__((noinline))
void k_refcount_set(refcount_t *r, int n) {
    atomic_store_explicit(&r->refs, n, memory_order_relaxed);
}

__attribute__((noinline))
unsigned int k_refcount_read(const refcount_t *r) {
    return (unsigned int)atomic_load_explicit(&r->refs, memory_order_relaxed);
}

__attribute__((noinline))
void k_refcount_warn_saturate(refcount_t *r, enum k_refcount_saturation_type t) {
    (void)t;
    k_refcount_set(r, K_REFCOUNT_SATURATED);
    atomic_fetch_add_explicit(&g_refcount_saturate_warns, 1, memory_order_relaxed);
}

/*
 * Exact two's-complement equivalent of __refcount_add() in include/linux/refcount.h:270
 * (kernel compiles with -fno-strict-overflow / __signed_wrap; unsigned cast avoids C UBSan).
 */
__attribute__((noinline))
void k_refcount_add(int i, refcount_t *r) {
    int old = atomic_fetch_add_explicit(&r->refs, i, memory_order_relaxed);
    int sum = (int)((uint32_t)old + (uint32_t)i);
    if (old == 0) {
        k_refcount_warn_saturate(r, K_REFCOUNT_ADD_UAF);
    } else if (old < 0 || sum < 0) {
        k_refcount_warn_saturate(r, K_REFCOUNT_ADD_OVF);
    }
}

__attribute__((noinline))
void k_refcount_inc(refcount_t *r) {
    k_refcount_add(1, r);
}

/*
 * Exact two's-complement equivalent of __refcount_sub_and_test() in
 * include/linux/refcount.h:385-403:
 *   - Returns true ONLY when (old > 0 && old == i).
 *   - When old <= 0 (including 0, -1, or REFCOUNT_SATURATED) or (old - i < 0),
 *     saturates r->refs to REFCOUNT_SATURATED (0xc0000000) and returns false!
 */
__attribute__((noinline))
bool k_refcount_sub_and_test(int i, refcount_t *r) {
    int old = atomic_fetch_sub_explicit(&r->refs, i, memory_order_acq_rel);
    int diff = (int)((uint32_t)old - (uint32_t)i);

    if (old > 0 && old == i) {
        atomic_thread_fence(memory_order_acquire);
        return true;
    }
    if (old <= 0 || diff < 0) {
        k_refcount_warn_saturate(r, K_REFCOUNT_SUB_UAF);
    }
    return false;
}

__attribute__((noinline))
bool k_refcount_dec_and_test(refcount_t *r) {
    return k_refcount_sub_and_test(1, r);
}

/* Contrasting raw unhardened atomic_dec_and_test (no saturation on <= 0) */
__attribute__((noinline))
bool raw_unhardened_atomic_dec_and_test(atomic_int *v) {
    int old = atomic_fetch_sub_explicit(v, 1, memory_order_acq_rel);
    return (old == 1);
}

/* ============================================================================
 * 2. Exact Linux 6.18 SLUB Hardened Freelist & RANDOM_KMALLOC_CACHES Model
 *    Mirrors /srv/qubes-lab/tcb/linux-6.18/mm/slub.c:
 *      - calculate_sizes() (line 7935): s->offset = ALIGN_DOWN(object_size / 2, 8)
 *      - freelist_ptr_encode() (line 568): ptr ^ s->random ^ swab(ptr_addr)
 *      - set_freepointer() (line 634, CONFIG_SLAB_FREELIST_HARDENED=y):
 *            BUG_ON(object == fp); -> deterministic ud2 trap!
 *      - CONFIG_RANDOM_KMALLOC_CACHES=y (RANDOM_KMALLOC_CACHES_NR = 15 -> 16 caches)
 * ============================================================================ */

#define KMALLOC_RND_BUCKETS 16U
#define KMALLOC_1K_SIZE     1024U
#define KMALLOC_64_SIZE     64U

static inline uint64_t k_swab64(uint64_t x) {
    return __builtin_bswap64(x);
}

__attribute__((noinline))
size_t k_slub_freeptr_offset(size_t object_size) {
    return (object_size / 2U) & ~(sizeof(void *) - 1U);
}

__attribute__((noinline))
uint64_t k_slub_encode_freeptr(uint64_t random_secret, const void *fp, uintptr_t freeptr_addr) {
    return (uint64_t)(uintptr_t)fp ^ random_secret ^ k_swab64((uint64_t)freeptr_addr);
}

__attribute__((noinline))
void *k_slub_decode_freeptr(uint64_t random_secret, uint64_t encoded, uintptr_t freeptr_addr) {
    uint64_t raw = encoded ^ random_secret ^ k_swab64((uint64_t)freeptr_addr);
    return (void *)(uintptr_t)raw;
}

__attribute__((noinline))
void k_slub_set_freepointer_hardened(void *object, size_t offset, uint64_t random_secret, void *fp) {
    /* Exact mm/slub.c:634 under CONFIG_SLAB_FREELIST_HARDENED=y */
    if (object == fp) {
        __builtin_trap();
    }
    uintptr_t freeptr_addr = (uintptr_t)object + offset;
    uint64_t enc = k_slub_encode_freeptr(random_secret, fp, freeptr_addr);
    memcpy((uint8_t *)object + offset, &enc, sizeof(enc));
}

__attribute__((noinline))
unsigned int k_kmalloc_random_bucket(uint64_t per_boot_seed, uint64_t caller_site_cookie) {
    /* Models random_kmalloc_seed ^ caller_ip hash into 16 kmalloc-rnd-XX-* caches */
    uint64_t h = (per_boot_seed ^ caller_site_cookie) * 0x9e3779b97f4a7c15ULL;
    return (unsigned int)((h >> 60) & (KMALLOC_RND_BUCKETS - 1U));
}

struct slub_1k_model {
    uint64_t random_secret;
    uint64_t boot_seed;
    void *freelist_head[KMALLOC_RND_BUCKETS];
    uint8_t slots[KMALLOC_RND_BUCKETS][2][KMALLOC_1K_SIZE] __attribute__((aligned(64)));
};

static void slub_1k_model_init(struct slub_1k_model *m) {
    memset(m, 0, sizeof(*m));
    m->random_secret = 0x736c756236313848ULL;
    m->boot_seed = 0xa5c3f12984b76d1eULL;
    const size_t off = k_slub_freeptr_offset(KMALLOC_1K_SIZE); /* +512 */
    assert(off == 512U);
    for (unsigned int b = 0; b < KMALLOC_RND_BUCKETS; b++) {
        void *s0 = m->slots[b][0];
        void *s1 = m->slots[b][1];
        k_slub_set_freepointer_hardened(s1, off, m->random_secret, NULL);
        k_slub_set_freepointer_hardened(s0, off, m->random_secret, s1);
        m->freelist_head[b] = s0;
    }
}

static void *slub_1k_kzalloc_bucket(struct slub_1k_model *m, unsigned int bucket) {
    assert(bucket < KMALLOC_RND_BUCKETS);
    const size_t off = 512U;
    void *obj = m->freelist_head[bucket];
    assert(obj != NULL);
    uint64_t enc = 0;
    memcpy(&enc, (const uint8_t *)obj + off, sizeof(enc));
    m->freelist_head[bucket] = k_slub_decode_freeptr(
        m->random_secret, enc, (uintptr_t)obj + off);
    memset(obj, 0, KMALLOC_1K_SIZE);
    return obj;
}

static void slub_1k_kfree_bucket(struct slub_1k_model *m, unsigned int bucket, void *obj) {
    assert(bucket < KMALLOC_RND_BUCKETS);
    const size_t off = 512U;
    /* CONFIG_INIT_ON_FREE_DEFAULT_ON=y zeroes payload before writing +512 freeptr */
    memset(obj, 0, KMALLOC_1K_SIZE);
    k_slub_set_freepointer_hardened(obj, off, m->random_secret, m->freelist_head[bucket]);
    m->freelist_head[bucket] = obj;
}

/* ============================================================================
 * 3. Exact DWARF Struct Geometries for Chain C2-A (#11315 kmalloc-1k)
 * ============================================================================ */

struct k_list_head {
    struct k_list_head *next;
    struct k_list_head *prev;
};

#define K_LIST_POISON1 ((struct k_list_head *)(uintptr_t)0xdead000000000100ULL)
#define K_LIST_POISON2 ((struct k_list_head *)(uintptr_t)0xdead000000000122ULL)

static inline void k_init_list_head(struct k_list_head *h) {
    h->next = h;
    h->prev = h;
}

/* Exact Linux 6.18 lib/list_debug.c under CONFIG_LIST_HARDENED=y + BUG_ON_DATA_CORRUPTION=y */
__attribute__((noinline))
bool k_list_add_valid_or_trap(struct k_list_head *new_node,
                              struct k_list_head *prev,
                              struct k_list_head *next) {
    if (prev == NULL || next == NULL ||
        prev == K_LIST_POISON1 || prev == K_LIST_POISON2 ||
        next == K_LIST_POISON1 || next == K_LIST_POISON2 ||
        __atomic_load_n(&next->prev, __ATOMIC_RELAXED) != prev ||
        __atomic_load_n(&prev->next, __ATOMIC_RELAXED) != next ||
        new_node == prev || new_node == next) {
        __builtin_trap();
    }
    return true;
}

__attribute__((noinline))
bool k_list_del_valid_or_trap(struct k_list_head *entry) {
    struct k_list_head *prev = __atomic_load_n(&entry->prev, __ATOMIC_RELAXED);
    struct k_list_head *next = __atomic_load_n(&entry->next, __ATOMIC_RELAXED);
    if (next == NULL || prev == NULL ||
        next == K_LIST_POISON1 || prev == K_LIST_POISON2 ||
        __atomic_load_n(&prev->next, __ATOMIC_RELAXED) != entry ||
        __atomic_load_n(&next->prev, __ATOMIC_RELAXED) != entry) {
        __builtin_trap();
    }
    return true;
}

static inline void k_list_add_tail_hardened(struct k_list_head *new_node,
                                            struct k_list_head *head) {
    struct k_list_head *prev = head->prev;
    if (!k_list_add_valid_or_trap(new_node, prev, head)) {
        return;
    }
    new_node->next = head;
    new_node->prev = prev;
    __atomic_store_n(&prev->next, new_node, __ATOMIC_RELEASE);
    head->prev = new_node;
}

static inline void k_list_del_rcu_hardened(struct k_list_head *entry) {
    if (!k_list_del_valid_or_trap(entry)) {
        return;
    }
    __atomic_store_n(&entry->next->prev, entry->prev, __ATOMIC_RELAXED);
    __atomic_store_n(&entry->prev->next, entry->next, __ATOMIC_RELEASE);
    __atomic_store_n(&entry->prev, K_LIST_POISON2, __ATOMIC_RELAXED);
}

static inline void k_list_del_hardened(struct k_list_head *entry) {
    if (!k_list_del_valid_or_trap(entry)) {
        return;
    }
    __atomic_store_n(&entry->next->prev, entry->prev, __ATOMIC_RELAXED);
    __atomic_store_n(&entry->prev->next, entry->next, __ATOMIC_RELEASE);
    __atomic_store_n(&entry->next, K_LIST_POISON1, __ATOMIC_RELAXED);
    __atomic_store_n(&entry->prev, K_LIST_POISON2, __ATOMIC_RELAXED);
}

struct k_xenbus_watch {
    struct k_list_head list;
    const char *node;
    uint32_t nr_pending;
    uint32_t _pad0;
    bool (*will_handle)(struct k_xenbus_watch *, const char *, const char *);
    void (*callback)(struct k_xenbus_watch *, const char *, const char *);
};

struct k_work_struct {
    uint64_t data;
    struct k_list_head entry;
    void (*func)(struct k_work_struct *);
};

struct k_device {
    uint8_t _kobj_pre[56];
    refcount_t kref_count;                                      /* +136 in xenbus_device */
    uint8_t _pre_drvdata[60];
    void *driver_data;                                          /* +200 in xenbus_device */
    uint8_t _pre_release[608];
    void (*release)(struct k_device *dev);                      /* +816 in xenbus_device */
    uint8_t _tail[40];
} __attribute__((aligned(8)));

struct k_xenbus_device {
    const char *devicetype;                                     /*   +0 */
    const char *nodename;                                       /*   +8 */
    const char *otherend;                                       /*  +16 */
    bool vanished;                                              /*  +24 */
    uint8_t _hole0[3];
    int32_t otherend_id;                                        /*  +28 */
    struct k_xenbus_watch otherend_watch;                       /*  +32 (48B) */
    struct k_device dev;                                        /*  +80 (784B) */
    uint32_t state;                                             /* +864 */
    uint32_t _hole1;
    uint8_t down_completion[32];                                /* +872 */
    struct k_work_struct work;                                  /* +904 (work.func @ +928) */
    uint8_t reclaim_sem[24];                                    /* +936 */
    atomic_int event_channels;                                  /* +960 (W2: lock decl 0x3c0) */
    atomic_int events;                                          /* +964 (W1: lock incl 0x3c4) */
    atomic_int spurious_events;                                 /* +968 */
    atomic_int jiffies_eoi_delayed;                             /* +972 */
    uint32_t spurious_threshold;                                /* +976 */
    uint32_t _tail_pad;                                         /* +980 */
} __attribute__((aligned(8)));

_Static_assert(sizeof(struct k_xenbus_device) == 984, "DWARF xenbus_device == 984B");
_Static_assert(offsetof(struct k_xenbus_device, dev) == 80, "dev @ +80");
_Static_assert(offsetof(struct k_xenbus_device, dev) +
                   offsetof(struct k_device, kref_count) == 136,
               "dev.kref @ +136");
_Static_assert(offsetof(struct k_xenbus_device, dev) +
                   offsetof(struct k_device, release) == 816,
               "dev.release @ +816");
_Static_assert(offsetof(struct k_xenbus_device, work) +
                   offsetof(struct k_work_struct, func) == 928,
               "work.func @ +928");
_Static_assert(offsetof(struct k_xenbus_device, event_channels) == 960,
               "event_channels (W2) @ +960 (0x3c0)");
_Static_assert(offsetof(struct k_xenbus_device, events) == 964,
               "events (W1) @ +964 (0x3c4)");

/*
 * Hypothetical reclaimed kmalloc-1k victim structs for Chain C2-A Steps 2a, 2b, 2c
 * (also serve as positive DWARF calibration targets in readelf -wi on compiled .o!).
 */
struct c2a_victim_refcount_1k {
    uint8_t prefix_data[952];
    void (*release)(void);      /* +952 (below +960; ONLY called if refcount_dec_and_test == true) */
    refcount_t refcnt;          /* +960 (overlaps W2 atomic_dec at +960!) */
    uint32_t aux_flags;         /* +964 */
    uint8_t suffix_data[56];
} __attribute__((aligned(8)));

_Static_assert(sizeof(struct c2a_victim_refcount_1k) == 1024, "c2a_victim_refcount_1k == 1024B");
_Static_assert(offsetof(struct c2a_victim_refcount_1k, refcnt) == 960, "refcnt @ +960");

struct c2a_victim_raw_atomic_1k {
    uint8_t prefix_data[952];
    void (*ops_cb)(void);       /* +952 */
    atomic_int raw_refs;        /* +960 (synthetic unhardened atomic_t without refcount_t) */
    uint32_t aux_flags;         /* +964 */
    uint8_t suffix_data[56];
} __attribute__((aligned(8)));

_Static_assert(sizeof(struct c2a_victim_raw_atomic_1k) == 1024, "c2a_victim_raw_atomic_1k == 1024B");
_Static_assert(offsetof(struct c2a_victim_raw_atomic_1k, raw_refs) == 960, "raw_refs @ +960");

struct c2a_victim_fnptr_1k {
    uint8_t prefix_data[960];
    void (*fn_at_960)(void);    /* +960..967 (lo32 @ +960, hi32 @ +964) */
    uint8_t suffix_data[56];
} __attribute__((aligned(8)));

_Static_assert(sizeof(struct c2a_victim_fnptr_1k) == 1024, "c2a_victim_fnptr_1k == 1024B");
_Static_assert(offsetof(struct c2a_victim_fnptr_1k, fn_at_960) == 960, "fn_at_960 @ +960");

struct c2a_victim_len_1k {
    uint32_t inline_buf[64];    /* +0..255 (64 x uint32_t) */
    uint8_t mid_pad[700];       /* +256..955 */
    uint32_t hard_alloc_cap;    /* +956 (secondary invariant: physical allocation cap == 64) */
    uint32_t active_idx;        /* +960 (overlaps W2) */
    uint32_t len_or_cap;        /* +964 (overlaps W1 atomic_inc at +964!) */
    uint8_t tail_pad[56];       /* +968..1023 */
} __attribute__((aligned(8)));

_Static_assert(sizeof(struct c2a_victim_len_1k) == 1024, "c2a_victim_len_1k == 1024B");
_Static_assert(offsetof(struct c2a_victim_len_1k, hard_alloc_cap) == 956, "hard_alloc_cap @ +956");
_Static_assert(offsetof(struct c2a_victim_len_1k, len_or_cap) == 964, "len_or_cap @ +964");

/* Retain DWARF debug info for the positive-calibration structs in .o builds */
__attribute__((used))
static const volatile struct c2a_victim_refcount_1k *g_dwarf_keep_rc_victim = NULL;
__attribute__((used))
static const volatile struct c2a_victim_fnptr_1k *g_dwarf_keep_fp_victim = NULL;

/* ============================================================================
 * 4. Modeled #11315 Lifecycle Functions (External Linkage for elf_cfg_check.py)
 * ============================================================================ */

struct c2a_irq_binding {
    bool is_evtchn;
    struct k_xenbus_device *interdomain;
};

__attribute__((noinline))
void c2a_get_device(struct k_device *dev) {
    if (dev) {
        k_refcount_inc(&dev->kref_count);
    }
}

/* Positive control for elf_cfg_check.py: calls dev->release(dev) synchronously before free */
__attribute__((noinline))
void c2a_positive_ctrl_put_device(struct k_device *dev) {
    if (dev && k_refcount_dec_and_test(&dev->kref_count)) {
        if (dev->release) {
            dev->release(dev);
        }
    }
}

__attribute__((noinline))
void c2a_irq_info_evtchn_setup(struct c2a_irq_binding *b, struct k_xenbus_device *dev) {
    b->is_evtchn = true;
#ifdef FIX_APPLIED
    if (dev) {
        c2a_get_device(&dev->dev);
    }
#endif
    b->interdomain = dev;
    if (dev) {
        atomic_fetch_add_explicit(&dev->event_channels, 1, memory_order_relaxed);
    }
}

/* W1: events_base.o:handle_irq_for_port -> lock incl 0x3c4(%rax) (+964) */
__attribute__((noinline))
void c2a_handle_irq_for_port(struct c2a_irq_binding *b) {
    if (b && b->is_evtchn && b->interdomain) {
        atomic_fetch_add_explicit(&b->interdomain->events, 1, memory_order_relaxed);
    }
}

/* W2: events_base.o:__unbind_from_irq -> lock decl 0x3c0(%rax) (+960) */
__attribute__((noinline))
void c2a_unbind_from_irq(struct c2a_irq_binding *b) {
    if (b && b->is_evtchn && b->interdomain) {
        atomic_fetch_sub_explicit(&b->interdomain->event_channels, 1, memory_order_relaxed);
    }
}

__attribute__((noinline))
void c2a_delayed_free_irq(struct c2a_irq_binding *b) {
    if (!b) {
        return;
    }
#ifdef FIX_APPLIED
    if (b->is_evtchn && b->interdomain) {
        c2a_positive_ctrl_put_device(&b->interdomain->dev);
    }
#endif
    b->interdomain = NULL;
    b->is_evtchn = false;
}

/* ============================================================================
 * 5. Chain C2-A Step 2a: Linux 6.18 Saturating refcount_t vs Raw atomic_t
 * ============================================================================ */

static struct slub_1k_model *g_active_slub_1k = NULL;
static unsigned int g_active_xendev_bucket = 0;
static int g_xendev_release_calls = 0;
static int g_legit_victim_release_calls = 0;

static void c2a_xendev_slub_release(struct k_device *dev) {
    uint8_t *base = (uint8_t *)dev - offsetof(struct k_xenbus_device, dev);
    g_xendev_release_calls++;
    slub_1k_kfree_bucket(g_active_slub_1k, g_active_xendev_bucket, base);
}

static void c2a_legit_victim_release(void) {
    g_legit_victim_release_calls++;
}

static void subtest_c2a_step2a_linux618_refcount_t(void *ctx) {
    (void)ctx;
    struct slub_1k_model *slab = (struct slub_1k_model *)calloc(1U, sizeof(*slab));
    assert(slab != NULL);
    slub_1k_model_init(slab);
    g_active_slub_1k = slab;
    g_xendev_release_calls = 0;
    g_legit_victim_release_calls = 0;
    atomic_store(&g_refcount_saturate_warns, 0);

    /*
     * Grant the attacker the favorable same-bucket assumption (1/16 bucket collision)
     * AND a reclaimed kmalloc-1k victim placing Linux 6.18 refcount_t at +960
     * alongside .release = &pc_canary_observer.
     * Test both refcount_t initial states requested: (i) refcnt == 1 and (ii) refcnt == 0.
     */
    for (int init_rc = 1; init_rc >= 0; init_rc--) {
        unsigned int bucket = (unsigned int)(3 - init_rc);
        g_active_xendev_bucket = bucket;

        struct k_xenbus_device *xendev =
            (struct k_xenbus_device *)slub_1k_kzalloc_bucket(slab, bucket);
        k_refcount_set(&xendev->dev.kref_count, 1);
        xendev->dev.release = c2a_xendev_slub_release;

        struct c2a_irq_binding irqs[2];
        memset(irqs, 0, sizeof(irqs));
        c2a_irq_info_evtchn_setup(&irqs[0], xendev);
        c2a_irq_info_evtchn_setup(&irqs[1], xendev);
#ifdef FIX_APPLIED
        /* xen_blkbk_probe also pins get_device(&dev->dev) until xen_blkif_free() */
        c2a_get_device(&xendev->dev);
#endif

        /* Guest writes XenbusStateUnknown while VBD BIOs are in flight */
        c2a_positive_ctrl_put_device(&xendev->dev);

#ifndef FIX_APPLIED
        /* Pre-fix: xendev freed into bucket; victim immediately reclaims exact same slot! */
        struct c2a_victim_refcount_1k *victim =
            (struct c2a_victim_refcount_1k *)slub_1k_kzalloc_bucket(slab, bucket);
        assert((void *)victim == (void *)xendev);

        /* Arm victim->release with pc_canary_observer and refcnt at +960 with 1 or 0 */
        victim->release = &pc_canary_observer;
        k_refcount_set(&victim->refcnt, init_rc);

        if (init_rc == 1) {
            /* Queue 0 unbinds: W2 decrements +960 from 1 -> 0 (no indirect call in W2) */
            c2a_unbind_from_irq(&irqs[0]);
            assert(k_refcount_read(&victim->refcnt) == 0U);
            assert(pc_canary_hits() == 0);

            /*
             * Legitimate victim owner calls refcount_dec_and_test(&victim->refcnt) on 0:
             * Linux 6.18 saturates 0 -> REFCOUNT_SATURATED (0xc0000000) and returns FALSE!
             */
            bool should_free = k_refcount_dec_and_test(&victim->refcnt);
            assert(!should_free);
            if (should_free && victim->release) {
                victim->release();
            }
            assert(k_refcount_read(&victim->refcnt) == K_REFCOUNT_SAT_U32);
            assert(pc_canary_hits() == 0);

            /* Queue 1 unbinds on already-saturated counter; further put stays saturated */
            c2a_unbind_from_irq(&irqs[1]);
            bool should_free2 = k_refcount_dec_and_test(&victim->refcnt);
            assert(!should_free2);
            assert(k_refcount_read(&victim->refcnt) == K_REFCOUNT_SAT_U32);
            assert(pc_canary_hits() == 0);
        } else {
            /* init_rc == 0: verify 0 -> REFCOUNT_SATURATED both directly and after W2 (0 -> -1) */
            bool sf_zero = k_refcount_dec_and_test(&victim->refcnt);
            assert(!sf_zero);
            assert(k_refcount_read(&victim->refcnt) == K_REFCOUNT_SAT_U32);

            k_refcount_set(&victim->refcnt, 0);
            c2a_unbind_from_irq(&irqs[0]); /* 0 -> -1 (0xffffffff) */
            c2a_unbind_from_irq(&irqs[1]); /* -1 -> -2 (0xfffffffe) */
            bool sf_neg = k_refcount_dec_and_test(&victim->refcnt);
            assert(!sf_neg);
            if (sf_neg && victim->release) {
                victim->release();
            }
            assert(k_refcount_read(&victim->refcnt) == K_REFCOUNT_SAT_U32);
            assert(pc_canary_hits() == 0);
        }
        slub_1k_kfree_bucket(slab, bucket, victim);
#else
        /* Post-fix (#11315): xendev is STILL PINNED (kref == 3); victim gets a disjoint slot! */
        assert(k_refcount_read(&xendev->dev.kref_count) == 3U);
        struct c2a_victim_refcount_1k *victim =
            (struct c2a_victim_refcount_1k *)slub_1k_kzalloc_bucket(slab, bucket);
        assert((void *)victim != (void *)xendev);

        victim->release = c2a_legit_victim_release;
        k_refcount_set(&victim->refcnt, (init_rc == 0) ? 1 : init_rc);

        /* In-flight BIOs complete + IRQs unbind + RCU drains on pinned xendev */
        c2a_unbind_from_irq(&irqs[0]);
        c2a_unbind_from_irq(&irqs[1]);
        c2a_positive_ctrl_put_device(&xendev->dev); /* xen_blkif_free */
        c2a_delayed_free_irq(&irqs[0]);
        c2a_delayed_free_irq(&irqs[1]);

        /* Zero post-free writes touched victim; victim refcnt is intact (1 -> 0 cleanly) */
        assert(k_refcount_read(&victim->refcnt) == 1U);
        bool sf = k_refcount_dec_and_test(&victim->refcnt);
        assert(sf);
        victim->release();
        slub_1k_kfree_bucket(slab, bucket, victim);
#endif
    }

#ifndef FIX_APPLIED
    assert(atomic_load(&g_refcount_saturate_warns) >= 4);
#else
    assert(atomic_load(&g_refcount_saturate_warns) == 0);
    assert(g_legit_victim_release_calls == 2);
#endif
    assert(pc_canary_hits() == 0);
    free(slab);
}

/*
 * Honest synthetic contrast for Step 2a:
 * Demonstrates that canary_hits == 1 occurs ONLY when BOTH:
 *   (1) CONFIG_RANDOM_KMALLOC_CACHES 16-bucket isolation is bypassed, AND
 *   (2) Linux 6.18 saturating refcount_t is replaced by an unhardened raw
 *       atomic_dec_and_test on a multi-reference object + 3rd-stage callback reuse,
 * AND proves that post-fix #11315 (-DFIX_APPLIED get_device() pinning) eliminates
 * even this synthetic raw-atomic chain (canary_hits = 0, PC_CONTROLLED = 0)!
 */
static void subtest_c2a_step2a_synthetic_raw_atomic_contrast(void *ctx) {
    (void)ctx;
    struct slub_1k_model *slab = (struct slub_1k_model *)calloc(1U, sizeof(*slab));
    assert(slab != NULL);
    slub_1k_model_init(slab);
    g_active_slub_1k = slab;

    /* Part A: Verify 16-bucket RANDOM_KMALLOC_CACHES mismatch blocks cross-cache reclaim */
    unsigned int b_xendev = k_kmalloc_random_bucket(slab->boot_seed, 0x11315001ULL);
    unsigned int b_other  = (b_xendev + 5U) & (KMALLOC_RND_BUCKETS - 1U);
    assert(b_other != b_xendev);
    void *probe_a = slub_1k_kzalloc_bucket(slab, b_xendev);
    slub_1k_kfree_bucket(slab, b_xendev, probe_a);
    void *probe_b = slub_1k_kzalloc_bucket(slab, b_other);
    assert(probe_b != probe_a);
    slub_1k_kfree_bucket(slab, b_other, probe_b);

    /* Part B: Synthetic model bypassing BOTH 16-bucket isolation AND refcount_t */
    g_active_xendev_bucket = b_xendev;
    struct k_xenbus_device *xendev =
        (struct k_xenbus_device *)slub_1k_kzalloc_bucket(slab, b_xendev);
    k_refcount_set(&xendev->dev.kref_count, 1);
    xendev->dev.release = c2a_xendev_slub_release;

    struct c2a_irq_binding irq0;
    memset(&irq0, 0, sizeof(irq0));
    c2a_irq_info_evtchn_setup(&irq0, xendev);
#ifdef FIX_APPLIED
    c2a_get_device(&xendev->dev);
#endif

    /* XenbusStateUnknown teardown while 1 queue remains in flight */
    c2a_positive_ctrl_put_device(&xendev->dev);

    /* Synthetic victim allocated from forced SAME bucket with raw atomic_t = 2 (2 holders) */
    struct c2a_victim_raw_atomic_1k *vraw =
        (struct c2a_victim_raw_atomic_1k *)slub_1k_kzalloc_bucket(slab, b_xendev);
    vraw->ops_cb = c2a_legit_victim_release;
    atomic_store(&vraw->raw_refs, 2);

    /* Deferred IRQ unbind fires W2 (atomic_dec at +960) */
    c2a_unbind_from_irq(&irq0);
#ifdef FIX_APPLIED
    c2a_positive_ctrl_put_device(&xendev->dev);
    c2a_delayed_free_irq(&irq0);
#endif

    /* Holder 1 drops its reference via raw unhardened atomic_dec_and_test */
    if (raw_unhardened_atomic_dec_and_test(&vraw->raw_refs)) {
        slub_1k_kfree_bucket(slab, b_xendev, vraw);
        /* Simulated 3rd-stage attacker spray into prematurely freed raw-atomic victim */
        uint8_t *reclaimed_3rd = (uint8_t *)slub_1k_kzalloc_bucket(slab, b_xendev);
        pc_poison_with_canary_fn(reclaimed_3rd, KMALLOC_1K_SIZE);
    }

    /* Holder 2 uses its live handle -> invokes vraw->ops_cb() */
    if (vraw->ops_cb) {
        vraw->ops_cb();
    }

    if (raw_unhardened_atomic_dec_and_test(&vraw->raw_refs)) {
        slub_1k_kfree_bucket(slab, b_xendev, vraw);
    }

    free(slab);
}

/* ============================================================================
 * 6. Chain C2-A Step 2b: W1 (+964) Upper-32-Bit Wrap 0xffffffff81XXXXXX ->
 *    0x0000000081XXXXXX in 64-Bit Xen PV dom0 (CPL 3, NO hardware CR4.SMEP!)
 * ============================================================================ */

typedef enum {
    PV_DOM0_CTX_KTHREAD_MM_NULL      = 1, /* xenwatch / xenblkd / irq kthread: mm == NULL */
    PV_DOM0_CTX_UNCOMPROMISED_USER   = 2, /* dom0 64-bit PIE daemon: qubesd / systemd */
} pv_dom0_exec_ctx_t;

typedef enum {
    PV_IFETCH_OK_KERNEL_TEXT     = 0,
    PV_IFETCH_FAULT_GP_NONCANON  = 1,
    PV_IFETCH_FAULT_PF_UNMAPPED  = 2,
    PV_IFETCH_FAULT_PF_NX        = 3,
} pv_dom0_ifetch_result_t;

struct pv_dom0_vma_region {
    uint64_t start;
    uint64_t end;
    bool present;
    bool nx;
};

struct pv_dom0_cpu_mmu_state {
    unsigned int cpl;                  /* Xen 64-bit PV dom0 kernel runs in ring 3 (CPL 3) */
    bool cr4_smep;                     /* MUST be false: Xen marks SMEP HVM-only, NOT PV dom0! */
    bool efer_nxe;                     /* Hardware NX bit active in 64-bit PV page tables */
    bool guest_can_mmap_in_dom0;       /* External guest VM has no dom0 mmap syscall channel */
    pv_dom0_exec_ctx_t ctx_kind;
    size_t vma_count;
    struct pv_dom0_vma_region user_vmas[8];
};

__attribute__((noinline))
pv_dom0_ifetch_result_t pv_dom0_mmu_ifetch_check(const struct pv_dom0_cpu_mmu_state *st,
                                                 uint64_t target_rip) {
    /* Enforce architectural honesty: NEVER assume CR4.SMEP in Xen PV dom0! */
    assert(st->cpl == 3U);
    assert(st->cr4_smep == false);
    assert(st->guest_can_mmap_in_dom0 == false);

    /* 1. 48-bit canonicality check (bits 63..48 must sign-extend bit 47) */
    uint64_t sign = (target_rip >> 47) & 1ULL;
    uint64_t top16 = target_rip >> 48;
    if (top16 != (sign ? 0xffffULL : 0x0000ULL)) {
        return PV_IFETCH_FAULT_GP_NONCANON;
    }

    /* 2. Upper half (bit 63 == 1): kernel & module mappings */
    if (sign == 1ULL) {
        if (target_rip >= 0xffffffff80000000ULL && target_rip <= 0xfffffffffeffffffULL) {
            return PV_IFETCH_OK_KERNEL_TEXT;
        }
        /* Direct physmap / vmalloc / vmemmap: PTE.NX == 1 under CONFIG_STRICT_KERNEL_RWX=y */
        return PV_IFETCH_FAULT_PF_NX;
    }

    /* 3. Lower half (bit 63 == 0) WITHOUT CR4.SMEP: governed purely by active page tables! */
    if (st->ctx_kind == PV_DOM0_CTX_KTHREAD_MM_NULL) {
        /* (i) Pure kernel thread (current->mm == NULL): zero lower-half user PTEs */
        return PV_IFETCH_FAULT_PF_UNMAPPED;
    }

    /* (ii) Uncompromised dom0 64-bit PIE user process: walk mapped user VMAs */
    for (size_t i = 0; i < st->vma_count; i++) {
        const struct pv_dom0_vma_region *v = &st->user_vmas[i];
        if (v->present && target_rip >= v->start && target_rip < v->end) {
            if (st->efer_nxe && v->nx) {
                return PV_IFETCH_FAULT_PF_NX;
            }
            /* Only reachable if an already-mapped r-xp dom0 binary lived here */
            return PV_IFETCH_OK_KERNEL_TEXT;
        }
    }
    return PV_IFETCH_FAULT_PF_UNMAPPED;
}

static void subtest_c2a_step2b_pv_dom0_no_smep_wrap(void *ctx) {
    (void)ctx;
    struct slub_1k_model *slab = (struct slub_1k_model *)calloc(1U, sizeof(*slab));
    assert(slab != NULL);
    slub_1k_model_init(slab);
    g_active_slub_1k = slab;
    g_active_xendev_bucket = 7U;

    /* Context (i): xenwatch / xenblkd / softirq kernel thread (current->mm == NULL) */
    struct pv_dom0_cpu_mmu_state kthread_st;
    memset(&kthread_st, 0, sizeof(kthread_st));
    kthread_st.cpl = 3U;
    kthread_st.cr4_smep = false;
    kthread_st.efer_nxe = true;
    kthread_st.guest_can_mmap_in_dom0 = false;
    kthread_st.ctx_kind = PV_DOM0_CTX_KTHREAD_MM_NULL;

    /* Context (ii): uncompromised Fedora 41 dom0 64-bit PIE user process (e.g. qubesd) */
    struct pv_dom0_cpu_mmu_state dom0_pie_st;
    memset(&dom0_pie_st, 0, sizeof(dom0_pie_st));
    dom0_pie_st.cpl = 3U;
    dom0_pie_st.cr4_smep = false;
    dom0_pie_st.efer_nxe = true;
    dom0_pie_st.guest_can_mmap_in_dom0 = false;
    dom0_pie_st.ctx_kind = PV_DOM0_CTX_UNCOMPROMISED_USER;
    dom0_pie_st.vma_count = 4U;
    /* Standard x86-64 Fedora 41 ET_DYN PIE + heap + shared libs + stack (W^X enforced) */
    dom0_pie_st.user_vmas[0] = (struct pv_dom0_vma_region){
        0x0000555555554000ULL, 0x0000555555590000ULL, true, false /* PIE r-xp .text */
    };
    dom0_pie_st.user_vmas[1] = (struct pv_dom0_vma_region){
        0x0000555555790000ULL, 0x0000555556800000ULL, true, true  /* PIE rw-p heap (NX) */
    };
    dom0_pie_st.user_vmas[2] = (struct pv_dom0_vma_region){
        0x00007f0000000000ULL, 0x00007f0004000000ULL, true, false /* libc/ld.so r-xp */
    };
    dom0_pie_st.user_vmas[3] = (struct pv_dom0_vma_region){
        0x00007ffd00000000ULL, 0x00007ffd00021000ULL, true, true  /* stack rw-p (NX) */
    };

    struct k_xenbus_device *xendev =
        (struct k_xenbus_device *)slub_1k_kzalloc_bucket(slab, 7U);
    k_refcount_set(&xendev->dev.kref_count, 1);
    xendev->dev.release = c2a_xendev_slub_release;

    struct c2a_irq_binding irq0;
    memset(&irq0, 0, sizeof(irq0));
    c2a_irq_info_evtchn_setup(&irq0, xendev);
#ifdef FIX_APPLIED
    c2a_get_device(&xendev->dev);
#endif

    c2a_positive_ctrl_put_device(&xendev->dev);

    const uint64_t orig_ktext_ptr = 0xffffffff81234560ULL;
    assert(pv_dom0_mmu_ifetch_check(&kthread_st, orig_ktext_ptr) == PV_IFETCH_OK_KERNEL_TEXT);

#ifndef FIX_APPLIED
    /* Pre-fix: hypothetical victim reclaims slot and places kernel .text fn_ptr at [960..967] */
    struct c2a_victim_fnptr_1k *vfn =
        (struct c2a_victim_fnptr_1k *)slub_1k_kzalloc_bucket(slab, 7U);
    assert((void *)vfn == (void *)xendev);
    memcpy((uint8_t *)vfn + 960U, &orig_ktext_ptr, sizeof(orig_ktext_ptr));

    /* W1 (handle_irq_for_port) fires once: hi32 wraps 0xffffffff + 1 -> 0x00000000 */
    c2a_handle_irq_for_port(&irq0);

    uint64_t wrapped_ptr = 0;
    memcpy(&wrapped_ptr, (const uint8_t *)vfn + 960U, sizeof(wrapped_ptr));
    assert(wrapped_ptr == 0x0000000081234560ULL);

    /* (i) Kthread context (mm == NULL): deterministic #PF (unmapped lower half) */
    assert(pv_dom0_mmu_ifetch_check(&kthread_st, wrapped_ptr) == PV_IFETCH_FAULT_PF_UNMAPPED);
    /* (ii) Uncompromised dom0 64-bit PIE user process: 0x81234560 unmapped -> #PF */
    assert(pv_dom0_mmu_ifetch_check(&dom0_pie_st, wrapped_ptr) == PV_IFETCH_FAULT_PF_UNMAPPED);

    /* Also check combined W1 (k=1) + W2 (q=1..64 queues decrementing lo32 at +960) */
    for (uint32_t q = 1; q <= 64U; q++) {
        c2a_unbind_from_irq(&irq0);
        uint64_t w_q = 0;
        memcpy(&w_q, (const uint8_t *)vfn + 960U, sizeof(w_q));
        assert(w_q == (0x0000000081234560ULL - (uint64_t)q));
        assert(pv_dom0_mmu_ifetch_check(&kthread_st, w_q) == PV_IFETCH_FAULT_PF_UNMAPPED);
        assert(pv_dom0_mmu_ifetch_check(&dom0_pie_st, w_q) == PV_IFETCH_FAULT_PF_UNMAPPED);
    }

    /* Even if a dom0 process had rw-p NX data mapped across 0x0000000081000000..0x82000000: */
    struct pv_dom0_cpu_mmu_state dom0_nx_low = dom0_pie_st;
    dom0_nx_low.user_vmas[dom0_nx_low.vma_count++] = (struct pv_dom0_vma_region){
        0x0000000081000000ULL, 0x0000000082000000ULL, true, true /* rw-p NX data */
    };
    assert(pv_dom0_mmu_ifetch_check(&dom0_nx_low, wrapped_ptr) == PV_IFETCH_FAULT_PF_NX);

    /* Non-canonical wrap range (k = 0x8001 -> hi32 = 0x00008000): traps on #GP(0) */
    uint64_t noncanon_ptr = ((uint64_t)(0xffffffffU + 0x8001U) << 32) | 0x81234560ULL;
    assert(pv_dom0_mmu_ifetch_check(&kthread_st, noncanon_ptr) == PV_IFETCH_FAULT_GP_NONCANON);
    assert(pv_dom0_mmu_ifetch_check(&dom0_pie_st, noncanon_ptr) == PV_IFETCH_FAULT_GP_NONCANON);

    slub_1k_kfree_bucket(slab, 7U, vfn);
#else
    /* Post-fix (#11315): xendev stays pinned during W1/W2; victim pointer is untouched! */
    struct c2a_victim_fnptr_1k *vfn =
        (struct c2a_victim_fnptr_1k *)slub_1k_kzalloc_bucket(slab, 7U);
    assert((void *)vfn != (void *)xendev);
    memcpy((uint8_t *)vfn + 960U, &orig_ktext_ptr, sizeof(orig_ktext_ptr));

    c2a_handle_irq_for_port(&irq0);
    c2a_unbind_from_irq(&irq0);
    c2a_positive_ctrl_put_device(&xendev->dev);
    c2a_delayed_free_irq(&irq0);

    uint64_t post_ptr = 0;
    memcpy(&post_ptr, (const uint8_t *)vfn + 960U, sizeof(post_ptr));
    assert(post_ptr == orig_ktext_ptr);
    assert(pv_dom0_mmu_ifetch_check(&kthread_st, post_ptr) == PV_IFETCH_OK_KERNEL_TEXT);
    slub_1k_kfree_bucket(slab, 7U, vfn);
#endif

    assert(pc_canary_hits() == 0);
    free(slab);
}

/* ============================================================================
 * 7. Chain C2-A Step 2c: W1 (+964) on Hypothetical uint32_t Length/Capacity Field
 * ============================================================================ */

__attribute__((noinline))
size_t c2a_step2c_clamped_copy(const struct c2a_victim_len_1k *v,
                               uint32_t *dst,
                               size_t dst_elems) {
    /* Secondary bounds check against immutable allocation capacity at +956 */
    size_t n = v->len_or_cap;
    if (n > v->hard_alloc_cap) {
        n = v->hard_alloc_cap;
    }
    if (n > dst_elems) {
        n = dst_elems;
    }
    for (size_t i = 0; i < n; i++) {
        dst[i] = v->inline_buf[i];
    }
    return n;
}

static void subtest_c2a_step2c_hypothetical_len_bounds(void *ctx) {
    (void)ctx;
    struct slub_1k_model *slab = (struct slub_1k_model *)calloc(1U, sizeof(*slab));
    assert(slab != NULL);
    slub_1k_model_init(slab);
    g_active_slub_1k = slab;
    g_active_xendev_bucket = 11U;

    /* Poison neighbor memory in bucket 11 slot 1 with pc_canary_observer */
    pc_poison_with_canary_fn(slab->slots[11][1], KMALLOC_1K_SIZE);
    /* Restore hardened SLUB freeptr at +512 of slot 1 so freelist stays valid */
    k_slub_set_freepointer_hardened(slab->slots[11][1], 512U, slab->random_secret, NULL);

    struct k_xenbus_device *xendev =
        (struct k_xenbus_device *)slub_1k_kzalloc_bucket(slab, 11U);
    k_refcount_set(&xendev->dev.kref_count, 1);
    xendev->dev.release = c2a_xendev_slub_release;

    struct c2a_irq_binding irqs[2];
    memset(irqs, 0, sizeof(irqs));
    c2a_irq_info_evtchn_setup(&irqs[0], xendev);
    c2a_irq_info_evtchn_setup(&irqs[1], xendev);
#ifdef FIX_APPLIED
    c2a_get_device(&xendev->dev);
#endif

    c2a_positive_ctrl_put_device(&xendev->dev);

#ifndef FIX_APPLIED
    struct c2a_victim_len_1k *vlen =
        (struct c2a_victim_len_1k *)slub_1k_kzalloc_bucket(slab, 11U);
    assert((void *)vlen == (void *)xendev);
    /* Poison mid_pad[256..955] immediately past inline_buf[64] with canary fn pointers */
    pc_poison_with_canary_fn(vlen->mid_pad, sizeof(vlen->mid_pad));
    vlen->hard_alloc_cap = 64U;
    vlen->active_idx = 4U;
    vlen->len_or_cap = 64U;

    /* Two post-free event-channel interrupts fire W1 (+2 at +964): 64 -> 66 */
    c2a_handle_irq_for_port(&irqs[0]);
    c2a_handle_irq_for_port(&irqs[1]);
    assert(vlen->len_or_cap == 66U);

    /* (a) Secondary bounds check clamps 66 -> hard_alloc_cap (64): 0 overrun elements */
    uint32_t out_buf[72];
    memset(out_buf, 0, sizeof(out_buf));
    size_t copied_clamped = c2a_step2c_clamped_copy(vlen, out_buf, 72U);
    assert(copied_clamped == 64U);

    /* (b) Even if an unclamped data reader read +k=2 extra uint32_t words from mid_pad: */
    const uint8_t *raw_bytes = (const uint8_t *)vlen->inline_buf;
    uint64_t acc = 0;
    for (size_t b = 0; b < (size_t)vlen->len_or_cap * sizeof(uint32_t); b++) {
        acc ^= raw_bytes[b];
    }
    g_data_sink += acc;
    assert(pc_canary_hits() == 0);
    slub_1k_kfree_bucket(slab, 11U, vlen);
#else
    struct c2a_victim_len_1k *vlen =
        (struct c2a_victim_len_1k *)slub_1k_kzalloc_bucket(slab, 11U);
    assert((void *)vlen != (void *)xendev);
    vlen->hard_alloc_cap = 64U;
    vlen->active_idx = 4U;
    vlen->len_or_cap = 64U;

    c2a_handle_irq_for_port(&irqs[0]);
    c2a_handle_irq_for_port(&irqs[1]);
    c2a_unbind_from_irq(&irqs[0]);
    c2a_unbind_from_irq(&irqs[1]);
    c2a_positive_ctrl_put_device(&xendev->dev);
    c2a_delayed_free_irq(&irqs[0]);
    c2a_delayed_free_irq(&irqs[1]);

    /* Post-fix #11315: 0 post-free writes; len_or_cap stays 64 (delta == 0) */
    assert(vlen->len_or_cap == 64U);
    assert(vlen->active_idx == 4U);
    uint32_t out_buf[72];
    assert(c2a_step2c_clamped_copy(vlen, out_buf, 72U) == 64U);
    slub_1k_kfree_bucket(slab, 11U, vlen);
#endif

    assert(pc_canary_hits() == 0);
    free(slab);
}

/* ============================================================================
 * 8. Chain C2-B (#11328a Guest -> NetVM xen-netback Multicast Double-Free)
 *    - Step 1: CONFIG_LIST_HARDENED=y traps on ud2 in list_del_rcu BEFORE kfree_rcu
 *    - Step 2: Even with LIST_HARDENED bypassed, kfree_rcu never calls rcu.func (+24)
 *              and CONFIG_SLAB_FREELIST_HARDENED=y BUG_ON(object == fp) traps on ud2
 *    - Post-fix 11328a: fe_mcast_lock closes Step 1 (exit = 0, PC_CONTROLLED = 0)
 * ============================================================================ */

struct k_callback_head {
    struct k_callback_head *next;
    void (*func)(struct k_callback_head *);
} __attribute__((aligned(8)));

struct k_xenvif_mcast_addr {
    struct k_list_head entry;        /*  +0 (16B) */
    struct k_callback_head rcu;      /* +16 (16B: rcu.next @ +16, rcu.func @ +24) */
    uint8_t addr[6];                 /* +32 (6B; overlaps kmalloc-64 freeptr @ +32!) */
} __attribute__((aligned(8)));

_Static_assert(sizeof(struct k_xenvif_mcast_addr) == 40, "DWARF xenvif_mcast_addr == 40B");
_Static_assert(offsetof(struct k_xenvif_mcast_addr, rcu) == 16, "rcu @ +16 (0x10 < 4096)");
_Static_assert(offsetof(struct k_xenvif_mcast_addr, rcu) +
                   offsetof(struct k_callback_head, func) == 24,
               "rcu.func @ +24");

struct slub_64_arena {
    uint64_t random_secret;
    void *freelist_head;
    uint8_t slots[16][KMALLOC_64_SIZE] __attribute__((aligned(64)));
    void *rcu_batch[16];
    size_t rcu_batch_cnt;
};

static void slub_64_arena_init(struct slub_64_arena *a) {
    memset(a, 0, sizeof(*a));
    a->random_secret = 0x6b6d616c6c6f6336ULL;
    const size_t off = k_slub_freeptr_offset(KMALLOC_64_SIZE); /* +32 */
    assert(off == 32U);
    for (int i = 15; i >= 0; i--) {
        pc_poison_with_canary_fn(a->slots[i], KMALLOC_64_SIZE);
        k_slub_set_freepointer_hardened(a->slots[i], off, a->random_secret, a->freelist_head);
        a->freelist_head = a->slots[i];
    }
}

static void *slub_64_kzalloc(struct slub_64_arena *a) {
    const size_t off = 32U;
    void *obj = a->freelist_head;
    assert(obj != NULL);
    uint64_t enc = 0;
    memcpy(&enc, (const uint8_t *)obj + off, sizeof(enc));
    a->freelist_head = k_slub_decode_freeptr(a->random_secret, enc, (uintptr_t)obj + off);
    memset(obj, 0, KMALLOC_64_SIZE);
    return obj;
}

/*
 * Models Linux 6.18 kvfree_call_rcu(&mcast->rcu, mcast) + kmem_cache_free_bulk():
 *   - Enforces compile-time offset (&mcast->rcu - mcast == 16 < 4096).
 *   - Exercises Channel 3 head->func = ptr overwrite (mm/slab_common.c:2056),
 *     proving poisoned rcu.func (&pc_canary_observer) is NEVER called!
 *   - Drains RCU batch via build_detached_freelist / set_freepointer (+32), where
 *     CONFIG_SLAB_FREELIST_HARDENED=y executes BUG_ON(object == fp) -> ud2 on duplicate!
 */
__attribute__((noinline))
void c2b_kvfree_call_rcu_enqueue(struct slub_64_arena *a,
                                 struct k_callback_head *head,
                                 void *ptr) {
    uintptr_t off = (uintptr_t)head - (uintptr_t)ptr;
    assert(off == 16U && off < 4096U);
    /* mm/slab_common.c:2056 Channel-3 overwrite: stores data pointer, never calls func */
    head->func = (void (*)(struct k_callback_head *))ptr;
    assert(a->rcu_batch_cnt < 16U);
    a->rcu_batch[a->rcu_batch_cnt++] = ptr;
}

__attribute__((noinline))
void c2b_kvfree_rcu_drain_batch(struct slub_64_arena *a) {
    const size_t off = 32U;
    for (size_t i = 0; i < a->rcu_batch_cnt; i++) {
        void *obj = a->rcu_batch[i];
        k_slub_set_freepointer_hardened(obj, off, a->random_secret, a->freelist_head);
        a->freelist_head = obj;
    }
    a->rcu_batch_cnt = 0;
}

struct c2b_vif {
    struct k_list_head fe_mcast_addr;
    unsigned int fe_mcast_count;
    pthread_mutex_t fe_mcast_lock;
    struct slub_64_arena *arena;
    bool simulate_list_hardened_enabled;
    atomic_int race_barrier_entered;
    atomic_int race_first_unlinked;
};

static const uint8_t g_c2b_target_mac[6] = {0x01, 0x00, 0x5e, 0x11, 0x32, 0x08};

__attribute__((noinline))
void c2b_xenvif_mcast_del(struct c2b_vif *vif, const uint8_t *mac) {
#ifdef FIX_APPLIED
    pthread_mutex_lock(&vif->fe_mcast_lock);
    for (struct k_list_head *pos = __atomic_load_n(&vif->fe_mcast_addr.next, __ATOMIC_ACQUIRE);
         pos != &vif->fe_mcast_addr;
         pos = __atomic_load_n(&pos->next, __ATOMIC_ACQUIRE)) {
        struct k_xenvif_mcast_addr *m =
            (struct k_xenvif_mcast_addr *)((char *)pos - offsetof(struct k_xenvif_mcast_addr, entry));
        if (memcmp(m->addr, mac, 6) == 0) {
            vif->fe_mcast_count--;
            k_list_del_rcu_hardened(&m->entry);
            c2b_kvfree_call_rcu_enqueue(vif->arena, &m->rcu, m);
            break;
        }
    }
    pthread_mutex_unlock(&vif->fe_mcast_lock);
#else
    for (struct k_list_head *pos = __atomic_load_n(&vif->fe_mcast_addr.next, __ATOMIC_ACQUIRE);
         pos != &vif->fe_mcast_addr;
         pos = __atomic_load_n(&pos->next, __ATOMIC_ACQUIRE)) {
        struct k_xenvif_mcast_addr *m =
            (struct k_xenvif_mcast_addr *)((char *)pos - offsetof(struct k_xenvif_mcast_addr, entry));
        if (memcmp(m->addr, mac, 6) == 0) {
            int ord = atomic_fetch_add(&vif->race_barrier_entered, 1);
            while (atomic_load(&vif->race_barrier_entered) < 2) {
                /* synchronize 2 concurrent multi-queue TX workers on same mcast node */
            }
            if (ord == 0) {
                vif->fe_mcast_count--;
                if (vif->simulate_list_hardened_enabled) {
                    k_list_del_rcu_hardened(&m->entry);
                } else {
                    /* Unhardened raw list_del_rcu (only to test Step 2 SLUB detector!) */
                    m->entry.next->prev = m->entry.prev;
                    m->entry.prev->next = m->entry.next;
                    m->entry.prev = K_LIST_POISON2;
                }
                c2b_kvfree_call_rcu_enqueue(vif->arena, &m->rcu, m);
                atomic_store(&vif->race_first_unlinked, 1);
                return;
            }
            while (atomic_load(&vif->race_first_unlinked) == 0) {
                /* wait for queue 0 to unlink first */
            }
            vif->fe_mcast_count--;
            if (vif->simulate_list_hardened_enabled) {
                /* Step 1: CONFIG_LIST_HARDENED=y traps on ud2 BEFORE 2nd kfree_rcu! */
                k_list_del_rcu_hardened(&m->entry);
            }
            c2b_kvfree_call_rcu_enqueue(vif->arena, &m->rcu, m);
            return;
        }
    }
#endif
}

static void *c2b_queue_worker(void *arg) {
    struct c2b_vif *vif = (struct c2b_vif *)arg;
    c2b_xenvif_mcast_del(vif, g_c2b_target_mac);
    return NULL;
}

static void run_c2b_chain(bool list_hardened_enabled) {
    struct slub_64_arena *arena = (struct slub_64_arena *)calloc(1U, sizeof(*arena));
    assert(arena != NULL);
    slub_64_arena_init(arena);

    struct c2b_vif vif;
    memset(&vif, 0, sizeof(vif));
    k_init_list_head(&vif.fe_mcast_addr);
    pthread_mutex_init(&vif.fe_mcast_lock, NULL);
    vif.arena = arena;
    vif.simulate_list_hardened_enabled = list_hardened_enabled;

    struct k_xenvif_mcast_addr *m =
        (struct k_xenvif_mcast_addr *)slub_64_kzalloc(arena);
    pc_poison_with_canary_fn(&m->rcu, sizeof(m->rcu));
    memcpy(m->addr, g_c2b_target_mac, 6);
    k_list_add_tail_hardened(&m->entry, &vif.fe_mcast_addr);
    vif.fe_mcast_count = 1U;

    pthread_t q0, q1;
    int rc0 = pthread_create(&q0, NULL, c2b_queue_worker, &vif);
    int rc1 = pthread_create(&q1, NULL, c2b_queue_worker, &vif);
    assert(rc0 == 0 && rc1 == 0);
    pthread_join(q0, NULL);
    pthread_join(q1, NULL);

    /* Step 2: Drain RCU grace-period batch into hardened SLUB kmalloc-64 freelist */
    c2b_kvfree_rcu_drain_batch(arena);

    assert(vif.fe_mcast_count == 0U);
    assert(pc_canary_hits() == 0);
    pthread_mutex_destroy(&vif.fe_mcast_lock);
    free(arena);
}

static void subtest_c2b_step1_list_hardened_ud2(void *ctx) {
    (void)ctx;
    run_c2b_chain(true);
}

static void subtest_c2b_step2_slub_double_free_ud2(void *ctx) {
    (void)ctx;
    run_c2b_chain(false);
}

/* ============================================================================
 * 9. Chain C2-C (Intra-VM #11331 /dev/xen/{gntalloc,gntdev,evtchn} 3-Ioctl Chain)
 *    - Exact DWARF struct sizes:
 *        * struct gntalloc_gref    ==  64 B (kmalloc-64,  0 fn ptrs)
 *        * struct user_evtchn      ==  40 B (kmalloc-64,  0 fn ptrs)
 *        * struct gntdev_grant_map == 272 B (kmalloc-512, 0 rw fn ptrs; refcount_t @ +132)
 *        * struct irq_info         == 136 B (kmalloc-192)
 *    - Enforces Class B Qubes OS 0660 root:qubes boundary gate (0 cross-qube access).
 * ============================================================================ */

struct k_gntalloc_gref {
    struct k_list_head next_gref;    /*  +0 (16B) */
    struct k_list_head next_file;    /* +16 (16B) */
    void *page;                      /* +32  (8B) */
    uint64_t file_index;             /* +40  (8B) */
    uint32_t users;                  /* +48  (4B) */
    uint32_t gref_id;                /* +52  (4B) */
    uint16_t notify_bits;            /* +56  (2B) */
    uint16_t _hole;                  /* +58  (2B) */
    int32_t notify_event;            /* +60  (4B) */
} __attribute__((aligned(8)));

_Static_assert(sizeof(struct k_gntalloc_gref) == 64, "DWARF gntalloc_gref == 64B");

struct k_user_evtchn {
    uint64_t rb_parent_color;        /*  +0  (8B) */
    void *rb_right;                  /*  +8  (8B) */
    void *rb_left;                   /* +16  (8B) */
    void *per_user;                  /* +24  (8B) */
    uint32_t port;                   /* +32  (4B) */
    bool enabled;                    /* +36  (1B) */
    bool unbinding;                  /* +37  (1B) */
    uint8_t _pad[2];                 /* +38  (2B) */
} __attribute__((aligned(8)));

_Static_assert(sizeof(struct k_user_evtchn) == 40, "DWARF user_evtchn == 40B");

struct k_gntdev_grant_map {
    atomic_int in_use;               /*   +0 */
    uint32_t _hole0;
    uint8_t mmu_notifier[88];        /*   +8 (const ops in .rodata @ +56) */
    bool notifier_init;              /*  +96 */
    uint8_t _hole1[7];
    struct k_list_head next;         /* +104 */
    int32_t index;                   /* +120 */
    int32_t count;                   /* +124 */
    int32_t flags;                   /* +128 */
    refcount_t users;                /* +132 (Linux 6.18 saturating refcount_t!) */
    uint8_t notify[12];              /* +136 */
    uint32_t _hole2;
    void *grants;                    /* +152 */
    void *map_ops;                   /* +160 */
    void *unmap_ops;                 /* +168 */
    void *kmap_ops;                  /* +176 */
    void *kunmap_ops;                /* +184 */
    bool *being_removed;             /* +192 */
    void **pages;                    /* +200 */
    uint64_t pages_vm_start;         /* +208 */
    void *dma_dev;                   /* +216 */
    int32_t dma_flags;               /* +224 */
    uint32_t _hole3;
    void *dma_vaddr;                 /* +232 */
    uint64_t dma_bus_addr;           /* +240 */
    void *frames;                    /* +248 */
    uint32_t lock;                   /* +256 */
    atomic_int live_grants;          /* +260 */
    void *unmap_data;                /* +264 */
} __attribute__((aligned(8)));

_Static_assert(sizeof(struct k_gntdev_grant_map) == 272, "DWARF gntdev_grant_map == 272B");
_Static_assert(offsetof(struct k_gntdev_grant_map, users) == 132, "users refcount_t @ +132");
_Static_assert(offsetof(struct k_gntdev_grant_map, pages) == 200, "pages @ +200");

struct k_evtchn_irq_info {
    struct k_list_head list;         /*   +0 (16B) */
    struct k_list_head eoi_list;     /*  +16 (16B) */
    uint8_t rwork[56];               /*  +32 (56B) */
    int16_t refcnt;                  /*  +88  (2B) */
    uint8_t flags[6];                /*  +90  (6B) */
    uint32_t irq;                    /*  +96  (4B) */
    uint32_t evtchn;                 /* +100  (4B) */
    uint8_t tail_fields[24];         /* +104 (24B) */
    void *interdomain;               /* +128  (8B) */
} __attribute__((aligned(8)));

_Static_assert(sizeof(struct k_evtchn_irq_info) == 136, "DWARF irq_info == 136B");
_Static_assert(offsetof(struct k_evtchn_irq_info, refcnt) == 88, "irq_info.refcnt @ +88");

typedef enum {
    CALLER_REMOTE_QUBE_VCHAN   = 0, /* Untrusted cross-qube peer: NO /dev/xen/{gntalloc,gntdev,evtchn} fd access */
    CALLER_LOCAL_UNPRIV_NOBODY = 1, /* Local UID outside root/qubes group: 0660 -> -EACCES */
    CALLER_LOCAL_QUBES_GROUP   = 2, /* Local root/%qubes (already NOPASSWD: ALL in qube) */
} dev_xen_caller_t;

__attribute__((noinline))
int c2c_dev_xen_open_gate(dev_xen_caller_t caller) {
    /* /dev/xen/{gntalloc,gntdev,evtchn} are 0660 root:qubes in Qubes OS 4.3.2 */
    if (caller != CALLER_LOCAL_QUBES_GROUP) {
        return -EACCES;
    }
    return 0;
}

__attribute__((noinline))
void *c2c_gntdev_find_normal_page(struct k_gntdev_grant_map *map, uint64_t vaddr) {
#ifdef FIX_APPLIED
    if (!map || map->count <= 0 || vaddr < map->pages_vm_start) {
        return NULL;
    }
    uint64_t idx = (vaddr - map->pages_vm_start) >> 12;
    if (idx >= (uint64_t)map->count) {
        return NULL;
    }
    return map->pages[idx];
#else
    return map->pages[(vaddr - map->pages_vm_start) >> 12];
#endif
}

__attribute__((noinline))
int c2c_evtchn_ioctl_bind_static(struct k_evtchn_irq_info **table,
                                 unsigned int irq,
                                 bool shared_flag) {
    struct k_evtchn_irq_info *info = table[irq];
    if (!info) {
        return -ENOENT;
    }
#ifdef FIX_APPLIED
    /* 11331d fix: reject shared==false or non-refcounted kernel IRQ (refcnt < 0) */
    if (!shared_flag || info->refcnt < 0) {
        return -EBUSY;
    }
    return (int)info->irq;
#else
    (void)shared_flag;
    /* Pre-fix W2-4-05: request_irq fails -EBUSY -> error path unbinds kernel irq_info! */
    int req_irq_err = -EBUSY;
    if (req_irq_err < 0) {
        pc_poison_with_canary_fn(info, sizeof(*info));
        free(info);
        /* Pre-fix stale table[irq] left visible to concurrent lockless reader */
    }
    return req_irq_err;
#endif
}

static void subtest_c2c_intra_vm_11331_3ioctl_chain(void *ctx) {
    (void)ctx;

    /* 0. Verify Class B cross-qube & unprivileged local ACL rejection */
    assert(c2c_dev_xen_open_gate(CALLER_REMOTE_QUBE_VCHAN) == -EACCES);
    assert(c2c_dev_xen_open_gate(CALLER_LOCAL_UNPRIV_NOBODY) == -EACCES);
    assert(c2c_dev_xen_open_gate(CALLER_LOCAL_QUBES_GROUP) == 0);

    struct slub_64_arena *km64 = (struct slub_64_arena *)calloc(1U, sizeof(*km64));
    assert(km64 != NULL);
    slub_64_arena_init(km64);

    /*
     * IOCTL 1 (#11331b): /dev/xen/gntalloc interleaved fdA(A0), fdB(B0), fdA(A1)
     * in kmalloc-64 (64B struct gntalloc_gref, 0 fn ptrs).
     */
    struct k_list_head gref_list, fileA_list, fileB_list;
    k_init_list_head(&gref_list);
    k_init_list_head(&fileA_list);
    k_init_list_head(&fileB_list);

    struct k_gntalloc_gref *a0 = (struct k_gntalloc_gref *)slub_64_kzalloc(km64);
    struct k_gntalloc_gref *b0 = (struct k_gntalloc_gref *)slub_64_kzalloc(km64);
    struct k_gntalloc_gref *a1 = (struct k_gntalloc_gref *)slub_64_kzalloc(km64);
    a0->users = 1U; a0->gref_id = 100U;
    b0->users = 1U; b0->gref_id = 200U;
    a1->users = 1U; a1->gref_id = 101U;

    k_list_add_tail_hardened(&a0->next_gref, &gref_list);
    k_list_add_tail_hardened(&a0->next_file, &fileA_list);
    k_list_add_tail_hardened(&b0->next_gref, &gref_list);
    k_list_add_tail_hardened(&b0->next_file, &fileB_list);
    k_list_add_tail_hardened(&a1->next_gref, &gref_list);
    k_list_add_tail_hardened(&a1->next_file, &fileA_list);

    /* mmap(fdA, 2 pages): increments users on fileA's grants (a0, a1); b0 stays users == 1 */
    a0->users++;
    a1->users++;

#ifndef FIX_APPLIED
    /* Pre-fix gntalloc_vma_close(fdA): walks global next_gref (a0 -> b0) instead of next_file! */
    struct k_gntalloc_gref *cur = a0;
    for (int i = 0; i < 2; i++) {
        struct k_gntalloc_gref *nxt = (struct k_gntalloc_gref *)(
            (char *)cur->next_gref.next - offsetof(struct k_gntalloc_gref, next_gref));
        cur->users--;
        if (cur->users == 0U) {
            k_list_del_hardened(&cur->next_gref);
            k_list_del_hardened(&cur->next_file);
            k_slub_set_freepointer_hardened(cur, 32U, km64->random_secret, km64->freelist_head);
            km64->freelist_head = cur;
        }
        cur = nxt;
    }
    /* B0 was just freed into kmalloc-64 while fdB still holds B0! */
#else
    /* Post-fix 11331b: vm_priv->grefs[] records exact mapped grefs {a0, a1} */
    struct k_gntalloc_gref *vma_grefs[2] = {a0, a1};
    for (int i = 0; i < 2; i++) {
        vma_grefs[i]->users--;
        assert(vma_grefs[i]->users == 1U);
    }
#endif

    /*
     * IOCTL 2 (#11331c): /dev/xen/gntdev map (272B gntdev_grant_map in kmalloc-512 —
     * disjoint slab from kmalloc-64!) + 8-entry pages[] array (64B in kmalloc-64).
     * Note: wait to allocate user_evtchn first or allocate pages[] in kmalloc-64!
     */
    struct k_gntdev_grant_map *gmap =
        (struct k_gntdev_grant_map *)calloc(1U, sizeof(*gmap));
    assert(gmap != NULL);
    gmap->count = 8;
    gmap->pages_vm_start = 0x7f2000000000ULL;
    k_refcount_set(&gmap->users, 1);

    /*
     * IOCTL 3 (#11331d): /dev/xen/evtchn allocates struct user_evtchn (40B in kmalloc-64,
     * 0 fn ptrs). Pre-fix, this reclaims B0's exact freed 64B slot!
     */
    struct k_user_evtchn *uev = (struct k_user_evtchn *)slub_64_kzalloc(km64);
    uev->rb_parent_color = (uint64_t)PC_SENTINEL_CANONICAL_64;
    uev->rb_right = (void *)(uintptr_t)&pc_canary_observer;
    uev->rb_left = (void *)(uintptr_t)&pc_canary_observer;
    uev->port = 77U;
    uev->enabled = true;

    /* Allocate gmap->pages (8 * 8 = 64B) plus neighbor canary buffer for find_normal_page */
    uint8_t *pages_backing = (uint8_t *)calloc(2U, 64U);
    assert(pages_backing != NULL);
    pc_poison_with_canary_fn(pages_backing + 64U, 64U);
    gmap->pages = (void **)pages_backing;

    /* Simulated relocated VMA query (+10 pages, within 2-slot 128B backing for pc_guard) */
    void *found_pg = c2c_gntdev_find_normal_page(gmap, gmap->pages_vm_start + (10ULL << 12));
    g_data_sink += (uintptr_t)found_pg;
#ifdef FIX_APPLIED
    assert(found_pg == NULL);
#endif

    /* Also test IOCTL_EVTCHN_BIND_STATIC on kernel irq_info (136B in kmalloc-192) */
    struct k_evtchn_irq_info *irq_tab[4] = {NULL, NULL, NULL, NULL};
    irq_tab[2] = (struct k_evtchn_irq_info *)calloc(1U, sizeof(struct k_evtchn_irq_info));
    assert(irq_tab[2] != NULL);
    irq_tab[2]->refcnt = -1;
    irq_tab[2]->irq = 2U;
    irq_tab[2]->evtchn = 9U;

#ifdef FIX_APPLIED
    int bind_rc = c2c_evtchn_ioctl_bind_static(irq_tab, 2U, false);
    assert(bind_rc == -EBUSY);
    assert(irq_tab[2]->evtchn == 9U);
    free(irq_tab[2]);
    irq_tab[2] = NULL;
#endif

    /*
     * Finally, fdB closes and runs __del_gref(b0):
     *   - Pre-fix: b0 was already unlinked (LIST_POISON1/2) AND overwritten at +0..39
     *     by user_evtchn! Under CONFIG_LIST_HARDENED=y, k_list_del_hardened(&b0->next_gref)
     *     traps on deterministic ud2 (SIGILL in r-xp .text, canary_hits = 0, PC_CONTROLLED = 0)!
     *   - Post-fix: b0 was never prematurely freed; fdB & fdA close cleanly (exit = 0)!
     */
#ifndef FIX_APPLIED
    free(irq_tab[2]);
    free(pages_backing);
    free(gmap);
    k_list_del_hardened(&b0->next_gref); /* Traps via ud2 here pre-fix! */
#else
    b0->users--;
    assert(b0->users == 0U);
    k_list_del_hardened(&b0->next_gref);
    k_list_del_hardened(&b0->next_file);

    a0->users--;
    a1->users--;
    a1->users--; /* balance initial alloc + mmap */
    k_list_del_hardened(&a0->next_gref);
    k_list_del_hardened(&a0->next_file);
    k_list_del_hardened(&a1->next_gref);
    k_list_del_hardened(&a1->next_file);

    free(pages_backing);
    free(gmap);
#endif
    assert(pc_canary_hits() == 0);
    free(km64);
}

/* ============================================================================
 * 10. Direct Heap ASan/UBSan Pre-Fix FAIL -> Post-Fix PASS Probes
 * ============================================================================ */

static void asan_xendev_heap_release(struct k_device *dev) {
    uint8_t *base = (uint8_t *)dev - offsetof(struct k_xenbus_device, dev);
    free(base);
}

static int run_asan_c2a_probe(bool trigger_w1_irq) {
    uint8_t *slot = (uint8_t *)calloc(1U, KMALLOC_1K_SIZE);
    if (!slot) {
        return 2;
    }
    struct k_xenbus_device *xendev = (struct k_xenbus_device *)slot;
    k_refcount_set(&xendev->dev.kref_count, 1);
    xendev->dev.release = asan_xendev_heap_release;

    struct c2a_irq_binding irq;
    memset(&irq, 0, sizeof(irq));
    c2a_irq_info_evtchn_setup(&irq, xendev);
#ifdef FIX_APPLIED
    c2a_get_device(&xendev->dev);
#endif

    c2a_positive_ctrl_put_device(&xendev->dev);

#ifndef FIX_APPLIED
    if (trigger_w1_irq) {
        c2a_handle_irq_for_port(&irq); /* ASan WRITE of size 4 at +964 in 1024B */
    } else {
        c2a_unbind_from_irq(&irq);     /* ASan WRITE of size 4 at +960 in 1024B */
    }
#else
    (void)trigger_w1_irq;
    c2a_handle_irq_for_port(&irq);
    c2a_unbind_from_irq(&irq);
    c2a_positive_ctrl_put_device(&xendev->dev);
    c2a_delayed_free_irq(&irq);
#endif
    return 0;
}

static int run_asan_c2c_gntalloc_probe(void) {
    struct k_list_head gref_list, fileA, fileB;
    k_init_list_head(&gref_list);
    k_init_list_head(&fileA);
    k_init_list_head(&fileB);

    struct k_gntalloc_gref *a0 = (struct k_gntalloc_gref *)calloc(1U, sizeof(*a0));
    struct k_gntalloc_gref *b0 = (struct k_gntalloc_gref *)calloc(1U, sizeof(*b0));
    struct k_gntalloc_gref *a1 = (struct k_gntalloc_gref *)calloc(1U, sizeof(*a1));
    assert(a0 && b0 && a1);
    a0->users = 2U; b0->users = 1U; a1->users = 2U;
    b0->gref_id = 0xbeefU;

    k_list_add_tail_hardened(&a0->next_gref, &gref_list);
    k_list_add_tail_hardened(&a0->next_file, &fileA);
    k_list_add_tail_hardened(&b0->next_gref, &gref_list);
    k_list_add_tail_hardened(&b0->next_file, &fileB);
    k_list_add_tail_hardened(&a1->next_gref, &gref_list);
    k_list_add_tail_hardened(&a1->next_file, &fileA);

#ifndef FIX_APPLIED
    struct k_gntalloc_gref *cur = a0;
    for (int i = 0; i < 2; i++) {
        struct k_gntalloc_gref *nxt = (struct k_gntalloc_gref *)(
            (char *)cur->next_gref.next - offsetof(struct k_gntalloc_gref, next_gref));
        if (--cur->users == 0U) {
            k_list_del_hardened(&cur->next_gref);
            k_list_del_hardened(&cur->next_file);
            free(cur); /* Frees 64-byte b0 prematurely! */
        }
        cur = nxt;
    }
    /* ASan catches READ of size 4 on freed 64-byte b0! */
    g_data_sink += b0->gref_id;
#else
    a0->users--;
    a1->users--;
    g_data_sink += b0->gref_id;
    free(b0);
#endif
    free(a0);
    free(a1);
    return 0;
}

static int run_asan_c2c_gntdev_probe(void) {
    struct k_gntdev_grant_map *gmap =
        (struct k_gntdev_grant_map *)calloc(1U, sizeof(*gmap));
    assert(gmap != NULL);
    gmap->count = 2;
    gmap->pages_vm_start = 0x7f3000000000ULL;
    gmap->pages = (void **)calloc(2U, sizeof(void *));
    assert(gmap->pages != NULL);
    /* Pre-fix: OOB heap-buffer-overflow reading pages[6] past 16-byte allocation! */
    void *p = c2c_gntdev_find_normal_page(gmap, gmap->pages_vm_start + (6ULL << 12));
    g_data_sink += (uintptr_t)p;
    free(gmap->pages);
    free(gmap);
    return 0;
}

static int run_asan_c2c_evtchn_probe(void) {
    struct k_evtchn_irq_info *tab[4] = {NULL, NULL, NULL, NULL};
    tab[1] = (struct k_evtchn_irq_info *)calloc(1U, sizeof(struct k_evtchn_irq_info));
    assert(tab[1] != NULL);
    tab[1]->refcnt = -1;
    tab[1]->irq = 1U;
    tab[1]->evtchn = 12U;

    int rc = c2c_evtchn_ioctl_bind_static(tab, 1U, false);
    (void)rc;
    /* Pre-fix: tab[1] was freed on error path without clearing tab[1] -> UAF read! */
    if (tab[1]) {
        g_data_sink += tab[1]->evtchn;
    }
#ifdef FIX_APPLIED
    free(tab[1]);
#endif
    return 0;
}

/* ============================================================================
 * 11. Forked pc_guard Runner & Strict Telemetry Assertions (pc_unknown == 0!)
 * ============================================================================ */

static void run_and_verify_guard(const char *label,
                                 void (*fn)(void *),
                                 int expected_sig,
                                 int expected_pc_ctrl,
                                 int expected_canary) {
    pc_guard_report_t rep;
    int rc = pc_guard_run_forked(fn, NULL, &rep);
    assert(rc == 0);
    pc_guard_print_report(label, &rep);

    /* STRICT HYGIENE RULE: NEVER accept pc_unknown == 1 or msg_valid == 0! */
    if (rep.msg_valid != 1 || rep.pc_unknown != 0) {
        fprintf(stderr, "FATAL[%s]: invalid telemetry (msg_valid=%d pc_unknown=%d)\n",
                label, rep.msg_valid, rep.pc_unknown);
        exit(91);
    }
    if (expected_sig == 0) {
        if (rep.exit_status != 0 || rep.caught_sig != 0 || rep.term_sig != 0) {
            fprintf(stderr, "FATAL[%s]: expected clean exit=0, got exit=%d sig=%d\n",
                    label, rep.exit_status, rep.caught_sig);
            exit(92);
        }
    } else {
        if (rep.caught_sig != expected_sig) {
            fprintf(stderr, "FATAL[%s]: expected caught_sig=%d, got %d\n",
                    label, expected_sig, rep.caught_sig);
            exit(93);
        }
    }
    if (rep.pc_in_rx_text != 1 || rep.indirect_branch_fault != 0) {
        fprintf(stderr, "FATAL[%s]: unexpected fault site (pc_in_rx=%d ind_br=%d)\n",
                label, rep.pc_in_rx_text, rep.indirect_branch_fault);
        exit(94);
    }
    if (rep.canary_hits != expected_canary || rep.pc_controlled != expected_pc_ctrl) {
        fprintf(stderr, "FATAL[%s]: expected canary=%d PC_CONTROLLED=%d, got canary=%d PC_CONTROLLED=%d\n",
                label, expected_canary, expected_pc_ctrl, rep.canary_hits, rep.pc_controlled);
        exit(95);
    }
}

int main(int argc, char **argv) {
    if (argc == 2) {
        if (strcmp(argv[1], "--asan-pre-c2a-w2") == 0) {
            return run_asan_c2a_probe(false);
        }
        if (strcmp(argv[1], "--asan-pre-c2a-w1") == 0) {
            return run_asan_c2a_probe(true);
        }
        if (strcmp(argv[1], "--asan-pre-c2c-gntalloc") == 0) {
            return run_asan_c2c_gntalloc_probe();
        }
        if (strcmp(argv[1], "--asan-pre-c2c-gntdev") == 0) {
            return run_asan_c2c_gntdev_probe();
        }
        if (strcmp(argv[1], "--asan-pre-c2c-evtchn") == 0) {
            return run_asan_c2c_evtchn_probe();
        }
#ifdef FIX_APPLIED
        if (strcmp(argv[1], "--direct-all") == 0) {
            pc_canary_reset();
            subtest_c2a_step2a_linux618_refcount_t(NULL);
            subtest_c2a_step2a_synthetic_raw_atomic_contrast(NULL);
            subtest_c2a_step2b_pv_dom0_no_smep_wrap(NULL);
            subtest_c2a_step2c_hypothetical_len_bounds(NULL);
            subtest_c2b_step1_list_hardened_ud2(NULL);
            subtest_c2b_step2_slub_double_free_ud2(NULL);
            subtest_c2c_intra_vm_11331_3ioctl_chain(NULL);
            assert(run_asan_c2a_probe(false) == 0);
            assert(run_asan_c2a_probe(true) == 0);
            assert(run_asan_c2c_gntalloc_probe() == 0);
            assert(run_asan_c2c_gntdev_probe() == 0);
            assert(run_asan_c2c_evtchn_probe() == 0);
            assert(pc_canary_hits() == 0);
            printf("LANE_20_DIRECT_ALL_POST_FIX_PASS: canary_hits=0 PC_CONTROLLED=0\n");
            return 0;
        }
#endif
    }

    /* 1. Chain C2-A Step 2a: Linux 6.18 saturating refcount_t (1 or 0 -> 0xc0000000) */
    run_and_verify_guard(
        "c2a_step2a_linux618_refcount_saturated",
        subtest_c2a_step2a_linux618_refcount_t,
        0, 0, 0);

    /* 2. Chain C2-A Step 2a: Honest synthetic raw-atomic + bypassed-16-bucket contrast */
#ifndef FIX_APPLIED
    run_and_verify_guard(
        "c2a_step2a_synthetic_raw_atomic_bypass_contrast",
        subtest_c2a_step2a_synthetic_raw_atomic_contrast,
        0, 1, 1);
#else
    run_and_verify_guard(
        "c2a_step2a_synthetic_raw_atomic_bypass_contrast",
        subtest_c2a_step2a_synthetic_raw_atomic_contrast,
        0, 0, 0);
#endif

    /* 3. Chain C2-A Step 2b: PV dom0 (CPL 3, no CR4.SMEP) +964 wrap (kthread + PIE user) */
    run_and_verify_guard(
        "c2a_step2b_pv_dom0_no_smep_kthread_and_user",
        subtest_c2a_step2b_pv_dom0_no_smep_wrap,
        0, 0, 0);

    /* 4. Chain C2-A Step 2c: +964 on hypothetical uint32_t length/cap -> secondary bounds */
    run_and_verify_guard(
        "c2a_step2c_hypothetical_uint32_len_bounds",
        subtest_c2a_step2c_hypothetical_len_bounds,
        0, 0, 0);

    /* 5. Chain C2-B Step 1: #11328a xen-netback CONFIG_LIST_HARDENED=y ud2 before kfree_rcu */
#ifndef FIX_APPLIED
    run_and_verify_guard(
        "c2b_step1_netback_list_hardened_ud2",
        subtest_c2b_step1_list_hardened_ud2,
        SIGILL, 0, 0);
    /* 6. Chain C2-B Step 2: SLUB CONFIG_SLAB_FREELIST_HARDENED BUG_ON(object == fp) ud2 */
    run_and_verify_guard(
        "c2b_step2_slub_freelist_hardened_double_free_ud2",
        subtest_c2b_step2_slub_double_free_ud2,
        SIGILL, 0, 0);
    /* 7. Chain C2-C: Intra-VM #11331 /dev/xen/{gntalloc,gntdev,evtchn} 3-ioctl chain */
    run_and_verify_guard(
        "c2c_intra_vm_11331_gntalloc_gntdev_evtchn_3ioctl",
        subtest_c2c_intra_vm_11331_3ioctl_chain,
        SIGILL, 0, 0);
    printf("LANE_20_PRE_FIX_CHAINS_VERIFIED: linux618_PC_CONTROLLED=0 synthetic_raw_contrast_canary=1\n");
#else
    run_and_verify_guard(
        "c2b_step1_netback_list_hardened_ud2",
        subtest_c2b_step1_list_hardened_ud2,
        0, 0, 0);
    run_and_verify_guard(
        "c2b_step2_slub_freelist_hardened_double_free_ud2",
        subtest_c2b_step2_slub_double_free_ud2,
        0, 0, 0);
    run_and_verify_guard(
        "c2c_intra_vm_11331_gntalloc_gntdev_evtchn_3ioctl",
        subtest_c2c_intra_vm_11331_3ioctl_chain,
        0, 0, 0);
    printf("LANE_20_POST_FIX_CHAINS_VERIFIED: ALL_7_SUBTESTS_EXIT_0 PC_CONTROLLED=0 canary_hits=0\n");
#endif

    return 0;
}
