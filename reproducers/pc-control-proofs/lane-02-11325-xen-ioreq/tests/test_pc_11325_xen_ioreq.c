/*
 * Qubes OS 4.3.2 Cross-Boundary Program Counter (PC / RIP) Control Proof Suite
 * Lane 02: Upstream #11325 (XEN-419-M5-01) — Xen 4.19 ioreq GFN P2M Host-Page UAF
 *
 * Strictly non-weaponized defensive state-machine & PC-invariance harness:
 *   - Zero shellcode, zero ROP chains, zero hypercalls, zero live VM interaction.
 *   - Uses common/pc_guard.h (pc_canary_observer, pc_guard_run_forked).
 *   - Faithfully implements the Xen 4.19 ioreq + p2m + domheap page_alloc
 *     5-step lifecycle extracted from xen/common/ioreq.c,
 *     xen/arch/x86/hvm/ioreq.c, xen/arch/x86/mm/p2m.c, and xen/common/memory.c,
 *     with 11325-xen-419-ioreq-p2m-uaf.patch gated under #ifdef FIX_APPLIED.
 *
 * Build modes:
 *   Pre-fix  : gcc -O2 -g -Wall -Wextra -Werror test_pc_11325_xen_ioreq.c
 *   Post-fix : gcc -O2 -g -Wall -Wextra -Werror -DFIX_APPLIED test_pc_11325_xen_ioreq.c
 *   (+ -fsanitize=address,undefined in both modes)
 */

#include "../../common/pc_guard.h"

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

#if defined(__SANITIZE_ADDRESS__)
#include <sanitizer/asan_interface.h>
#elif defined(__has_feature)
#if __has_feature(address_sanitizer)
#include <sanitizer/asan_interface.h>
#endif
#endif

#ifndef ASAN_POISON_MEMORY_REGION
#define ASAN_POISON_MEMORY_REGION(addr, size)   ((void)(addr), (void)(size))
#define ASAN_UNPOISON_MEMORY_REGION(addr, size) ((void)(addr), (void)(size))
#endif

#define XEN_PAGE_SIZE              4096U
#define MAX_HOST_MFNS              8U
#define MAX_P2M_SLOTS              16U
#define MAX_NR_IOREQ_SERVERS       8U

#define LEGACY_IOREQ_GFN           0xfeff0UL
#define LEGACY_BUFIOREQ_GFN        0xfeff1UL
#define HVM_PARAM_IOREQ_PFN        5U
#define HVM_PARAM_BUFIOREQ_PFN     6U
#define NR_HVM_PARAMS              8U

#define HVM_IOREQSRV_BUFIOREQ_OFF    0U
#define HVM_IOREQSRV_BUFIOREQ_LEGACY 1U
#define HVM_IOREQSRV_BUFIOREQ_ATOMIC 2U

#define PGC_allocated              (1ULL << 63)
#define PGC_count_mask             ((1ULL << 56) - 1ULL)

#define PGT_none                   0U
#define PGT_writable_page          (1U << 28)
#define PGT_type_mask              (7U << 28)
#define PGT_count_mask             ((1U << 24) - 1U)

typedef struct { unsigned long gfn; } gfn_t;
typedef struct { unsigned long mfn; } mfn_t;
typedef uint16_t ioservid_t;

#define INVALID_GFN_RAW            (~0UL)
#define INVALID_MFN_RAW            (~0UL)
#define INVALID_GFN                ((gfn_t){ INVALID_GFN_RAW })
#define INVALID_MFN                ((mfn_t){ INVALID_MFN_RAW })

static inline gfn_t _gfn(unsigned long v) { gfn_t g = { v }; return g; }
static inline mfn_t _mfn(unsigned long v) { mfn_t m = { v }; return m; }
static inline unsigned long gfn_x(gfn_t g) { return g.gfn; }
static inline unsigned long mfn_x(mfn_t m) { return m.mfn; }
static inline bool gfn_eq(gfn_t a, gfn_t b) { return a.gfn == b.gfn; }
static inline bool mfn_eq(mfn_t a, mfn_t b) { return a.mfn == b.mfn; }

typedef enum {
    p2m_invalid = 0,
    p2m_ram_rw  = 1,
    p2m_mmio_dm = 2,
} p2m_type_t;

static inline bool p2m_is_ram(p2m_type_t t) { return t == p2m_ram_rw; }
static inline bool p2m_is_valid(p2m_type_t t) { return t == p2m_ram_rw; }

struct domain;
struct ioreq_server;

struct page_info {
    unsigned long mfn;
    uint64_t count_info;
    uint32_t type_info;
    struct domain *owner;
    bool on_freelist;
};

struct p2m_slot {
    bool in_use;
    unsigned long gfn;
    mfn_t mfn;
    p2m_type_t type;
};

struct ioreq_page {
    gfn_t gfn;
    struct page_info *page;
    void *va;
#ifdef FIX_APPLIED
    bool p2m_removed;
#endif
};

struct ioreq_server {
    struct domain *target;
    struct domain *emulator;
    struct ioreq_page ioreq;
    struct ioreq_page bufioreq;
    bool enabled;
    uint8_t bufioreq_handling;
    bool allocated;
};

#define HANDLE_BUFIOREQ(s) ((s)->bufioreq_handling != HVM_IOREQSRV_BUFIOREQ_OFF)

struct domain {
    uint16_t domain_id;
    bool is_hvm;
    bool is_dying;
    bool crashed;
    struct domain *stubdom; /* XSM_TARGET -> XSM_DM_PRIV device-model domain */
    unsigned long hvm_params[NR_HVM_PARAMS];
    uint32_t legacy_ioreq_mask;
    struct p2m_slot p2m[MAX_P2M_SLOTS];
    struct ioreq_server *ioreq_servers[MAX_NR_IOREQ_SERVERS];
};

/*
 * Benign simulated victim domain dispatch/callback page.
 * Models a cross-domain executable/callback page reclaimed from Xen's global
 * domheap (analogous to Trace 23's lab-assisted dom0 victim page, represented
 * without shellcode via a benign C callback pointer).
 */
struct victim_code_page {
    void (*entry)(void);
    uint64_t tag;
    uint8_t pad[XEN_PAGE_SIZE - sizeof(void (*)(void)) - sizeof(uint64_t)];
};

static uint8_t g_host_phys_ram[MAX_HOST_MFNS][XEN_PAGE_SIZE]
    __attribute__((aligned(4096)));
static struct page_info g_frame_table[MAX_HOST_MFNS];
static unsigned long g_domheap_freelist[MAX_HOST_MFNS];
static size_t g_domheap_free_top = 0;
static struct ioreq_server g_server_pool[MAX_NR_IOREQ_SERVERS];

static atomic_int g_default_victim_hits = 0;

__attribute__((noinline))
static void default_victim_entry(void) {
    atomic_fetch_add(&g_default_victim_hits, 1);
}

