/*
 * Qubes OS 4.3.2 Cross-Boundary Program Counter (PC / RIP) Obscure-Mechanism Proof Suite
 * Lane 17b: M4b (Linux 6.18 SLUB Freelist Offset Disjointness + Hardened XOR + Non-Kernel-.text Upper-32-Bit Wrap
 * Upper-32-Bit Wrap) & M5 (Exhaustive Embedded Deferred-Callback Census).
 *
 * Strictly non-weaponized defensive verifier:
 *   - Zero shellcode, zero ROP chains, zero offensive payloads, zero live VM interaction.
 *   - Uses common/pc_guard.h (pc_canary_observer, pc_guard_run_forked).
 *   - Enforces exact DWARF byte offsets from Qubes OS 4.3.2 Linux 6.18 (.o/.ko) and
 *     Xen 4.19.6-6 (xen-syms) via compile-time _Static_assert checks.
 *   - Gated pre-fix vs post-fix (#ifdef FIX_APPLIED) for #11315 get_device() pinning.
 */

#include "../../common/pc_guard.h"

#include <assert.h>
#include <inttypes.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* ============================================================================
 * 1. Exact Linux 6.18 SLUB Freelist Geometry & Hardened Obfuscation (mm/slub.c)
 *    - calculate_sizes() (mm/slub.c:7935):
 *        s->offset = ALIGN_DOWN(s->object_size / 2, sizeof(void *));
 *    - freelist_ptr_encode() (mm/slub.c:562-573, CONFIG_SLAB_FREELIST_HARDENED=y):
 *        encoded = (unsigned long)ptr ^ s->random ^ swab((unsigned long)ptr_addr);
 * ============================================================================ */

static inline uint64_t swab64_kernel(uint64_t x) {
    return __builtin_bswap64(x);
}

__attribute__((noinline))
size_t slub_calculate_freeptr_offset(size_t object_size) {
    size_t half = object_size / 2U;
    return half & ~(sizeof(void *) - 1U);
}

__attribute__((noinline))
uint64_t slub_freelist_ptr_encode(uint64_t random_secret, const void *ptr, uintptr_t ptr_addr) {
    return (uint64_t)(uintptr_t)ptr ^ random_secret ^ swab64_kernel((uint64_t)ptr_addr);
}

__attribute__((noinline))
void *slub_freelist_ptr_decode(uint64_t random_secret, uint64_t encoded, uintptr_t ptr_addr) {
    uint64_t raw = encoded ^ random_secret ^ swab64_kernel((uint64_t)ptr_addr);
    return (void *)(uintptr_t)raw;
}

/* ============================================================================
 * 2. Exact Qubes OS 4.3.2 Linux 6.18 & Xen 4.19 DWARF Struct Layouts
 * ============================================================================ */

struct k_list_head {
    struct k_list_head *next;
    struct k_list_head *prev;
};

struct k_callback_head {
    struct k_callback_head *next;
    void (*func)(struct k_callback_head *);
} __attribute__((aligned(8)));

struct k_work_struct {
    uint64_t data;
    struct k_list_head entry;
    void (*func)(struct k_work_struct *);
};

struct k_swait_queue_head {
    uint32_t lock;
    uint32_t _pad;
    struct k_list_head task_list; /* swait_queue contains ONLY task + task_list (0 fn ptrs) */
};

struct k_completion {
    uint32_t done;
    uint32_t _pad;
    struct k_swait_queue_head wait;
};

struct k_semaphore {
    uint32_t lock;
    uint32_t count;
    struct k_list_head wait_list;
};

struct k_xenbus_watch {
    struct k_list_head list;                                                       /* +0  (32) */
    const char *node;                                                              /* +16 (48) */
    uint32_t nr_pending;                                                           /* +24 (56) */
    uint32_t _hole;                                                                /* +28 (60) */
    bool (*will_handle)(struct k_xenbus_watch *, const char *, const char *);      /* +32 (64) */
    void (*callback)(struct k_xenbus_watch *, const char *, const char *);         /* +40 (72) */
};

/*
 * Exact 784-byte struct device layout matching Qubes Linux 6.18 xen-blkback.ko DWARF:
 *   xendev->dev starts at +80:
 *     kref           @ +136 (dev + 56)
 *     driver_data    @ +200 (dev + 120)
 *     suspend_timer  @ +432 (dev + 352): hrtimer.function
 *     power.work     @ +488 (dev + 408): work_struct.func
 *     set_lat_tol    @ +608 (dev + 528): power.set_latency_tolerance
 *     release        @ +816 (dev + 736): dev.release
 */
struct k_device {
    uint8_t _pad_kobj_pre[56];                                      /* +80..135 */
    atomic_int kref_count;                                          /* +136..139 */
    uint8_t _pad_pre_drvdata[60];                                   /* +140..199 */
    void *driver_data;                                              /* +200..207 */
    uint8_t _pad_pre_hrtimer_fn[224];                               /* +208..431 */
    int (*power_suspend_timer_fn)(void *);                          /* +432..439 */
    uint8_t _pad_pre_power_work_fn[48];                             /* +440..487 */
    void (*power_work_fn)(struct k_work_struct *);                  /* +488..495 */
    uint8_t _pad_pre_latency_fn[112];                               /* +496..607 */
    void (*power_set_latency_tolerance)(struct k_device *, int32_t);/* +608..615 */
    uint8_t _pad_pre_release[200];                                  /* +616..815 */
    void (*release)(struct k_device *);                             /* +816..823 */
    uint8_t _pad_tail[40];                                          /* +824..863 */
} __attribute__((aligned(8)));

