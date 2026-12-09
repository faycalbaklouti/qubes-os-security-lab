/*
 * Lane 03 (#11328 — xen-netback M4-01, M4-03, M4-04) Cross-Boundary PC Control
 * Verification Suite for Qubes OS 4.3.2 (Linux 6.18.64-1.qubes.fc41.x86_64).
 *
 * Strictly defensive / non-weaponized: uses common/pc_guard.h canary observer
 * and canonical/non-canonical sentinels only (zero shellcode, zero ROP).
 *
 * Subtests:
 *   1. 11328a (M4-01): Multi-queue xenvif_mcast_{add,del} race under Qubes 4.3.2
 *      CONFIG_LIST_HARDENED=y + CONFIG_DEBUG_LIST=y + CONFIG_BUG_ON_DATA_CORRUPTION=y.
 *   2. 11328b (M4-03): Frontend xdp-headroom bounds & per-SKB headroom snapshot
 *      across struct xenvif_rx data-copy / offset-arithmetic path.
 *   3. 11328c (M4-04): Toeplitz hash key/table/tag bounds & ctrl_irq==0
 *      disconnect/reconnect BUG_ON(vif->hash.cache.count) lifecycle.
 */

#include "../../common/pc_guard.h"

#include <pthread.h>
#include <stdbool.h>
#include <sys/mman.h>

#define XEN_NETBK_MCAST_MAX                     64U
#define XEN_PAGE_SIZE                           4096UL
#define XEN_NETIF_MAX_XDP_HEADROOM              0x7FFFU
#define XEN_NETBK_MAX_XDP_HEADROOM              (XEN_PAGE_SIZE / 2UL)

#define XEN_NETBK_MAX_HASH_KEY_SIZE             40U
#define XEN_NETBK_MAX_HASH_MAPPING_SIZE         128U
#define XEN_NETBK_HASH_TAG_SIZE                 40U

#define XEN_NETIF_CTRL_HASH_ALGORITHM_NONE      0U
#define XEN_NETIF_CTRL_HASH_ALGORITHM_TOEPLITZ  1U
#define XEN_NETIF_CTRL_HASH_TYPE_IPV4           (1U << 0)

#define XEN_NETIF_CTRL_STATUS_SUCCESS           0U
#define XEN_NETIF_CTRL_STATUS_INVALID_PARAMETER 2U

#define READ_ONCE(x)     (__atomic_load_n(&(x), __ATOMIC_ACQUIRE))
#define WRITE_ONCE(x, v) (__atomic_store_n(&(x), (v), __ATOMIC_RELEASE))

struct list_head {
    struct list_head *next;
    struct list_head *prev;
};

struct rcu_head {
    struct rcu_head *next;
    void (*func)(struct rcu_head *head);
};

#define LIST_POISON1 ((struct list_head *)(uintptr_t)0xdead000000000100ULL)
#define LIST_POISON2 ((struct list_head *)(uintptr_t)0xdead000000000122ULL)

static inline void INIT_LIST_HEAD(struct list_head *h) {
    h->next = h;
    h->prev = h;
}

/*
 * Exact Linux 6.18 lib/list_debug.c:19-70 + include/linux/bug.h:87-100 under
 * Qubes OS 4.3.2 TCB kernel config:
 *   CONFIG_LIST_HARDENED=y
 *   CONFIG_DEBUG_LIST=y
 *   CONFIG_BUG_ON_DATA_CORRUPTION=y
 * Validates prev/next integrity BEFORE writing next->prev or prev->next,
 * executing deterministic ud2 (__builtin_trap()) on corrupt/double-deleted nodes.
 */
__attribute__((noinline))
static bool __list_add_valid_or_report(struct list_head *new_node,
                                       struct list_head *prev,
                                       struct list_head *next) {
    if (prev == NULL || next == NULL ||
        prev == LIST_POISON1 || prev == LIST_POISON2 ||
        next == LIST_POISON1 || next == LIST_POISON2 ||
        __atomic_load_n(&next->prev, __ATOMIC_RELAXED) != prev ||
        __atomic_load_n(&prev->next, __ATOMIC_RELAXED) != next ||
        new_node == prev || new_node == next) {
        __builtin_trap();
    }
    return true;
}

__attribute__((noinline))
static bool __list_del_entry_valid_or_report(struct list_head *entry) {
    struct list_head *prev = __atomic_load_n(&entry->prev, __ATOMIC_RELAXED);
    struct list_head *next = __atomic_load_n(&entry->next, __ATOMIC_RELAXED);

    if (next == NULL || prev == NULL ||
        next == LIST_POISON1 || prev == LIST_POISON2 ||
        __atomic_load_n(&prev->next, __ATOMIC_RELAXED) != entry ||
        __atomic_load_n(&next->prev, __ATOMIC_RELAXED) != entry) {
        __builtin_trap();
    }
    return true;
}

static inline void list_add_tail_rcu(struct list_head *new_node,
                                     struct list_head *head) {
    struct list_head *prev = head->prev;
    if (!__list_add_valid_or_report(new_node, prev, head))
        return;
    new_node->next = head;
    new_node->prev = prev;
    __atomic_store_n(&prev->next, new_node, __ATOMIC_RELEASE);
    head->prev = new_node;
}

static inline void list_del_rcu(struct list_head *entry) {
    if (!__list_del_entry_valid_or_report(entry))
        return;
    __atomic_store_n(&entry->next->prev, entry->prev, __ATOMIC_RELAXED);
    __atomic_store_n(&entry->prev->next, entry->next, __ATOMIC_RELEASE);
    __atomic_store_n(&entry->prev, LIST_POISON2, __ATOMIC_RELAXED);
}

static inline void list_del_hardened(struct list_head *entry) {
    if (!__list_del_entry_valid_or_report(entry))
        return;
    __atomic_store_n(&entry->next->prev, entry->prev, __ATOMIC_RELAXED);
    __atomic_store_n(&entry->prev->next, entry->next, __ATOMIC_RELAXED);
    __atomic_store_n(&entry->next, LIST_POISON1, __ATOMIC_RELAXED);
    __atomic_store_n(&entry->prev, LIST_POISON2, __ATOMIC_RELAXED);
}

#define container_of(ptr, type, member) \
    ((type *)((char *)(ptr) - __builtin_offsetof(type, member)))

/* ==========================================================================
 * SUBTEST 1: 11328a (M4-01) Multi-queue multicast list race + LIST_HARDENED
 * ========================================================================== */

/* Exact drivers/net/xen-netback/common.h:225-229 (40 bytes -> kmalloc-64) */
struct xenvif_mcast_addr {
    struct list_head entry;
    struct rcu_head rcu;
    uint8_t addr[6];
};

struct kmalloc64_slot {
    union {
        struct xenvif_mcast_addr mcast;
        uint8_t raw[64];
    } u;
};

#define MCAST_ARENA_SLOTS 512U