static void host_mm_reset(void) {
    g_domheap_free_top = 0;
    memset(g_server_pool, 0, sizeof(g_server_pool));
    for (size_t idx = 0; idx < MAX_HOST_MFNS; idx++) {
        /* Push in reverse so MFN 0 is popped first, LIFO on subsequent frees */
        unsigned long rev = (unsigned long)(MAX_HOST_MFNS - 1U - idx);
        ASAN_UNPOISON_MEMORY_REGION(g_host_phys_ram[idx], XEN_PAGE_SIZE);
        memset(g_host_phys_ram[idx], 0, XEN_PAGE_SIZE);
        memset(&g_frame_table[idx], 0, sizeof(g_frame_table[idx]));
        g_frame_table[idx].mfn = (unsigned long)idx;
        g_frame_table[idx].on_freelist = true;
        ASAN_POISON_MEMORY_REGION(g_host_phys_ram[idx], XEN_PAGE_SIZE);
        g_domheap_freelist[g_domheap_free_top++] = rev;
    }
}

static inline mfn_t page_to_mfn(const struct page_info *pg) {
    return _mfn(pg->mfn);
}

static inline void *mfn_to_virt(mfn_t mfn) {
    if (mfn_x(mfn) >= MAX_HOST_MFNS) {
        return NULL;
    }
    return (void *)g_host_phys_ram[mfn_x(mfn)];
}

static void free_domheap_page(struct page_info *pg) {
    pg->count_info = 0;
    pg->type_info = 0;
    pg->owner = NULL;
    pg->on_freelist = true;
    ASAN_POISON_MEMORY_REGION(g_host_phys_ram[pg->mfn], XEN_PAGE_SIZE);
    if (g_domheap_free_top < MAX_HOST_MFNS) {
        g_domheap_freelist[g_domheap_free_top++] = pg->mfn;
    }
}

static struct page_info *alloc_domheap_page(struct domain *owner) {
    if (g_domheap_free_top == 0) {
        return NULL;
    }
    unsigned long mfn_val = g_domheap_freelist[--g_domheap_free_top];
    struct page_info *pg = &g_frame_table[mfn_val];
    ASAN_UNPOISON_MEMORY_REGION(g_host_phys_ram[mfn_val], XEN_PAGE_SIZE);
    memset(g_host_phys_ram[mfn_val], 0, XEN_PAGE_SIZE);
    pg->on_freelist = false;
    pg->owner = owner;
    pg->count_info = (owner != NULL) ? (PGC_allocated | 1ULL) : 0ULL;
    pg->type_info = PGT_none;
    return pg;
}

static bool get_page(struct page_info *pg, const struct domain *d) {
    if (!pg || pg->on_freelist || pg->owner != d) {
        return false;
    }
    if ((pg->count_info & PGC_count_mask) == 0) {
        return false;
    }
    pg->count_info++;
    return true;
}

static void put_page(struct page_info *pg) {
    uint64_t cnt = pg->count_info & PGC_count_mask;
    if (cnt == 0) {
        abort();
    }
    pg->count_info--;
    if ((pg->count_info & PGC_count_mask) == 0) {
        free_domheap_page(pg);
    }
}

static void put_page_alloc_ref(struct page_info *pg) {
    if (pg->count_info & PGC_allocated) {
        pg->count_info &= ~PGC_allocated;
        put_page(pg);
    }
}

static bool get_page_type(struct page_info *pg, uint32_t type) {
    uint32_t cur_type = pg->type_info & PGT_type_mask;
    uint32_t cur_cnt = pg->type_info & PGT_count_mask;
    if (cur_cnt == 0) {
        pg->type_info = type | 1U;
        return true;
    }
    if (cur_type != type) {
        return false;
    }
    pg->type_info = type | (cur_cnt + 1U);
    return true;
}

static void put_page_type(struct page_info *pg) {
    uint32_t cur_cnt = pg->type_info & PGT_count_mask;
    if (cur_cnt == 0) {
        abort();
    }
    pg->type_info = (pg->type_info & PGT_type_mask) | (cur_cnt - 1U);
}

static void put_page_and_type(struct page_info *pg) {
    put_page_type(pg);
    put_page(pg);
}

static bool get_page_and_type(struct page_info *pg, const struct domain *d,
                              uint32_t type) {
    if (!get_page(pg, d)) {
        return false;
    }
    if (!get_page_type(pg, type)) {
        put_page(pg);
        return false;
    }
    return true;
}

static void clear_page(void *va) {
    if (va) {
        memset(va, 0, XEN_PAGE_SIZE);
    }
}

static void domain_crash(struct domain *d) {
    d->crashed = true;
    d->is_dying = true;
}

/* =========================================================================
 * Sparse P2M table (faithful to xen/arch/x86/mm/p2m.c)
 * ========================================================================= */

static struct p2m_slot *p2m_find_slot(struct domain *d, unsigned long gfn,
                                      bool alloc_if_missing) {
    struct p2m_slot *free_slot = NULL;
    for (size_t i = 0; i < MAX_P2M_SLOTS; i++) {
        if (d->p2m[i].in_use && d->p2m[i].gfn == gfn) {
            return &d->p2m[i];
        }
        if (!d->p2m[i].in_use && !free_slot) {
            free_slot = &d->p2m[i];
        }
    }
    if (alloc_if_missing && free_slot) {
        free_slot->in_use = true;
        free_slot->gfn = gfn;
        free_slot->mfn = INVALID_MFN;
        free_slot->type = p2m_invalid;
        return free_slot;
    }
    return NULL;
}

static mfn_t get_gfn_query(struct domain *d, unsigned long gfn,
                           p2m_type_t *p2mt) {
    struct p2m_slot *slot = p2m_find_slot(d, gfn, false);
    if (!slot || slot->type == p2m_invalid) {
        *p2mt = p2m_invalid;
        return INVALID_MFN;
    }
    *p2mt = slot->type;
    return slot->mfn;
}

static void put_gfn(struct domain *d, unsigned long gfn) {
    (void)d;
    (void)gfn;
}

static int p2m_add_page(struct domain *d, gfn_t gfn, mfn_t mfn,
                        unsigned int page_order, p2m_type_t t) {
    (void)page_order;
    struct p2m_slot *slot = p2m_find_slot(d, gfn_x(gfn), true);
    if (!slot) {
        return -ENOMEM;
    }
    slot->mfn = mfn;
    slot->type = t;
    return 0;
}

/* Faithful to xen/arch/x86/mm/p2m.c:p2m_remove_entry() */
static int p2m_remove_page(struct domain *d, gfn_t gfn, mfn_t mfn,
                           unsigned int page_order) {
    (void)page_order;
    struct p2m_slot *slot = p2m_find_slot(d, gfn_x(gfn), false);
    p2m_type_t cur_t = slot ? slot->type : p2m_invalid;
    mfn_t cur_mfn = slot ? slot->mfn : INVALID_MFN;

    if (p2m_is_valid(cur_t) &&
        (mfn_eq(mfn, INVALID_MFN) || !mfn_eq(mfn, cur_mfn))) {
        return -EILSEQ;
    }
    if (slot) {
        slot->mfn = INVALID_MFN;
        slot->type = p2m_invalid;
    }
    return 0;
}

