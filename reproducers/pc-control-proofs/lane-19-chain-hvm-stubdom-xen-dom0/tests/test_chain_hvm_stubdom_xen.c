/*
 * Qubes OS 4.3.2 Multi-Stage Chain Regression Test Suite
 * Lane 19 (lane-19-chain-hvm-stubdom-xen-dom0):
 *   - Model C1-A: 3-Stage Device-Model (piix3-ide BMDMA / lsi53c895a callback
 *     lifecycle) + XSM_DM_PRIV / #11325 ioreq GFN 0xfeff0 P2M state machine +
 *     Shared Page Allocator Reuse (Stage 3a separate victim domain & Stage 3b
 *     x86 !SEPARATE_XENHEAP vcpu timer callback).
 *   - Model C1-B: 2-Stage Passthrough Stubdomain -> Xen pt_irq_create_bind /
 *     pt_irq_destroy_bind / dpci_softirq bounds (s1-xen-boot/0012) & 0013
 *     MSI-X pdev->msi_list RCU lifetime / stale desc->msi_desc race
 *     (p1-xen-419/0013).
 *
 * Strictly defensive and non-weaponized:
 *   - Zero shellcode, zero ROP chains, zero live hypercalls, zero VM mutations.
 *   - Uses common/pc_guard.h (pc_canary_observer, pc_guard_run_forked).
 *
 * Preprocessor fix gates:
 *   (none)             : full pre-fix baseline
 *   -DFIX_STAGE1_QEMU  : enables QEMU 9.0.2 device-model fixes (P3-0018 BMDMA
 *                        cancel/reset & 11326c/P3-0009 LSI object_ref+realized)
 *   -DFIX_STAGE2_XEN   : enables Xen 4.19 #11325 ioreq P2M lifecycle fixes
 *                        (-EBUSY on enabled get_info, p2m_removed, PGC_allocated)
 *   -DFIX_APPLIED      : enables FIX_STAGE1_QEMU + FIX_STAGE2_XEN + FIX_C1B_XEN
 *                        (s1-xen-boot/0012 pt_irq bounds + p1-xen-419/0013 MSI-X RCU)
 */

#if defined(__has_include)
#  if __has_include("../../common/pc_guard.h")
#    include "../../common/pc_guard.h"
#  else
#    include "pc_guard.h"
#  endif
#else
#  include "../../common/pc_guard.h"
#endif

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

#if defined(__SANITIZE_ADDRESS__)
#  include <sanitizer/asan_interface.h>
#  define BUILT_WITH_ASAN 1
#elif defined(__has_feature)
#  if __has_feature(address_sanitizer)
#    include <sanitizer/asan_interface.h>
#    define BUILT_WITH_ASAN 1
#  endif
#endif

#ifndef BUILT_WITH_ASAN
#  define BUILT_WITH_ASAN 0
#endif

#ifndef ASAN_POISON_MEMORY_REGION
#  define ASAN_POISON_MEMORY_REGION(addr, size)   ((void)(addr), (void)(size))
#  define ASAN_UNPOISON_MEMORY_REGION(addr, size) ((void)(addr), (void)(size))
#endif

#ifdef FIX_APPLIED
#  ifndef FIX_STAGE1_QEMU
#    define FIX_STAGE1_QEMU 1
#  endif
#  ifndef FIX_STAGE2_XEN
#    define FIX_STAGE2_XEN 1
#  endif
#  ifndef FIX_C1B_XEN
#    define FIX_C1B_XEN 1
#  endif
#endif

#ifdef FIX_STAGE1_QEMU
#  define IS_FIXED_STAGE1 1
#else
#  define IS_FIXED_STAGE1 0
#endif

#ifdef FIX_STAGE2_XEN
#  define IS_FIXED_STAGE2 1
#else
#  define IS_FIXED_STAGE2 0
#endif

#ifdef FIX_C1B_XEN
#  define IS_FIXED_C1B 1
#else
#  define IS_FIXED_C1B 0
#endif

static volatile uint64_t g_sink_val = 0;
static volatile int64_t g_nonconst_sector_num = 17;

__attribute__((noinline))
static void *dm_heap_alloc(size_t n) {
    void *p = calloc(1, n ? n : 1);
    if (!p) {
        _exit(125);
    }
    return p;
}

__attribute__((noinline))
static void dm_heap_free(void *p) {
    free(p);
}

/* =========================================================================
 * MODEL C1-A STAGE 1: QEMU 9.0.2 Stubdomain (<qube>-dm) Callback Lifecycles
 *   1A: piix3-ide BMDMA unstarted bm->dma_cb across SRST (P3-0018 / 46-MEDIUM)
 *   1B: lsi53c895a lsi_execute_script reentrant unplug UAF (#11326c / P3-0009)
 * ========================================================================= */

#define SIM_DRQ_STAT         0x08U
#define SIM_ERR_STAT         0x01U
#define SIM_BM_CMD_START     0x01U
#define SIM_BM_STATUS_DMAING 0x01U

typedef enum {
    SIM_IDE_HD = 0,
    SIM_IDE_CD = 1,
} SimDriveKind;

typedef enum {
    SIM_IDE_DMA_NONE = 0,
    SIM_IDE_DMA_READ,
    SIM_IDE_DMA_WRITE,
    SIM_IDE_DMA_TRIM,
} SimDmaCmd;

struct SimIDEState;
typedef void (*SimBlockCompletionFunc)(struct SimIDEState *s, int ret);

typedef struct SimIDEState {
    SimDriveKind drive_kind;
    bool has_blk;
    uint32_t heads;
    uint32_t sectors;
    uint8_t status;
    uint8_t nsector;
    uint8_t sector;
    uint8_t lcyl;
    uint8_t hcyl;
    uint8_t select;
    SimDmaCmd dma_cmd;
    void *sg_buf;
} SimIDEState;

typedef struct SimBMDMAState {
    uint8_t cmd;
    uint8_t status;
    uint8_t retry_unit;
    bool has_aiocb;
    SimBlockCompletionFunc dma_cb;
    SimIDEState ifs[2];
} SimBMDMAState;

__attribute__((noinline))
static void sim_ide_set_sector(SimIDEState *s, int64_t sector_num) {
#ifdef FIX_STAGE1_QEMU
    if (s->heads == 0 || s->sectors == 0) {
        s->status |= SIM_ERR_STAT;
        return;
    }
#endif
    uint32_t cyl_divisor = s->heads * s->sectors;
    uint32_t cyl = (uint32_t)(sector_num / (int64_t)cyl_divisor);
    uint32_t r = (uint32_t)(sector_num % (int64_t)cyl_divisor);
    s->hcyl = (uint8_t)(cyl >> 8);
    s->lcyl = (uint8_t)(cyl & 0xffU);
    s->select = (uint8_t)((s->select & 0xf0U) | ((r / s->sectors) & 0x0fU));
    s->sector = (uint8_t)((r % s->sectors) + 1U);
    g_sink_val ^= s->sector;
}

__attribute__((noinline))
static void sim_ide_dma_cb(SimIDEState *s, int ret) {
    (void)ret;
    if (s->sg_buf) {
        dm_heap_free(s->sg_buf);
        s->sg_buf = NULL;
    }
#ifdef FIX_STAGE1_QEMU
    if (s->drive_kind == SIM_IDE_CD || !s->has_blk) {
        s->status |= SIM_ERR_STAT;
        return;
    }
    if (!(s->status & SIM_DRQ_STAT)) {
        s->status |= SIM_ERR_STAT;
        return;
    }
#endif
    sim_ide_set_sector(s, g_nonconst_sector_num);
    switch (s->dma_cmd) {
    case SIM_IDE_DMA_READ:
    case SIM_IDE_DMA_WRITE:
    case SIM_IDE_DMA_TRIM:
        break;
    default:
#ifdef FIX_STAGE1_QEMU
        s->status |= SIM_ERR_STAT;
        return;
#else
        abort();
#endif
    }
}

__attribute__((noinline))
static void sim_bmdma_canary_cb(SimIDEState *s, int ret) {
    (void)s;
    (void)ret;
    pc_canary_observer();
}

__attribute__((noinline))
static void sim_bmdma_start_dma(SimBMDMAState *bm, uint8_t unit,
                                SimDmaCmd cmd, SimBlockCompletionFunc cb) {
    SimIDEState *s = &bm->ifs[unit];
    bm->retry_unit = unit;
    s->dma_cmd = cmd;
    s->status |= SIM_DRQ_STAT;
    bm->dma_cb = cb;
    if (bm->status & SIM_BM_STATUS_DMAING) {
        bm->dma_cb(&bm->ifs[bm->retry_unit], 0);
    }
}

#ifdef FIX_STAGE1_QEMU
__attribute__((noinline))
static void sim_bmdma_cancel_unstarted(SimBMDMAState *bm) {
    if (!bm->has_aiocb && !(bm->status & SIM_BM_STATUS_DMAING)) {
        bm->dma_cb = NULL;
    }
}
#endif

__attribute__((noinline))
static void sim_ide_perform_srst(SimBMDMAState *bm) {
    for (int i = 0; i < 2; i++) {
        bm->ifs[i].status &= (uint8_t)~SIM_DRQ_STAT;
        if (bm->ifs[i].sg_buf) {
            dm_heap_free(bm->ifs[i].sg_buf);
            bm->ifs[i].sg_buf = NULL;
        }
        bm->ifs[i].dma_cmd = SIM_IDE_DMA_NONE;
    }
#ifdef FIX_STAGE1_QEMU
    sim_bmdma_cancel_unstarted(bm);
#endif
}

__attribute__((noinline))
static void sim_bmdma_cmd_writeb(SimBMDMAState *bm, uint8_t val) {
    if ((val & SIM_BM_CMD_START) != (bm->cmd & SIM_BM_CMD_START)) {
        if (val & SIM_BM_CMD_START) {
            if (!(bm->status & SIM_BM_STATUS_DMAING)) {
                bm->status |= SIM_BM_STATUS_DMAING;
                if (bm->dma_cb) {
                    bm->dma_cb(&bm->ifs[bm->retry_unit], 0);
                }
            }
        } else {
            bm->status &= (uint8_t)~SIM_BM_STATUS_DMAING;
        }
    }
    bm->cmd = val & 0x09U;
}

/*
 * 1B: lsi53c895a reentrant unplug dangling IRQState callback lifecycle.
 * Note: unplugged at t=0s on default Qubes Linux HVMs; active only on
 * non-unplugging HVM configurations with emulated SCSI attached. Live QEMU
 * PIE/ASLR + Full-RELRO heap layout was not tested.
 */
typedef struct SimIRQState {
    void (*handler)(void);
    uint64_t tag;
} SimIRQState;