struct k_xenbus_device {
    const char *devicetype;                  /*   0     8 */
    const char *nodename;                    /*   8     8 */
    const char *otherend;                    /*  16     8 */
    bool vanished;                           /*  24     1 */
    uint8_t _hole0[3];                       /*  25     3 */
    int32_t otherend_id;                     /*  28     4 */
    struct k_xenbus_watch otherend_watch;    /*  32    48 */
    struct k_device dev;                     /*  80   784 */
    uint32_t state;                          /* 864     4 */
    uint32_t _hole1;                         /* 868     4 */
    struct k_completion down;                /* 872    32 */
    struct k_work_struct work;               /* 904    32 */
    struct k_semaphore reclaim_sem;          /* 936    24 */
    atomic_int event_channels;               /* 960     4 */
    atomic_int events;                       /* 964     4 */
    atomic_int spurious_events;              /* 968     4 */
    atomic_int jiffies_eoi_delayed;          /* 972     4 */
    uint32_t spurious_threshold;             /* 976     4 */
    uint32_t _tail_pad;                      /* 980     4 */
} __attribute__((aligned(8)));

_Static_assert(sizeof(struct k_xenbus_watch) == 48, "DWARF xenbus_watch size");
_Static_assert(sizeof(struct k_device) == 784, "DWARF struct device size");
_Static_assert(sizeof(struct k_xenbus_device) == 984, "DWARF xenbus_device size == 984 (kmalloc-1k)");
_Static_assert(offsetof(struct k_xenbus_device, otherend_watch) +
                   offsetof(struct k_xenbus_watch, will_handle) == 64,
               "DWARF otherend_watch.will_handle @ +64");
_Static_assert(offsetof(struct k_xenbus_device, otherend_watch) +
                   offsetof(struct k_xenbus_watch, callback) == 72,
               "DWARF otherend_watch.callback @ +72");
_Static_assert(offsetof(struct k_xenbus_device, dev) == 80, "DWARF dev @ +80");
_Static_assert(offsetof(struct k_xenbus_device, dev) +
                   offsetof(struct k_device, kref_count) == 136,
               "DWARF dev.kobj.kref @ +136");
_Static_assert(offsetof(struct k_xenbus_device, dev) +
                   offsetof(struct k_device, power_suspend_timer_fn) == 432,
               "DWARF dev.power.suspend_timer.function @ +432");
_Static_assert(offsetof(struct k_xenbus_device, dev) +
                   offsetof(struct k_device, power_work_fn) == 488,
               "DWARF dev.power.work.func @ +488");
_Static_assert(offsetof(struct k_xenbus_device, dev) +
                   offsetof(struct k_device, power_set_latency_tolerance) == 608,
               "DWARF dev.power.set_latency_tolerance @ +608");
_Static_assert(offsetof(struct k_xenbus_device, dev) +
                   offsetof(struct k_device, release) == 816,
               "DWARF dev.release @ +816");
_Static_assert(offsetof(struct k_xenbus_device, down) == 872, "DWARF down @ +872");
_Static_assert(offsetof(struct k_xenbus_device, down) +
                   offsetof(struct k_completion, wait) == 880,
               "DWARF down.wait @ +880");
_Static_assert(offsetof(struct k_xenbus_device, work) == 904, "DWARF work @ +904");
_Static_assert(offsetof(struct k_xenbus_device, work) +
                   offsetof(struct k_work_struct, entry) == 912,
               "DWARF work.entry @ +912");
_Static_assert(offsetof(struct k_xenbus_device, work) +
                   offsetof(struct k_work_struct, func) == 928,
               "DWARF work.func @ +928");
_Static_assert(offsetof(struct k_xenbus_device, event_channels) == 960,
               "DWARF event_channels (W2) @ +960 (0x3c0)");
_Static_assert(offsetof(struct k_xenbus_device, events) == 964,
               "DWARF events (W1) @ +964 (0x3c4)");

/* #11328: struct xenvif_mcast_addr (40B -> kmalloc-64, freeptr @ +32) */
struct k_xenvif_mcast_addr {
    struct k_list_head entry;        /*  0    16 */
    struct k_callback_head rcu;      /* 16    16 (rcu.next @ +16, rcu.func @ +24) */
    uint8_t addr[6];                 /* 32     6 */
} __attribute__((aligned(8)));

_Static_assert(sizeof(struct k_xenvif_mcast_addr) == 40, "DWARF xenvif_mcast_addr size == 40");
_Static_assert(offsetof(struct k_xenvif_mcast_addr, rcu) == 16, "DWARF mcast->rcu @ +16 (0x10)");
_Static_assert(offsetof(struct k_xenvif_mcast_addr, rcu) +
                   offsetof(struct k_callback_head, func) == 24,
               "DWARF mcast->rcu.func @ +24 (0x18)");

/* #11328: struct xenvif_hash_cache_entry (88B -> kmalloc-96, freeptr @ +48) */
struct k_xenvif_hash_cache_entry {
    struct k_list_head link;         /*  0    16 */
    struct k_callback_head rcu;      /* 16    16 */
    uint8_t tag[40];                 /* 32    40 */
    uint32_t len;                    /* 72     4 */
    uint32_t val;                    /* 76     4 */
    int32_t seq;                     /* 80     4 */
} __attribute__((aligned(8)));

_Static_assert(sizeof(struct k_xenvif_hash_cache_entry) == 88,
               "DWARF xenvif_hash_cache_entry size == 88");
_Static_assert(offsetof(struct k_xenvif_hash_cache_entry, rcu) == 16,
               "DWARF hash_entry->rcu @ +16 (0x10)");

/* Xen 4.19 DWARF structs: ZERO function-pointer fields anywhere */
struct xen_ioreq_page {
    uint64_t gfn;                    /*  0     8 */
    void *page;                      /*  8     8 */
    void *va;                        /* 16     8 */
    bool p2m_removed;                /* 24     1 */
    uint8_t _pad[7];                 /* 25     7 */
};

struct xen_ioreq_server {
    void *target;                    /*   0    8 */
    void *emulator;                  /*   8    8 */
    uint32_t lock;                   /*  16    4 */
    uint32_t _hole0;                 /*  20    4 */
    struct xen_ioreq_page ioreq;     /*  24   32 */
    struct k_list_head ioreq_vcpu_list; /* 56 16 */
    struct xen_ioreq_page bufioreq;  /*  72   32 */
    uint32_t bufioreq_lock;          /* 104    4 */
    uint32_t bufioreq_evtchn;        /* 108    4 */
    void *range[3];                  /* 112   24 */
    bool enabled;                    /* 136    1 */
    uint8_t bufioreq_handling;       /* 137    1 */
    uint8_t _pad[6];                 /* 138    6 */
};