/* =========================================================================
 * Xen helper ring & memory.c:guest_remove_page()
 * ========================================================================= */

static int prepare_ring_for_helper(struct domain *d, unsigned long gmfn,
                                   struct page_info **p_page, void **p_va) {
    p2m_type_t p2mt;
    mfn_t mfn = get_gfn_query(d, gmfn, &p2mt);
    if (!p2m_is_ram(p2mt) || mfn_eq(mfn, INVALID_MFN)) {
        put_gfn(d, gmfn);
        return -EINVAL;
    }
    struct page_info *pg = &g_frame_table[mfn_x(mfn)];
    if (!get_page_and_type(pg, d, PGT_writable_page)) {
        put_gfn(d, gmfn);
        return -EINVAL;
    }
    put_gfn(d, gmfn);
    *p_page = pg;
    *p_va = mfn_to_virt(mfn);
    return 0;
}

static void destroy_ring_for_helper(void **p_va, struct page_info *page) {
    *p_va = NULL;
    if (page) {
        put_page_and_type(page);
    }
}

/* Faithful to xen/common/memory.c:guest_remove_page() */
static int guest_remove_page(struct domain *d, unsigned long gmfn) {
    p2m_type_t p2mt;
    mfn_t mfn = get_gfn_query(d, gmfn, &p2mt);
    if (p2mt == p2m_invalid || p2mt == p2m_mmio_dm) {
        put_gfn(d, gmfn);
        return -ENOENT;
    }
    if (mfn_eq(mfn, INVALID_MFN) || mfn_x(mfn) >= MAX_HOST_MFNS) {
        put_gfn(d, gmfn);
        return -EINVAL;
    }
    struct page_info *page = &g_frame_table[mfn_x(mfn)];
    if (!get_page(page, d)) {
        put_gfn(d, gmfn);
        return -ENXIO;
    }
    int rc = p2m_remove_page(d, _gfn(gmfn), mfn, 0);
    if (!rc) {
        put_page_alloc_ref(page);
    }
    put_gfn(d, gmfn);
    put_page(page);
    return rc;
}

/* XENMEM_decrease_reservation (XSM_TARGET permits paired stubdomain) */
static int xenmem_decrease_reservation(struct domain *caller,
                                       struct domain *target,
                                       unsigned long gmfn) {
    if (caller != target && target->stubdom != caller && caller->domain_id != 0) {
        return -EPERM;
    }
    int rc = guest_remove_page(target, gmfn);
    return (rc == 0) ? 1 : rc; /* returns nr_done == 1 on success, like Xen */
}

/* =========================================================================
 * Xen 4.19 xen/arch/x86/hvm/ioreq.c & xen/common/ioreq.c state machine
 * (#ifdef FIX_APPLIED matches 11325-xen-419-ioreq-p2m-uaf.patch)
 * ========================================================================= */

static gfn_t hvm_alloc_legacy_ioreq_gfn(struct ioreq_server *s) {
    struct domain *d = s->target;
    for (unsigned int i = HVM_PARAM_IOREQ_PFN; i <= HVM_PARAM_BUFIOREQ_PFN; i++) {
        if (d->legacy_ioreq_mask & (1U << i)) {
            d->legacy_ioreq_mask &= ~(1U << i);
            return _gfn(d->hvm_params[i]);
        }
    }
    return INVALID_GFN;
}

static void hvm_free_ioreq_gfn(struct ioreq_server *s, gfn_t gfn) {
    struct domain *d = s->target;
    for (unsigned int i = HVM_PARAM_IOREQ_PFN; i <= HVM_PARAM_BUFIOREQ_PFN; i++) {
        if (gfn_eq(gfn, _gfn(d->hvm_params[i]))) {
            d->legacy_ioreq_mask |= (1U << i);
            return;
        }
    }
}

static void hvm_unmap_ioreq_gfn(struct ioreq_server *s, bool buf) {
    struct ioreq_page *iorp = buf ? &s->bufioreq : &s->ioreq;

    if (gfn_eq(iorp->gfn, INVALID_GFN)) {
        return;
    }

    destroy_ring_for_helper(&iorp->va, iorp->page);
    iorp->page = NULL;
#ifdef FIX_APPLIED
    iorp->p2m_removed = false;
#endif

    hvm_free_ioreq_gfn(s, iorp->gfn);
    iorp->gfn = INVALID_GFN;
}

static int hvm_map_ioreq_gfn(struct ioreq_server *s, bool buf) {
    struct domain *d = s->target;
    struct ioreq_page *iorp = buf ? &s->bufioreq : &s->ioreq;
    int rc;

    if (iorp->page) {
        if (gfn_eq(iorp->gfn, INVALID_GFN)) {
            return -EPERM;
        }
        return 0;
    }

    if (d->is_dying) {
        return -EINVAL;
    }

    iorp->gfn = hvm_alloc_legacy_ioreq_gfn(s);
    if (gfn_eq(iorp->gfn, INVALID_GFN)) {
        return -ENOMEM;
    }

    rc = prepare_ring_for_helper(d, gfn_x(iorp->gfn), &iorp->page, &iorp->va);
    if (rc) {
        hvm_unmap_ioreq_gfn(s, buf);
    }
    return rc;
}

static void hvm_remove_ioreq_gfn(struct ioreq_server *s, bool buf) {
    struct domain *d = s->target;
    struct ioreq_page *iorp = buf ? &s->bufioreq : &s->ioreq;

    if (gfn_eq(iorp->gfn, INVALID_GFN)) {
        return;
    }

#ifdef FIX_APPLIED
    p2m_type_t p2mt;
    mfn_t mfn = get_gfn_query(d, gfn_x(iorp->gfn), &p2mt);
    if (!p2m_is_ram(p2mt) ||
        !mfn_eq(mfn, page_to_mfn(iorp->page)) ||
        !(iorp->page->count_info & PGC_allocated)) {
        put_gfn(d, gfn_x(iorp->gfn));
        domain_crash(d);
        return;
    }

    int rc = p2m_remove_page(d, iorp->gfn, mfn, 0);
    put_gfn(d, gfn_x(iorp->gfn));
    if (rc) {
        domain_crash(d);
    } else {
        iorp->p2m_removed = true;
    }
#else
    if (p2m_remove_page(d, iorp->gfn, page_to_mfn(iorp->page), 0)) {
        domain_crash(d);
    }
#endif
    clear_page(iorp->va);
}