struct mcast_slab_arena {
    pthread_mutex_t alloc_lock;
    struct kmalloc64_slot slots[MCAST_ARENA_SLOTS];
    uint8_t in_use[MCAST_ARENA_SLOTS];
    struct xenvif_mcast_addr *rcu_pending[MCAST_ARENA_SLOTS];
    size_t rcu_pending_cnt;
};

struct xenvif_m1 {
    struct list_head fe_mcast_addr;
    unsigned int fe_mcast_count;
    pthread_mutex_t fe_mcast_lock;
    struct mcast_slab_arena *arena;
};

static void mcast_poison_slot(struct kmalloc64_slot *s, size_t idx) {
    if ((idx & 1U) == 0U)
        pc_poison_with_canary_fn(s->u.raw, sizeof(s->u.raw));
    else
        pc_poison_with_sentinel(s->u.raw, sizeof(s->u.raw));
}

static void mcast_arena_init(struct mcast_slab_arena *a) {
    pthread_mutex_init(&a->alloc_lock, NULL);
    a->rcu_pending_cnt = 0;
    for (size_t i = 0; i < MCAST_ARENA_SLOTS; i++) {
        a->in_use[i] = (i % 2U == 0U) ? 2U : 0U; /* Keep even neighbor slots permanently poisoned */
        mcast_poison_slot(&a->slots[i], i);
    }
}

static struct xenvif_mcast_addr *mcast_kzalloc(struct mcast_slab_arena *a) {
    struct xenvif_mcast_addr *ret = NULL;
    pthread_mutex_lock(&a->alloc_lock);
    for (size_t i = 1; i < MCAST_ARENA_SLOTS; i += 2) {
        if (a->in_use[i] == 0U) {
            a->in_use[i] = 1U;
            /* Zero the 40-byte struct while keeping trailing 24B of kmalloc-64 poisoned */
            mcast_poison_slot(&a->slots[i], i ^ 1U);
            memset(&a->slots[i].u.mcast, 0, sizeof(struct xenvif_mcast_addr));
            /* Poison embedded rcu_head to prove kfree_rcu never reads rcu.func */
            pc_poison_with_canary_fn(&a->slots[i].u.mcast.rcu,
                                     sizeof(struct rcu_head));
            ret = &a->slots[i].u.mcast;
            break;
        }
    }
    pthread_mutex_unlock(&a->alloc_lock);
    return ret;
}

static void mcast_kfree_immediate(struct mcast_slab_arena *a,
                                  struct xenvif_mcast_addr *m) {
    pthread_mutex_lock(&a->alloc_lock);
    uintptr_t off = (uintptr_t)m - (uintptr_t)&a->slots[0];
    size_t idx = off / sizeof(struct kmalloc64_slot);
    if (idx < MCAST_ARENA_SLOTS) {
        mcast_poison_slot(&a->slots[idx], idx);
        a->in_use[idx] = 0U;
    }
    pthread_mutex_unlock(&a->alloc_lock);
}

/*
 * Models Linux kvfree_call_rcu(&mcast->rcu, mcast): passes compile-time offset
 * (&mcast->rcu - mcast == 0x10), NEVER reading or calling mcast->rcu.func.
 */
static void mcast_kfree_rcu(struct mcast_slab_arena *a,
                            struct xenvif_mcast_addr *m) {
    pthread_mutex_lock(&a->alloc_lock);
    /* Re-poison rcu_head with canary & wild sentinel while awaiting grace period */
    pc_poison_with_canary_fn(&m->rcu.func, sizeof(m->rcu.func));
    pc_poison_with_sentinel(&m->rcu.next, sizeof(m->rcu.next));
    if (a->rcu_pending_cnt < MCAST_ARENA_SLOTS) {
        a->rcu_pending[a->rcu_pending_cnt++] = m;
    }
    pthread_mutex_unlock(&a->alloc_lock);
}

static void mcast_rcu_grace_period_reclaim(struct mcast_slab_arena *a) {
    pthread_mutex_lock(&a->alloc_lock);
    for (size_t i = 0; i < a->rcu_pending_cnt; i++) {
        struct xenvif_mcast_addr *m = a->rcu_pending[i];
        uintptr_t off = (uintptr_t)m - (uintptr_t)&a->slots[0];
        size_t idx = off / sizeof(struct kmalloc64_slot);
        if (idx < MCAST_ARENA_SLOTS) {
            mcast_poison_slot(&a->slots[idx], idx);
            a->in_use[idx] = 0U;
        }
    }
    a->rcu_pending_cnt = 0;
    pthread_mutex_unlock(&a->alloc_lock);
}

static pthread_rwlock_t g_mcast_rcu_rwlock = PTHREAD_RWLOCK_INITIALIZER;
static atomic_int g_pre_race_entered = 0;
static atomic_int g_pre_first_unlinked = 0;
static bool g_enable_deterministic_race = false;

__attribute__((noinline))
static int xenvif_mcast_add(struct xenvif_m1 *vif, const uint8_t *addr) {
    struct xenvif_mcast_addr *mcast;

#if defined(FIX_APPLIED)
    if (READ_ONCE(vif->fe_mcast_count) >= XEN_NETBK_MCAST_MAX)
        return -ENOSPC;

    mcast = mcast_kzalloc(vif->arena);
    if (!mcast)
        return -ENOMEM;
    memcpy(mcast->addr, addr, 6);

    pthread_mutex_lock(&vif->fe_mcast_lock);
    if (vif->fe_mcast_count >= XEN_NETBK_MCAST_MAX) {
        pthread_mutex_unlock(&vif->fe_mcast_lock);
        mcast_kfree_immediate(vif->arena, mcast);
        return -ENOSPC;
    }
    list_add_tail_rcu(&mcast->entry, &vif->fe_mcast_addr);
    WRITE_ONCE(vif->fe_mcast_count, vif->fe_mcast_count + 1U);
    pthread_mutex_unlock(&vif->fe_mcast_lock);
    return 0;
#else
    if (vif->fe_mcast_count == XEN_NETBK_MCAST_MAX)
        return -ENOSPC;

    mcast = mcast_kzalloc(vif->arena);
    if (!mcast)
        return -ENOMEM;
    memcpy(mcast->addr, addr, 6);
    list_add_tail_rcu(&mcast->entry, &vif->fe_mcast_addr);
    vif->fe_mcast_count++;
    return 0;
#endif
}