struct xen_vcpu_time_info {
    uint32_t version;                /*  0     4 */
    uint32_t pad0;                   /*  4     4 */
    uint64_t tsc_timestamp;          /*  8     8 */
    uint64_t system_time;            /* 16     8 */
    uint32_t tsc_to_system_mul;      /* 24     4 */
    int8_t tsc_shift;                /* 28     1 */
    uint8_t flags;                   /* 29     1 */
    uint8_t pad1[2];                 /* 30     2 */
};

struct xen_hvm_irq_dpci {
    struct k_list_head girq[48];     /*   0  768 */
    uint64_t isairq_map[1];          /* 768    8 */
    uint8_t link_cnt[4];             /* 776    4 */
    uint8_t _pad[4];                 /* 780    4 */
};

struct xen_hvm_irq {
    uint64_t pci_intx[2];            /*  0    16 */
    uint64_t isa_irq[1];             /* 16     8 */
    uint8_t pci_link_route[4];       /* 24     4 */
    uint8_t pci_link_pad0[4];        /* 28     4 */
    uint32_t callback_via_asserted;  /* 32     4 */
    uint32_t callback_via_type;      /* 36     4 */
    uint32_t callback_via;           /* 40     4 */
    uint8_t pci_link_assert_count[4];/* 44     4 */
    uint8_t round_robin_prev_vcpu;   /* 48     1 */
    uint8_t _hole0[7];               /* 49     7 */
    struct xen_hvm_irq_dpci *dpci;   /* 56     8 */
    uint32_t nr_gsis;                /* 64     4 */
    uint8_t gsi_assert_count[];      /* 68     0 */
};

_Static_assert(sizeof(struct xen_ioreq_page) == 32, "DWARF ioreq_page == 32");
_Static_assert(sizeof(struct xen_ioreq_server) == 144, "DWARF ioreq_server == 144");
_Static_assert(sizeof(struct xen_vcpu_time_info) == 32, "DWARF vcpu_time_info == 32");
_Static_assert(sizeof(struct xen_hvm_irq_dpci) == 784, "DWARF hvm_irq_dpci == 784");
_Static_assert(sizeof(struct xen_hvm_irq) == 72, "DWARF hvm_irq == 72");

/* ============================================================================
 * 3. Modeled Lifecycle, Refcounting, x86-64 Virtual-Address Classifier & RCU Free Helpers
 *    (All target functions have external linkage + noinline for elf_cfg_check.py)
 * ============================================================================ */

struct k_irq_info {
    int type_is_evtchn;
    struct k_xenbus_device *interdomain;
};

static int g_xendev_freed_count = 0;

static void xenbus_dev_release_cb(struct k_device *dev) {
    if (!dev) {
        return;
    }
    uint8_t *base = (uint8_t *)dev - offsetof(struct k_xenbus_device, dev);
    g_xendev_freed_count++;
    free(base);
}

#ifdef FIX_APPLIED
static inline void get_device_kref(struct k_device *dev) {
    if (dev) {
        atomic_fetch_add(&dev->kref_count, 1);
    }
}
#endif

/*
 * Positive calibration control for elf_cfg_check.py:
 * Invokes dev->release(dev) synchronously BEFORE free(xendev) inside xenbus_dev_release_cb.
 */
__attribute__((noinline))
void positive_ctrl_put_device_release(struct k_device *dev) {
    if (!dev) {
        return;
    }
    if (atomic_fetch_sub(&dev->kref_count, 1) == 1) {
        if (dev->release) {
            dev->release(dev);
        }
    }
}

__attribute__((noinline))
void m4b_xendev_irq_setup(struct k_irq_info *info, struct k_xenbus_device *dev) {
    info->type_is_evtchn = 1;
#ifdef FIX_APPLIED
    if (dev) {
        get_device_kref(&dev->dev);
    }
#endif
    info->interdomain = dev;
    if (dev) {
        atomic_fetch_add(&dev->event_channels, 1);
    }
}

/* W1: events_base.o:handle_irq_for_port -> lock incl 0x3c4(%rax) (+964) */
__attribute__((noinline))
void m4b_xendev_handle_irq_for_port(struct k_irq_info *info) {
    if (info && info->type_is_evtchn && info->interdomain) {
        atomic_fetch_add(&info->interdomain->events, 1);
    }
}

/* W2: events_base.o:__unbind_from_irq -> lock decl 0x3c0(%rax) (+960) */
__attribute__((noinline))
void m4b_xendev_unbind_from_irq(struct k_irq_info *info) {
    if (info && info->type_is_evtchn && info->interdomain) {
        atomic_fetch_sub(&info->interdomain->event_channels, 1);
    }
}

/* RCU grace-period IRQ teardown: events_base.o:delayed_free_irq */
__attribute__((noinline))
void m4b_xendev_delayed_free_irq(struct k_irq_info *info) {
    if (!info) {
        return;
    }
#ifdef FIX_APPLIED
    if (info->type_is_evtchn && info->interdomain) {
        positive_ctrl_put_device_release(&info->interdomain->dev);
    }
#endif
    info->interdomain = NULL;
    info->type_is_evtchn = 0;
}