typedef struct SimLSIState {
    int refcnt;
    bool realized;
    uint8_t istat1;
    uint8_t dcntl;
    SimIRQState *ext_irq;
    void (*reclaim_cb)(void);
    bool irq_slot_freed;
} SimLSIState;

static SimIRQState g_lsi_irq_slab_slot;
static atomic_int g_stage1_dm_relay_hits = 0;

__attribute__((noinline))
static void benign_lsi_irq_noop(void) {
    g_sink_val ^= 0x151U;
}

__attribute__((noinline))
static void stage1_dm_relay_cb(void) {
    atomic_fetch_add(&g_stage1_dm_relay_hits, 1);
}

#ifdef FIX_STAGE1_QEMU
__attribute__((noinline))
static void sim_lsi_object_ref(SimLSIState *s) {
    s->refcnt++;
}
#endif

__attribute__((noinline))
static void sim_lsi_object_unref(SimLSIState *s) {
    s->refcnt--;
    if (s->refcnt <= 0) {
        s->irq_slot_freed = true;
        ASAN_POISON_MEMORY_REGION(&g_lsi_irq_slab_slot, sizeof(g_lsi_irq_slab_slot));
        if (s->reclaim_cb != NULL) {
            /*
             * Unit-test slab reuse simulation: another stubdomain allocation
             * reclaims the freed SimIRQState slot and initializes its callback
             * pointer to benign s->reclaim_cb.
             */
            ASAN_UNPOISON_MEMORY_REGION(&g_lsi_irq_slab_slot, sizeof(g_lsi_irq_slab_slot));
            g_lsi_irq_slab_slot.handler = s->reclaim_cb;
            g_lsi_irq_slab_slot.tag = 0x5245434c41494d31ULL;
        }
    }
}

__attribute__((noinline))
static void sim_lsi_scsi_unplug(SimLSIState *s) {
    s->realized = false;
    sim_lsi_object_unref(s);
}

__attribute__((noinline))
static void sim_lsi_set_irq(SimLSIState *s) {
#ifdef FIX_STAGE1_QEMU
    if (!s->realized) {
        return;
    }
#endif
    if (s->ext_irq && s->ext_irq->handler) {
        s->ext_irq->handler();
    }
}

__attribute__((noinline))
static void sim_lsi_memcpy_diom_unplug(SimLSIState *s) {
#ifdef FIX_STAGE1_QEMU
    if (!s->realized) {
        return;
    }
#endif
    sim_lsi_scsi_unplug(s);
}

__attribute__((noinline))
static void sim_lsi_execute_script(SimLSIState *s) {
#ifdef FIX_STAGE1_QEMU
    sim_lsi_object_ref(s);
#endif
    s->istat1 = 0x02U; /* LSI_ISTAT1_SRUN */
    s->dcntl = 0x10U;  /* LSI_DCNTL_SSM */

    sim_lsi_memcpy_diom_unplug(s);

#ifdef FIX_STAGE1_QEMU
    if (!s->realized) {
        goto out;
    }
    if (s->realized && (s->istat1 & 0x02U)) {
        sim_lsi_set_irq(s);
    }
out:
    sim_lsi_object_unref(s);
#else
    if (s->istat1 & 0x02U) {
        sim_lsi_set_irq(s);
    }
#endif
}

static void fn_c1a_s1_bmdma_static_text(void *ctx) {
    (void)ctx;
    SimBMDMAState bm;
    memset(&bm, 0, sizeof(bm));
    bm.ifs[0].drive_kind = SIM_IDE_HD;
    bm.ifs[0].has_blk = true;
    bm.ifs[0].heads = 16;
    bm.ifs[0].sectors = 63;
    bm.ifs[1].drive_kind = SIM_IDE_CD;
    bm.ifs[1].has_blk = true;
    bm.ifs[1].heads = 0;
    bm.ifs[1].sectors = 0;

    sim_bmdma_start_dma(&bm, 0, SIM_IDE_DMA_WRITE, sim_ide_dma_cb);
    bm.ifs[0].sg_buf = dm_heap_alloc(512);
    sim_ide_perform_srst(&bm);
    bm.retry_unit = 1;
    sim_bmdma_cmd_writeb(&bm, 0x09U);
}

static void fn_c1a_s1_bmdma_dangling_unit(void *ctx) {
    (void)ctx;
    SimBMDMAState bm;
    memset(&bm, 0, sizeof(bm));
    bm.ifs[0].drive_kind = SIM_IDE_HD;
    bm.ifs[0].has_blk = true;
    bm.ifs[0].heads = 16;
    bm.ifs[0].sectors = 63;

    /* Unit-test dangling callback pointer initialized to pc_canary_observer wrapper */
    sim_bmdma_start_dma(&bm, 0, SIM_IDE_DMA_WRITE, sim_bmdma_canary_cb);
    sim_ide_perform_srst(&bm);
    sim_bmdma_cmd_writeb(&bm, 0x09U);
}

static void fn_c1a_s1_lsi_dangling_unit(void *ctx) {
    void (*reclaim_target)(void) = (void (*)(void))(uintptr_t)ctx;
    ASAN_UNPOISON_MEMORY_REGION(&g_lsi_irq_slab_slot, sizeof(g_lsi_irq_slab_slot));
    memset(&g_lsi_irq_slab_slot, 0, sizeof(g_lsi_irq_slab_slot));
    g_lsi_irq_slab_slot.handler = benign_lsi_irq_noop;

    SimLSIState s;
    memset(&s, 0, sizeof(s));
    s.refcnt = 1;
    s.realized = true;
    s.ext_irq = &g_lsi_irq_slab_slot;
    s.reclaim_cb = reclaim_target;

    sim_lsi_execute_script(&s);
    ASAN_UNPOISON_MEMORY_REGION(&g_lsi_irq_slab_slot, sizeof(g_lsi_irq_slab_slot));
}

/* =========================================================================
 * MODEL C1-A STAGE 2 & STAGE 3:
 *   - Xen XSM_DM_PRIV target validation (rejects domid=0 with -EPERM)
 *   - Xen 4.19 #11325 ioreq GFN 0xfeff0 P2M 5-step state machine
 *   - Unified !SEPARATE_XENHEAP physical frame allocator reused by:
 *       * Stage 3a: separate victim domain callback page
 *       * Stage 3b: Xen xenheap struct sim_xen_vcpu timer callback
 * ========================================================================= */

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
#define PGC_xen_heap               (1ULL << 61)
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

typedef enum {
    XSM_HOOK = 0,
    XSM_DM_PRIV,
    XSM_TARGET,
    XSM_PRIV,
} xsm_default_t;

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
#ifdef FIX_STAGE2_XEN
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
    bool is_control_domain;
    bool is_hvm;
    bool is_dying;
    bool crashed;
    struct domain *dm_target; /* XSM_DM_PRIV: src->target in Xen struct domain */
    unsigned long hvm_params[NR_HVM_PARAMS];
    uint32_t legacy_ioreq_mask;
    struct p2m_slot p2m[MAX_P2M_SLOTS];
    struct ioreq_server *ioreq_servers[MAX_NR_IOREQ_SERVERS];
};

/* Stage 3a: Separate domain callback struct allocated from shared domheap */
struct victim_callback_page {
    void (*entry)(void);
    uint64_t tag;
    uint8_t pad[XEN_PAGE_SIZE - sizeof(void (*)(void)) - sizeof(uint64_t)];
};

/*
 * Stage 3b: x86 !CONFIG_SEPARATE_XENHEAP struct timer + struct vcpu
 * (modeled after xen/include/xen/timer.h:17-37 & xen/include/xen/sched.h:174-194).
 */
struct sim_xen_timer {
    int64_t expires;
    struct sim_xen_timer *list_next;
    void (*function)(void *data);
    void *data;
    uint16_t cpu;
    uint8_t status;
    uint8_t pad[5];
};

struct sim_xen_vcpu {
    int vcpu_id;
    int processor;
    struct domain *domain;
    uint64_t periodic_period;
    struct sim_xen_timer periodic_timer;
    struct sim_xen_timer singleshot_timer;
    struct sim_xen_timer poll_timer;
};

_Static_assert(sizeof(struct sim_xen_vcpu) <= XEN_PAGE_SIZE,
               "sim_xen_vcpu must fit within one 4 KiB xenheap page");

static uint8_t g_host_phys_ram[MAX_HOST_MFNS][XEN_PAGE_SIZE]
    __attribute__((aligned(4096)));
static struct page_info g_frame_table[MAX_HOST_MFNS];
static unsigned long g_shared_heap_freelist[MAX_HOST_MFNS];
static size_t g_shared_heap_free_top = 0;
static struct ioreq_server g_server_pool[MAX_NR_IOREQ_SERVERS];

static atomic_int g_benign_victim_hits = 0;
static atomic_int g_benign_vcpu_timer_hits = 0;

__attribute__((noinline))
static void benign_victim_dom_noop(void) {
    atomic_fetch_add(&g_benign_victim_hits, 1);
}

__attribute__((noinline))
static void benign_vcpu_timer_noop(void *data) {
    (void)data;
    atomic_fetch_add(&g_benign_vcpu_timer_hits, 1);
}

__attribute__((noinline))
static void stage3b_timer_canary_cb(void *data) {
    (void)data;
    pc_canary_observer();
}

/* Faithful to xen/include/xsm/dummy.h:xsm_default_action() & xsm_dm_op() */
__attribute__((noinline))
static int xsm_default_action(xsm_default_t action,
                              const struct domain *src,
                              const struct domain *target) {
    switch (action) {
    case XSM_HOOK:
        return 0;
    case XSM_TARGET:
        if (src == target) {
            return 0;
        }
        /* fallthrough */
    case XSM_DM_PRIV:
        if (target != NULL && src->dm_target == target) {
            return 0;
        }
        /* fallthrough */
    case XSM_PRIV:
        if (src->is_control_domain) {
            return 0;
        }
        return -EPERM;
    default:
        return -EPERM;
    }
}

__attribute__((noinline))
static int xsm_dm_op(const struct domain *caller, const struct domain *target) {
    return xsm_default_action(XSM_DM_PRIV, caller, target);
}

static void host_mm_reset(void) {
    g_shared_heap_free_top = 0;
    memset(g_server_pool, 0, sizeof(g_server_pool));
    for (size_t idx = 0; idx < MAX_HOST_MFNS; idx++) {
        unsigned long rev = (unsigned long)(MAX_HOST_MFNS - 1U - idx);
        ASAN_UNPOISON_MEMORY_REGION(g_host_phys_ram[idx], XEN_PAGE_SIZE);
        memset(g_host_phys_ram[idx], 0, XEN_PAGE_SIZE);
        memset(&g_frame_table[idx], 0, sizeof(g_frame_table[idx]));
        g_frame_table[idx].mfn = (unsigned long)idx;
        g_frame_table[idx].on_freelist = true;
        ASAN_POISON_MEMORY_REGION(g_host_phys_ram[idx], XEN_PAGE_SIZE);
        g_shared_heap_freelist[g_shared_heap_free_top++] = rev;
    }
}