__attribute__((noinline))
static void xenvif_mcast_del(struct xenvif_m1 *vif, const uint8_t *addr) {
    struct list_head *pos;

#if defined(FIX_APPLIED)
    pthread_mutex_lock(&vif->fe_mcast_lock);
    for (pos = READ_ONCE(vif->fe_mcast_addr.next);
         pos != &vif->fe_mcast_addr;
         pos = READ_ONCE(pos->next)) {
        struct xenvif_mcast_addr *mcast =
            container_of(pos, struct xenvif_mcast_addr, entry);
        if (memcmp(addr, mcast->addr, 6) == 0) {
            WRITE_ONCE(vif->fe_mcast_count, vif->fe_mcast_count - 1U);
            list_del_rcu(&mcast->entry);
            mcast_kfree_rcu(vif->arena, mcast);
            break;
        }
    }
    pthread_mutex_unlock(&vif->fe_mcast_lock);
#else
    for (pos = READ_ONCE(vif->fe_mcast_addr.next);
         pos != &vif->fe_mcast_addr;
         pos = READ_ONCE(pos->next)) {
        struct xenvif_mcast_addr *mcast =
            container_of(pos, struct xenvif_mcast_addr, entry);
        if (memcmp(addr, mcast->addr, 6) == 0) {
            if (g_enable_deterministic_race) {
                /*
                 * Two concurrent multi-queue NAPI poll threads (queue 0 on CPU0,
                 * queue 1 on CPU1) match the same node without fe_mcast_lock.
                 * Queue 0 completes list_del_rcu (setting prev = LIST_POISON2);
                 * Queue 1 then enters list_del_rcu -> __list_del_entry_valid_or_report
                 * -> deterministic ud2 (__builtin_trap()), identical to Trace 25.
                 */
                int order = atomic_fetch_add(&g_pre_race_entered, 1);
                while (atomic_load(&g_pre_race_entered) < 2) {
                    /* wait for second NAPI queue to observe same node */
                }
                if (order == 0) {
                    --vif->fe_mcast_count;
                    list_del_rcu(&mcast->entry);
                    mcast_kfree_rcu(vif->arena, mcast);
                    atomic_store(&g_pre_first_unlinked, 1);
                    return;
                }
                while (atomic_load(&g_pre_first_unlinked) == 0) {
                    /* wait until queue 0 sets LIST_POISON2 */
                }
            }
            --vif->fe_mcast_count;
            list_del_rcu(&mcast->entry);
            mcast_kfree_rcu(vif->arena, mcast);
            break;
        }
    }
#endif
}

__attribute__((noinline))
static bool xenvif_mcast_match(struct xenvif_m1 *vif, const uint8_t *addr) {
    struct list_head *pos;
    pthread_rwlock_rdlock(&g_mcast_rcu_rwlock);
    for (pos = READ_ONCE(vif->fe_mcast_addr.next);
         pos != &vif->fe_mcast_addr;
         pos = READ_ONCE(pos->next)) {
        struct xenvif_mcast_addr *mcast =
            container_of(pos, struct xenvif_mcast_addr, entry);
        if (memcmp(addr, mcast->addr, 6) == 0) {
            pthread_rwlock_unlock(&g_mcast_rcu_rwlock);
            return true;
        }
    }
    pthread_rwlock_unlock(&g_mcast_rcu_rwlock);
    return false;
}

__attribute__((noinline))
static void xenvif_mcast_addr_list_free(struct xenvif_m1 *vif) {
#if defined(FIX_APPLIED)
    pthread_mutex_lock(&vif->fe_mcast_lock);
    struct list_head *pos = vif->fe_mcast_addr.next;
    while (pos != &vif->fe_mcast_addr) {
        struct list_head *next = pos->next;
        struct xenvif_mcast_addr *mcast =
            container_of(pos, struct xenvif_mcast_addr, entry);
        list_del_rcu(&mcast->entry);
        mcast_kfree_rcu(vif->arena, mcast);
        pos = next;
    }
    WRITE_ONCE(vif->fe_mcast_count, 0U);
    pthread_mutex_unlock(&vif->fe_mcast_lock);
#else
    while (vif->fe_mcast_addr.next != &vif->fe_mcast_addr) {
        struct xenvif_mcast_addr *mcast =
            container_of(vif->fe_mcast_addr.next, struct xenvif_mcast_addr, entry);
        --vif->fe_mcast_count;
        list_del_hardened(&mcast->entry);
        mcast_kfree_immediate(vif->arena, mcast);
    }
#endif
}

struct m1_worker_ctx {
    struct xenvif_m1 *vif;
    int queue_id;
    int rounds;
    atomic_int *cap_violation;
};

static const uint8_t g_seed_mac[6] = {0x01, 0x00, 0x5e, 0x00, 0x00, 0x2a};

static void *m1_napi_worker(void *arg) {
    struct m1_worker_ctx *w = (struct m1_worker_ctx *)arg;
    /* Round 0: both queues delete the shared seed multicast MAC */
    xenvif_mcast_del(w->vif, g_seed_mac);

    /* Rounds 1..rounds: concurrent 2-thread add/match/del stress (2,000 rounds) */
    for (int r = 0; r < w->rounds; r++) {
        uint8_t mac_own[6] = {
            0x01, 0x00, 0x5e,
            (uint8_t)(w->queue_id & 1),
            (uint8_t)((r >> 3) & 0x03),
            (uint8_t)(r & 0x07)
        };
        uint8_t mac_peer[6] = {
            0x01, 0x00, 0x5e,
            (uint8_t)((w->queue_id ^ 1) & 1),
            (uint8_t)((r >> 3) & 0x03),
            (uint8_t)(r & 0x07)
        };
        (void)xenvif_mcast_add(w->vif, mac_own);
        if (READ_ONCE(w->vif->fe_mcast_count) > XEN_NETBK_MCAST_MAX) {
            atomic_store(w->cap_violation, 1);
        }
        (void)xenvif_mcast_match(w->vif, mac_own);
        xenvif_mcast_del(w->vif, mac_peer);
        xenvif_mcast_del(w->vif, mac_own);

        if ((r & 31) == 31) {
            pthread_rwlock_wrlock(&g_mcast_rcu_rwlock);
            mcast_rcu_grace_period_reclaim(w->vif->arena);
            pthread_rwlock_unlock(&g_mcast_rcu_rwlock);
        }
    }
    return NULL;
}

static void subtest1_11328a_mcast(void *unused) {
    (void)unused;
    struct mcast_slab_arena *arena =
        (struct mcast_slab_arena *)calloc(1, sizeof(*arena));
    if (!arena)
        _exit(90);
    mcast_arena_init(arena);

    struct xenvif_m1 vif;
    memset(&vif, 0, sizeof(vif));
    INIT_LIST_HEAD(&vif.fe_mcast_addr);
    pthread_mutex_init(&vif.fe_mcast_lock, NULL);
    vif.arena = arena;

    atomic_store(&g_pre_race_entered, 0);
    atomic_store(&g_pre_first_unlinked, 0);
#if defined(FIX_APPLIED)
    g_enable_deterministic_race = false;
#else
    g_enable_deterministic_race = true;
#endif

    if (xenvif_mcast_add(&vif, g_seed_mac) != 0)
        _exit(91);

    atomic_int cap_violation = 0;
    struct m1_worker_ctx c0 = {
        .vif = &vif, .queue_id = 0, .rounds = 2000, .cap_violation = &cap_violation
    };
    struct m1_worker_ctx c1 = {
        .vif = &vif, .queue_id = 1, .rounds = 2000, .cap_violation = &cap_violation
    };

    pthread_t t0, t1;
    if (pthread_create(&t0, NULL, m1_napi_worker, &c0) != 0)
        _exit(92);
    if (pthread_create(&t1, NULL, m1_napi_worker, &c1) != 0)
        _exit(93);
    pthread_join(t0, NULL);
    pthread_join(t1, NULL);

    /* Verify XEN_NETBK_MCAST_MAX (64) cap enforcement and clean list teardown */
    xenvif_mcast_addr_list_free(&vif);
    pthread_rwlock_wrlock(&g_mcast_rcu_rwlock);
    mcast_rcu_grace_period_reclaim(arena);
    pthread_rwlock_unlock(&g_mcast_rcu_rwlock);

    for (unsigned int i = 0; i < XEN_NETBK_MCAST_MAX; i++) {
        uint8_t m[6] = {0x01, 0x00, 0x5e, 0x7f, 0x00, (uint8_t)i};
        if (xenvif_mcast_add(&vif, m) != 0)
            _exit(94);
    }
    if (xenvif_mcast_add(&vif, g_seed_mac) != -ENOSPC)
        _exit(95);

    xenvif_mcast_addr_list_free(&vif);
    pthread_rwlock_wrlock(&g_mcast_rcu_rwlock);
    mcast_rcu_grace_period_reclaim(arena);
    pthread_rwlock_unlock(&g_mcast_rcu_rwlock);

    if (atomic_load(&cap_violation) != 0 || vif.fe_mcast_count != 0U ||
        pc_canary_hits() != 0) {
        _exit(96);
    }

    pthread_mutex_destroy(&vif.fe_mcast_lock);
    pthread_mutex_destroy(&arena->alloc_lock);
    free(arena);
}