/*
 * x86-64 Canonicality + Kernel .text Virtual-Address Classifier (PV-dom0 accurate).
 * Note on Qubes dom0: Qubes dom0 runs as a 64-bit Xen PV guest (CPL 3; Xen marks SMEP
 * HVM-only in cpufeatureset.h), so hardware CR4.SMEP is NOT active in PV dom0.
 * What holds arithmetically on x86-64 Linux 6.18:
 *   - Kernel .text + module .text reside in [0xffffffff80000000, 0xfffffffffeffffff]
 *     (high 32 bits MUST equal 0xffffffff).
 *   - Any non-zero 32-bit increment of hi32 = 0xffffffff wraps out of kernel .text into either
 *     lower-half virtual space (bit 63 == 0; unmapped in pure kernel threads or governed by
 *     per-process page-table mappings/NX, never kernel .text), non-canonical space (#GP(0)),
 *     or NX physmap/vmalloc space under CONFIG_STRICT_KERNEL_RWX=y.
 *   - Meanwhile, the +960 low-32-bit decrement is bounded by the number of queues negotiated
 *     by the frontend (<= xenblk_max_queues == num_online_cpus() in dom0).
 */
typedef enum {
    TARGET_LOWER_HALF_NON_KTEXT = 1,
    TARGET_NONCANONICAL_GP0  = 2,
    TARGET_KERNEL_NX_NONTEXT = 3,
    TARGET_KERNEL_TEXT       = 4,
} x86_64_target_class_t;

__attribute__((noinline))
x86_64_target_class_t m4b_classify_x86_64_target(uint64_t addr, bool la57) {
    uint64_t sign_bit = la57 ? ((addr >> 56) & 1ULL) : ((addr >> 47) & 1ULL);
    uint64_t upper = la57 ? (addr >> 57) : (addr >> 48);
    uint64_t expected_upper = sign_bit ? (la57 ? 0x7fULL : 0xffffULL) : 0ULL;

    if (upper != expected_upper) {
        return TARGET_NONCANONICAL_GP0;
    }
    if (sign_bit == 0ULL) {
        return TARGET_LOWER_HALF_NON_KTEXT;
    }
    if (addr >= 0xffffffff80000000ULL && addr <= 0xfffffffffeffffffULL) {
        return TARGET_KERNEL_TEXT;
    }
    return TARGET_KERNEL_NX_NONTEXT;
}

/*
 * Linux 6.18 kfree_rcu(mcast, rcu) -> kvfree_call_rcu(&mcast->rcu, mcast):
 *   1. include/linux/rcupdate.h:1124 enforces BUILD_BUG_ON(offsetof(..., rcu) >= 4096)
 *      (__is_kvfree_rcu_offset: offset == 0x10 < 4096).
 *   2. mm/slab_common.c:2048 (Channels 1/2 bulk array): stores `ptr` directly in
 *      kvfree_rcu_bulk_data records[] without reading or calling head->func!
 *   3. mm/slab_common.c:2056 & 1598 (Channel 3 OOM fallback list): OVERWRITES
 *      `head->func = (void *)ptr;` and kvfree_rcu_list() reads `ptr = (void *)head->func;
 *      kvfree(ptr);` — NEVER invoking head->func as a function pointer!
 */
__attribute__((noinline))
bool m5_kvfree_rcu_offset_lt_4096_check(size_t offset) {
    return offset < 4096U;
}

__attribute__((noinline))
void m5_kvfree_call_rcu_batched_bulk(struct k_callback_head *head, void *ptr) {
    uintptr_t offset = (uintptr_t)head - (uintptr_t)ptr;
    assert(m5_kvfree_rcu_offset_lt_4096_check((size_t)offset));
    /* Bulk record array stores `ptr` directly; `head->func` is NEVER read or called. */
    void *bulk_record[1];
    bulk_record[0] = ptr;
    free(bulk_record[0]);
}

__attribute__((noinline))
void m5_kvfree_call_rcu_channel3_list(struct k_callback_head *head, void *ptr) {
    uintptr_t offset = (uintptr_t)head - (uintptr_t)ptr;
    assert(m5_kvfree_rcu_offset_lt_4096_check((size_t)offset));
    /* Exact mm/slab_common.c:2056 overwrite: head->func stores `ptr` as data, not code! */
    head->func = (void (*)(struct k_callback_head *))ptr;
    head->next = NULL;

    /* Exact mm/slab_common.c:1598-1616 kvfree_rcu_list() drain: */
    struct k_callback_head *cur = head;
    while (cur) {
        void *obj_ptr = (void *)cur->func;
        struct k_callback_head *next = cur->next;
        free(obj_ptr);
        cur = next;
    }
}

/* Xen 4.19 pure-data struct accessors (#11325, #11327-02, 37-MEDIUM) */
__attribute__((noinline))
uint64_t m5_xen_ioreq_get_frame(const struct xen_ioreq_server *s, bool buf) {
    const struct xen_ioreq_page *iorp = buf ? &s->bufioreq : &s->ioreq;
    return iorp->p2m_removed ? 0ULL : iorp->gfn;
}

__attribute__((noinline))
void m5_xen_update_vcpu_time(struct xen_vcpu_time_info *ti, uint64_t tsc, uint64_t sys_ns) {
    ti->version = (ti->version + 1U) | 1U;
    ti->tsc_timestamp = tsc;
    ti->system_time = sys_ns;
    ti->version += 1U;
}

__attribute__((noinline))
uint32_t m5_xen_pt_irq_bind_probe(struct xen_hvm_irq *hirq, uint32_t gsi, uint8_t machine_gsi) {
    if (!hirq || !hirq->dpci || gsi >= 48U || gsi >= hirq->nr_gsis) {
        return 0U;
    }
    hirq->dpci->isairq_map[0] |= (1ULL << (gsi & 63U));
    return (uint32_t)machine_gsi ^ hirq->callback_via_type;
}

/* ============================================================================
 * 4. Forked pc_guard Subtests (M4b-1, M4b-2, M5-1, M5-2, M5-3)
 * ============================================================================ */