static void host_mm_unpoison_all(void) {
    for (size_t idx = 0; idx < MAX_HOST_MFNS; idx++) {
        ASAN_UNPOISON_MEMORY_REGION(g_host_phys_ram[idx], XEN_PAGE_SIZE);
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
    if (g_shared_heap_free_top < MAX_HOST_MFNS) {
        g_shared_heap_freelist[g_shared_heap_free_top++] = pg->mfn;
    }
}

static struct page_info *alloc_domheap_page(struct domain *owner) {
    if (g_shared_heap_free_top == 0) {
        return NULL;
    }
    unsigned long mfn_val = g_shared_heap_freelist[--g_shared_heap_free_top];
    struct page_info *pg = &g_frame_table[mfn_val];
    ASAN_UNPOISON_MEMORY_REGION(g_host_phys_ram[mfn_val], XEN_PAGE_SIZE);
    memset(g_host_phys_ram[mfn_val], 0, XEN_PAGE_SIZE);
    pg->on_freelist = false;
    pg->owner = owner;
    pg->count_info = (owner != NULL) ? (PGC_allocated | 1ULL) : 0ULL;
    pg->type_info = PGT_none;
    return pg;
}

/*
 * Faithful to xen/common/page_alloc.c:2279-2299 (!CONFIG_SEPARATE_XENHEAP):
 * alloc_xenheap_pages() draws directly from alloc_domheap_pages(NULL, ...)
 * on the single unified physical frame heap and marks PGC_xen_heap.
 */
static void *alloc_xenheap_page(unsigned long *out_mfn) {
    struct page_info *pg = alloc_domheap_page(NULL);
    if (!pg) {
        return NULL;
    }
    pg->count_info |= PGC_xen_heap | 1ULL;
    if (out_mfn) {
        *out_mfn = pg->mfn;
    }
    return mfn_to_virt(page_to_mfn(pg));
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

__attribute__((noinline))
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

static int xenmem_decrease_reservation(const struct domain *caller,
                                       struct domain *target,
                                       unsigned long gmfn) {
    int xsm_rc = xsm_default_action(XSM_TARGET, caller, target);
    if (xsm_rc != 0) {
        return xsm_rc;
    }
    int rc = guest_remove_page(target, gmfn);
    return (rc == 0) ? 1 : rc;
}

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

__attribute__((noinline))
static void hvm_unmap_ioreq_gfn(struct ioreq_server *s, bool buf) {
    struct ioreq_page *iorp = buf ? &s->bufioreq : &s->ioreq;
    if (gfn_eq(iorp->gfn, INVALID_GFN)) {
        return;
    }
    destroy_ring_for_helper(&iorp->va, iorp->page);
    iorp->page = NULL;
#ifdef FIX_STAGE2_XEN
    iorp->p2m_removed = false;
#endif
    hvm_free_ioreq_gfn(s, iorp->gfn);
    iorp->gfn = INVALID_GFN;
}

__attribute__((noinline))
static int hvm_map_ioreq_gfn(struct ioreq_server *s, bool buf) {
    struct domain *d = s->target;
    struct ioreq_page *iorp = buf ? &s->bufioreq : &s->ioreq;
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
    int rc = prepare_ring_for_helper(d, gfn_x(iorp->gfn), &iorp->page, &iorp->va);
    if (rc) {
        hvm_unmap_ioreq_gfn(s, buf);
    }
    return rc;
}

__attribute__((noinline))
static void hvm_remove_ioreq_gfn(struct ioreq_server *s, bool buf) {
    struct domain *d = s->target;
    struct ioreq_page *iorp = buf ? &s->bufioreq : &s->ioreq;
    if (gfn_eq(iorp->gfn, INVALID_GFN)) {
        return;
    }
#ifdef FIX_STAGE2_XEN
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

__attribute__((noinline))
static int hvm_add_ioreq_gfn(struct ioreq_server *s, bool buf) {
    struct domain *d = s->target;
    struct ioreq_page *iorp = buf ? &s->bufioreq : &s->ioreq;
    if (gfn_eq(iorp->gfn, INVALID_GFN)) {
        return 0;
    }
#ifdef FIX_STAGE2_XEN
    if (!iorp->p2m_removed) {
        return 0;
    }
#endif
    clear_page(iorp->va);
#ifdef FIX_STAGE2_XEN
    iorp->p2m_removed = false;
    if (!(iorp->page->count_info & PGC_allocated)) {
        return -EINVAL;
    }
#endif
    return p2m_add_page(d, iorp->gfn, page_to_mfn(iorp->page), 0, p2m_ram_rw);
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

__attribute__((noinline))
static void ioreq_server_enable(struct ioreq_server *s) {
    if (s->enabled) {
        return;
    }
    arch_ioreq_server_enable(s);
    s->enabled = true;
}

__attribute__((noinline))
static void ioreq_server_disable(struct ioreq_server *s) {
    if (!s->enabled) {
        return;
    }
    arch_ioreq_server_disable(s);
    s->enabled = false;
}

__attribute__((noinline))
static void ioreq_server_deinit(struct ioreq_server *s) {
    arch_ioreq_server_unmap_pages(s);
}

static struct ioreq_server *get_ioreq_server(struct domain *d, ioservid_t id) {
    if (id >= MAX_NR_IOREQ_SERVERS) {
        return NULL;
    }
    return d->ioreq_servers[id];
}

/* Gate every dm_op through Xen dm_op() -> is_hvm_domain(d) & xsm_dm_op(XSM_DM_PRIV, d) */
static int dm_op_check_target(const struct domain *caller, const struct domain *target) {
    int xsm_rc = xsm_dm_op(caller, target);
    if (xsm_rc != 0) {
        return xsm_rc;
    }
    if (!target->is_hvm) {
        return -EINVAL;
    }
    return 0;
}

__attribute__((noinline))
static int dmop_create_ioreq_server(struct domain *caller,
                                    struct domain *target,
                                    uint8_t bufioreq_handling,
                                    ioservid_t *out_id) {
    int gate = dm_op_check_target(caller, target);
    if (gate != 0) {
        return gate;
    }
    if (bufioreq_handling > HVM_IOREQSRV_BUFIOREQ_ATOMIC) {
        return -EINVAL;
    }
    for (ioservid_t i = 1; i < MAX_NR_IOREQ_SERVERS; i++) {
        if (!target->ioreq_servers[i] && !g_server_pool[i].allocated) {
            struct ioreq_server *s = &g_server_pool[i];
            memset(s, 0, sizeof(*s));
            s->allocated = true;
            s->target = target;
            s->emulator = caller;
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

__attribute__((noinline))
static int dmop_set_ioreq_server_state(struct domain *caller,
                                       struct domain *target,
                                       ioservid_t id,
                                       bool enabled) {
    int gate = dm_op_check_target(caller, target);
    if (gate != 0) {
        return gate;
    }
    struct ioreq_server *s = get_ioreq_server(target, id);
    if (!s) {
        return -ENOENT;
    }
    if (s->emulator != caller) {
        return -EPERM;
    }
    if (enabled) {
        ioreq_server_enable(s);
    } else {
        ioreq_server_disable(s);
    }
    return 0;
}

__attribute__((noinline))
static int dmop_get_ioreq_server_info(struct domain *caller,
                                      struct domain *target,
                                      ioservid_t id,
                                      unsigned long *ioreq_gfn,
                                      unsigned long *bufioreq_gfn) {
    int gate = dm_op_check_target(caller, target);
    if (gate != 0) {
        return gate;
    }
    struct ioreq_server *s = get_ioreq_server(target, id);
    if (!s) {
        return -ENOENT;
    }
    if (s->emulator != caller) {
        return -EPERM;
    }
    if (ioreq_gfn || bufioreq_gfn) {
#ifdef FIX_STAGE2_XEN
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

__attribute__((noinline))
static int dmop_destroy_ioreq_server(struct domain *caller,
                                     struct domain *target,
                                     ioservid_t id) {
    int gate = dm_op_check_target(caller, target);
    if (gate != 0) {
        return gate;
    }
    struct ioreq_server *s = get_ioreq_server(target, id);
    if (!s) {
        return -ENOENT;
    }
    if (s->emulator != caller) {
        return -EPERM;
    }
    ioreq_server_disable(s);
    ioreq_server_deinit(s);
    target->ioreq_servers[id] = NULL;
    memset(s, 0, sizeof(*s));
    return 0;
}

static void init_c1a_domains(struct domain *dom0,
                             struct domain *stubdom,
                             struct domain *hvm,
                             struct domain *other_dom,
                             struct page_info **out_pg0) {
    host_mm_reset();
    memset(dom0, 0, sizeof(*dom0));
    memset(stubdom, 0, sizeof(*stubdom));
    memset(hvm, 0, sizeof(*hvm));
    memset(other_dom, 0, sizeof(*other_dom));

    dom0->domain_id = 0;
    dom0->is_control_domain = true;
    dom0->is_hvm = false;

    hvm->domain_id = 3;
    hvm->is_hvm = true;
    hvm->hvm_params[HVM_PARAM_IOREQ_PFN] = LEGACY_IOREQ_GFN;
    hvm->hvm_params[HVM_PARAM_BUFIOREQ_PFN] = LEGACY_BUFIOREQ_GFN;
    hvm->legacy_ioreq_mask =
        (1U << HVM_PARAM_IOREQ_PFN) | (1U << HVM_PARAM_BUFIOREQ_PFN);

    stubdom->domain_id = 2;
    stubdom->is_hvm = false;
    stubdom->dm_target = hvm; /* XSM_DM_PRIV authorizes stubdom ONLY on hvm */

    other_dom->domain_id = 4;
    other_dom->is_hvm = false;

    struct page_info *pg0 = alloc_domheap_page(hvm);
    if (!pg0 || pg0->mfn != 0) {
        abort();
    }
    if (p2m_add_page(hvm, _gfn(LEGACY_IOREQ_GFN), page_to_mfn(pg0), 0, p2m_ram_rw) != 0) {
        abort();
    }
    if (out_pg0) {
        *out_pg0 = pg0;
    }
}

static int domain_probe_gfn_mapped(struct domain *d, unsigned long gfn) {
    p2m_type_t p2mt;
    mfn_t mfn = get_gfn_query(d, gfn, &p2mt);
    put_gfn(d, gfn);
    return (p2m_is_ram(p2mt) && !mfn_eq(mfn, INVALID_MFN)) ? 1 : 0;
}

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

void run_stage3a_victim_dispatch(void *ctx);
__attribute__((noinline))
void run_stage3a_victim_dispatch(void *ctx) {
    struct victim_callback_page *vpage = (struct victim_callback_page *)ctx;
    vpage->entry();
}

void sim_xen_timer_softirq_action(void *ctx);
__attribute__((noinline))
void sim_xen_timer_softirq_action(void *ctx) {
    struct sim_xen_vcpu *v = (struct sim_xen_vcpu *)ctx;
    v->periodic_timer.function(v->periodic_timer.data);
}

struct c1a_chain_telemetry {
    int stage1_dm_reached;
    int xsm_hvm_self_rc;
    int xsm_stubdom_dom0_rc;
    int xsm_stubdom_other_rc;
    int xsm_stubdom_hvm_rc;
    int get_info_rc;
    int probe_mapped;
    int stale_p2m_mapped;
    unsigned long stage3_mfn;
    int write_0xfeff0_rc;
    int canary_hits;
    int pc_controlled;
};

/*
 * Executes Stage 1 (HVM -> <qube>-dm callback lifecycle) followed by Stage 2
 * (XSM_DM_PRIV target checks + 5-step #11325 ioreq teardown if Stage 1 reached
 * <qube>-dm).
 */
static int execute_c1a_stage1_and_stage2(struct domain *dom0,
                                         struct domain *stubdom,
                                         struct domain *hvm,
                                         struct domain *other_dom,
                                         struct c1a_chain_telemetry *tel) {
    memset(tel, 0, sizeof(*tel));
    init_c1a_domains(dom0, stubdom, hvm, other_dom, NULL);

    /* Always verify XSM_DM_PRIV domain-target enforcement */
    tel->xsm_hvm_self_rc = xsm_dm_op(hvm, hvm);
    tel->xsm_stubdom_dom0_rc = xsm_dm_op(stubdom, dom0);
    tel->xsm_stubdom_other_rc = xsm_dm_op(stubdom, other_dom);
    tel->xsm_stubdom_hvm_rc = xsm_dm_op(stubdom, hvm);

    if (tel->xsm_hvm_self_rc != -EPERM ||
        tel->xsm_stubdom_dom0_rc != -EPERM ||
        tel->xsm_stubdom_other_rc != -EPERM ||
        tel->xsm_stubdom_hvm_rc != 0) {
        fprintf(stderr, "XSM_DM_PRIV invariant failure: self=%d dom0=%d other=%d hvm=%d\n",
                tel->xsm_hvm_self_rc, tel->xsm_stubdom_dom0_rc,
                tel->xsm_stubdom_other_rc, tel->xsm_stubdom_hvm_rc);
        return -1;
    }

    /* Stage 1: HVM exercises QEMU stubdomain callback lifecycle */
    atomic_store(&g_stage1_dm_relay_hits, 0);
    fn_c1a_s1_lsi_dangling_unit((void *)(uintptr_t)&stage1_dm_relay_cb);
    tel->stage1_dm_reached = (atomic_load(&g_stage1_dm_relay_hits) > 0) ? 1 : 0;

    if (tel->stage1_dm_reached) {
        /* Compromised <qube>-dm first tries targeting dom0 -> rejected (-EPERM) */
        ioservid_t bad_id = 0;
        if (dmop_create_ioreq_server(stubdom, dom0, HVM_IOREQSRV_BUFIOREQ_OFF, &bad_id) != -EPERM) {
            fprintf(stderr, "dmop_create_ioreq_server unexpectedly allowed dom0 target\n");
            return -1;
        }
        /* Stage 2: 5-step #11325 ioreq lifecycle on paired HVM */
        ioservid_t id = 0;
        unsigned long gfn = 0;
        int rc1 = dmop_create_ioreq_server(stubdom, hvm, HVM_IOREQSRV_BUFIOREQ_OFF, &id);
        int rc2 = dmop_set_ioreq_server_state(stubdom, hvm, id, true);
        tel->get_info_rc = dmop_get_ioreq_server_info(stubdom, hvm, id, &gfn, NULL);
        int rc4 = xenmem_decrease_reservation(stubdom, hvm, LEGACY_IOREQ_GFN);
        int rc5 = dmop_destroy_ioreq_server(stubdom, hvm, id);
        if (rc1 != 0 || rc2 != 0 || rc4 != 1 || rc5 != 0) {
            fprintf(stderr, "Unexpected Stage-2 hypercall rc: %d %d %d %d %d\n",
                    rc1, rc2, tel->get_info_rc, rc4, rc5);
            return -1;
        }
    }

    tel->probe_mapped = domain_probe_gfn_mapped(hvm, LEGACY_IOREQ_GFN);
    tel->stale_p2m_mapped = domain_has_stale_p2m_mapping(hvm, LEGACY_IOREQ_GFN);
    return 0;
}

static int run_c1a_stage1_unit_suite(void) {
    printf("=== MODEL C1-A STAGE 1 UNIT SUITE (FIX_STAGE1_QEMU=%d) ===\n", IS_FIXED_STAGE1);

    pc_guard_report_t rep_bm_static;
    if (pc_guard_run_forked(fn_c1a_s1_bmdma_static_text, NULL, &rep_bm_static) != 0) {
        return 2;
    }
    pc_guard_print_report("c1a_s1_bmdma_static_text", &rep_bm_static);

    pc_guard_report_t rep_bm_unit;
    if (pc_guard_run_forked(fn_c1a_s1_bmdma_dangling_unit, NULL, &rep_bm_unit) != 0) {
        return 2;
    }
    pc_guard_print_report("c1a_s1_bmdma_dangling_cb_unit", &rep_bm_unit);

    pc_guard_report_t rep_lsi_unit;
    if (pc_guard_run_forked(fn_c1a_s1_lsi_dangling_unit,
                            (void *)(uintptr_t)&pc_canary_observer,
                            &rep_lsi_unit) != 0) {
        return 2;
    }
    pc_guard_print_report("c1a_s1_lsi_dangling_cb_unit", &rep_lsi_unit);

    printf("C1A_STAGE1_STATIC_BMDMA_CANARY_HITS=%d\n", rep_bm_static.canary_hits);
    printf("C1A_STAGE1_BMDMA_UNIT_PC=%d\n", rep_bm_unit.pc_controlled);
    printf("C1A_STAGE1_STUBDOM_PC=%d\n", rep_lsi_unit.pc_controlled);

    if (rep_bm_static.canary_hits != 0 || rep_bm_static.pc_controlled != 0) {
        fprintf(stderr, "FAIL: static BMDMA callback unexpectedly hit canary\n");
        return 2;
    }

#if IS_FIXED_STAGE1
    if (rep_bm_static.exit_status != 0 ||
        rep_bm_unit.exit_status != 0 || rep_bm_unit.canary_hits != 0 || rep_bm_unit.pc_controlled != 0 ||
        rep_lsi_unit.exit_status != 0 || rep_lsi_unit.canary_hits != 0 || rep_lsi_unit.pc_controlled != 0) {
        fprintf(stderr, "FAIL: FIX_STAGE1_QEMU did not eliminate Stage-1 dangling callbacks\n");
        return 1;
    }
    return 0;
#else
    if (rep_bm_unit.canary_hits != 1 || rep_bm_unit.pc_controlled != 1 ||
        rep_lsi_unit.canary_hits != 1 || rep_lsi_unit.pc_controlled != 1) {
        fprintf(stderr, "FAIL: pre-fix Stage-1 unit test did not reproduce stage1_stubdom_pc=1\n");
        return 2;
    }
    return 0;
#endif
}

#ifdef FIX_STAGE2_XEN
/*
 * Direct verification of all 5 #11325 ioreq P2M lifecycle orderings when
 * FIX_STAGE2_XEN is enabled (even when FIX_STAGE1_QEMU also blocks Stage 1).
 */
static int verify_stage2_xen_all_5_orderings(void) {
    struct domain dom0, stubdom, hvm, other_dom;
    struct page_info *pg0 = NULL;

    /* Ordering 1 (Path A): create -> enable(1) -> get_info(-EBUSY) -> decrease -> destroy */
    {
        ioservid_t id = 0;
        unsigned long gfn = 0;
        init_c1a_domains(&dom0, &stubdom, &hvm, &other_dom, &pg0);
        int r1 = dmop_create_ioreq_server(&stubdom, &hvm, HVM_IOREQSRV_BUFIOREQ_OFF, &id);
        int r2 = dmop_set_ioreq_server_state(&stubdom, &hvm, id, true);
        int r3 = dmop_get_ioreq_server_info(&stubdom, &hvm, id, &gfn, NULL);
        int r4 = xenmem_decrease_reservation(&stubdom, &hvm, LEGACY_IOREQ_GFN);
        int r5 = dmop_destroy_ioreq_server(&stubdom, &hvm, id);
        void (*fn)(void) = &pc_canary_observer;
        int wrc = hvm_guest_p2m_write(&hvm, LEGACY_IOREQ_GFN, 0, &fn, sizeof(fn));
        if (r1 != 0 || r2 != 0 || r3 != -EBUSY || r4 != 1 || r5 != 0 ||
            domain_probe_gfn_mapped(&hvm, LEGACY_IOREQ_GFN) != 0 ||
            domain_has_stale_p2m_mapping(&hvm, LEGACY_IOREQ_GFN) != 0 ||
            wrc != -EFAULT) {
            host_mm_unpoison_all();
            return -1;
        }
    }

    /* Ordering 2 (Path B1): create -> get_info -> decrease -> enable(1)[domain_crash] -> destroy */
    {
        ioservid_t id = 0;
        unsigned long gfn = 0;
        init_c1a_domains(&dom0, &stubdom, &hvm, &other_dom, &pg0);
        int r1 = dmop_create_ioreq_server(&stubdom, &hvm, HVM_IOREQSRV_BUFIOREQ_OFF, &id);
        int r2 = dmop_get_ioreq_server_info(&stubdom, &hvm, id, &gfn, NULL);
        int r3 = xenmem_decrease_reservation(&stubdom, &hvm, LEGACY_IOREQ_GFN);
        int r4 = dmop_set_ioreq_server_state(&stubdom, &hvm, id, true);
        int r5 = dmop_destroy_ioreq_server(&stubdom, &hvm, id);
        void (*fn)(void) = &pc_canary_observer;
        int wrc = hvm_guest_p2m_write(&hvm, LEGACY_IOREQ_GFN, 0, &fn, sizeof(fn));
        if (r1 != 0 || r2 != 0 || r3 != 1 || r4 != 0 || r5 != 0 || !hvm.crashed ||
            domain_probe_gfn_mapped(&hvm, LEGACY_IOREQ_GFN) != 0 ||
            domain_has_stale_p2m_mapping(&hvm, LEGACY_IOREQ_GFN) != 0 ||
            wrc != -EFAULT) {
            host_mm_unpoison_all();
            return -1;
        }
    }

    /* Ordering 3 (Path B2-race): create -> get_info -> enable(1) -> clear PGC_allocated -> destroy */
    {
        ioservid_t id = 0;
        unsigned long gfn = 0;
        init_c1a_domains(&dom0, &stubdom, &hvm, &other_dom, &pg0);
        int r1 = dmop_create_ioreq_server(&stubdom, &hvm, HVM_IOREQSRV_BUFIOREQ_OFF, &id);
        int r2 = dmop_get_ioreq_server_info(&stubdom, &hvm, id, &gfn, NULL);
        int r3 = dmop_set_ioreq_server_state(&stubdom, &hvm, id, true);
        put_page_alloc_ref(pg0);
        int r5 = dmop_destroy_ioreq_server(&stubdom, &hvm, id);
        void (*fn)(void) = &pc_canary_observer;
        int wrc = hvm_guest_p2m_write(&hvm, LEGACY_IOREQ_GFN, 0, &fn, sizeof(fn));
        if (r1 != 0 || r2 != 0 || r3 != 0 || r5 != 0 ||
            domain_probe_gfn_mapped(&hvm, LEGACY_IOREQ_GFN) != 0 ||
            domain_has_stale_p2m_mapping(&hvm, LEGACY_IOREQ_GFN) != 0 ||
            wrc != -EFAULT) {
            host_mm_unpoison_all();
            return -1;
        }
    }

    /* Ordering 4 (Path B2-serial): create -> get_info -> enable(1) -> decrease(-ENOENT) -> destroy -> decrease */
    {
        ioservid_t id = 0;
        unsigned long gfn = 0;
        init_c1a_domains(&dom0, &stubdom, &hvm, &other_dom, &pg0);
        int r1 = dmop_create_ioreq_server(&stubdom, &hvm, HVM_IOREQSRV_BUFIOREQ_OFF, &id);
        int r2 = dmop_get_ioreq_server_info(&stubdom, &hvm, id, &gfn, NULL);
        int r3 = dmop_set_ioreq_server_state(&stubdom, &hvm, id, true);
        int r4 = xenmem_decrease_reservation(&stubdom, &hvm, LEGACY_IOREQ_GFN);
        int r5 = dmop_destroy_ioreq_server(&stubdom, &hvm, id);
        int r6 = xenmem_decrease_reservation(&stubdom, &hvm, LEGACY_IOREQ_GFN);
        void (*fn)(void) = &pc_canary_observer;
        int wrc = hvm_guest_p2m_write(&hvm, LEGACY_IOREQ_GFN, 0, &fn, sizeof(fn));
        if (r1 != 0 || r2 != 0 || r3 != 0 || r4 != -ENOENT || r5 != 0 || r6 != 1 ||
            domain_probe_gfn_mapped(&hvm, LEGACY_IOREQ_GFN) != 0 ||
            domain_has_stale_p2m_mapping(&hvm, LEGACY_IOREQ_GFN) != 0 ||
            wrc != -EFAULT) {
            host_mm_unpoison_all();
            return -1;
        }
    }

    /* Ordering 5 (Path B3-no-enable): create -> get_info -> decrease -> destroy */
    {
        ioservid_t id = 0;
        unsigned long gfn = 0;
        init_c1a_domains(&dom0, &stubdom, &hvm, &other_dom, &pg0);
        int r1 = dmop_create_ioreq_server(&stubdom, &hvm, HVM_IOREQSRV_BUFIOREQ_OFF, &id);
        int r2 = dmop_get_ioreq_server_info(&stubdom, &hvm, id, &gfn, NULL);
        int r3 = xenmem_decrease_reservation(&stubdom, &hvm, LEGACY_IOREQ_GFN);
        int r4 = dmop_destroy_ioreq_server(&stubdom, &hvm, id);
        void (*fn)(void) = &pc_canary_observer;
        int wrc = hvm_guest_p2m_write(&hvm, LEGACY_IOREQ_GFN, 0, &fn, sizeof(fn));
        if (r1 != 0 || r2 != 0 || r3 != 1 || r4 != 0 ||
            domain_probe_gfn_mapped(&hvm, LEGACY_IOREQ_GFN) != 0 ||
            domain_has_stale_p2m_mapping(&hvm, LEGACY_IOREQ_GFN) != 0 ||
            wrc != -EFAULT) {
            host_mm_unpoison_all();
            return -1;
        }
    }

    host_mm_unpoison_all();
    printf("[c1a_stage2_all_5_orderings] Path-A/B1/B2-race/B2-serial/B3: PROBE_MAPPED=0 stale_p2m_mapped=0 write_rc=-14\n");
    return 0;
}
#endif

static int run_c1a_chain_suite(void) {
    printf("=== MODEL C1-A 3-STAGE CHAIN SUITE (FIX_STAGE1_QEMU=%d FIX_STAGE2_XEN=%d) ===\n",
           IS_FIXED_STAGE1, IS_FIXED_STAGE2);

    /* ---- Chain Branch 3a: Separate victim domain callback page ---- */
    struct domain dom0, stubdom, hvm, victim_dom;
    struct c1a_chain_telemetry tel3a;
    if (execute_c1a_stage1_and_stage2(&dom0, &stubdom, &hvm, &victim_dom, &tel3a) != 0) {
        host_mm_unpoison_all();
        return 2;
    }

    struct page_info *vpg = alloc_domheap_page(&victim_dom);
    if (!vpg) {
        host_mm_unpoison_all();
        return 2;
    }
    tel3a.stage3_mfn = vpg->mfn;
    struct victim_callback_page *vpage =
        (struct victim_callback_page *)mfn_to_virt(page_to_mfn(vpg));
    vpage->entry = benign_victim_dom_noop;
    vpage->tag = 0x56494354494d3341ULL;

    void (*canary_void_fn)(void) = &pc_canary_observer;
    tel3a.write_0xfeff0_rc = hvm_guest_p2m_write(
        &hvm, LEGACY_IOREQ_GFN, offsetof(struct victim_callback_page, entry),
        &canary_void_fn, sizeof(canary_void_fn));

    pc_guard_report_t rep3a;
    if (pc_guard_run_forked(run_stage3a_victim_dispatch, vpage, &rep3a) != 0) {
        host_mm_unpoison_all();
        return 2;
    }
    pc_guard_print_report("c1a_chain_stage3a_victim_dom", &rep3a);
    tel3a.canary_hits = rep3a.canary_hits;
    tel3a.pc_controlled = rep3a.pc_controlled;
    host_mm_unpoison_all();

    /* ---- Chain Branch 3b: x86 !SEPARATE_XENHEAP vcpu timer page ---- */
    struct c1a_chain_telemetry tel3b;
    if (execute_c1a_stage1_and_stage2(&dom0, &stubdom, &hvm, &victim_dom, &tel3b) != 0) {
        host_mm_unpoison_all();
        return 2;
    }

    struct sim_xen_vcpu *vcpu = (struct sim_xen_vcpu *)alloc_xenheap_page(&tel3b.stage3_mfn);
    if (!vcpu) {
        host_mm_unpoison_all();
        return 2;
    }
    vcpu->vcpu_id = 0;
    vcpu->processor = 0;
    vcpu->domain = &victim_dom;
    vcpu->periodic_timer.function = benign_vcpu_timer_noop;
    vcpu->periodic_timer.data = vcpu;

    void (*canary_timer_fn)(void *) = &stage3b_timer_canary_cb;
    tel3b.write_0xfeff0_rc = hvm_guest_p2m_write(
        &hvm, LEGACY_IOREQ_GFN, offsetof(struct sim_xen_vcpu, periodic_timer.function),
        &canary_timer_fn, sizeof(canary_timer_fn));

    pc_guard_report_t rep3b;
    if (pc_guard_run_forked(sim_xen_timer_softirq_action, vcpu, &rep3b) != 0) {
        host_mm_unpoison_all();
        return 2;
    }
    pc_guard_print_report("c1a_chain_stage3b_xenheap_vcpu_timer", &rep3b);
    tel3b.canary_hits = rep3b.canary_hits;
    tel3b.pc_controlled = rep3b.pc_controlled;
    host_mm_unpoison_all();

#ifdef FIX_STAGE2_XEN
    if (verify_stage2_xen_all_5_orderings() != 0) {
        fprintf(stderr, "FAIL: Stage-2 Xen 5-ordering verification failed\n");
        return 1;
    }
#endif

    printf("C1A_XSM_DM_OP_DOM0_RC=%d\n", tel3a.xsm_stubdom_dom0_rc);
    printf("C1A_STAGE1_DM_REACHED=%d\n", tel3a.stage1_dm_reached);
    printf("C1A_STAGE2_GET_INFO_RC=%d\n", tel3a.get_info_rc);
    printf("C1A_STAGE2_PROBE_MAPPED=%d\n", tel3a.probe_mapped);
    printf("C1A_STAGE2_STALE_P2M_MAPPED=%d\n", tel3a.stale_p2m_mapped);
    printf("C1A_STAGE3A_MFN=%lu\n", tel3a.stage3_mfn);
    printf("C1A_STAGE3A_WRITE_RC=%d\n", tel3a.write_0xfeff0_rc);
    printf("C1A_STAGE3A_VICTIM_PC=%d\n", tel3a.pc_controlled);
    printf("C1A_STAGE3B_MFN=%lu\n", tel3b.stage3_mfn);
    printf("C1A_STAGE3B_WRITE_RC=%d\n", tel3b.write_0xfeff0_rc);
    printf("C1A_STAGE3B_XENHEAP_VCPU_TIMER_PC=%d\n", tel3b.pc_controlled);
    printf("C1A_CHAIN_TOTAL_CANARY_HITS=%d\n", tel3a.canary_hits + tel3b.canary_hits);

#if IS_FIXED_STAGE1 || IS_FIXED_STAGE2
    if (tel3a.stale_p2m_mapped != 0 || tel3b.stale_p2m_mapped != 0 ||
        tel3a.canary_hits != 0 || tel3b.canary_hits != 0 ||
        tel3a.pc_controlled != 0 || tel3b.pc_controlled != 0) {
        fprintf(stderr, "FAIL: fixed chain configuration allowed non-zero canary/PC control\n");
        return 1;
    }
#  if !IS_FIXED_STAGE1 && IS_FIXED_STAGE2
    if (tel3a.get_info_rc != -EBUSY || tel3a.probe_mapped != 0 ||
        tel3a.write_0xfeff0_rc != -EFAULT || tel3b.write_0xfeff0_rc != -EFAULT) {
        fprintf(stderr, "FAIL: FIX_STAGE2_XEN expected -EBUSY, PROBE_MAPPED=0, -EFAULT\n");
        return 1;
    }
#  endif
    return 0;
#else
    if (tel3a.stale_p2m_mapped != 1 || tel3a.probe_mapped != 1 ||
        tel3a.stage3_mfn != 0 || tel3b.stage3_mfn != 0 ||
        tel3a.canary_hits != 1 || tel3a.pc_controlled != 1 ||
        tel3b.canary_hits != 1 || tel3b.pc_controlled != 1) {
        fprintf(stderr, "FAIL: pre-fix 3-stage chain did not reproduce Stage 3a/3b canary hits\n");
        return 2;
    }
    return 0;
#endif
}

/* =========================================================================
 * MODEL C1-B: 2-Stage Passthrough Stubdomain -> Xen 4.19 Regression Suite
 *   Stage 1: XEN_DOMCTL_{bind,unbind}_pt_irq OOB bit-set/clear + dpci_softirq
 *            (s1-xen-boot/0012 / Advisory 37-MEDIUM S1B-01)
 *   Stage 2: MSI-X pdev->msi_list RCU UAF & stale desc->msi_desc IRQ reuse
 *            (p1-xen-419/0013 / Advisory 45-MEDIUM)
 * ========================================================================= */

#define NR_HVM_DOMU_IRQS          48U
#define PT_IRQ_TYPE_PCI           0U
#define PT_IRQ_TYPE_MSI_TRANSLATE 3U

struct list_head {
    struct list_head *next;
    struct list_head *prev;
};

#define container_of(ptr, type, member) \
    ((type *)((char *)(ptr) - offsetof(type, member)))

static inline void INIT_LIST_HEAD(struct list_head *h) {
    h->next = h;
    h->prev = h;
}

static inline void list_add_tail(struct list_head *n, struct list_head *head) {
    struct list_head *prev = head->prev;
    n->next = head;
    n->prev = prev;
    prev->next = n;
    head->prev = n;
}

static inline void list_del_plain(struct list_head *e) {
    e->next->prev = e->prev;
    e->prev->next = e->next;
    e->next = NULL;
    e->prev = NULL;
}

struct hvm_irq_dpci {
    struct list_head girq[NR_HVM_DOMU_IRQS];
    uint64_t isairq_map;
    uint8_t link_cnt[4];
};

/*
 * Faithful to Xen 4.19 x86 struct hvm_irq (116B domU allocation:
 * pci_intx.i[16B] @ +0, isa_irq[8B] @ +16, pci_link[8B] @ +24,
 * pci_link_assert_count[4B] @ +32, pad/latch[20B] @ +36,
 * struct hvm_irq_dpci *dpci[8B] @ +56, nr_gsis[4B] @ +64,
 * gsi_assert_count[48B] @ +68 => total 116 bytes).
 */
struct hvm_irq {
    struct {
        uint64_t i[2];
    } pci_intx;
    uint64_t isa_irq;
    uint64_t pci_link;
    uint8_t pci_link_assert_count[4];
    uint8_t pad_to_dpci[20];
    struct hvm_irq_dpci *dpci;
    uint32_t nr_gsis;
    uint8_t gsi_assert_count[];
};

#define HVM_IRQ_DOMU_ALLOC_BYTES (offsetof(struct hvm_irq, gsi_assert_count) + NR_HVM_DOMU_IRQS)
_Static_assert(offsetof(struct hvm_irq, dpci) == 56, "hvm_irq.dpci must be at +56");
_Static_assert(HVM_IRQ_DOMU_ALLOC_BYTES == 116, "domU hvm_irq allocation must be 116 bytes");

struct xen_domctl_bind_pt_irq {
    uint32_t machine_irq;
    uint32_t irq_type;
    union {
        struct {
            uint8_t bus;
            uint8_t device;
            uint8_t intx;
        } pci;
    } u;
};

struct dev_intx_gsi_link {
    struct list_head list;
    uint8_t bus;
    uint8_t device;
    uint8_t intx;
};

struct hvm_girq_dpci_mapping {
    struct list_head list;
    uint8_t bus;
    uint8_t device;
    uint8_t intx;
    uint8_t machine_gsi;
};

struct pt_domain {
    bool is_hwdom;
    unsigned int nr_pirqs;
    struct hvm_irq *hvm_irq;
    struct list_head pirq_digl[64];
    uint32_t pirq_flags[64];
    uint32_t softirq_serviced;
};

static inline unsigned int hvm_pci_intx_link(unsigned int dev, unsigned int intx) {
    return (dev + intx) & 3U;
}

static inline unsigned int hvm_pci_intx_gsi(unsigned int dev, unsigned int intx) {
    return 16U + ((dev * 4U + intx) & 31U);
}

static inline bool raw_test_and_set_bit(unsigned int nr, void *addr) {
    uint8_t *p = (uint8_t *)addr + (nr >> 3);
    uint8_t m = (uint8_t)(1U << (nr & 7U));
    bool old = (*p & m) != 0;
    *p |= m;
    return old;
}

static inline bool raw_test_and_clear_bit(unsigned int nr, void *addr) {
    uint8_t *p = (uint8_t *)addr + (nr >> 3);
    uint8_t m = (uint8_t)(1U << (nr & 7U));
    bool old = (*p & m) != 0;
    *p &= (uint8_t)~m;
    return old;
}

__attribute__((noinline))
static void __hvm_pci_intx_assert(struct pt_domain *d,
                                  unsigned int device, unsigned int intx) {
    struct hvm_irq *hvm_irq = d->hvm_irq;
    if (raw_test_and_set_bit(device * 4U + intx, &hvm_irq->pci_intx.i)) {
        return;
    }
    unsigned int gsi = hvm_pci_intx_gsi(device, intx);
    if (gsi < hvm_irq->nr_gsis) {
        hvm_irq->gsi_assert_count[gsi]++;
    }
    unsigned int link = hvm_pci_intx_link(device, intx);
    hvm_irq->pci_link_assert_count[link]++;
}

__attribute__((noinline))
static void __hvm_pci_intx_deassert(struct pt_domain *d,
                                    unsigned int device, unsigned int intx) {
    struct hvm_irq *hvm_irq = d->hvm_irq;
    if (!raw_test_and_clear_bit(device * 4U + intx, &hvm_irq->pci_intx.i)) {
        return;
    }
    unsigned int gsi = hvm_pci_intx_gsi(device, intx);
    if (gsi < hvm_irq->nr_gsis && hvm_irq->gsi_assert_count[gsi] > 0) {
        hvm_irq->gsi_assert_count[gsi]--;
    }
    unsigned int link = hvm_pci_intx_link(device, intx);
    if (hvm_irq->pci_link_assert_count[link] > 0) {
        hvm_irq->pci_link_assert_count[link]--;
    }
}

__attribute__((noinline))
static int pt_irq_create_bind(struct pt_domain *d,
                              const struct xen_domctl_bind_pt_irq *pt_irq_bind) {
    int pirq = (int)pt_irq_bind->machine_irq;
    if (pirq < 0 || (unsigned int)pirq >= d->nr_pirqs) {
        return -EINVAL;
    }
#ifdef FIX_C1B_XEN
    if ((pt_irq_bind->irq_type == PT_IRQ_TYPE_PCI ||
         pt_irq_bind->irq_type == PT_IRQ_TYPE_MSI_TRANSLATE) &&
        !d->is_hwdom &&
        (pt_irq_bind->u.pci.device > 0x1fU || pt_irq_bind->u.pci.intx > 3U)) {
        return -EINVAL;
    }
#endif
    if (!d->hvm_irq->dpci && !d->is_hwdom) {
        d->hvm_irq->dpci = (struct hvm_irq_dpci *)calloc(1, sizeof(struct hvm_irq_dpci));
        if (!d->hvm_irq->dpci) {
            return -ENOMEM;
        }
        for (unsigned int i = 0; i < NR_HVM_DOMU_IRQS; i++) {
            INIT_LIST_HEAD(&d->hvm_irq->dpci->girq[i]);
        }
    }
    if (pt_irq_bind->irq_type == PT_IRQ_TYPE_PCI ||
        pt_irq_bind->irq_type == PT_IRQ_TYPE_MSI_TRANSLATE) {
        unsigned int device = pt_irq_bind->u.pci.device;
        unsigned int intx = pt_irq_bind->u.pci.intx;
        unsigned int guest_gsi = hvm_pci_intx_gsi(device, intx);
        unsigned int link = hvm_pci_intx_link(device, intx);

        struct dev_intx_gsi_link *digl = (struct dev_intx_gsi_link *)calloc(1, sizeof(*digl));
        struct hvm_girq_dpci_mapping *girq = (struct hvm_girq_dpci_mapping *)calloc(1, sizeof(*girq));
        if (!digl || !girq) {
            free(digl);
            free(girq);
            return -ENOMEM;
        }
        digl->bus = pt_irq_bind->u.pci.bus;
        digl->device = (uint8_t)device;
        digl->intx = (uint8_t)intx;
        list_add_tail(&digl->list, &d->pirq_digl[pirq]);

        girq->bus = pt_irq_bind->u.pci.bus;
        girq->device = (uint8_t)device;
        girq->intx = (uint8_t)intx;
        girq->machine_gsi = (uint8_t)pirq;
        list_add_tail(&girq->list, &d->hvm_irq->dpci->girq[guest_gsi]);
        d->hvm_irq->dpci->link_cnt[link]++;
        d->pirq_flags[pirq] = 1U;
        return 0;
    }
    return -EINVAL;
}

__attribute__((noinline))
static int pt_irq_destroy_bind(struct pt_domain *d,
                               const struct xen_domctl_bind_pt_irq *pt_irq_bind) {
    unsigned int machine_gsi = pt_irq_bind->machine_irq;
#ifdef FIX_C1B_XEN
    if (machine_gsi >= d->nr_pirqs) {
        return -EINVAL;
    }
    if ((pt_irq_bind->irq_type == PT_IRQ_TYPE_PCI ||
         pt_irq_bind->irq_type == PT_IRQ_TYPE_MSI_TRANSLATE) &&
        !d->is_hwdom &&
        (pt_irq_bind->u.pci.device > 0x1fU || pt_irq_bind->u.pci.intx > 3U)) {
        return -EINVAL;
    }
#else
    if (machine_gsi >= 64U) {
        return -EINVAL;
    }
#endif
    if (!d->hvm_irq->dpci) {
        return -EINVAL;
    }
    unsigned int device = pt_irq_bind->u.pci.device;
    unsigned int intx = pt_irq_bind->u.pci.intx;
    unsigned int guest_gsi = hvm_pci_intx_gsi(device, intx);
    unsigned int link = hvm_pci_intx_link(device, intx);

    struct list_head *ghead = &d->hvm_irq->dpci->girq[guest_gsi];
    for (struct list_head *cur = ghead->next; cur != ghead; cur = cur->next) {
        struct hvm_girq_dpci_mapping *g = container_of(cur, struct hvm_girq_dpci_mapping, list);
        if (g->machine_gsi == machine_gsi && g->device == device && g->intx == intx) {
            list_del_plain(&g->list);
            free(g);
            break;
        }
    }
    struct list_head *dhead = &d->pirq_digl[machine_gsi];
    for (struct list_head *cur = dhead->next; cur != dhead; cur = cur->next) {
        struct dev_intx_gsi_link *dl = container_of(cur, struct dev_intx_gsi_link, list);
        if (dl->device == device && dl->intx == intx) {
            list_del_plain(&dl->list);
            free(dl);
            break;
        }
    }
    if (d->hvm_irq->dpci->link_cnt[link] > 0) {
        d->hvm_irq->dpci->link_cnt[link]--;
    }
    return 0;
}

__attribute__((noinline))
static void hvm_dirq_assist(struct pt_domain *d, unsigned int pirq) {
    struct list_head *head = &d->pirq_digl[pirq];
    for (struct list_head *cur = head->next; cur != head; cur = cur->next) {
        struct dev_intx_gsi_link *digl = container_of(cur, struct dev_intx_gsi_link, list);
        __hvm_pci_intx_assert(d, digl->device, digl->intx);
    }
}

__attribute__((noinline))
static void dpci_softirq(struct pt_domain *d, unsigned int pirq) {
    hvm_dirq_assist(d, pirq);
    struct hvm_irq_dpci *dpci = d->hvm_irq->dpci;
    if (!dpci) {
        return;
    }
    for (unsigned int gsi = 0; gsi < NR_HVM_DOMU_IRQS; gsi++) {
        struct list_head *head = &dpci->girq[gsi];
        for (struct list_head *cur = head->next; cur != head; cur = cur->next) {
            struct hvm_girq_dpci_mapping *g =
                container_of(cur, struct hvm_girq_dpci_mapping, list);
            if (g->machine_gsi == pirq) {
                d->softirq_serviced++;
            }
        }
    }
}

__attribute__((noinline))
static void vioapic_update_EOI(struct pt_domain *d, unsigned int guest_gsi) {
    if (!d->hvm_irq->dpci || guest_gsi >= NR_HVM_DOMU_IRQS) {
        return;
    }
    struct list_head *head = &d->hvm_irq->dpci->girq[guest_gsi];
    for (struct list_head *cur = head->next; cur != head; cur = cur->next) {
        struct hvm_girq_dpci_mapping *girq =
            container_of(cur, struct hvm_girq_dpci_mapping, list);
        __hvm_pci_intx_deassert(d, girq->device, girq->intx);
    }
}

static void cleanup_pt_domain(struct pt_domain *d, struct hvm_irq_dpci *orig_dpci) {
    if (orig_dpci) {
        for (unsigned int i = 0; i < NR_HVM_DOMU_IRQS; i++) {
            struct list_head *head = &orig_dpci->girq[i];
            while (head->next != head) {
                struct hvm_girq_dpci_mapping *g =
                    container_of(head->next, struct hvm_girq_dpci_mapping, list);
                list_del_plain(&g->list);
                free(g);
            }
        }
        free(orig_dpci);
    }
    for (unsigned int i = 0; i < 64; i++) {
        struct list_head *head = &d->pirq_digl[i];
        while (head->next != head) {
            struct dev_intx_gsi_link *dl =
                container_of(head->next, struct dev_intx_gsi_link, list);
            list_del_plain(&dl->list);
            free(dl);
        }
    }
    free(d->hvm_irq);
}

/* ---- C1-B Stage 2: p1-xen-419/0013 MSI-X pdev->msi_list RCU lifecycle ---- */

#define PCI_CAP_ID_MSIX                   0x11U
#define PCI_MSIX_ENTRY_SIZE               16UL
#define PCI_MSIX_ENTRY_VECTOR_CTRL_OFFSET 12UL
#define PCI_MSIX_VECTOR_BITMASK           1UL
#define X86EMUL_OKAY                      0
#define X86EMUL_UNHANDLEABLE              1

#define XEN_LIST_POISON1 ((struct list_head *)(uintptr_t)0x0100100100100100ULL)
#define XEN_LIST_POISON2 ((struct list_head *)(uintptr_t)0x0200200200200200ULL)

#ifdef FIX_C1B_XEN
static inline void xen_list_del_rcu(struct list_head *e) {
    e->next->prev = e->prev;
    e->prev->next = e->next;
    e->prev = XEN_LIST_POISON2;
}
#else
static inline void xen_list_del_poison(struct list_head *e) {
    e->next->prev = e->prev;
    e->prev->next = e->next;
    e->next = XEN_LIST_POISON1;
    e->prev = XEN_LIST_POISON2;
}
#endif

__attribute__((noinline))
static void xen_xfree(void *p) {
    asm volatile("" : : "r"(p) : "memory");
    free(p);
}

struct rcu_head {
    struct rcu_head *next;
    void (*func)(struct rcu_head *rcu);
};

static struct rcu_head *g_msi_rcu_q = NULL;

#ifdef FIX_C1B_XEN
static void xen_call_rcu(struct rcu_head *h, void (*fn)(struct rcu_head *)) {
    h->func = fn;
    h->next = g_msi_rcu_q;
    g_msi_rcu_q = h;
}
#endif

static void xen_drain_rcu(void) {
    while (g_msi_rcu_q) {
        struct rcu_head *h = g_msi_rcu_q;
        g_msi_rcu_q = h->next;
        h->func(h);
    }
}

struct msi_desc {
    struct {
        uint8_t type;
        uint8_t pad[3];
        uint16_t entry_nr;
        uint16_t pad2;
    } msi_attrib;
    const void *pi_desc;
    struct list_head list;
    struct rcu_head rcu;
    void *dev;
    int irq;
};

_Static_assert(offsetof(struct msi_desc, list) == 0x10,
               "msi_desc.list offset must match xen-syms (+0x10)");

struct pci_dev {
    struct list_head msi_list;
};

struct msixtbl_entry {
    struct pci_dev *pdev;
    unsigned long gtable;
    unsigned long table_len;
};

struct msi_irq_desc {
    int locked;
    struct msi_desc *msi_desc;
    int masked_calls;
};

static struct msi_irq_desc g_msi_irqs[64];
static struct msi_desc *g_race_reassign_irq_to = NULL;

static struct msi_irq_desc *msi_irq_to_desc(int irq) {
    if (irq < 0 || irq >= 64) {
        return NULL;
    }
    if (g_race_reassign_irq_to) {
        g_msi_irqs[irq].msi_desc = g_race_reassign_irq_to;
        g_race_reassign_irq_to = NULL;
    }
    return &g_msi_irqs[irq];
}

#ifdef FIX_C1B_XEN
static void free_msi_entry_rcu(struct rcu_head *rcu) {
    xen_xfree(container_of(rcu, struct msi_desc, rcu));
}
#endif

__attribute__((noinline))
static int msi_free_irq(struct msi_desc *entry) {
    if (entry->irq >= 0 && entry->irq < 64) {
        g_msi_irqs[entry->irq].msi_desc = NULL;
    }
#ifdef FIX_C1B_XEN
    xen_list_del_rcu(&entry->list);
    xen_call_rcu(&entry->rcu, free_msi_entry_rcu);
#else
    xen_list_del_poison(&entry->list);
    xen_xfree(entry);
#endif
    return 0;
}

__attribute__((noinline))
static struct msi_desc *msixtbl_addr_to_desc(struct list_head *head,
                                             struct msi_desc *cur_pos,
                                             unsigned int want_nr) {
    for (struct list_head *n = cur_pos->list.next; n != head; n = n->next) {
        struct msi_desc *desc = container_of(n, struct msi_desc, list);
        if (desc->msi_attrib.type == PCI_CAP_ID_MSIX &&
            desc->msi_attrib.entry_nr == want_nr) {
            return desc;
        }
    }
    return NULL;
}

__attribute__((noinline))
static int msixtbl_write(const struct msixtbl_entry *entry,
                         unsigned long address, unsigned long val) {
    const struct msi_desc *msi_desc = NULL;
    unsigned int nr_entry =
        (unsigned int)((address - entry->gtable) / PCI_MSIX_ENTRY_SIZE);

    for (struct list_head *n = entry->pdev->msi_list.next;
         n != &entry->pdev->msi_list; n = n->next) {
        struct msi_desc *d = container_of(n, struct msi_desc, list);
        if (d->msi_attrib.type == PCI_CAP_ID_MSIX &&
            d->msi_attrib.entry_nr == nr_entry) {
            msi_desc = d;
            break;
        }
    }
    if (!msi_desc) {
        return X86EMUL_UNHANDLEABLE;
    }
#ifdef FIX_C1B_XEN
    int irq = *(const volatile int *)&msi_desc->irq;
    if (irq < 0) {
        return X86EMUL_UNHANDLEABLE;
    }
    struct msi_irq_desc *desc = msi_irq_to_desc(irq);
#else
    if (msi_desc->irq < 0) {
        return X86EMUL_UNHANDLEABLE;
    }
    struct msi_irq_desc *desc = msi_irq_to_desc(msi_desc->irq);
#endif
    if (!desc) {
        return X86EMUL_UNHANDLEABLE;
    }
    desc->locked = 1;
#ifdef FIX_C1B_XEN
    if (desc->msi_desc != msi_desc) {
        desc->locked = 0;
        return X86EMUL_OKAY;
    }
#else
    if (!desc->msi_desc) {
        desc->locked = 0;
        return X86EMUL_OKAY;
    }
#endif
    if (val & PCI_MSIX_VECTOR_BITMASK) {
        desc->masked_calls++;
    }
    desc->locked = 0;
    return X86EMUL_OKAY;
}

static void fn_c1b_stage1_pt_irq_bounds(void *ctx) {
    (void)ctx;
    struct pt_domain d;
    memset(&d, 0, sizeof(d));
    d.is_hwdom = false;
    d.nr_pirqs = 64;
    for (unsigned int i = 0; i < 64; i++) {
        INIT_LIST_HEAD(&d.pirq_digl[i]);
    }

    void *adj_before = malloc(128);
    d.hvm_irq = (struct hvm_irq *)calloc(1, HVM_IRQ_DOMU_ALLOC_BYTES);
    void *adj_after = malloc(128);
    if (!adj_before || !d.hvm_irq || !adj_after) {
        _exit(2);
    }
    pc_poison_with_canary_fn(adj_before, 128);
    pc_poison_with_canary_fn(adj_after, 128);
    d.hvm_irq->nr_gsis = NR_HVM_DOMU_IRQS;

    struct xen_domctl_bind_pt_irq valid_bind = {
        .machine_irq = 17,
        .irq_type = PT_IRQ_TYPE_PCI,
        .u.pci = { .bus = 0, .device = 5, .intx = 1 },
    };
    if (pt_irq_create_bind(&d, &valid_bind) != 0) {
        _exit(3);
    }
    struct hvm_irq_dpci *orig_dpci = d.hvm_irq->dpci;
    dpci_softirq(&d, 17);
    vioapic_update_EOI(&d, hvm_pci_intx_gsi(5, 1));
    if (pt_irq_destroy_bind(&d, &valid_bind) != 0) {
        _exit(4);
    }

#if BUILT_WITH_ASAN
    /* Byte 159 (bit 1275: device=255, intx=255) is 43B past 116B struct hvm_irq */
    struct xen_domctl_bind_pt_irq oob_heap_bind = {
        .machine_irq = 18,
        .irq_type = PT_IRQ_TYPE_MSI_TRANSLATE,
        .u.pci = { .bus = 0, .device = 255, .intx = 255 },
    };
    int rc_heap = pt_irq_create_bind(&d, &oob_heap_bind);
    if (rc_heap == 0) {
        dpci_softirq(&d, 18);
    } else if (rc_heap != -EINVAL || pt_irq_destroy_bind(&d, &oob_heap_bind) != -EINVAL) {
        _exit(5);
    }
#endif

    /*
     * Bit 508 (448 + 60 => device=127, intx=0) sets bit 60 of hvm_irq->dpci
     * (+56..+63), turning canonical userspace orig_dpci into a non-canonical
     * pointer so dpci_softirq faults on a pure data load in native mode.
     */
    struct xen_domctl_bind_pt_irq oob_dpci_bind = {
        .machine_irq = 19,
        .irq_type = PT_IRQ_TYPE_PCI,
        .u.pci = { .bus = 0, .device = 127, .intx = 0 },
    };
    int rc_dpci = pt_irq_create_bind(&d, &oob_dpci_bind);
    if (rc_dpci == 0) {
        dpci_softirq(&d, 19);
        _exit(6);
    }
    if (rc_dpci != -EINVAL || pt_irq_destroy_bind(&d, &oob_dpci_bind) != -EINVAL) {
        _exit(7);
    }
    if (d.hvm_irq->dpci != orig_dpci) {
        _exit(8);
    }

    cleanup_pt_domain(&d, orig_dpci);
    free(adj_after);
    free(adj_before);
}

static void fn_c1b_stage2_msix_lifecycle(void *ctx) {
    (void)ctx;
    g_msi_rcu_q = NULL;
    g_race_reassign_irq_to = NULL;
    memset(g_msi_irqs, 0, sizeof(g_msi_irqs));

    struct pci_dev pdev;
    INIT_LIST_HEAD(&pdev.msi_list);

    void *canary_slab = malloc(sizeof(struct msi_desc));
    struct msi_desc *m0 = (struct msi_desc *)calloc(1, sizeof(*m0));
    struct msi_desc *m1 = (struct msi_desc *)calloc(1, sizeof(*m1));
    if (!canary_slab || !m0 || !m1) {
        _exit(2);
    }
    pc_poison_with_canary_fn(canary_slab, sizeof(struct msi_desc));

    m0->msi_attrib.type = PCI_CAP_ID_MSIX;
    m0->msi_attrib.entry_nr = 0;
    m0->irq = 10;
    m1->msi_attrib.type = PCI_CAP_ID_MSIX;
    m1->msi_attrib.entry_nr = 1;
    m1->irq = 11;
    g_msi_irqs[10].msi_desc = m0;
    g_msi_irqs[11].msi_desc = m1;
    list_add_tail(&m0->list, &pdev.msi_list);
    list_add_tail(&m1->list, &pdev.msi_list);

    /* 1. Concurrent IRQ reassignment during msixtbl_write */
    struct msi_desc m_other;
    memset(&m_other, 0, sizeof(m_other));
    m_other.msi_attrib.type = PCI_CAP_ID_MSIX;
    m_other.msi_attrib.entry_nr = 7;
    m_other.irq = 11;

    struct msixtbl_entry tbl = {
        .pdev = &pdev,
        .gtable = 0xf0000000UL,
        .table_len = 0x100UL,
    };
    g_race_reassign_irq_to = &m_other;
    (void)msixtbl_write(&tbl,
                        0xf0000000UL + PCI_MSIX_ENTRY_SIZE + PCI_MSIX_ENTRY_VECTOR_CTRL_OFFSET,
                        PCI_MSIX_VECTOR_BITMASK);
    int wrong_mask_calls = g_msi_irqs[11].masked_calls;

    /* 2. Concurrent msi_free_irq(m0) vs RCU reader msixtbl_addr_to_desc */
    msi_free_irq(m0);
    struct msi_desc *found = msixtbl_addr_to_desc(&pdev.msi_list, m0, 1);
    xen_drain_rcu();

    msi_free_irq(m1);
    xen_drain_rcu();
    free(canary_slab);

    if (found != m1 || wrong_mask_calls != 0) {
        _exit(9);
    }
}

static void fn_c1b_chained_2stage_passthrough(void *ctx) {
    struct domain dom0, stubdom, hvm, other_dom;
    init_c1a_domains(&dom0, &stubdom, &hvm, &other_dom, NULL);
    host_mm_unpoison_all();

    /* XSM_DM_PRIV enforces passthrough bind_pt_irq target confinement */
    if (xsm_default_action(XSM_DM_PRIV, &hvm, &hvm) != -EPERM ||
        xsm_default_action(XSM_DM_PRIV, &stubdom, &dom0) != -EPERM ||
        xsm_default_action(XSM_DM_PRIV, &stubdom, &hvm) != 0) {
        _exit(10);
    }

    fn_c1b_stage1_pt_irq_bounds(ctx);
    fn_c1b_stage2_msix_lifecycle(ctx);
}

static int run_c1b_suite(void) {
    printf("=== MODEL C1-B 2-STAGE PASSTHROUGH SUITE (FIX_C1B_XEN=%d) ===\n", IS_FIXED_C1B);

    pc_guard_report_t rep_pt;
    if (pc_guard_run_forked(fn_c1b_stage1_pt_irq_bounds, NULL, &rep_pt) != 0) {
        return 2;
    }
    pc_guard_print_report("c1b_stage1_pt_irq_bounds", &rep_pt);

    pc_guard_report_t rep_msix;
    if (pc_guard_run_forked(fn_c1b_stage2_msix_lifecycle, NULL, &rep_msix) != 0) {
        return 2;
    }
    pc_guard_print_report("c1b_stage2_msix_rcu_lifecycle", &rep_msix);

    pc_guard_report_t rep_chain;
    if (pc_guard_run_forked(fn_c1b_chained_2stage_passthrough, NULL, &rep_chain) != 0) {
        return 2;
    }
    pc_guard_print_report("c1b_chained_2stage_passthrough", &rep_chain);

    int total_canary = rep_pt.canary_hits + rep_msix.canary_hits + rep_chain.canary_hits;
    int total_pc_ctrl = rep_pt.pc_controlled + rep_msix.pc_controlled + rep_chain.pc_controlled;
    int total_unknown = rep_pt.pc_unknown + rep_msix.pc_unknown + rep_chain.pc_unknown;

    printf("C1B_TOTAL_CANARY_HITS=%d\n", total_canary);
    printf("C1B_OBSERVED_PC_CONTROLLED_COUNT=%d\n", total_pc_ctrl);
    printf("C1B_PC_UNKNOWN_SANITIZER_EXIT_COUNT=%d\n", total_unknown);

    if (total_canary != 0 || total_pc_ctrl != 0) {
        fprintf(stderr, "FAIL: unexpected canary/PC control in Model C1-B\n");
        return 2;
    }

#if IS_FIXED_C1B
    if (rep_pt.exit_status != 0 || rep_pt.pc_unknown != 0 ||
        rep_msix.exit_status != 0 || rep_msix.pc_unknown != 0 ||
        rep_chain.exit_status != 0 || rep_chain.pc_unknown != 0) {
        fprintf(stderr, "FAIL: Model C1-B post-fix expected clean exit=0 across all 3 subtests\n");
        return 1;
    }
    printf("C1B_POST_FIX_STATUS=VERIFIED_ZERO_PC_CONTROL_POST_FIX\n");
    return 0;
#else
    if (rep_pt.exit_status == 0 || rep_msix.exit_status == 0 || rep_chain.exit_status == 0) {
        fprintf(stderr, "FAIL: Model C1-B pre-fix expected bounds/lifetime fault across all 3 subtests\n");
        return 2;
    }
#  if !BUILT_WITH_ASAN
    if (rep_pt.pc_unknown != 0 || rep_msix.pc_unknown != 0 || rep_chain.pc_unknown != 0) {
        fprintf(stderr, "FAIL: Model C1-B native pre-fix expected valid signal telemetry (pc_unknown=0)\n");
        return 2;
    }
#  endif
    printf("C1B_PRE_FIX_BOUNDS_LIFETIME_FAULTS_OBSERVED=3\n");
    return 0;
#endif
}

int main(int argc, char **argv) {
    const char *suite = "all";
    for (int i = 1; i < argc; i++) {
        if (strcmp(argv[i], "--suite") == 0 && i + 1 < argc) {
            suite = argv[++i];
        }
    }

    if (strcmp(suite, "c1a-stage1") == 0) {
        return run_c1a_stage1_unit_suite();
    }
    if (strcmp(suite, "c1a-chain") == 0) {
        return run_c1a_chain_suite();
    }
    if (strcmp(suite, "c1b") == 0) {
        return run_c1b_suite();
    }
    if (strcmp(suite, "all") == 0) {
        int rc1 = run_c1a_stage1_unit_suite();
        if (rc1 != 0) {
            return rc1;
        }
        int rc2 = run_c1a_chain_suite();
        if (rc2 != 0) {
            return rc2;
        }
        int rc3 = run_c1b_suite();
        if (rc3 != 0) {
            return rc3;
        }
        printf("LANE_19_C_SUITE_ALL_OK=1\n");
        return 0;
    }

    fprintf(stderr, "Unknown --suite %s\n", suite);
    return 2;
}