static int hvm_add_ioreq_gfn(struct ioreq_server *s, bool buf) {
    struct domain *d = s->target;
    struct ioreq_page *iorp = buf ? &s->bufioreq : &s->ioreq;
    int rc;

    if (gfn_eq(iorp->gfn, INVALID_GFN)) {
        return 0;
    }

#ifdef FIX_APPLIED
    if (!iorp->p2m_removed) {
        return 0;
    }
#endif

    clear_page(iorp->va);

#ifdef FIX_APPLIED
    iorp->p2m_removed = false;
    if (!(iorp->page->count_info & PGC_allocated)) {
        return -EINVAL;
    }
#endif

    rc = p2m_add_page(d, iorp->gfn, page_to_mfn(iorp->page), 0, p2m_ram_rw);
    return rc;
}

static int arch_ioreq_server_map_pages(struct ioreq_server *s) {
    int rc = hvm_map_ioreq_gfn(s, false);
    if (!rc && HANDLE_BUFIOREQ(s)) {
        rc = hvm_map_ioreq_gfn(s, true);
    }
    if (rc) {
        hvm_unmap_ioreq_gfn(s, false);
    }
    return rc;
}

static void arch_ioreq_server_unmap_pages(struct ioreq_server *s) {
    hvm_unmap_ioreq_gfn(s, true);
    hvm_unmap_ioreq_gfn(s, false);
}

static void arch_ioreq_server_enable(struct ioreq_server *s) {
    hvm_remove_ioreq_gfn(s, false);
    hvm_remove_ioreq_gfn(s, true);
}

static void arch_ioreq_server_disable(struct ioreq_server *s) {
    (void)hvm_add_ioreq_gfn(s, true);
    (void)hvm_add_ioreq_gfn(s, false);
}

static void ioreq_server_enable(struct ioreq_server *s) {
    if (s->enabled) {
        return;
    }
    arch_ioreq_server_enable(s);
    s->enabled = true;
}

static void ioreq_server_disable(struct ioreq_server *s) {
    if (!s->enabled) {
        return;
    }
    arch_ioreq_server_disable(s);
    s->enabled = false;
}

static void ioreq_server_deinit(struct ioreq_server *s) {
    arch_ioreq_server_unmap_pages(s);
}

static struct ioreq_server *get_ioreq_server(struct domain *d, ioservid_t id) {
    if (id >= MAX_NR_IOREQ_SERVERS) {
        return NULL;
    }
    return d->ioreq_servers[id];
}

/* Hypercall 1: XEN_DMOP_create_ioreq_server */
static int dmop_create_ioreq_server(struct domain *target,
                                    struct domain *emulator,
                                    uint8_t bufioreq_handling,
                                    ioservid_t *out_id) {
    if (bufioreq_handling > HVM_IOREQSRV_BUFIOREQ_ATOMIC) {
        return -EINVAL;
    }
    for (ioservid_t i = 1; i < MAX_NR_IOREQ_SERVERS; i++) {
        if (!target->ioreq_servers[i] && !g_server_pool[i].allocated) {
            struct ioreq_server *s = &g_server_pool[i];
            memset(s, 0, sizeof(*s));
            s->allocated = true;
            s->target = target;
            s->emulator = emulator;
            s->ioreq.gfn = INVALID_GFN;
            s->bufioreq.gfn = INVALID_GFN;
            s->bufioreq_handling = bufioreq_handling;
            target->ioreq_servers[i] = s;
            if (out_id) {
                *out_id = i;
            }
            return 0;
        }
    }
    return -ENOSPC;
}

/* Hypercall 2: XEN_DMOP_set_ioreq_server_state */
static int dmop_set_ioreq_server_state(struct domain *target,
                                       struct domain *emulator,
                                       ioservid_t id,
                                       bool enabled) {
    struct ioreq_server *s = get_ioreq_server(target, id);
    if (!s) {
        return -ENOENT;
    }
    if (s->emulator != emulator) {
        return -EPERM;
    }
    if (enabled) {
        ioreq_server_enable(s);
    } else {
        ioreq_server_disable(s);
    }
    return 0;
}

/* Hypercall 3: XEN_DMOP_get_ioreq_server_info */
static int dmop_get_ioreq_server_info(struct domain *target,
                                      struct domain *emulator,
                                      ioservid_t id,
                                      unsigned long *ioreq_gfn,
                                      unsigned long *bufioreq_gfn) {
    struct ioreq_server *s = get_ioreq_server(target, id);
    if (!s) {
        return -ENOENT;
    }
    if (s->emulator != emulator) {
        return -EPERM;
    }
    if (ioreq_gfn || bufioreq_gfn) {
#ifdef FIX_APPLIED
        if (s->enabled &&
            (!s->ioreq.page || (HANDLE_BUFIOREQ(s) && !s->bufioreq.page))) {
            return -EBUSY;
        }
#endif
        int rc = arch_ioreq_server_map_pages(s);
        if (rc) {
            return rc;
        }
    }
    if (ioreq_gfn) {
        *ioreq_gfn = gfn_x(s->ioreq.gfn);
    }
    if (HANDLE_BUFIOREQ(s) && bufioreq_gfn) {
        *bufioreq_gfn = gfn_x(s->bufioreq.gfn);
    }
    return 0;
}

/* Hypercall 5: XEN_DMOP_destroy_ioreq_server */
static int dmop_destroy_ioreq_server(struct domain *target,
                                     struct domain *emulator,
                                     ioservid_t id) {
    struct ioreq_server *s = get_ioreq_server(target, id);
    if (!s) {
        return -ENOENT;
    }
    if (s->emulator != emulator) {
        return -EPERM;
    }
    ioreq_server_disable(s);
    ioreq_server_deinit(s);
    target->ioreq_servers[id] = NULL;
    memset(s, 0, sizeof(*s));
    return 0;
}

/* =========================================================================
 * Inspection & Hardware EPT/P2M Guest Access Helpers
 * ========================================================================= */

static void setup_hvm_and_stubdom(struct domain *hvm,
                                  struct domain *stubdom,
                                  struct domain *victim_dom,
                                  struct page_info **out_initial_pg) {
    host_mm_reset();
    memset(hvm, 0, sizeof(*hvm));
    memset(stubdom, 0, sizeof(*stubdom));
    memset(victim_dom, 0, sizeof(*victim_dom));

    stubdom->domain_id = 2; /* e.g., sys-usb-dm */
    stubdom->is_hvm = false;

    hvm->domain_id = 3; /* e.g., sys-usb */
    hvm->is_hvm = true;
    hvm->stubdom = stubdom;
    hvm->hvm_params[HVM_PARAM_IOREQ_PFN] = LEGACY_IOREQ_GFN;
    hvm->hvm_params[HVM_PARAM_BUFIOREQ_PFN] = LEGACY_BUFIOREQ_GFN;
    hvm->legacy_ioreq_mask =
        (1U << HVM_PARAM_IOREQ_PFN) | (1U << HVM_PARAM_BUFIOREQ_PFN);

    victim_dom->domain_id = 0; /* lab-assisted victim domain (e.g., dom0/other qube) */
    victim_dom->is_hvm = false;

    /* Populate HVM legacy ioreq GFN 0xfeff0 -> MFN 0 as p2m_ram_rw */
    struct page_info *pg0 = alloc_domheap_page(hvm);
    if (!pg0 || pg0->mfn != 0) {
        abort();
    }
    if (p2m_add_page(hvm, _gfn(LEGACY_IOREQ_GFN), page_to_mfn(pg0), 0, p2m_ram_rw) != 0) {
        abort();
    }
    if (out_initial_pg) {
        *out_initial_pg = pg0;
    }
}