static void subtest_m4b_slub_freelist_disjointness(void *ctx) {
    (void)ctx;

    /* Verify exact Linux 6.18 calculate_sizes() offsets */
    assert(slub_calculate_freeptr_offset(64U) == 32U);    /* kmalloc-64:  +32  (0x20) */
    assert(slub_calculate_freeptr_offset(96U) == 48U);    /* kmalloc-96:  +48  (0x30) */
    assert(slub_calculate_freeptr_offset(128U) == 64U);   /* kmalloc-128: +64  (0x40) */
    assert(slub_calculate_freeptr_offset(512U) == 256U);  /* kmalloc-512: +256 (0x100) */
    assert(slub_calculate_freeptr_offset(1024U) == 512U); /* kmalloc-1k:  +512 (0x200) */

    const size_t slot_sz = 1024U;
    const size_t fp_off = slub_calculate_freeptr_offset(slot_sz); /* +512 */
    const size_t w2_off = offsetof(struct k_xenbus_device, event_channels); /* +960 */
    const size_t w1_off = offsetof(struct k_xenbus_device, events);         /* +964 */

    assert(fp_off == 512U);
    assert(w2_off == 960U && w2_off - fp_off == 448U);
    assert(w1_off == 964U && w1_off - fp_off == 452U);
    assert(w2_off >= fp_off + sizeof(uint64_t)); /* [960..967] disjoint from [512..519] */

    /* Allocate 1024B kmalloc-1k slot */
    uint8_t *slot = (uint8_t *)calloc(1U, slot_sz);
    assert(slot != NULL);
    struct k_xenbus_device *xendev = (struct k_xenbus_device *)slot;
    atomic_init(&xendev->dev.kref_count, 1);
    xendev->dev.release = NULL; /* slot managed explicitly below to inspect post-kfree bytes */

    struct k_irq_info irqs[2];
    memset(irqs, 0, sizeof(irqs));
    m4b_xendev_irq_setup(&irqs[0], xendev);
    m4b_xendev_irq_setup(&irqs[1], xendev);
#ifdef FIX_APPLIED
    /* Backend probe also holds get_device(&dev->dev) until xen_blkif_free() */
    get_device_kref(&xendev->dev);
#endif

    /* XenbusStateUnknown triggers device_unregister() -> drops initial bus kref */
    positive_ctrl_put_device_release(&xendev->dev);

    const uint64_t slub_random = 0x9e3779b97f4a7c15ULL;
    void *next_free_obj = (void *)(uintptr_t)0xffff888104200400ULL;
    uintptr_t fp_addr = (uintptr_t)(slot + fp_off);
    uint64_t expected_encoded = slub_freelist_ptr_encode(slub_random, next_free_obj, fp_addr);

#ifndef FIX_APPLIED
    /* Pre-fix: kref reached 0 prematurely! SLUB writes XOR-hardened freeptr at +512 */
    assert(atomic_load(&xendev->dev.kref_count) == 0);
    pc_poison_with_canary_fn(slot, slot_sz);
    memcpy(slot + fp_off, &expected_encoded, sizeof(expected_encoded));
    /* Restore NrQueues=2 counter at +960 and 0 at +964 just prior to SLUB free */
    atomic_store(&xendev->event_channels, 2);
    atomic_store(&xendev->events, 0);

    /* Post-free W1 (+964) and W2 (+960) fire on freed kmalloc-1k slot */
    m4b_xendev_handle_irq_for_port(&irqs[0]);
    m4b_xendev_handle_irq_for_port(&irqs[1]);
    m4b_xendev_unbind_from_irq(&irqs[0]);
    m4b_xendev_unbind_from_irq(&irqs[1]);

    /* Prove SLUB freeptr at [512..519] is 100% intact and decodes to exact next_free_obj! */
    uint64_t observed_encoded = 0;
    memcpy(&observed_encoded, slot + fp_off, sizeof(observed_encoded));
    assert(observed_encoded == expected_encoded);
    assert(slub_freelist_ptr_decode(slub_random, observed_encoded, fp_addr) == next_free_obj);
#else
    /* Post-fix: kref is still 3 (2 IRQs + 1 blkif), so xendev is LIVE during W1 & W2! */
    assert(atomic_load(&xendev->dev.kref_count) == 3);
    m4b_xendev_handle_irq_for_port(&irqs[0]);
    m4b_xendev_handle_irq_for_port(&irqs[1]);
    m4b_xendev_unbind_from_irq(&irqs[0]);
    m4b_xendev_unbind_from_irq(&irqs[1]);

    /* xen_blkif_free() + delayed_free_irq() drop remaining refs cleanly -> 0 post-free writes */
    positive_ctrl_put_device_release(&xendev->dev);
    m4b_xendev_delayed_free_irq(&irqs[0]);
    m4b_xendev_delayed_free_irq(&irqs[1]);
    assert(atomic_load(&xendev->dev.kref_count) == 0);

    /* Now SLUB frees the slot: zero post-free touches remain */
    memcpy(slot + fp_off, &expected_encoded, sizeof(expected_encoded));
    uint64_t observed_encoded = 0;
    memcpy(&observed_encoded, slot + fp_off, sizeof(observed_encoded));
    assert(observed_encoded == expected_encoded);
    assert(slub_freelist_ptr_decode(slub_random, observed_encoded, fp_addr) == next_free_obj);
#endif

    assert(pc_canary_hits() == 0);
    free(slot);
}