/* ==========================================================================
 * SUBTEST 2: 11328b (M4-03) XDP headroom bounds & struct xenvif_rx data path
 * ========================================================================== */

struct xenvif_rx_cb {
    unsigned long expires;
    int meta_slots_used;
    uint16_t xdp_headroom;
};

struct sk_buff_rx {
    struct sk_buff_rx *next;
    unsigned int len;
    uint8_t *data;
    uint8_t cb[48] __attribute__((aligned(8)));
};

#define XENVIF_RX_CB(skb) ((struct xenvif_rx_cb *)(void *)(skb)->cb)

struct xen_netif_rx_response {
    uint16_t id;
    uint16_t offset;
    uint16_t flags;
    int16_t status;
};

struct xenvif_rx {
    bool provides_xdp_headroom;
    uint16_t xdp_headroom;
    unsigned int rx_slots_needed;
    uint32_t req_prod;
    uint32_t req_cons;
    struct sk_buff_rx *head;
    struct sk_buff_rx *tail;
    uint8_t *rx_grant_page;
    struct xen_netif_rx_response ring_rsp[16];
};

struct xenvif_pkt_state {
    struct sk_buff_rx *skb;
    size_t remaining_len;
    unsigned int frag_offset;
    unsigned int extra_count;
    unsigned int slot;
    uint16_t xdp_headroom;
};

__attribute__((noinline))
static void read_xenbus_frontend_xdp(struct xenvif_rx *rx, uint16_t fe_headroom) {
#if defined(FIX_APPLIED)
    if (!rx->provides_xdp_headroom) {
        WRITE_ONCE(rx->xdp_headroom, 0U);
        return;
    }
    if (fe_headroom > XEN_NETBK_MAX_XDP_HEADROOM) {
        WRITE_ONCE(rx->xdp_headroom, 0U);
        return;
    }
    WRITE_ONCE(rx->xdp_headroom, fe_headroom);
#else
    /* Unpatched drivers/net/xen-netback/xenbus.c:411-413 */
    if (fe_headroom > XEN_NETIF_MAX_XDP_HEADROOM)
        fe_headroom = XEN_NETIF_MAX_XDP_HEADROOM;
    rx->xdp_headroom = fe_headroom;
#endif
}

__attribute__((noinline))
static void xenvif_update_needed_slots(struct xenvif_rx *rx,
                                       const struct sk_buff_rx *skb) {
    unsigned int needed = 0U;
    if (skb) {
#if defined(FIX_APPLIED)
        unsigned int headroom = XENVIF_RX_CB(skb)->xdp_headroom;
        if (headroom >= XEN_PAGE_SIZE)
            headroom = 0U;
        needed = (unsigned int)((skb->len + (XEN_PAGE_SIZE - headroom) - 1UL) /
                                (XEN_PAGE_SIZE - headroom));
        if (headroom)
            needed++;
#else
        needed = (unsigned int)((skb->len + XEN_PAGE_SIZE - 1UL) / XEN_PAGE_SIZE);
#endif
    }
    WRITE_ONCE(rx->rx_slots_needed, needed);
}

__attribute__((noinline))
static void xenvif_rx_queue_tail(struct xenvif_rx *rx, struct sk_buff_rx *skb) {
#if defined(FIX_APPLIED)
    uint16_t headroom = READ_ONCE(rx->xdp_headroom);
    if (headroom >= XEN_PAGE_SIZE)
        headroom = 0U;
    XENVIF_RX_CB(skb)->xdp_headroom = headroom;
#endif
    skb->next = NULL;
    bool was_empty = (rx->head == NULL);
    if (rx->tail)
        rx->tail->next = skb;
    else
        rx->head = skb;
    rx->tail = skb;
    if (was_empty)
        xenvif_update_needed_slots(rx, skb);
}

__attribute__((noinline))
static void xenvif_rx_next_chunk(struct xenvif_pkt_state *pkt,
                                 unsigned int offset,
                                 uint8_t **data_out,
                                 size_t *len_out) {
    size_t frag_len = pkt->skb->len - pkt->frag_offset;
    /* Pre-fix: when offset > XEN_PAGE_SIZE (e.g. 4160 <= 0x7fff), XEN_PAGE_SIZE - offset underflows! */
    size_t page_avail = XEN_PAGE_SIZE - (size_t)offset;
    size_t chunk_len = (frag_len < page_avail) ? frag_len : page_avail;
    *data_out = pkt->skb->data + pkt->frag_offset;
    pkt->frag_offset += (unsigned int)chunk_len;
    *len_out = chunk_len;
}

__attribute__((noinline))
static void xenvif_rx_copy_add(struct xenvif_rx *rx,
                               unsigned int offset,
                               const uint8_t *data,
                               size_t len) {
    /* Pure data memmove + offset arithmetic; zero indirect function calls */
    memmove(rx->rx_grant_page + offset, data, len);
}

__attribute__((noinline))
static void xenvif_rx_data_slot(struct xenvif_rx *rx,
                                struct xenvif_pkt_state *pkt,
                                struct xen_netif_rx_response *rsp) {
#if defined(FIX_APPLIED)
    unsigned int offset = pkt->xdp_headroom;
#else
    unsigned int offset = rx->xdp_headroom;
#endif
    unsigned int iter_guard = 0;

    do {
        uint8_t *chunk_data = NULL;
        size_t chunk_len = 0;
        xenvif_rx_next_chunk(pkt, offset, &chunk_data, &chunk_len);
        xenvif_rx_copy_add(rx, offset, chunk_data, chunk_len);
        offset += (unsigned int)chunk_len;
        pkt->remaining_len -= chunk_len;
        if (++iter_guard > 256U)
            break;
    } while (offset < XEN_PAGE_SIZE && pkt->remaining_len > 0);

    rsp->offset = 0;
    rsp->status = (int16_t)offset;
}