static int domain_probe_gfn_mapped(struct domain *d, unsigned long gfn) {
    p2m_type_t p2mt;
    mfn_t mfn = get_gfn_query(d, gfn, &p2mt);
    put_gfn(d, gfn);
    return (p2m_is_ram(p2mt) && !mfn_eq(mfn, INVALID_MFN)) ? 1 : 0;
}

/*
 * Returns 1 iff P2M[gfn] is still mapped p2m_ram_rw in domain d while the
 * underlying host physical MFN is freed, unallocated, or owned by another domain.
 */
static int domain_has_stale_p2m_mapping(struct domain *d, unsigned long gfn) {
    p2m_type_t p2mt;
    mfn_t mfn = get_gfn_query(d, gfn, &p2mt);
    put_gfn(d, gfn);
    if (!p2m_is_ram(p2mt) || mfn_eq(mfn, INVALID_MFN) || mfn_x(mfn) >= MAX_HOST_MFNS) {
        return 0;
    }
    const struct page_info *pg = &g_frame_table[mfn_x(mfn)];
    if (pg->on_freelist || !(pg->count_info & PGC_allocated) || pg->owner != d) {
        return 1;
    }
    return 0;
}

/*
 * Simulates an HVM guest physical memory write translated directly through the
 * HVM's hardware EPT/P2M entry at GFN (without consulting struct page_info
 * ownership, matching real CPU EPT hardware behavior).
 * Returns 0 on mapped p2m_ram_rw write, -EFAULT if GFN is unmapped in EPT/P2M.
 */
static int hvm_guest_p2m_write(struct domain *hvm, unsigned long gfn,
                               size_t offset, const void *src, size_t len) {
    if (offset + len > XEN_PAGE_SIZE) {
        return -EINVAL;
    }
    p2m_type_t p2mt;
    mfn_t mfn = get_gfn_query(hvm, gfn, &p2mt);
    put_gfn(hvm, gfn);
    if (p2mt != p2m_ram_rw || mfn_eq(mfn, INVALID_MFN)) {
        return -EFAULT;
    }
    uint8_t *kva = (uint8_t *)mfn_to_virt(mfn);
    if (!kva) {
        return -EFAULT;
    }
    memcpy(kva + offset, src, len);
    return 0;
}

static void run_victim_dispatch(void *ctx) {
    struct victim_code_page *vpage = (struct victim_code_page *)ctx;
    vpage->entry();
}

struct hypervisor_path_ctx {
    int create_rc;
    int enable_rc;
    int get_info_rc;
    int decrease_rc;
    int destroy_rc;
    unsigned long mapped_gfn;
    int stale_p2m;
};

static void run_ring_minus_1_hypercall_sequence(void *opaque) {
    struct hypervisor_path_ctx *c = (struct hypervisor_path_ctx *)opaque;
    struct domain hvm, stubdom, victim_dom;
    ioservid_t id = 0;
    setup_hvm_and_stubdom(&hvm, &stubdom, &victim_dom, NULL);

    c->create_rc = dmop_create_ioreq_server(
        &hvm, &stubdom, HVM_IOREQSRV_BUFIOREQ_OFF, &id);
    c->enable_rc = dmop_set_ioreq_server_state(&hvm, &stubdom, id, true);
    c->mapped_gfn = 0;
    c->get_info_rc = dmop_get_ioreq_server_info(
        &hvm, &stubdom, id, &c->mapped_gfn, NULL);
    c->decrease_rc = xenmem_decrease_reservation(
        &stubdom, &hvm, LEGACY_IOREQ_GFN);
    c->destroy_rc = dmop_destroy_ioreq_server(&hvm, &stubdom, id);
    c->stale_p2m = domain_has_stale_p2m_mapping(&hvm, LEGACY_IOREQ_GFN);
}

static struct victim_code_page *lab_reassign_victim_code_page(
    struct domain *victim_dom, unsigned long *out_mfn) {
    struct page_info *vpg = alloc_domheap_page(victim_dom);
    if (!vpg) {
        return NULL;
    }
    if (out_mfn) {
        *out_mfn = vpg->mfn;
    }
    struct victim_code_page *vpage =
        (struct victim_code_page *)mfn_to_virt(page_to_mfn(vpg));
    vpage->entry = default_victim_entry;
    vpage->tag = 0x56494354494d3031ULL; /* "VICTIM01" */
    return vpage;
}

#ifndef FIX_APPLIED
/* =========================================================================
 * PRE-FIX VERIFICATION:
 *   1) Ring -1 Xen hypervisor RIP itself is NEVER corrupted (PC_CONTROLLED=0).
 *   2) Stale P2M[0xfeff0] remains mapped p2m_ram_rw to freed MFN 0.
 *   3) Class D (lab-assisted cross-domain callback/code page alias): when lab
 *      allocator reassigns freed MFN 0 to victim_code_page, HVM write through
 *      P2M[0xfeff0] mutates victim_code_page->entry to &pc_canary_observer,
 *      yielding canary_hits == 1 and PC_CONTROLLED == 1 in victim domain.
 * ========================================================================= */