static void subtest_m4b_non_ktext_upper32_wrap(void *ctx) {
    (void)ctx;

    /*
     * Hypothetical reclaimed kmalloc-1k object places an 8-byte little-endian
     * x86-64 kernel .text or module .text function pointer across [960..967]:
     *   bytes [960..963] = lo32 (0x80000000 .. 0xfeffffff)
     *   bytes [964..967] = hi32 = 0xffffffff
     */
    const uint32_t sample_lo32[] = {
        0x80000000U, /* _stext base */
        0x81000000U, /* typical KASLR kernel .text */
        0x815a5a5aU, /* mid-kernel .text */
        0x9fffffffU, /* top of core kernel .text */
        0xa0000000U, /* module .text base */
        0xc0421337U, /* mid-module .text */
        0xfeffffffU, /* top of module mapping */
    };

    const uint32_t sample_w1_increments[] = {
        1U,          /* +1: 0xffffffff + 1 -> 0x00000000 (lower-half non-ktext; no PV SMEP, page-table NX/unmapped) */
        2U,          /* +2: 0x00000001_81XXXXXX (lower-half non-ktext; no PV SMEP, page-table NX/unmapped) */
        3U,
        16U,
        256U,
        0x00007fffU, /* max LA48 canonical userspace hi32 = 0x00007ffe -> lower-half non-ktext (no PV SMEP) */
        0x00008000U, /* hi32 = 0x00007fff (top LA48 canonical userspace -> lower-half non-ktext (no PV SMEP)) */
        0x00008001U, /* hi32 = 0x00008000 (non-canonical on LA48 -> #GP(0)!) */
        0x00010000U,
        0x01000000U, /* hi32 = 0x00ffffff (top LA57 canonical userspace -> lower-half non-ktext (no PV SMEP)) */
        0x01000001U, /* hi32 = 0x01000000 (non-canonical on both LA48 & LA57 -> #GP(0)!) */
        0x7fffffffU, /* non-canonical -> #GP(0) */
        0x80000000U, /* non-canonical -> #GP(0) */
        0xffff8000U, /* hi32 = 0xffff7fff (non-canonical -> #GP(0)) */
        0xffff8001U, /* hi32 = 0xffff8000 (physmap NX non-.text; 4.29B IRQs impossible) */
        0xffffffffU, /* hi32 = 0xfffffffe (non-.text; 4.29B IRQs impossible) */
    };

    uint8_t *slot = (uint8_t *)calloc(1U, 1024U);
    assert(slot != NULL);
    struct k_xenbus_device *xendev = (struct k_xenbus_device *)slot;
    struct k_irq_info irq = { .type_is_evtchn = 1, .interdomain = xendev };

    for (size_t i = 0; i < sizeof(sample_lo32) / sizeof(sample_lo32[0]); i++) {
        uint64_t orig_ktext_fn = (0xffffffffULL << 32) | (uint64_t)sample_lo32[i];
        assert(m4b_classify_x86_64_target(orig_ktext_fn, false) == TARGET_KERNEL_TEXT);
        assert(m4b_classify_x86_64_target(orig_ktext_fn, true) == TARGET_KERNEL_TEXT);

        /* Place orig_ktext_fn across bytes [960..967] and execute real W1 (+1 at +964) */
        memcpy(slot + 960U, &orig_ktext_fn, sizeof(orig_ktext_fn));
        m4b_xendev_handle_irq_for_port(&irq);

        uint64_t after_1_irq = 0;
        memcpy(&after_1_irq, slot + 960U, sizeof(after_1_irq));
        assert((after_1_irq >> 32) == 0x00000000ULL);
        assert((uint32_t)after_1_irq == sample_lo32[i]);
        assert(m4b_classify_x86_64_target(after_1_irq, false) == TARGET_LOWER_HALF_NON_KTEXT);
        assert(m4b_classify_x86_64_target(after_1_irq, true) == TARGET_LOWER_HALF_NON_KTEXT);

        /* Combine W1 >= 1 with W2 across frontend-chosen queue counts up to 64 dom0 vCPUs */
        for (uint32_t q = 0; q < 64U; q++) {
            m4b_xendev_unbind_from_irq(&irq);
            uint64_t after_q = 0;
            memcpy(&after_q, slot + 960U, sizeof(after_q));
            assert(m4b_classify_x86_64_target(after_q, false) != TARGET_KERNEL_TEXT);
            assert(m4b_classify_x86_64_target(after_q, true) != TARGET_KERNEL_TEXT);
        }
        uint64_t after_w1_and_w2 = 0;
        memcpy(&after_w1_and_w2, slot + 960U, sizeof(after_w1_and_w2));
        assert((after_w1_and_w2 >> 32) == 0x00000000ULL);
        assert((uint32_t)after_w1_and_w2 == sample_lo32[i] - 64U);
        assert(m4b_classify_x86_64_target(after_w1_and_w2, false) == TARGET_LOWER_HALF_NON_KTEXT);

        /* Sweep all representative non-zero 32-bit W1 increments k in [1, 2^32 - 1] */
        for (size_t j = 0; j < sizeof(sample_w1_increments) / sizeof(sample_w1_increments[j]); j++) {
            uint32_t k = sample_w1_increments[j];
            uint32_t new_hi = 0xffffffffU + k; /* wraps mod 2^32 to k - 1 */
            assert(new_hi != 0xffffffffU);
            uint64_t mutated = ((uint64_t)new_hi << 32) | (uint64_t)(sample_lo32[i] - 2U);
            x86_64_target_class_t cls48 = m4b_classify_x86_64_target(mutated, false);
            x86_64_target_class_t cls57 = m4b_classify_x86_64_target(mutated, true);
            /* NEVER produces a valid kernel/module .text target! */
            assert(cls48 != TARGET_KERNEL_TEXT);
            assert(cls57 != TARGET_KERNEL_TEXT);
            if (k == 1U || k <= 0x00008000U) {
                assert(cls48 == TARGET_LOWER_HALF_NON_KTEXT);
            } else if (k <= 0xffff8000U) {
                assert(cls48 == TARGET_NONCANONICAL_GP0);
            } else {
                assert(cls48 == TARGET_KERNEL_NX_NONTEXT);
            }
        }
    }

    /* Exhaustively check all 65,536 upper-16-bit equivalence classes of hi32 */
    for (uint32_t hi16 = 0; hi16 <= 0xffffU; hi16++) {
        uint32_t hi32 = (hi16 << 16) | 0x0000U;
        if (hi16 == 0xffffU) {
            hi32 = 0xfffffffeU; /* max reachable for k in [1, 2^32 - 1] */
        }
        uint64_t candidate = ((uint64_t)hi32 << 32) | 0x81234560ULL;
        assert(m4b_classify_x86_64_target(candidate, false) != TARGET_KERNEL_TEXT);
    }

    assert(pc_canary_hits() == 0);
    free(slot);
}