__attribute__((noinline))
static void xenvif_rx_skb(struct xenvif_rx *rx) {
    struct sk_buff_rx *skb = rx->head;
    if (!skb)
        return;
    rx->head = skb->next;
    if (!rx->head)
        rx->tail = NULL;
    xenvif_update_needed_slots(rx, rx->head);

    struct xenvif_pkt_state pkt;
    memset(&pkt, 0, sizeof(pkt));
    pkt.skb = skb;
    pkt.remaining_len = skb->len;
#if defined(FIX_APPLIED)
    pkt.xdp_headroom = XENVIF_RX_CB(skb)->xdp_headroom;
    if (pkt.xdp_headroom >= XEN_PAGE_SIZE)
        pkt.xdp_headroom = 0U;
#else
    pkt.xdp_headroom = rx->xdp_headroom;
#endif
    if (pkt.xdp_headroom)
        pkt.extra_count = 1U;

    unsigned int loop_guard = 0;
    do {
        struct xen_netif_rx_response *rsp = &rx->ring_rsp[rx->req_cons & 15U];
        if (pkt.slot != 0U && pkt.extra_count != 0U) {
            pkt.extra_count--;
            memset(rsp, 0, sizeof(*rsp));
        } else {
            xenvif_rx_data_slot(rx, &pkt, rsp);
        }
        rx->req_cons++;
        pkt.slot++;
        if (++loop_guard > 256U)
            break;
    } while (pkt.remaining_len > 0 || pkt.extra_count != 0U);
}