static int run_prefix_suite(bool probe_unreclaimed_asan_uaf) {
    printf("=== LANE-02 #11325 (XEN-419-M5-01) PRE-FIX SUITE ===\n");

    /* Part 1: Verify Ring -1 Xen hypervisor RIP invariance */
    struct hypervisor_path_ctx hctx;
    memset(&hctx, 0, sizeof(hctx));
    pc_guard_report_t hyp_rep;
    if (pc_guard_run_forked(run_ring_minus_1_hypercall_sequence, &hctx, &hyp_rep) != 0) {
        fprintf(stderr, "ERROR: pc_guard_run_forked failed on hypervisor sequence\n");
        return 2;
    }
    pc_guard_print_report("pre-fix:ring-minus-1-xen-hypervisor-rip", &hyp_rep);
    if (hyp_rep.exit_status != 0 || hyp_rep.pc_controlled != 0 || hyp_rep.canary_hits != 0) {
        fprintf(stderr, "INTERNAL_FAIL: Ring -1 hypervisor RIP unexpectedly perturbed\n");
        return 2;
    }
    printf("PRE_FIX_RING_MINUS_1_HYPERVISOR_RIP_CONTROLLED=%d\n", hyp_rep.pc_controlled);

    /* Part 2: Execute 5-hypercall Path A and verify stale P2M[0xfeff0] + Class D alias */
    struct domain hvm, stubdom, victim_dom;
    struct page_info *pg0 = NULL;
    ioservid_t id = 0;
    unsigned long ioreq_gfn = 0;

    setup_hvm_and_stubdom(&hvm, &stubdom, &victim_dom, &pg0);

    int rc_create = dmop_create_ioreq_server(
        &hvm, &stubdom, HVM_IOREQSRV_BUFIOREQ_OFF, &id);
    int rc_enable = dmop_set_ioreq_server_state(&hvm, &stubdom, id, true);
    int rc_info = dmop_get_ioreq_server_info(
        &hvm, &stubdom, id, &ioreq_gfn, NULL);
    int rc_dec = xenmem_decrease_reservation(
        &stubdom, &hvm, LEGACY_IOREQ_GFN);
    int rc_destroy = dmop_destroy_ioreq_server(&hvm, &stubdom, id);

    int probe_mapped = domain_probe_gfn_mapped(&hvm, LEGACY_IOREQ_GFN);
    int stale_mapped = domain_has_stale_p2m_mapping(&hvm, LEGACY_IOREQ_GFN);

    printf("[pre-fix:path-A] create=%d enable=%d get_info=%d(gfn=0x%lx) decrease=%d destroy=%d "
           "mfn0_on_freelist=%d PROBE_MAPPED=%d stale_p2m_mapped=%d\n",
           rc_create, rc_enable, rc_info, ioreq_gfn, rc_dec, rc_destroy,
           pg0->on_freelist ? 1 : 0, probe_mapped, stale_mapped);

    if (rc_create != 0 || rc_enable != 0 || rc_info != 0 ||
        ioreq_gfn != LEGACY_IOREQ_GFN || rc_dec != 1 || rc_destroy != 0 ||
        !pg0->on_freelist || probe_mapped != 1 || stale_mapped != 1) {
        fprintf(stderr, "INTERNAL_FAIL: pre-fix Path A did not reproduce stale P2M UAF state\n");
        return 2;
    }

    if (probe_unreclaimed_asan_uaf) {
        /* Optional diagnostic: writing before reclamation triggers ASan use-after-poison */
        uint64_t marker = 0x5a5a5a5a5a5a5a5aULL;
        (void)hvm_guest_p2m_write(&hvm, LEGACY_IOREQ_GFN, 0, &marker, sizeof(marker));
        return 1;
    }

    /* Lab-assisted reclamation: domheap allocates freed MFN 0 to victim_dom */
    unsigned long victim_mfn = INVALID_MFN_RAW;
    struct victim_code_page *vpage =
        lab_reassign_victim_code_page(&victim_dom, &victim_mfn);
    if (!vpage || victim_mfn != 0) {
        fprintf(stderr, "INTERNAL_FAIL: lab allocator did not reassign freed MFN 0\n");
        return 2;
    }

    int stale_after_reassign = domain_has_stale_p2m_mapping(&hvm, LEGACY_IOREQ_GFN);
    void (*canary_fn)(void) = &pc_canary_observer;
    int write_rc = hvm_guest_p2m_write(
        &hvm, LEGACY_IOREQ_GFN, offsetof(struct victim_code_page, entry),
        &canary_fn, sizeof(canary_fn));

    atomic_store(&g_default_victim_hits, 0);
    pc_guard_report_t vic_rep;
    if (pc_guard_run_forked(run_victim_dispatch, vpage, &vic_rep) != 0) {
        fprintf(stderr, "ERROR: pc_guard_run_forked failed on victim dispatch\n");
        return 2;
    }
    pc_guard_print_report("pre-fix:lab-assisted-victim-domain-dispatch", &vic_rep);

    printf("PRE_FIX_STALE_P2M_MAPPED=%d\n", stale_after_reassign);
    printf("PRE_FIX_HVM_WRITE_0xfeff0_RC=%d\n", write_rc);
    printf("PRE_FIX_VICTIM_MFN=%lu\n", victim_mfn);
    printf("PRE_FIX_VICTIM_CANARY_HITS=%d\n", vic_rep.canary_hits);
    printf("PRE_FIX_VICTIM_PC_CONTROLLED=%d\n", vic_rep.pc_controlled);
    printf("PRE_FIX_CLASS=Class_D_lab_assisted_cross_domain_pc_control_only_unassisted_not_demonstrated\n");

    if (stale_after_reassign != 1 || write_rc != 0 ||
        vic_rep.canary_hits != 1 || vic_rep.pc_controlled != 1) {
        fprintf(stderr, "INTERNAL_FAIL: pre-fix Class D canary redirection did not trigger\n");
        return 2;
    }

    /* Reset ASan poison cleanly before process exit */
    host_mm_reset();
    for (size_t idx = 0; idx < MAX_HOST_MFNS; idx++) {
        ASAN_UNPOISON_MEMORY_REGION(g_host_phys_ram[idx], XEN_PAGE_SIZE);
    }

    /* Pre-fix fails the cross-domain PC-isolation invariant -> exit 1 */
    printf("VERDICT_PRE_FIX=VULNERABLE_CLASS_D_CONFIRMED (exiting 1 for pre-fix->post-fix gate)\n");
    return 1;
}

#else /* FIX_APPLIED */

/* =========================================================================
 * POST-FIX VERIFICATION (-DFIX_APPLIED, 11325-xen-419-ioreq-p2m-uaf.patch):
 *   Tests all lifecycle orderings:
 *     - Path A         : create -> enable(1) -> get_info -> decrease -> destroy
 *     - Path B1        : create -> get_info -> decrease -> enable(1) -> destroy
 *     - Path B2 (race) : create -> get_info -> enable(1) -> [concurrent decrease clears PGC_allocated] -> destroy
 *     - Path B2 (seq)  : create -> get_info -> enable(1) -> decrease(-ENOENT) -> destroy -> decrease
 *     - Path B3        : create -> get_info -> decrease -> destroy (Trace 33 no-enable)
 *   Proves in ALL paths:
 *     stale_p2m_mapped == 0, PROBE_MAPPED == 0, write via 0xfeff0 rejected (-EFAULT),
 *     victim_code_page->entry untouched, canary_hits == 0, PC_CONTROLLED == 0.
 * ========================================================================= */