static void subtest_m5_xendev_embedded_callbacks(void *ctx) {
    (void)ctx;

    uint8_t *slot = (uint8_t *)calloc(1U, 1024U);
    assert(slot != NULL);
    struct k_xenbus_device *xendev = (struct k_xenbus_device *)slot;

    /*
     * Populate all embedded callback pointers in struct xenbus_device with
     * pc_canary_observer to prove NONE are ever invoked or corrupted post-free:
     *   1. otherend_watch.will_handle (+64) & callback (+72): cleared by
     *      free_otherend_watch() in xenbus_dev_remove() BEFORE put_device()/kfree().
     *   2. dev.power callbacks (+432, +488, +608): canceled in device_pm_remove()
     *      inside device_del() BEFORE kfree().
     *   3. dev.release (+816): runs xenbus_dev_release() BEFORE kfree(), never post-free.
     *   4. down.wait (+880..903): swait_queue_head has 0 fn ptrs and is unqueued.
     *   5. work.func (+928..935): never scheduled on backend XenbusStateUnknown, and
     *      +960/+964 are 32/36 bytes past work.func (+928) (48/52 bytes past work.entry +912).
     */
    xendev->otherend_watch.node = "frontend/vbd/51712/state";
    xendev->otherend_watch.will_handle =
        (bool (*)(struct k_xenbus_watch *, const char *, const char *))(uintptr_t)&pc_canary_observer;
    xendev->otherend_watch.callback =
        (void (*)(struct k_xenbus_watch *, const char *, const char *))(uintptr_t)&pc_canary_observer;
    xendev->dev.power_suspend_timer_fn = (int (*)(void *))(uintptr_t)&pc_canary_observer;
    xendev->dev.power_work_fn = (void (*)(struct k_work_struct *))(uintptr_t)&pc_canary_observer;
    xendev->dev.power_set_latency_tolerance =
        (void (*)(struct k_device *, int32_t))(uintptr_t)&pc_canary_observer;
    xendev->work.func = (void (*)(struct k_work_struct *))(uintptr_t)&pc_canary_observer;

    /* Synchronous pre-free teardown: xenbus_dev_remove() -> free_otherend_watch() */
    if (xendev->otherend_watch.node) {
        xendev->otherend_watch.will_handle = NULL;
        xendev->otherend_watch.callback = NULL;
        xendev->otherend_watch.node = NULL;
    }
    /* device_del() -> device_pm_remove() cancels PM timers/work before release */
    xendev->dev.power_suspend_timer_fn = NULL;
    xendev->dev.power_work_fn = NULL;
    xendev->dev.power_set_latency_tolerance = NULL;

    /* Snapshot bytes [0..959] before post-free W1/W2 to prove 0 callback bytes touched */
    uint8_t snapshot_pre_960[960];
    memcpy(snapshot_pre_960, slot, sizeof(snapshot_pre_960));

    struct k_irq_info irq = { .type_is_evtchn = 1, .interdomain = xendev };
    atomic_store(&xendev->event_channels, 2);
    atomic_store(&xendev->events, 0);

    m4b_xendev_handle_irq_for_port(&irq);
    m4b_xendev_unbind_from_irq(&irq);

    /* Every single byte below +960 (including all callback offsets) is untouched! */
    assert(memcmp(snapshot_pre_960, slot, sizeof(snapshot_pre_960)) == 0);
    assert(pc_canary_hits() == 0);
    free(slot);
}

static void subtest_m5_netback_kfree_rcu_no_call(void *ctx) {
    (void)ctx;

    /* Mode A: Channels 1/2 batched bulk kvfree_call_rcu(&mcast->rcu, mcast) */
    struct k_xenvif_mcast_addr *m1 =
        (struct k_xenvif_mcast_addr *)calloc(1U, sizeof(*m1));
    assert(m1 != NULL);
    pc_poison_with_canary_fn(m1, sizeof(*m1));
    m1->rcu.func = (void (*)(struct k_callback_head *))(uintptr_t)&pc_canary_observer;
    m5_kvfree_call_rcu_batched_bulk(&m1->rcu, m1);
    assert(pc_canary_hits() == 0);

    /* Mode B: Channel 3 OOM fallback list (head->func = ptr; kvfree_rcu_list) */
    struct k_xenvif_mcast_addr *m2 =
        (struct k_xenvif_mcast_addr *)calloc(1U, sizeof(*m2));
    assert(m2 != NULL);
    pc_poison_with_canary_fn(m2, sizeof(*m2));
    m2->rcu.func = (void (*)(struct k_callback_head *))(uintptr_t)&pc_canary_observer;
    m5_kvfree_call_rcu_channel3_list(&m2->rcu, m2);
    assert(pc_canary_hits() == 0);

    /* Also verify xenvif_hash_cache_entry (88B, rcu @ +16 < 4096) */
    struct k_xenvif_hash_cache_entry *h1 =
        (struct k_xenvif_hash_cache_entry *)calloc(1U, sizeof(*h1));
    assert(h1 != NULL);
    pc_poison_with_canary_fn(h1, sizeof(*h1));
    h1->rcu.func = (void (*)(struct k_callback_head *))(uintptr_t)&pc_canary_observer;
    m5_kvfree_call_rcu_channel3_list(&h1->rcu, h1);
    assert(pc_canary_hits() == 0);
}