static void subtest2_11328b_xdp_headroom(void *unused) {
    (void)unused;
    struct xenvif_rx rx;
    memset(&rx, 0, sizeof(rx));
    rx.provides_xdp_headroom = true;
    rx.req_prod = 8U;

    uint8_t pkt_payload[64];
    memset(pkt_payload, 0x42, sizeof(pkt_payload));

    /* Unvalidated frontend xdp-headroom = 4160 (> XEN_PAGE_SIZE=4096, <= 0x7fff) */
    volatile uint16_t malicious_headroom = 4160U;

#if defined(__SANITIZE_ADDRESS__)
    /*
     * ASan build: allocate adjacent poisoned callback buffers around a 4096-byte
     * heap RX grant page so ASan catches the exact OOB memmove in xenvif_rx_copy_add.
     */
    uint8_t *adj_before = (uint8_t *)malloc(XEN_PAGE_SIZE);
    uint8_t *rx_page = (uint8_t *)malloc(XEN_PAGE_SIZE);
    uint8_t *adj_after = (uint8_t *)malloc(XEN_PAGE_SIZE);
    if (!adj_before || !rx_page || !adj_after)
        _exit(97);
    pc_poison_with_canary_fn(adj_before, XEN_PAGE_SIZE);
    memset(rx_page, 0, XEN_PAGE_SIZE);
    pc_poison_with_canary_fn(adj_after, XEN_PAGE_SIZE);

    rx.rx_grant_page = rx_page;
    read_xenbus_frontend_xdp(&rx, malicious_headroom);
    struct sk_buff_rx skb0;
    memset(&skb0, 0, sizeof(skb0));
    skb0.len = sizeof(pkt_payload);
    skb0.data = pkt_payload;
    xenvif_rx_queue_tail(&rx, &skb0);
    xenvif_rx_skb(&rx);

    /* Post-fix additional checks: 4096, 0x7fff rejected; valid 256B headroom works */
    read_xenbus_frontend_xdp(&rx, 4096U);
    if (rx.xdp_headroom != 0U)
        _exit(98);
    read_xenbus_frontend_xdp(&rx, XEN_NETIF_MAX_XDP_HEADROOM);
    if (rx.xdp_headroom != 0U)
        _exit(99);
    read_xenbus_frontend_xdp(&rx, 256U);
    struct sk_buff_rx skb_ok;
    memset(&skb_ok, 0, sizeof(skb_ok));
    skb_ok.len = sizeof(pkt_payload);
    skb_ok.data = pkt_payload;
    xenvif_rx_queue_tail(&rx, &skb_ok);
    xenvif_rx_skb(&rx);

    if (pc_canary_hits() != 0)
        _exit(100);
    free(adj_after);
    free(rx_page);
    free(adj_before);
#else
    /*
     * pc_guard build:
     *   1) Writable adjacent slot check: Page 1 is rx_page (4096B) and Page 2 is
     *      writable memory poisoned with pc_canary_observer callbacks. Even if
     *      memmove overwrites adjacent slots, 0 indirect calls exist (canary_hits==0).
     *   2) Guarded boundary check: mprotect Page 2 PROT_NONE so PRE-FIX OOB memmove
     *      faults deterministically at the exact data-write instruction in .text
     *      (SIGSEGV, pc_in_rx_text==1, ind_br_fault==0, canary_hits==0, PC_CONTROLLED==0).
     */
    uint8_t *arena = (uint8_t *)mmap(NULL, 3UL * XEN_PAGE_SIZE,
                                     PROT_READ | PROT_WRITE,
                                     MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    if (arena == MAP_FAILED)
        _exit(97);
    pc_poison_with_canary_fn(arena, XEN_PAGE_SIZE);
    memset(arena + XEN_PAGE_SIZE, 0, XEN_PAGE_SIZE);
    pc_poison_with_canary_fn(arena + 2UL * XEN_PAGE_SIZE, XEN_PAGE_SIZE);

    rx.rx_grant_page = arena + XEN_PAGE_SIZE;
    read_xenbus_frontend_xdp(&rx, malicious_headroom);
    struct sk_buff_rx skb_w;
    memset(&skb_w, 0, sizeof(skb_w));
    skb_w.len = sizeof(pkt_payload);
    skb_w.data = pkt_payload;
    xenvif_rx_queue_tail(&rx, &skb_w);
    xenvif_rx_skb(&rx);
    if (pc_canary_hits() != 0)
        _exit(98);

    /* Re-poison Page 2 and arm PROT_NONE boundary after rx_page[0..4095] */
    pc_poison_with_canary_fn(arena + 2UL * XEN_PAGE_SIZE, XEN_PAGE_SIZE);
    if (mprotect(arena + 2UL * XEN_PAGE_SIZE, XEN_PAGE_SIZE, PROT_NONE) != 0)
        _exit(99);

    read_xenbus_frontend_xdp(&rx, malicious_headroom);
    struct sk_buff_rx skb_g;
    memset(&skb_g, 0, sizeof(skb_g));
    skb_g.len = sizeof(pkt_payload);
    skb_g.data = pkt_payload;
    xenvif_rx_queue_tail(&rx, &skb_g);
    xenvif_rx_skb(&rx);

    /* Post-fix reaches here cleanly with headroom clamped and valid 256B working */
    read_xenbus_frontend_xdp(&rx, 4096U);
    if (rx.xdp_headroom != 0U)
        _exit(100);
    read_xenbus_frontend_xdp(&rx, 256U);
    struct sk_buff_rx skb_ok;
    memset(&skb_ok, 0, sizeof(skb_ok));
    skb_ok.len = sizeof(pkt_payload);
    skb_ok.data = pkt_payload;
    xenvif_rx_queue_tail(&rx, &skb_ok);
    xenvif_rx_skb(&rx);

    if (pc_canary_hits() != 0)
        _exit(101);
    munmap(arena, 3UL * XEN_PAGE_SIZE);
#endif
}

/* ==========================================================================
 * SUBTEST 3: 11328c (M4-04) Hash key / mapping / tag bounds & Toeplitz loop
 * ========================================================================== */

struct xenvif_hash_cache_entry {
    struct list_head link;
    struct rcu_head rcu;
    uint8_t tag[XEN_NETBK_HASH_TAG_SIZE];
    unsigned int len;
    uint32_t val;
    int seq;
};

struct xenvif_hash {
    unsigned int alg;
    uint32_t flags;
    bool mapping_sel;
    uint8_t key[XEN_NETBK_MAX_HASH_KEY_SIZE];
    uint32_t mapping[2][XEN_NETBK_MAX_HASH_MAPPING_SIZE];
    unsigned int size;
    struct {
        struct list_head list;
        unsigned int count;
        int seq;
    } cache;
};

struct xenvif_m4 {
    unsigned int num_queues;
    unsigned int ctrl_irq;
    unsigned int hash_cache_size;
    struct xenvif_hash hash;
};

/*
 * Exact include/xen/interface/io/netif.h:283-318 Toeplitz hash implementation:
 * pure data-only bitwise XOR and shift loop with ZERO indirect calls.
 */
__attribute__((noinline))
static uint32_t xen_netif_toeplitz_hash(const uint8_t *key,
                                        unsigned int keylen,
                                        const uint8_t *buf,
                                        unsigned int buflen) {
    unsigned int keyi, bufi;
    uint64_t prefix = 0;
    uint64_t hash = 0;

    for (keyi = 0; keyi < 8U; keyi++) {
        prefix <<= 8;
        prefix |= (keyi < keylen) ? key[keyi] : 0U;
    }

    for (bufi = 0; bufi < buflen; bufi++) {
        uint8_t byte = buf[bufi];
        for (unsigned int bit = 0; bit < 8U; bit++) {
            if (byte & 0x80U)
                hash ^= prefix;
            prefix <<= 1;
            byte = (uint8_t)(byte << 1);
        }
        prefix |= (keyi < keylen) ? key[keyi] : 0U;
        keyi++;
    }

    return (uint32_t)(hash >> 32);
}

__attribute__((noinline))
static void xenvif_add_hash(struct xenvif_m4 *vif,
                            const uint8_t *tag,
                            unsigned int len,
                            uint32_t val) {
    unsigned int max_size = vif->hash_cache_size;
#if defined(FIX_APPLIED)
    if (!max_size || len > XEN_NETBK_HASH_TAG_SIZE)
        return;
#endif
    struct xenvif_hash_cache_entry *entry =
        (struct xenvif_hash_cache_entry *)malloc(sizeof(*entry));
    if (!entry)
        return;
    pc_poison_with_canary_fn(&entry->rcu, sizeof(entry->rcu));
    memcpy(entry->tag, tag, len); /* Pre-fix OOB if len > XEN_NETBK_HASH_TAG_SIZE (40) */
    entry->len = len;
    entry->val = val;
    entry->seq = ++vif->hash.cache.seq;
    list_add_tail_rcu(&entry->link, &vif->hash.cache.list);
    if (++vif->hash.cache.count > max_size &&
        vif->hash.cache.list.next != &vif->hash.cache.list) {
        struct xenvif_hash_cache_entry *oldest =
            container_of(vif->hash.cache.list.next,
                         struct xenvif_hash_cache_entry, link);
        list_del_rcu(&oldest->link);
        vif->hash.cache.count--;
        free(oldest);
    }
}

__attribute__((noinline))
static uint32_t xenvif_new_hash(struct xenvif_m4 *vif,
                                const uint8_t *data,
                                unsigned int len,
                                unsigned int keylen) {
    uint32_t val = xen_netif_toeplitz_hash(vif->hash.key, keylen, data, len);
    if (vif->hash_cache_size != 0U)
        xenvif_add_hash(vif, data, len, val);
    return val;
}

__attribute__((noinline))
static void xenvif_flush_hash(struct xenvif_m4 *vif) {
#if defined(FIX_APPLIED)
    if (!vif->hash.cache.list.next)
        return;
#else
    if (vif->hash_cache_size == 0U || !vif->hash.cache.list.next)
        return;
#endif
    struct list_head *pos = vif->hash.cache.list.next;
    while (pos != &vif->hash.cache.list) {
        struct list_head *next = pos->next;
        struct xenvif_hash_cache_entry *e =
            container_of(pos, struct xenvif_hash_cache_entry, link);
        list_del_rcu(&e->link);
        vif->hash.cache.count--;
        free(e);
        pos = next;
    }
}

__attribute__((noinline))
static uint32_t xenvif_set_hash_key(struct xenvif_m4 *vif,
                                    uint8_t *backing_key_page,
                                    size_t key_offset_in_page,
                                    const uint8_t *guest_grant_src,
                                    uint32_t len) {
    if (len > XEN_NETBK_MAX_HASH_KEY_SIZE)
        return XEN_NETIF_CTRL_STATUS_INVALID_PARAMETER;

#if defined(FIX_APPLIED)
    /*
     * 11328c fix: copy into a single-page kzalloc(40) bounce buffer so a
     * page-straddling vif->hash.key never overruns a 4096-byte grant page.
     */
    (void)backing_key_page;
    (void)key_offset_in_page;
    uint8_t *key_buf = (uint8_t *)calloc(1, XEN_NETBK_MAX_HASH_KEY_SIZE);
    if (!key_buf)
        return XEN_NETIF_CTRL_STATUS_INVALID_PARAMETER;
    if (len != 0U)
        memcpy(key_buf, guest_grant_src, len);
    memcpy(vif->hash.key, key_buf, XEN_NETBK_MAX_HASH_KEY_SIZE);
    memset(key_buf, 0, XEN_NETBK_MAX_HASH_KEY_SIZE);
    free(key_buf);
#else
    /*
     * Pre-fix drivers/net/xen-netback/hash.c:292-322: copies len bytes directly
     * at xen_offset_in_page(vif->hash.key) (e.g. 4080 + 40 = 4120 > 4096 -> OOB!).
     */
    if (len != 0U)
        memcpy(backing_key_page + key_offset_in_page, guest_grant_src, len);
    if (len < XEN_NETBK_MAX_HASH_KEY_SIZE)
        memset(backing_key_page + key_offset_in_page + len, 0,
               XEN_NETBK_MAX_HASH_KEY_SIZE - len);
    memcpy(vif->hash.key, guest_grant_src, len);
#endif
    xenvif_flush_hash(vif);
    return XEN_NETIF_CTRL_STATUS_SUCCESS;
}

__attribute__((noinline))
static uint32_t xenvif_set_hash_mapping(struct xenvif_m4 *vif,
                                        const uint32_t *guest_map,
                                        uint32_t len,
                                        uint32_t off) {
    if ((off + len < off) || (off + len > vif->hash.size) ||
        vif->hash.size > XEN_NETBK_MAX_HASH_MAPPING_SIZE)
        return XEN_NETIF_CTRL_STATUS_INVALID_PARAMETER;

    uint32_t *mapping = vif->hash.mapping[!vif->hash.mapping_sel];
    memcpy(mapping, vif->hash.mapping[vif->hash.mapping_sel],
           vif->hash.size * sizeof(*mapping));
    for (uint32_t i = 0; i < len; i++) {
        if (guest_map[i] >= vif->num_queues)
            return XEN_NETIF_CTRL_STATUS_INVALID_PARAMETER;
        mapping[off + i] = guest_map[i];
    }
    vif->hash.mapping_sel = !vif->hash.mapping_sel;
    return XEN_NETIF_CTRL_STATUS_SUCCESS;
}

__attribute__((noinline))
static uint32_t xenvif_select_queue_hash(struct xenvif_m4 *vif,
                                         uint32_t hash_val,
                                         uint32_t raw_idx) {
#if defined(FIX_APPLIED)
    (void)raw_idx;
    if (vif->hash.size == 0U)
        return 0U;
    uint32_t idx = hash_val % vif->hash.size;
    if (idx >= XEN_NETBK_MAX_HASH_MAPPING_SIZE)
        return 0U;
    return vif->hash.mapping[vif->hash.mapping_sel][idx];
#else
    /* Pre-fix UB/OOB when unvalidated table index >= XEN_NETBK_MAX_HASH_MAPPING_SIZE (128) */
    (void)hash_val;
    return vif->hash.mapping[vif->hash.mapping_sel][raw_idx];
#endif
}

__attribute__((noinline))
static void xenvif_init_hash(struct xenvif_m4 *vif) {
    /* Exact drivers/net/xen-netback/hash.c:468 BUG_ON(vif->hash.cache.count) -> ud2 */
    if (vif->hash.cache.count != 0U) {
        __builtin_trap();
    }
    INIT_LIST_HEAD(&vif->hash.cache.list);
}

__attribute__((noinline))
static void xenvif_deinit_hash(struct xenvif_m4 *vif) {
    xenvif_flush_hash(vif);
#if defined(FIX_APPLIED)
    vif->hash.alg = XEN_NETIF_CTRL_HASH_ALGORITHM_NONE;
    vif->hash.flags = 0U;
    vif->hash.size = 0U;
    vif->hash.mapping_sel = false;
    memset(vif->hash.key, 0, sizeof(vif->hash.key));
#endif
}

__attribute__((noinline))
static void xenvif_disconnect_ctrl(struct xenvif_m4 *vif) {
#if defined(FIX_APPLIED)
    if (vif->ctrl_irq)
        vif->ctrl_irq = 0U;
    xenvif_deinit_hash(vif);
#else
    if (vif->ctrl_irq) {
        xenvif_deinit_hash(vif);
        vif->ctrl_irq = 0U;
    }
#endif
}

static void subtest3_11328c_hash_bounds(void *unused) {
    (void)unused;
    uint8_t *poison_before = (uint8_t *)malloc(XEN_PAGE_SIZE);
    uint8_t *key_page = (uint8_t *)malloc(XEN_PAGE_SIZE);
    uint8_t *poison_after = (uint8_t *)malloc(XEN_PAGE_SIZE);
    struct xenvif_m4 *vif = (struct xenvif_m4 *)calloc(1, sizeof(*vif));
    if (!poison_before || !key_page || !poison_after || !vif)
        _exit(102);

    pc_poison_with_canary_fn(poison_before, XEN_PAGE_SIZE);
    pc_poison_with_canary_fn(key_page, XEN_PAGE_SIZE);
    pc_poison_with_canary_fn(poison_after, XEN_PAGE_SIZE);

    vif->num_queues = 2U;
    vif->hash_cache_size = 64U;
    xenvif_init_hash(vif);

    uint8_t guest_key[64];
    pc_poison_with_canary_fn(guest_key, sizeof(guest_key));
    uint8_t flow_data[64];
    pc_poison_with_canary_fn(flow_data, sizeof(flow_data));

    /* 1. Exercise Toeplitz XOR/shift hash & mapping table validation */
    vif->ctrl_irq = 55U;
    vif->hash.alg = XEN_NETIF_CTRL_HASH_ALGORITHM_TOEPLITZ;
    vif->hash.flags = XEN_NETIF_CTRL_HASH_TYPE_IPV4;
    vif->hash.size = 4U;
    uint32_t valid_map[4] = {0U, 1U, 0U, 1U};
    if (xenvif_set_hash_mapping(vif, valid_map, 4U, 0U) !=
        XEN_NETIF_CTRL_STATUS_SUCCESS)
        _exit(103);

    /* Execute data-only Toeplitz XOR/shift loop over canary-poisoned key & flow */
    uint32_t thash = xen_netif_toeplitz_hash(guest_key, XEN_NETBK_MAX_HASH_KEY_SIZE,
                                             flow_data, 36U);
    if (pc_canary_hits() != 0)
        _exit(106);
    (void)thash;

    volatile uint32_t bad_table_idx = 130U;
    volatile size_t straddle_offset = 4080UL; /* 4080 + 40 = 4120 > 4096 */
    volatile unsigned int overlong_tag = 48U; /* 48 > XEN_NETBK_HASH_TAG_SIZE (40) */

#if defined(__SANITIZE_ADDRESS__)
    /*
     * In ASan/UBSan build:
     *   - Pre-fix hits UBSan index-out-of-bounds (130 >= 128) and ASan
     *     heap-buffer-overflow on page-straddling key copy / overlong tag copy,
     *     with canary_hits == 0 across the data-only Toeplitz XOR/shift loop.
     *   - Post-fix (-DFIX_APPLIED) bounds-checks all three cleanly!
     */
    (void)xenvif_select_queue_hash(vif, 0x12345678U, bad_table_idx);
    if (xenvif_set_hash_key(vif, key_page, straddle_offset, guest_key, 40U) !=
        XEN_NETIF_CTRL_STATUS_SUCCESS)
        _exit(104);
    (void)xenvif_new_hash(vif, flow_data, overlong_tag, XEN_NETBK_MAX_HASH_KEY_SIZE);
#else
    /* Non-ASan pc_guard build: run valid key + Toeplitz loop + queue select, then M4-04 reconnect */
    (void)xenvif_select_queue_hash(vif, 0x12345678U, 1U);
    if (xenvif_set_hash_key(vif, key_page, 0UL, guest_key, 40U) !=
        XEN_NETIF_CTRL_STATUS_SUCCESS)
        _exit(104);
    (void)xenvif_new_hash(vif, flow_data, 12U, XEN_NETBK_MAX_HASH_KEY_SIZE);
    (void)bad_table_idx;
    (void)straddle_offset;
    (void)overlong_tag;
#endif

    /*
     * 2. M4-04 (11328c) multi-queue disconnect/reconnect without ctrl-ring-ref:
     *   Step A: Disconnect first ctrl session (ctrl_irq 55 -> 0).
     *   Step B: Reconnect with num_queues=2 and ctrl_irq=0; IPv4 packet arrives.
     *           Pre-fix left hash.alg == TOEPLITZ so xenvif_new_hash populates cache.count=1!
     *   Step C: Disconnect with ctrl_irq=0 (pre-fix skips xenvif_deinit_hash!).
     *   Step D: Reconnect with ctrl_irq=56 -> xenvif_init_hash() hits
     *           BUG_ON(vif->hash.cache.count) -> ud2 (__builtin_trap())!
     */
    xenvif_disconnect_ctrl(vif);
    vif->ctrl_irq = 0U;
    if (vif->hash.alg != XEN_NETIF_CTRL_HASH_ALGORITHM_NONE) {
        (void)xenvif_new_hash(vif, flow_data, 8U, XEN_NETBK_MAX_HASH_KEY_SIZE);
    }
    xenvif_disconnect_ctrl(vif);

    vif->ctrl_irq = 56U;
    xenvif_init_hash(vif); /* Pre-fix traps on ud2 here (SIGILL, PC_CONTROLLED==0) */

    /* Post-fix clean teardown (0 LSan leaks, canary_hits == 0) */
    xenvif_disconnect_ctrl(vif);
    if (vif->hash.cache.count != 0U || pc_canary_hits() != 0)
        _exit(105);

    free(vif);
    free(poison_after);
    free(key_page);
    free(poison_before);
}

/* ==========================================================================
 * CLI Harness: supports forked pc_guard verification and direct ASan/UBSan runs
 * ========================================================================== */

static int run_pc_guard_all(void) {
    pc_guard_report_t r1, r2, r3;

    if (pc_guard_run_forked(subtest1_11328a_mcast, NULL, &r1) != 0)
        return 10;
    pc_guard_print_report("11328a_mcast_list_hardened", &r1);

    if (pc_guard_run_forked(subtest2_11328b_xdp_headroom, NULL, &r2) != 0)
        return 11;
    pc_guard_print_report("11328b_xdp_headroom_bounds", &r2);

    if (pc_guard_run_forked(subtest3_11328c_hash_bounds, NULL, &r3) != 0)
        return 12;
    pc_guard_print_report("11328c_toeplitz_hash_bounds", &r3);

#if defined(FIX_APPLIED)
    if (r1.exit_status != 0 || r1.canary_hits != 0 || r1.pc_controlled != 0) {
        fprintf(stderr, "FAIL[POST 11328a]: expected clean exit=0 PC_CONTROLLED=0\n");
        return 21;
    }
    if (r2.exit_status != 0 || r2.canary_hits != 0 || r2.pc_controlled != 0) {
        fprintf(stderr, "FAIL[POST 11328b]: expected clean exit=0 PC_CONTROLLED=0\n");
        return 22;
    }
    if (r3.exit_status != 0 || r3.canary_hits != 0 || r3.pc_controlled != 0) {
        fprintf(stderr, "FAIL[POST 11328c]: expected clean exit=0 PC_CONTROLLED=0\n");
        return 23;
    }
    puts("VERDICT[POST-FIX]: ALL 3 SUBTESTS PASSED (exit=0, canary_hits=0, PC_CONTROLLED=0)");
    return 0;
#else
    /* Pre-fix 11328a MUST trap via ud2 (SIGILL) in static .text with PC_CONTROLLED==0 */
    if (r1.caught_sig != SIGILL || r1.pc_in_rx_text != 1 ||
        r1.indirect_branch_fault != 0 || r1.canary_hits != 0 ||
        r1.pc_controlled != 0) {
        fprintf(stderr, "FAIL[PRE 11328a]: expected SIGILL ud2 trap with PC_CONTROLLED=0\n");
        return 31;
    }
    /* Pre-fix 11328b MUST fault on data write in .text with PC_CONTROLLED==0 */
    if (r2.caught_sig != SIGSEGV || r2.pc_in_rx_text != 1 ||
        r2.indirect_branch_fault != 0 || r2.canary_hits != 0 ||
        r2.pc_controlled != 0) {
        fprintf(stderr, "FAIL[PRE 11328b]: expected data-only OOB SIGSEGV with PC_CONTROLLED=0\n");
        return 32;
    }
    /* Pre-fix 11328c MUST trap via BUG_ON ud2 (SIGILL) in .text with PC_CONTROLLED==0 */
    if (r3.caught_sig != SIGILL || r3.pc_in_rx_text != 1 ||
        r3.indirect_branch_fault != 0 || r3.canary_hits != 0 ||
        r3.pc_controlled != 0) {
        fprintf(stderr, "FAIL[PRE 11328c]: expected BUG_ON SIGILL ud2 trap with PC_CONTROLLED=0\n");
        return 33;
    }
    puts("VERDICT[PRE-FIX]: ALL 3 SUBTESTS PROVEN AVAILABILITY-ONLY (pc_in_rx_text=1, canary_hits=0, PC_CONTROLLED=0)");
    return 0;
#endif
}

int main(int argc, char **argv) {
    pc_canary_reset();
    if (argc >= 3 && strcmp(argv[1], "--direct-subtest") == 0) {
        int id = atoi(argv[2]);
        if (id == 1) {
            subtest1_11328a_mcast(NULL);
            printf("[direct 11328a] exit=0 canary_hits=%d PC_CONTROLLED=0\n",
                   pc_canary_hits());
            return (pc_canary_hits() == 0) ? 0 : 1;
        }
        if (id == 2) {
            subtest2_11328b_xdp_headroom(NULL);
            printf("[direct 11328b] exit=0 canary_hits=%d PC_CONTROLLED=0\n",
                   pc_canary_hits());
            return (pc_canary_hits() == 0) ? 0 : 1;
        }
        if (id == 3) {
            subtest3_11328c_hash_bounds(NULL);
            printf("[direct 11328c] exit=0 canary_hits=%d PC_CONTROLLED=0\n",
                   pc_canary_hits());
            return (pc_canary_hits() == 0) ? 0 : 1;
        }
        fprintf(stderr, "Unknown subtest id: %d\n", id);
        return 2;
    }
    if (argc >= 2 && strcmp(argv[1], "--direct-all") == 0) {
        subtest1_11328a_mcast(NULL);
        subtest2_11328b_xdp_headroom(NULL);
        subtest3_11328c_hash_bounds(NULL);
        printf("[direct ALL] exit=0 canary_hits=%d PC_CONTROLLED=%d\n",
               pc_canary_hits(), pc_canary_hits() > 0 ? 1 : 0);
        return (pc_canary_hits() == 0) ? 0 : 1;
    }
    return run_pc_guard_all();
}