static int verify_postfix_no_alias(const char *label,
                                   struct domain *hvm,
                                   struct domain *victim_dom,
                                   unsigned long expected_victim_mfn) {
    int probe_mapped = domain_probe_gfn_mapped(hvm, LEGACY_IOREQ_GFN);
    int stale_mapped = domain_has_stale_p2m_mapping(hvm, LEGACY_IOREQ_GFN);

    unsigned long victim_mfn = INVALID_MFN_RAW;
    struct victim_code_page *vpage =
        lab_reassign_victim_code_page(victim_dom, &victim_mfn);
    if (!vpage || victim_mfn != expected_victim_mfn) {
        fprintf(stderr, "[%s] FAIL: unexpected victim_mfn=%lu (expected %lu)\n",
                label, victim_mfn, expected_victim_mfn);
        return -1;
    }

    void (*canary_fn)(void) = &pc_canary_observer;
    int write_rc = hvm_guest_p2m_write(
        hvm, LEGACY_IOREQ_GFN, offsetof(struct victim_code_page, entry),
        &canary_fn, sizeof(canary_fn));

    if (vpage->entry != default_victim_entry) {
        fprintf(stderr, "[%s] FAIL: victim_code_page->entry was mutated!\n", label);
        return -1;
    }

    atomic_store(&g_default_victim_hits, 0);
    pc_guard_report_t rep;
    if (pc_guard_run_forked(run_victim_dispatch, vpage, &rep) != 0) {
        fprintf(stderr, "[%s] ERROR: pc_guard_run_forked failed\n", label);
        return -1;
    }
    pc_guard_print_report(label, &rep);

    printf("[%s:summary] PROBE_MAPPED=%d stale_p2m_mapped=%d victim_mfn=%lu "
           "write_0xfeff0_rc=%d entry_untouched=%d canary_hits=%d PC_CONTROLLED=%d\n",
           label, probe_mapped, stale_mapped, victim_mfn, write_rc,
           (vpage->entry == default_victim_entry) ? 1 : 0,
           rep.canary_hits, rep.pc_controlled);

    if (probe_mapped != 0 || stale_mapped != 0 || write_rc != -EFAULT ||
        vpage->entry != default_victim_entry ||
        rep.exit_status != 0 || rep.canary_hits != 0 || rep.pc_controlled != 0) {
        return -1;
    }
    return 0;
}