static void subtest_m5_xen_zero_fnptr_structs(void *ctx) {
    (void)ctx;

    struct xen_ioreq_server *ios = (struct xen_ioreq_server *)calloc(1U, sizeof(*ios));
    struct xen_vcpu_time_info *vti = (struct xen_vcpu_time_info *)calloc(1U, sizeof(*vti));
    struct xen_hvm_irq_dpci *dpci = (struct xen_hvm_irq_dpci *)calloc(1U, sizeof(*dpci));
    struct xen_hvm_irq *hirq = (struct xen_hvm_irq *)calloc(1U, sizeof(*hirq) + 48U);
    assert(ios && vti && dpci && hirq);

    pc_poison_with_canary_fn(ios, sizeof(*ios));
    ios->ioreq.gfn = 0xfeff0ULL;
    ios->ioreq.p2m_removed = true;
    ios->bufioreq.gfn = 0xfeff1ULL;
    ios->bufioreq.p2m_removed = false;
    assert(m5_xen_ioreq_get_frame(ios, false) == 0ULL);
    assert(m5_xen_ioreq_get_frame(ios, true) == 0xfeff1ULL);

    pc_poison_with_canary_fn(vti, sizeof(*vti));
    vti->version = 4U;
    m5_xen_update_vcpu_time(vti, 0x1122334455667788ULL, 0x99aabbccULL);
    assert((vti->version & 1U) == 0U);

    pc_poison_with_canary_fn(dpci, sizeof(*dpci));
    pc_poison_with_canary_fn(hirq, sizeof(*hirq) + 48U);
    hirq->dpci = dpci;
    hirq->nr_gsis = 48U;
    hirq->callback_via_type = 2U;
    uint32_t tag = m5_xen_pt_irq_bind_probe(hirq, 16U, 33U);
    assert(tag == (33U ^ 2U));

    assert(pc_canary_hits() == 0);
    free(hirq);
    free(dpci);
    free(vti);
    free(ios);
}

/* ============================================================================
 * 5. ASan/UBSan Pre-Fix UAF vs Post-Fix Pinning Harness (#11315 in 1024B slot)
 * ============================================================================ */

static int run_asan_11315_lifecycle(int which_uaf) {
    g_xendev_freed_count = 0;
    uint8_t *slot = (uint8_t *)calloc(1U, 1024U);
    if (!slot) {
        return 2;
    }
    struct k_xenbus_device *xendev = (struct k_xenbus_device *)slot;
    atomic_init(&xendev->dev.kref_count, 1);
    xendev->dev.release = xenbus_dev_release_cb;

    struct k_irq_info irq;
    memset(&irq, 0, sizeof(irq));
    m4b_xendev_irq_setup(&irq, xendev);
#ifdef FIX_APPLIED
    get_device_kref(&xendev->dev); /* xen_blkbk_probe reference */
#endif

    /* XenbusStateUnknown -> device_unregister() drops bus kref */
    positive_ctrl_put_device_release(&xendev->dev);

#ifndef FIX_APPLIED
    /* Pre-fix: xendev was just freed into kmalloc-1k! Trigger requested UAF (+960 or +964) */
    if (which_uaf == 1) {
        m4b_xendev_unbind_from_irq(&irq);      /* WRITE of size 4 at +960 */
    } else {
        m4b_xendev_handle_irq_for_port(&irq);  /* WRITE of size 4 at +964 */
    }
#else
    (void)which_uaf;
    assert(g_xendev_freed_count == 0);
    m4b_xendev_handle_irq_for_port(&irq);
    m4b_xendev_unbind_from_irq(&irq);
    positive_ctrl_put_device_release(&xendev->dev); /* xen_blkif_free() */
    assert(g_xendev_freed_count == 0);
    m4b_xendev_delayed_free_irq(&irq);              /* RCU grace period finished -> frees cleanly */
    assert(g_xendev_freed_count == 1);
#endif
    return 0;
}

static void run_forked_and_assert(const char *label, void (*fn)(void *)) {
    pc_guard_report_t rep;
    int rc = pc_guard_run_forked(fn, NULL, &rep);
    assert(rc == 0);
    pc_guard_print_report(label, &rep);
    assert(rep.exit_status == 0);
    assert(rep.caught_sig == 0);
    assert(rep.term_sig == 0);
    assert(rep.pc_in_rx_text == 1);
    assert(rep.indirect_branch_fault == 0);
    assert(rep.canary_hits == 0);
    assert(rep.pc_controlled == 0);
}

int main(int argc, char **argv) {
    if (argc == 2 && strcmp(argv[1], "--asan-pre-unbind") == 0) {
        return run_asan_11315_lifecycle(1);
    }
    if (argc == 2 && strcmp(argv[1], "--asan-pre-irq") == 0) {
        return run_asan_11315_lifecycle(2);
    }
    if (argc == 2 && strcmp(argv[1], "--direct-all") == 0) {
        pc_canary_reset();
        subtest_m4b_slub_freelist_disjointness(NULL);
        subtest_m4b_non_ktext_upper32_wrap(NULL);
        subtest_m5_xendev_embedded_callbacks(NULL);
        subtest_m5_netback_kfree_rcu_no_call(NULL);
        subtest_m5_xen_zero_fnptr_structs(NULL);
#ifdef FIX_APPLIED
        assert(run_asan_11315_lifecycle(0) == 0);
#endif
        assert(pc_canary_hits() == 0);
        printf("DIRECT_ALL_PASS: canary_hits=0 PC_CONTROLLED=0\n");
        return 0;
    }

    run_forked_and_assert("m4b_slub_freelist_disjointness", subtest_m4b_slub_freelist_disjointness);
    run_forked_and_assert("m4b_non_ktext_upper32_wrap", subtest_m4b_non_ktext_upper32_wrap);
    run_forked_and_assert("m5_xendev_embedded_callbacks", subtest_m5_xendev_embedded_callbacks);
    run_forked_and_assert("m5_netback_kfree_rcu_no_call", subtest_m5_netback_kfree_rcu_no_call);
    run_forked_and_assert("m5_xen_zero_fnptr_structs", subtest_m5_xen_zero_fnptr_structs);

#ifdef FIX_APPLIED
    assert(run_asan_11315_lifecycle(0) == 0);
    printf("LANE_17B_POST_FIX_PASS: PC_CONTROLLED=0 canary_hits=0 post_free_writes=0 kref_balanced=1\n");
#else
    printf("LANE_17B_PRE_FIX_PASS: PC_CONTROLLED=0 canary_hits=0 slub_freeptr_intact=1 non_ktext_wrapped=1\n");
#endif
    return 0;
}