static int run_postfix_suite(void) {
    printf("=== LANE-02 #11325 (XEN-419-M5-01) POST-FIX SUITE (-DFIX_APPLIED) ===\n");

    /* Check 0: Ring -1 Xen hypervisor RIP invariance under FIX_APPLIED */
    struct hypervisor_path_ctx hctx;
    memset(&hctx, 0, sizeof(hctx));
    pc_guard_report_t hyp_rep;
    if (pc_guard_run_forked(run_ring_minus_1_hypercall_sequence, &hctx, &hyp_rep) != 0 ||
        hyp_rep.exit_status != 0 || hyp_rep.pc_controlled != 0 || hyp_rep.canary_hits != 0) {
        fprintf(stderr, "FAIL: post-fix hypervisor RIP check failed\n");
        return 1;
    }
    pc_guard_print_report("post-fix:ring-minus-1-xen-hypervisor-rip", &hyp_rep);

    /* Path A: create -> enable(1) -> get_info (-EBUSY) -> decrease -> destroy */
    {
        struct domain hvm, stubdom, victim_dom;
        struct page_info *pg0 = NULL;
        ioservid_t id = 0;
        unsigned long gfn = 0;
        setup_hvm_and_stubdom(&hvm, &stubdom, &victim_dom, &pg0);

        int rc_create = dmop_create_ioreq_server(
            &hvm, &stubdom, HVM_IOREQSRV_BUFIOREQ_OFF, &id);
        int rc_enable = dmop_set_ioreq_server_state(&hvm, &stubdom, id, true);
        int rc_info = dmop_get_ioreq_server_info(&hvm, &stubdom, id, &gfn, NULL);
        int rc_dec = xenmem_decrease_reservation(&stubdom, &hvm, LEGACY_IOREQ_GFN);
        int rc_destroy = dmop_destroy_ioreq_server(&hvm, &stubdom, id);

        printf("[post-fix:Path-A] create=%d enable=%d get_info=%d decrease=%d destroy=%d\n",
               rc_create, rc_enable, rc_info, rc_dec, rc_destroy);
        if (rc_create != 0 || rc_enable != 0 || rc_info != -EBUSY ||
            rc_dec != 1 || rc_destroy != 0 || !pg0->on_freelist) {
            fprintf(stderr, "FAIL: Path A unexpected return codes\n");
            return 1;
        }
        if (verify_postfix_no_alias("post-fix:Path-A", &hvm, &victim_dom, 0UL) != 0) {
            return 1;
        }
    }

    /* Path B1: create -> get_info -> decrease -> enable(1) -> destroy */
    {
        struct domain hvm, stubdom, victim_dom;
        struct page_info *pg0 = NULL;
        ioservid_t id = 0;
        unsigned long gfn = 0;
        setup_hvm_and_stubdom(&hvm, &stubdom, &victim_dom, &pg0);

        int rc_create = dmop_create_ioreq_server(
            &hvm, &stubdom, HVM_IOREQSRV_BUFIOREQ_OFF, &id);
        int rc_info = dmop_get_ioreq_server_info(&hvm, &stubdom, id, &gfn, NULL);
        int rc_dec = xenmem_decrease_reservation(&stubdom, &hvm, LEGACY_IOREQ_GFN);
        int rc_enable = dmop_set_ioreq_server_state(&hvm, &stubdom, id, true);
        int rc_destroy = dmop_destroy_ioreq_server(&hvm, &stubdom, id);

        printf("[post-fix:Path-B1] create=%d get_info=%d(gfn=0x%lx) decrease=%d enable=%d "
               "destroy=%d target_crashed=%d\n",
               rc_create, rc_info, gfn, rc_dec, rc_enable, rc_destroy,
               hvm.crashed ? 1 : 0);
        if (rc_create != 0 || rc_info != 0 || gfn != LEGACY_IOREQ_GFN ||
            rc_dec != 1 || rc_enable != 0 || rc_destroy != 0 ||
            !hvm.crashed || !pg0->on_freelist) {
            fprintf(stderr, "FAIL: Path B1 unexpected return codes or state\n");
            return 1;
        }
        if (verify_postfix_no_alias("post-fix:Path-B1", &hvm, &victim_dom, 0UL) != 0) {
            return 1;
        }
    }

    /*
     * Path B2 (concurrent + sequential): create -> get_info -> enable(1) -> decrease -> destroy
     *   Sub-test B2a (concurrent race): enable(1) removes 0xfeff0 (p2m_removed=true),
     *     and a concurrent guest_remove_page() clears PGC_allocated on pg0 before
     *     destroy(). hvm_add_ioreq_gfn() checks !(iorp->page->count_info & PGC_allocated)
     *     and refuses to re-insert MFN 0 into P2M (-EINVAL), leaving 0xfeff0 unmapped!
     */
    {
        struct domain hvm, stubdom, victim_dom;
        struct page_info *pg0 = NULL;
        ioservid_t id = 0;
        unsigned long gfn = 0;
        setup_hvm_and_stubdom(&hvm, &stubdom, &victim_dom, &pg0);

        int rc_create = dmop_create_ioreq_server(
            &hvm, &stubdom, HVM_IOREQSRV_BUFIOREQ_OFF, &id);
        int rc_info = dmop_get_ioreq_server_info(&hvm, &stubdom, id, &gfn, NULL);
        int rc_enable = dmop_set_ioreq_server_state(&hvm, &stubdom, id, true);
        /* Simulate concurrent decrease_reservation having cleared PGC_allocated */
        put_page_alloc_ref(pg0);
        int rc_destroy = dmop_destroy_ioreq_server(&hvm, &stubdom, id);

        printf("[post-fix:Path-B2-race] create=%d get_info=%d(gfn=0x%lx) enable=%d "
               "concurrent_clear_PGC_allocated=1 destroy=%d\n",
               rc_create, rc_info, gfn, rc_enable, rc_destroy);
        if (rc_create != 0 || rc_info != 0 || gfn != LEGACY_IOREQ_GFN ||
            rc_enable != 0 || rc_destroy != 0 || !pg0->on_freelist) {
            fprintf(stderr, "FAIL: Path B2-race unexpected state\n");
            return 1;
        }
        if (verify_postfix_no_alias("post-fix:Path-B2-race", &hvm, &victim_dom, 0UL) != 0) {
            return 1;
        }
    }

    /*
     *   Sub-test B2b (strictly serialized): create -> get_info -> enable(1) ->
     *     decrease (returns -ENOENT because enable(1) already removed 0xfeff0 from P2M;
     *     write to 0xfeff0 while enabled fails with -EFAULT; stale_p2m_mapped == 0) ->
     *     destroy (restores hvm's still-allocated MFN 0, stale_p2m_mapped == 0) ->
     *     decrease (unmaps 0xfeff0 and frees MFN 0 cleanly) -> verify_postfix_no_alias.
     */
    {
        struct domain hvm, stubdom, victim_dom;
        struct page_info *pg0 = NULL;
        ioservid_t id = 0;
        unsigned long gfn = 0;
        setup_hvm_and_stubdom(&hvm, &stubdom, &victim_dom, &pg0);

        int rc_create = dmop_create_ioreq_server(
            &hvm, &stubdom, HVM_IOREQSRV_BUFIOREQ_OFF, &id);
        int rc_info = dmop_get_ioreq_server_info(&hvm, &stubdom, id, &gfn, NULL);
        int rc_enable = dmop_set_ioreq_server_state(&hvm, &stubdom, id, true);
        int rc_dec_while_enabled = xenmem_decrease_reservation(
            &stubdom, &hvm, LEGACY_IOREQ_GFN);
        void (*canary_fn)(void) = &pc_canary_observer;
        int write_while_enabled = hvm_guest_p2m_write(
            &hvm, LEGACY_IOREQ_GFN, 0, &canary_fn, sizeof(canary_fn));
        int stale_while_enabled = domain_has_stale_p2m_mapping(&hvm, LEGACY_IOREQ_GFN);

        int rc_destroy = dmop_destroy_ioreq_server(&hvm, &stubdom, id);
        int stale_after_destroy = domain_has_stale_p2m_mapping(&hvm, LEGACY_IOREQ_GFN);
        /* Once un-hidden by destroy, pg0 is still owned & allocated to hvm (not freed);
         * subsequent decrease_reservation cleanly unmaps 0xfeff0 and frees MFN 0. */
        int rc_dec_after_destroy = xenmem_decrease_reservation(
            &stubdom, &hvm, LEGACY_IOREQ_GFN);

        printf("[post-fix:Path-B2-serial] create=%d get_info=%d enable=%d "
               "dec_while_enabled=%d write_while_enabled=%d stale_while_enabled=%d "
               "destroy=%d stale_after_destroy=%d pg0_still_owned_before_2nd_dec=1 "
               "dec_after_destroy=%d\n",
               rc_create, rc_info, rc_enable, rc_dec_while_enabled,
               write_while_enabled, stale_while_enabled, rc_destroy,
               stale_after_destroy, rc_dec_after_destroy);

        if (rc_create != 0 || rc_info != 0 || rc_enable != 0 ||
            rc_dec_while_enabled != -ENOENT || write_while_enabled != -EFAULT ||
            stale_while_enabled != 0 || rc_destroy != 0 ||
            stale_after_destroy != 0 || rc_dec_after_destroy != 1 ||
            !pg0->on_freelist) {
            fprintf(stderr, "FAIL: Path B2-serial unexpected state\n");
            return 1;
        }
        if (verify_postfix_no_alias("post-fix:Path-B2-serial", &hvm, &victim_dom, 0UL) != 0) {
            return 1;
        }
    }

    /* Path B3 (Trace 33 no-enable path): create -> get_info -> decrease -> destroy */
    {
        struct domain hvm, stubdom, victim_dom;
        struct page_info *pg0 = NULL;
        ioservid_t id = 0;
        unsigned long gfn = 0;
        setup_hvm_and_stubdom(&hvm, &stubdom, &victim_dom, &pg0);

        int rc_create = dmop_create_ioreq_server(
            &hvm, &stubdom, HVM_IOREQSRV_BUFIOREQ_OFF, &id);
        int rc_info = dmop_get_ioreq_server_info(&hvm, &stubdom, id, &gfn, NULL);
        int rc_dec = xenmem_decrease_reservation(&stubdom, &hvm, LEGACY_IOREQ_GFN);
        int rc_destroy = dmop_destroy_ioreq_server(&hvm, &stubdom, id);

        printf("[post-fix:Path-B3-no-enable] create=%d get_info=%d decrease=%d destroy=%d\n",
               rc_create, rc_info, rc_dec, rc_destroy);
        if (rc_create != 0 || rc_info != 0 || rc_dec != 1 ||
            rc_destroy != 0 || !pg0->on_freelist) {
            fprintf(stderr, "FAIL: Path B3-no-enable unexpected state\n");
            return 1;
        }
        if (verify_postfix_no_alias("post-fix:Path-B3-no-enable", &hvm, &victim_dom, 0UL) != 0) {
            return 1;
        }
    }

    for (size_t idx = 0; idx < MAX_HOST_MFNS; idx++) {
        ASAN_UNPOISON_MEMORY_REGION(g_host_phys_ram[idx], XEN_PAGE_SIZE);
    }

    printf("POST_FIX_ALL_PATHS_STALE_P2M_MAPPED=0\n");
    printf("POST_FIX_ALL_PATHS_CANARY_HITS=0\n");
    printf("POST_FIX_ALL_PATHS_PC_CONTROLLED=0\n");
    printf("VERDICT_POST_FIX=ABSENCE_OF_STALE_P2M_AND_PC_CONTROL_PROVEN\n");
    return 0;
}
#endif /* FIX_APPLIED */

int main(int argc, char **argv) {
#ifndef FIX_APPLIED
    bool probe_uaf = false;
    for (int i = 1; i < argc; i++) {
        if (strcmp(argv[i], "--probe-unreclaimed-uaf") == 0) {
            probe_uaf = true;
        }
    }
    return run_prefix_suite(probe_uaf);
#else
    (void)argc;
    (void)argv;
    return run_postfix_suite();
#endif
}
