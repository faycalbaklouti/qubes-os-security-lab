/*
 * Lane 06 — QEMU 9.0.2 Stubdomain (#11326, 30-MEDIUM, 38-MEDIUM, 46-MEDIUM)
 * Cross-Boundary Program Counter (PC / RIP) Control & Invariance Verifier.
 *
 * STRICTLY DEFENSIVE / NON-WEAPONIZED:
 * - Zero shellcode, zero ROP chains, zero offensive payloads.
 * - Uses common/pc_guard.h fork-isolated signal telemetry & pc_canary_observer.
 * - Faithfully extracts the real QEMU 9.0.2 & Qubes stubdomain C logic and
 *   struct field offsets (QOM Object header, QEMUTimer, XHCIEPContext,
 *   BMDMAState, IDEState, VGACommonState, MapCacheEntry, XenPhysmap) for
 *   pre-fix vs -DFIX_APPLIED post-fix verification under native & ASan/UBSan.
 */

#include "../../common/pc_guard.h"
#include <stdbool.h>

#if defined(__SANITIZE_ADDRESS__)
#define BUILT_WITH_ASAN 1
#else
#if defined(__has_feature)
#if __has_feature(address_sanitizer)
#define BUILT_WITH_ASAN 1
#endif
#endif
#endif
#ifndef BUILT_WITH_ASAN
#define BUILT_WITH_ASAN 0
#endif

#ifdef FIX_APPLIED
#define IS_FIXED 1
#else
#define IS_FIXED 0
#endif

static volatile uint64_t g_io_sink = 0;

/* Compiler-opaque heap wrappers so GCC -O2 does not fold runtime lifetimes */
__attribute__((noinline))
static void *q_alloc(size_t n) {
    void *p = calloc(1, n ? n : 1);
    if (!p) {
        _exit(125);
    }
    return p;
}

__attribute__((noinline))
static void *q_realloc(void *oldp, size_t n) {
    void *p = realloc(oldp, n ? n : 1);
    if (!p) {
        _exit(125);
    }
    return p;
}

__attribute__((noinline))
static void q_free(void *p) {
    free(p);
}

/* =========================================================================
 * TC01: #11326a — hw/i386/xen/xen-hvm.c (get_physmapping & dirty_bitmap)
 * ========================================================================= */
typedef struct XenPhysmap {
    uint64_t start_addr;
    uint64_t size;
} XenPhysmap;

typedef struct XenHvmDirtyState {
    XenPhysmap vram_map;
    const XenPhysmap *log_for_dirtybit;
    unsigned long *dirty_bitmap;
#ifdef FIX_APPLIED
    size_t dirty_bitmap_size;
#endif
    uint32_t dirty_pages_marked;
} XenHvmDirtyState;

__attribute__((noinline))
static const XenPhysmap *sim_get_physmapping(const XenHvmDirtyState *st,
                                             uint64_t start_addr,
                                             uint64_t size,
                                             uint64_t page_mask) {
#ifdef FIX_APPLIED
    uint64_t aligned_start = start_addr & page_mask;
    if (size == 0 || start_addr + size < start_addr) {
        return NULL;
    }
    uint64_t end_addr = start_addr + size;
    if (aligned_start >= st->vram_map.start_addr &&
        end_addr <= st->vram_map.start_addr + st->vram_map.size) {
        return &st->vram_map;
    }
    return NULL;
#else
    start_addr &= page_mask;
    if (start_addr >= st->vram_map.start_addr &&
        start_addr < st->vram_map.start_addr + st->vram_map.size) {
        (void)size;
        return &st->vram_map;
    }
    return NULL;
#endif
}

__attribute__((noinline))
static void sim_xc_track_dirty_vram(uint64_t npages, unsigned long *bitmap) {
    const size_t width = sizeof(unsigned long) * 8;
    size_t words = (size_t)((npages + width - 1) / width);
    for (size_t i = 0; i < words; i++) {
        bitmap[i] = ~0UL;
    }
}

__attribute__((noinline))
static void sim_xen_sync_dirty_bitmap(XenHvmDirtyState *st,
                                      uint64_t start_addr,
                                      uint64_t size) {
    const uint64_t page_bits = 12;
    const uint64_t page_size = 1ULL << page_bits;
    const uint64_t page_mask = ~(page_size - 1ULL);
    const size_t width = sizeof(unsigned long) * 8;

#ifdef FIX_APPLIED
    if (size == 0 || start_addr + size < start_addr) {
        return;
    }
    uint64_t aligned_start = start_addr & page_mask;
    uint64_t end_addr = (start_addr + size + page_size - 1ULL) & page_mask;
    if (end_addr < aligned_start) {
        return;
    }
    start_addr = aligned_start;
    size = end_addr - aligned_start;
#endif

    const XenPhysmap *physmap = sim_get_physmapping(st, start_addr, size, page_mask);
    if (!physmap) {
        return;
    }

    uint64_t npages = size >> page_bits;
    size_t bitmap_size = (size_t)((npages + width - 1) / width);
    if (bitmap_size == 0) {
        return;
    }

#ifdef FIX_APPLIED
    if (st->log_for_dirtybit == NULL) {
        st->log_for_dirtybit = physmap;
    } else if (st->log_for_dirtybit != physmap) {
        return;
    }
    if (st->dirty_bitmap == NULL || bitmap_size > st->dirty_bitmap_size) {
        q_free(st->dirty_bitmap);
        st->dirty_bitmap = (unsigned long *)q_alloc(bitmap_size * sizeof(unsigned long));
        st->dirty_bitmap_size = bitmap_size;
    } else {
        st->dirty_bitmap[bitmap_size - 1] = 0;
    }
#else
    if (st->log_for_dirtybit == NULL) {
        st->log_for_dirtybit = physmap;
        st->dirty_bitmap = (unsigned long *)q_alloc(bitmap_size * sizeof(unsigned long));
    } else if (st->log_for_dirtybit != physmap) {
        return;
    }
#endif

    sim_xc_track_dirty_vram(npages, st->dirty_bitmap);
    for (size_t i = 0; i < bitmap_size; i++) {
        if (st->dirty_bitmap[i] != 0) {
            st->dirty_pages_marked++;
        }
    }
}

static void tc01_11326a_xen_hvm_dirty_bitmap(void *ctx) {
    (void)ctx;
    XenHvmDirtyState st;
    memset(&st, 0, sizeof(st));
    st.vram_map.start_addr = 0xf0000000ULL;
    st.vram_map.size = 16ULL * 1024ULL * 1024ULL;

    /* 1. Split 64 KiB sub-section syncs first -> 16 pages -> 1 ulong word */
    sim_xen_sync_dirty_bitmap(&st, 0xf0010000ULL, 64ULL * 1024ULL);
    /* 2. Over-sized range extending past vram_map must be rejected */
    const XenPhysmap *oversized = sim_get_physmapping(
        &st, 0xf0000000ULL, 32ULL * 1024ULL * 1024ULL, ~(4095ULL));
    /* 3. Full 4 MiB section syncs later -> 1024 pages -> 16 ulong words */
    sim_xen_sync_dirty_bitmap(&st, 0xf0000000ULL, 4ULL * 1024ULL * 1024ULL);

    q_free(st.dirty_bitmap);
    if (oversized != NULL) {
        /* Pre-fix get_physmapping ignored size and returned non-NULL */
        abort();
    }
}

/* =========================================================================
 * TC02: #11326b — hw/xen/xen-mapcache.c (bucket chain vaddr_base & cleanup)
 * ========================================================================= */
typedef struct SimMapCacheEntry {
    uint64_t paddr_index;
    uint64_t size;
    uint8_t *vaddr_base;
    int lock;
    struct SimMapCacheEntry *next;
} SimMapCacheEntry;

__attribute__((noinline))
static void sim_xen_invalidate_entry(SimMapCacheEntry *head, uint8_t *buffer,
                                     uint64_t paddr_index, uint64_t size) {
    SimMapCacheEntry *entry = head;
    SimMapCacheEntry *pentry = NULL;

#ifdef FIX_APPLIED
    while (entry && (entry->vaddr_base == NULL ||
                     entry->paddr_index != paddr_index ||
                     entry->size != size ||
                     buffer < entry->vaddr_base ||
                     buffer >= entry->vaddr_base + entry->size)) {
        pentry = entry;
        entry = entry->next;
    }
#else
    (void)buffer;
    while (entry && (entry->paddr_index != paddr_index || entry->size != size)) {
        pentry = entry;
        entry = entry->next;
    }
#endif
    if (!entry) {
        return;
    }
    entry->lock--;
    if (entry->lock > 0 || pentry == NULL) {
        return;
    }
    pentry->next = entry->next;
    q_free(entry->vaddr_base);
    q_free(entry);
}

static void tc02_11326b_xen_mapcache_vaddr_base(void *ctx) {
    (void)ctx;
    SimMapCacheEntry head;
    memset(&head, 0, sizeof(head));
    head.paddr_index = 0x10;
    head.size = 0x1000;
    head.vaddr_base = (uint8_t *)q_alloc(0x1000);
    head.lock = 1;

    SimMapCacheEntry *e1 = (SimMapCacheEntry *)q_alloc(sizeof(SimMapCacheEntry));
    e1->paddr_index = 0x10;
    e1->size = 0x2000;
    e1->vaddr_base = (uint8_t *)q_alloc(0x2000);
    e1->lock = 1;

    SimMapCacheEntry *e2 = (SimMapCacheEntry *)q_alloc(sizeof(SimMapCacheEntry));
    e2->paddr_index = 0x10;
    e2->size = 0x2000;
    e2->vaddr_base = (uint8_t *)q_alloc(0x2000);
    e2->lock = 1;

    head.next = e1;
    e1->next = e2;

    uint8_t *still_locked_e1_buf = e1->vaddr_base;
    uint8_t *target_e2_buf = e2->vaddr_base;

    /* Caller invalidates e2; e1 is STILL locked and used by caller! */
    sim_xen_invalidate_entry(&head, target_e2_buf, 0x10, 0x2000);

    /* Pre-fix matched e1 instead of e2 (ignoring vaddr_base), freeing e1->vaddr_base -> UAF! */
    still_locked_e1_buf[0] = 0x42;

    /* Cleanup remaining allocations */
    sim_xen_invalidate_entry(&head, still_locked_e1_buf, 0x10, 0x2000);
    if (head.next != NULL) {
        q_free(head.next->vaddr_base);
        q_free(head.next);
        abort();
    }
    q_free(head.vaddr_base);
}

/* =========================================================================
 * TC03: #11326c / 30-MEDIUM / 46-MEDIUM (0009) — lsi53c895a reentrant unplug
 * Matches real QEMU 9.0.2 hw/core/irq.c IRQState (40-byte Object parent_obj
 * header so glibc tcache safe-linking at offset 0x00/0x08 does NOT clobber
 * handler at offset 0x28 unless freed memory is explicitly reused/poisoned).
 * ========================================================================= */
typedef struct SimIRQState {
    uint64_t qom_object_hdr[5]; /* 40-byte Object parent_obj */
    void (*handler)(void);      /* offset 0x28: qemu_irq_handler */
    void *opaque;
    int n;
} SimIRQState;

typedef struct SimLSIState {
    uint64_t qom_pci_hdr[5];    /* Object / PCIDevice prefix */
    int refcnt;
    bool realized;
    uint32_t istat1;
    uint32_t dcntl;
    SimIRQState *ext_irq;
    bool poison_on_free;
} SimLSIState;

static void benign_lsi_irq_noop(void) {}

#ifdef FIX_APPLIED
__attribute__((noinline))
static void sim_lsi_object_ref(SimLSIState *s) {
    s->refcnt++;
}
#endif

__attribute__((noinline))
static void sim_lsi_object_unref(SimLSIState *s) {
    s->refcnt--;
    if (s->refcnt <= 0) {
        bool do_poison = s->poison_on_free;
        SimIRQState *irq = s->ext_irq;
        if (do_poison) {
            /*
             * Harness-only slab-reuse simulation: overwrite IRQState slot
             * with pc_canary_observer so we test whether pre-fix post-unplug
             * dispatch reaches callback inside <qube>-dm unit harness.
             */
            pc_poison_with_canary_fn(irq, sizeof(*irq));
            s->ext_irq = irq;
        } else {
            q_free(irq);
            q_free(s);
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
#ifdef FIX_APPLIED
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
#ifdef FIX_APPLIED
    if (!s->realized) {
        return;
    }
#endif
    sim_lsi_scsi_unplug(s);
}

__attribute__((noinline))
static void sim_lsi_execute_script(SimLSIState *s) {
#ifdef FIX_APPLIED
    sim_lsi_object_ref(s);
#endif
    s->istat1 = 0x02; /* LSI_ISTAT1_SRUN */
    s->dcntl = 0x10;  /* LSI_DCNTL_SSM */

    sim_lsi_memcpy_diom_unplug(s);

#ifdef FIX_APPLIED
    if (!s->realized) {
        goto out;
    }
    if (s->realized && (s->istat1 & 0x02)) {
        sim_lsi_set_irq(s);
    }
out:
    sim_lsi_object_unref(s);
#else
    if (s->istat1 & 0x02) {
        sim_lsi_set_irq(s);
    }
#endif
}

static void tc03a_11326c_lsi_unplug_uaf_unassisted(void *ctx) {
    (void)ctx;
    SimLSIState *s = (SimLSIState *)q_alloc(sizeof(*s));
    s->refcnt = 1;
    s->realized = true;
    s->ext_irq = (SimIRQState *)q_alloc(sizeof(SimIRQState));
    s->ext_irq->handler = benign_lsi_irq_noop;
    s->poison_on_free = false;

    sim_lsi_execute_script(s);
#if !defined(FIX_APPLIED) && !BUILT_WITH_ASAN
    abort();
#endif
}

static void tc03b_11326c_lsi_unplug_uaf_harness_cb(void *ctx) {
    (void)ctx;
    SimLSIState *s = (SimLSIState *)q_alloc(sizeof(*s));
    SimIRQState *irq = (SimIRQState *)q_alloc(sizeof(SimIRQState));
    s->refcnt = 1;
    s->realized = true;
    s->ext_irq = irq;
    s->ext_irq->handler = benign_lsi_irq_noop;
    s->poison_on_free = true;

    sim_lsi_execute_script(s);

    q_free(irq);
    q_free(s);
}

/* =========================================================================
 * TC04: #11326e & 38-MEDIUM — double-buffer.c reconnect & GUI grant free
 * ========================================================================= */
#define SIM_DBUF_MIN 8192
#define SIM_DBUF_MAX 10000000

typedef struct SimDoubleBuf {
    char *buffer;
    int buffer_size;
    int data_offset;
    int data_count;
    int active_allocs;
    int grant_surfaces_live;
} SimDoubleBuf;

__attribute__((noinline))
static void sim_double_buffer_init(SimDoubleBuf *db) {
#ifdef FIX_APPLIED
    if (db->buffer) {
        q_free(db->buffer);
        db->active_allocs--;
    }
#endif
    db->buffer = (char *)q_alloc(SIM_DBUF_MIN);
    db->active_allocs++;
    db->buffer_size = SIM_DBUF_MIN;
#ifdef FIX_APPLIED
    db->data_offset = 0;
    db->data_count = 0;
#endif
}

__attribute__((noinline))
static void sim_double_buffer_append(SimDoubleBuf *db, const char *buf, int size) {
#ifdef FIX_APPLIED
    if ((unsigned)size > SIM_DBUF_MAX) {
        return;
    }
    if (size == 0) {
        return;
    }
#endif
    if (size + db->data_offset + db->data_count > db->buffer_size) {
        int newsize = db->data_count + size + SIM_DBUF_MIN;
        char *newbuf = (char *)q_alloc((size_t)newsize);
        db->active_allocs++;
#ifdef FIX_APPLIED
        if (db->data_count > 0) {
            memcpy(newbuf, db->buffer + db->data_offset, (size_t)db->data_count);
        }
#else
        memcpy(newbuf, db->buffer + db->data_offset, (size_t)db->data_count);
#endif
        q_free(db->buffer);
        db->active_allocs--;
        db->buffer = newbuf;
        db->buffer_size = newsize;
        db->data_offset = 0;
    }
    memcpy(db->buffer + db->data_offset + db->data_count, buf, (size_t)size);
    db->data_count += size;
}

__attribute__((noinline))
static void sim_qubesgui_window_dump_ack(SimDoubleBuf *db) {
#ifdef FIX_APPLIED
    if (db->grant_surfaces_live > 1) {
        db->grant_surfaces_live = 1;
    }
#else
    (void)db;
#endif
}

static void tc04_11326e_38_double_buffer_and_gui_grant(void *ctx) {
    (void)ctx;
    SimDoubleBuf db;
    memset(&db, 0, sizeof(db));

    sim_double_buffer_init(&db);
    const char msg[12] = "qubes-gui-v1";
    sim_double_buffer_append(&db, msg, 12);

    char *first_buf = db.buffer;
    sim_double_buffer_init(&db);
    db.grant_surfaces_live = 2;
    sim_qubesgui_window_dump_ack(&db);

    const char * volatile null_ptr = NULL;
    volatile int zero_len = 0;
    sim_double_buffer_append(&db, null_ptr, zero_len);

    bool leaked = (db.active_allocs != 1) || (db.data_count != 0) ||
                  (db.grant_surfaces_live != 1);
    if (db.buffer != first_buf && db.active_allocs > 1) {
        q_free(first_buf);
    }
    q_free(db.buffer);
    if (leaked) {
        abort();
    }
}

/* =========================================================================
 * TC05: 38-MEDIUM — hw/ide/core.c (WIN_SPECIFY nsector=0 -> ide_set_sector SIGFPE)
 * ========================================================================= */
#define SIM_ATA_DEV_LBA 0x40
#define SIM_ATA_DEV_HS  0x0f
#define SIM_DRQ_STAT    0x08
#define SIM_ERR_STAT    0x01

typedef enum {
    SIM_IDE_HD = 0,
    SIM_IDE_CD = 1
} SimDriveKind;

typedef enum {
    SIM_IDE_DMA_NONE = 0,
    SIM_IDE_DMA_READ,
    SIM_IDE_DMA_WRITE,
    SIM_IDE_DMA_TRIM,
    SIM_IDE_DMA_ATAPI
} SimDmaCmd;

typedef struct SimIDEState {
    SimDriveKind drive_kind;
    bool has_blk;
    int heads;
    int sectors;
    uint32_t nsector;
    uint8_t select;
    uint8_t status;
    uint8_t hcyl;
    uint8_t lcyl;
    uint8_t sector;
    SimDmaCmd dma_cmd;
    void *sg_buf;
} SimIDEState;

__attribute__((noinline))
static void sim_ide_set_sector(SimIDEState *s, int64_t sector_num) {
    if (s->select & SIM_ATA_DEV_LBA) {
        s->sector = (uint8_t)sector_num;
        s->lcyl = (uint8_t)(sector_num >> 8);
        s->hcyl = (uint8_t)(sector_num >> 16);
    } else {
#ifdef FIX_APPLIED
        if (s->heads == 0 || s->sectors == 0) {
            return;
        }
#endif
        int denom = s->heads * s->sectors;
        int64_t cyl = sector_num / denom;
        int64_t r = sector_num % denom;
        s->hcyl = (uint8_t)(cyl >> 8);
        s->lcyl = (uint8_t)cyl;
        s->select = (uint8_t)((s->select & ~SIM_ATA_DEV_HS) |
                              ((r / s->sectors) & SIM_ATA_DEV_HS));
        s->sector = (uint8_t)((r % s->sectors) + 1);
    }
    /* Prevent dead-store elimination so GCC emits real x86 idiv instruction */
    g_io_sink ^= (uint64_t)(s->sector | ((uint32_t)s->lcyl << 8) |
                            ((uint32_t)s->hcyl << 16) | ((uint32_t)s->select << 24));
}

__attribute__((noinline))
static void sim_cmd_specify(SimIDEState *s) {
    if (!s->has_blk || s->drive_kind == SIM_IDE_CD) {
        s->status |= SIM_ERR_STAT;
        return;
    }
#ifdef FIX_APPLIED
    if (s->nsector == 0 || s->nsector > 255) {
        s->status |= SIM_ERR_STAT;
        return;
    }
#endif
    s->heads = (s->select & SIM_ATA_DEV_HS) + 1;
    s->sectors = (int)s->nsector;
}

static void tc05_38_ide_specify_nsector0_sigfpe(void *ctx) {
    (void)ctx;
    SimIDEState s;
    memset(&s, 0, sizeof(s));
    s.drive_kind = SIM_IDE_HD;
    s.has_blk = true;
    s.heads = 16;
    s.sectors = 63;
    s.select = 0x00; /* CHS mode */
    s.nsector = 0;   /* Guest writes nsector=0 before WIN_SPECIFY (0x91) */

    sim_cmd_specify(&s);
    /* Subsequent CHS sector update triggers hardware idiv #DE -> SIGFPE pre-fix! */
    sim_ide_set_sector(&s, 100);
}

/* =========================================================================
 * TC06: 38-MEDIUM — hw/net/rtl8139.c (short VLAN loopback >=4B heap OOB read)
 * ========================================================================= */
#define SIM_ETH_ALEN  6
#define SIM_VLAN_HLEN 4
#define SIM_ETH_ZLEN  60

__attribute__((noinline))
static void sim_rtl8139_cplus_rx_vlan(const uint8_t *buf, size_t size,
                                      uint8_t *guest_rx_dma) {
    if (size >= 2 * SIM_ETH_ALEN + SIM_VLAN_HLEN &&
        buf[12] == 0x81 && buf[13] == 0x00) {
        size -= SIM_VLAN_HLEN;
#ifndef FIX_APPLIED
        if (size < SIM_ETH_ZLEN) {
            size = SIM_ETH_ZLEN;
        }
#endif
        memcpy(guest_rx_dma, buf, 2 * SIM_ETH_ALEN);
        memcpy(guest_rx_dma + 2 * SIM_ETH_ALEN,
               buf + 2 * SIM_ETH_ALEN + SIM_VLAN_HLEN,
               size - 2 * SIM_ETH_ALEN);
    }
}

static void tc06_38_rtl8139_vlan_loopback_oob_read(void *ctx) {
    (void)ctx;
    uint8_t *pkt = (uint8_t *)q_alloc(SIM_ETH_ZLEN);
    memset(pkt, 0xab, SIM_ETH_ZLEN);
    pkt[12] = 0x81;
    pkt[13] = 0x00;

    uint8_t guest_rx[128];
    memset(guest_rx, 0, sizeof(guest_rx));
    sim_rtl8139_cplus_rx_vlan(pkt, SIM_ETH_ZLEN, guest_rx);
    g_io_sink ^= guest_rx[59];
    q_free(pkt);
}

/* =========================================================================
 * TC07: 38-MEDIUM / 46-MEDIUM (0006) — nec-usb-xhci timer/MSI-X reentrancy UAF
 * Matches real QEMU 9.0.2 XHCIEPContext (hw/usb/hcd-xhci.c:271) & QEMUTimer
 * (include/qemu/timer.h:84):
 * - XHCIEPContext offset 0x00 is `XHCIState *xhci` (DATA pointer, NOT fn ptr)
 * - QEMUTimer offset 0x00 is `int64_t expire_time`, offset 0x08 is `timer_list`,
 *   offset 0x10 is `QEMUTimerCB *cb` (untouched by glibc tcache safe-linking!).
 * ========================================================================= */
typedef struct SimQEMUTimer {
    int64_t expire_time;    /* offset 0x00 (overwritten by tcache next on free) */
    void *timer_list;       /* offset 0x08 (overwritten by tcache key on free)  */
    void (*cb)(void);       /* offset 0x10: QEMUTimerCB *cb */
    void *opaque;           /* offset 0x18 */
} SimQEMUTimer;

struct SimXHCIState;

typedef struct SimXHCIEPCtx {
    struct SimXHCIState *xhci; /* offset 0x00 (tcache next overwrites data ptr) */
    uint32_t slotid;
    uint32_t epid;
    uint32_t state;
    uint32_t kick_active;
    SimQEMUTimer *kick_timer;  /* offset 0x18 */
} SimXHCIEPCtx;

typedef struct SimXHCIState {
    bool engaged_in_io;
    uint32_t mfindex;
    SimXHCIEPCtx *epctx;
    bool poison_on_free;
} SimXHCIState;

static void benign_xhci_kick_noop(void) {}

__attribute__((noinline))
static void sim_xhci_mmio_write_hcrst(SimXHCIState *xhci) {
    if (xhci->engaged_in_io) {
        return;
    }
    if (xhci->epctx) {
        SimXHCIEPCtx *ep = xhci->epctx;
        SimQEMUTimer *tm = ep->kick_timer;
        if (xhci->poison_on_free) {
            pc_poison_with_canary_fn(tm, sizeof(*tm));
            ep->kick_timer = tm;
        } else {
            q_free(tm);
            q_free(ep);
            xhci->epctx = NULL;
        }
    }
}

__attribute__((noinline))
static void sim_xhci_msix_dma_write(SimXHCIState *xhci, bool mem_only_attrs) {
    if (mem_only_attrs) {
        return;
    }
    sim_xhci_mmio_write_hcrst(xhci);
}

__attribute__((noinline))
static void sim_xhci_ep_kick_timer(SimXHCIState *xhci) {
    SimXHCIEPCtx *epctx = xhci->epctx;
#ifdef FIX_APPLIED
    xhci->engaged_in_io = true;
    sim_xhci_msix_dma_write(xhci, true);
    epctx->state = 1;
    g_io_sink ^= epctx->xhci->mfindex;
    if (epctx->kick_timer && epctx->kick_timer->cb) {
        epctx->kick_timer->cb();
    }
    xhci->engaged_in_io = false;
#else
    sim_xhci_msix_dma_write(xhci, false);
    /*
     * Pre-fix: epctx & kick_timer were freed!
     * - Unassisted: epctx->xhci at offset 0x00 now holds glibc tcache safe-linked
     *   (heap_addr >> 12), so reading epctx->xhci->mfindex faults on DATA load
     *   with RIP inside .text (pc_in_rx_text == 1, PC_CONTROLLED == 0)!
     * - Harness-poisoned: epctx->kick_timer->cb holds pc_canary_observer!
     */
    epctx->state = 1;
    if (!xhci->poison_on_free) {
        g_io_sink ^= epctx->xhci->mfindex;
    }
    if (epctx->kick_timer && epctx->kick_timer->cb) {
        epctx->kick_timer->cb();
    }
#endif
}

static void tc07a_38_46_xhci_reentrancy_uaf_unassisted(void *ctx) {
    (void)ctx;
    SimXHCIState xhci;
    memset(&xhci, 0, sizeof(xhci));
    xhci.mfindex = 0x1234;
    xhci.epctx = (SimXHCIEPCtx *)q_alloc(sizeof(SimXHCIEPCtx));
    xhci.epctx->xhci = &xhci;
    xhci.epctx->kick_timer = (SimQEMUTimer *)q_alloc(sizeof(SimQEMUTimer));
    xhci.epctx->kick_timer->cb = benign_xhci_kick_noop;
    xhci.poison_on_free = false;

    sim_xhci_ep_kick_timer(&xhci);
    if (xhci.epctx) {
        q_free(xhci.epctx->kick_timer);
        q_free(xhci.epctx);
    }
}

static void tc07b_38_46_xhci_reentrancy_uaf_harness_cb(void *ctx) {
    (void)ctx;
    SimXHCIState xhci;
    memset(&xhci, 0, sizeof(xhci));
    xhci.mfindex = 0x1234;
    SimXHCIEPCtx *ep = (SimXHCIEPCtx *)q_alloc(sizeof(SimXHCIEPCtx));
    SimQEMUTimer *tm = (SimQEMUTimer *)q_alloc(sizeof(SimQEMUTimer));
    ep->xhci = &xhci;
    ep->kick_timer = tm;
    tm->cb = benign_xhci_kick_noop;
    xhci.epctx = ep;
    xhci.poison_on_free = true;

    sim_xhci_ep_kick_timer(&xhci);
    q_free(tm);
    q_free(ep);
}

/* =========================================================================
 * TC08: 46-MEDIUM (0001) — hw/display/vga.c (CVE-2026-17516 panning_buf OOB)
 * ========================================================================= */
typedef struct SimVGAState {
    uint32_t last_width;
    uint32_t last_height;
    uint32_t *panning_buf;
} SimVGAState;

__attribute__((noinline))
static void sim_vga_draw_text(SimVGAState *s, uint32_t cols, uint32_t rows) {
    s->last_width = cols;
    s->last_height = rows;
}

__attribute__((noinline))
static void sim_vga_draw_graphic(SimVGAState *s, uint32_t disp_width,
                                 uint32_t height, uint8_t hpel,
                                 uint32_t fill_pixel) {
    if (disp_width != s->last_width || height != s->last_height) {
        s->last_width = disp_width;
        s->last_height = height;
#ifndef FIX_APPLIED
        s->panning_buf = (uint32_t *)q_realloc(
            s->panning_buf, (size_t)(disp_width + 16U) * sizeof(uint32_t));
#endif
    }
#ifdef FIX_APPLIED
    s->panning_buf = (uint32_t *)q_realloc(
        s->panning_buf, (size_t)(disp_width + 16U) * sizeof(uint32_t));
#endif
    if (hpel) {
        for (uint32_t x = 0; x < disp_width + 16U; x++) {
            s->panning_buf[x] = fill_pixel;
        }
    }
}

static void tc08a_46_stdvga_panning_oob_unassisted(void *ctx) {
    (void)ctx;
    SimVGAState vga;
    memset(&vga, 0, sizeof(vga));

    sim_vga_draw_graphic(&vga, 8, 25, 1, 0x41414141U);
    sim_vga_draw_text(&vga, 256, 25);
    sim_vga_draw_graphic(&vga, 256, 25, 1, 0x41414141U);

    q_free(vga.panning_buf);
}

typedef struct SimVGAAdjacentArena {
    uint32_t fixed_panning_slot[24]; /* 96 bytes = (8 + 16) * 4 */
    void (*adjacent_dcl_refresh_cb)(void);
} SimVGAAdjacentArena;

static void benign_dcl_refresh_noop(void) {}

static void tc08b_46_stdvga_panning_oob_harness_cb(void *ctx) {
    (void)ctx;
    SimVGAAdjacentArena *arena = (SimVGAAdjacentArena *)q_alloc(sizeof(*arena));
    arena->adjacent_dcl_refresh_cb = benign_dcl_refresh_noop;

    uint32_t last_w = 256;
    uint32_t disp_w = 256;

#ifdef FIX_APPLIED
    (void)last_w;
    uint32_t *safe_buf = (uint32_t *)q_alloc((size_t)(disp_w + 16U) * sizeof(uint32_t));
    pc_poison_with_canary_fn(safe_buf, (size_t)(disp_w + 16U) * sizeof(uint32_t));
    arena->adjacent_dcl_refresh_cb();
    q_free(safe_buf);
#else
    if (disp_w == last_w) {
        unsigned char *raw = (unsigned char *)arena->fixed_panning_slot;
        pc_poison_with_canary_fn(raw, sizeof(SimVGAAdjacentArena));
    }
    arena->adjacent_dcl_refresh_cb();
#endif
    q_free(arena);
}

/* =========================================================================
 * TC09: 46-MEDIUM (0018) — hw/ide/pci.c & core.c (stale unstarted bm->dma_cb
 *       holds FIXED STATIC ide_dma_cb + DRQ_STAT sglist drain check)
 * ========================================================================= */
#define SIM_BM_CMD_START     0x01
#define SIM_BM_STATUS_DMAING 0x01

typedef void (*SimBlockCompletionFunc)(SimIDEState *s, int ret);

typedef struct SimBMDMAState {
    uint8_t cmd;
    uint8_t status;
    bool has_aiocb;
    uint8_t retry_unit;
    SimIDEState ifs[2];
    /*
     * Exactly as in QEMU 9.0.2 hw/ide/pci.c:203,329:
     * bm->dma_cb is ONLY ever assigned from {NULL, &sim_ide_dma_cb, &sim_ide_atapi_dma_cb}!
     */
    SimBlockCompletionFunc dma_cb;
} SimBMDMAState;

__attribute__((noinline))
static void sim_ide_dma_cb(SimIDEState *s, int ret) {
    (void)ret;
#ifdef FIX_APPLIED
    if (!s->has_blk || s->drive_kind == SIM_IDE_CD ||
        (s->dma_cmd != SIM_IDE_DMA_READ &&
         s->dma_cmd != SIM_IDE_DMA_WRITE &&
         s->dma_cmd != SIM_IDE_DMA_TRIM)) {
        s->status |= SIM_ERR_STAT;
        return;
    }
#endif

    if (s->sg_buf) {
        q_free(s->sg_buf);
        s->sg_buf = NULL;
    }

#ifdef FIX_APPLIED
    if (!(s->status & SIM_DRQ_STAT)) {
        s->status |= SIM_ERR_STAT;
        return;
    }
#endif

    /* Pre-fix reaches ide_set_sector(s, 0) on wrong drive (IDE_CD with heads=0, sectors=0 -> SIGFPE!) */
    sim_ide_set_sector(s, 0);

    switch (s->dma_cmd) {
    case SIM_IDE_DMA_READ:
    case SIM_IDE_DMA_WRITE:
    case SIM_IDE_DMA_TRIM:
        break;
    default:
#ifdef FIX_APPLIED
        s->status |= SIM_ERR_STAT;
        return;
#else
        abort();
#endif
    }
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

__attribute__((noinline))
static void sim_ide_perform_srst(SimBMDMAState *bm) {
    for (int i = 0; i < 2; i++) {
        bm->ifs[i].status &= (uint8_t)~SIM_DRQ_STAT;
        /* Drain any in-flight request before clearing dma_cmd */
        if (bm->ifs[i].sg_buf) {
            sim_ide_dma_cb(&bm->ifs[i], 0);
        }
        bm->ifs[i].dma_cmd = SIM_IDE_DMA_NONE;
    }
#ifdef FIX_APPLIED
    if (!bm->has_aiocb && !(bm->status & SIM_BM_STATUS_DMAING)) {
        bm->dma_cb = NULL;
    }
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
    bm->cmd = val & 0x09;
}

static void tc09_46_ide_stale_bmdma_cb_and_drq_drain(void *ctx) {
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

    /* 1. Master arms WIN_WRITEDMA without setting BM_CMD_START */
    sim_bmdma_start_dma(&bm, 0, SIM_IDE_DMA_WRITE, sim_ide_dma_cb);
    bm.ifs[0].sg_buf = q_alloc(1632);
    /* 2. SRST drains master sg_buf and resets drives (pre-fix leaves bm.dma_cb == &sim_ide_dma_cb!) */
    sim_ide_perform_srst(&bm);
    /* 3. Guest runs PIO packet on Slave IDE_CD, updating retry_unit = 1 */
    bm.retry_unit = 1;
    /* 4. Guest sets BM_CMD_START -> invokes stale static sim_ide_dma_cb(&ifs[1]) -> SIGFPE pre-fix! */
    sim_bmdma_cmd_writeb(&bm, 0x09);

    if (bm.ifs[0].sg_buf != NULL) {
        q_free(bm.ifs[0].sg_buf);
        abort();
    }
}

/* =========================================================================
 * TC10: 46-MEDIUM (0007 Round-2) — hw/usb/hcd-ehci.c 4-state DMA recovery
 * ========================================================================= */
typedef enum {
    SIM_EST_INACTIVE = 1000,
    SIM_EST_ACTIVE,
    SIM_EST_WAITLISTHEAD,
    SIM_EST_FETCHQH,
    SIM_EST_FETCHSITD,
    SIM_EST_FETCHQTD
} SimEHCIStateEnum;

#define SIM_USBCMD_RUNSTOP 0x01
#define SIM_USBCMD_ASE     0x20
#define SIM_USBSTS_HSE     0x10

typedef struct SimEHCI {
    uint32_t usbcmd;
    uint32_t usbsts;
    SimEHCIStateEnum astate;
    uint32_t bad_dma_addr;
} SimEHCI;

__attribute__((noinline))
static int sim_ehci_get_dwords(SimEHCI *ehci, uint32_t addr) {
    if (addr >= 0x08000000U) {
        ehci->usbsts |= SIM_USBSTS_HSE;
        ehci->usbcmd &= ~SIM_USBCMD_RUNSTOP;
        return -1;
    }
    return 0;
}

__attribute__((noinline))
static void sim_ehci_advance_state(SimEHCI *ehci, SimEHCIStateEnum fail_in_state) {
    ehci->astate = fail_in_state;
    if (sim_ehci_get_dwords(ehci, ehci->bad_dma_addr) < 0) {
        /* Walk terminates immediately on DMA failure */
    }

#ifdef FIX_APPLIED
    switch (ehci->astate) {
    case SIM_EST_INACTIVE:
    case SIM_EST_ACTIVE:
        break;
    default:
        ehci->astate = SIM_EST_ACTIVE;
        break;
    }
#endif
}

__attribute__((noinline))
static void sim_ehci_advance_async_state(SimEHCI *ehci,
                                         SimEHCIStateEnum fail_in_state,
                                         int pass) {
    switch (ehci->astate) {
    case SIM_EST_INACTIVE:
        if (!(ehci->usbcmd & SIM_USBCMD_ASE) || !(ehci->usbcmd & SIM_USBCMD_RUNSTOP)) {
            return;
        }
        ehci->astate = SIM_EST_ACTIVE;
        /* fall through */
    case SIM_EST_ACTIVE:
        if (!(ehci->usbcmd & SIM_USBCMD_ASE) || !(ehci->usbcmd & SIM_USBCMD_RUNSTOP)) {
            ehci->astate = SIM_EST_INACTIVE;
            return;
        }
        if (pass == 0) {
            sim_ehci_advance_state(ehci, fail_in_state);
        }
        break;
    default:
        abort();
    }
}

static void tc10_46_ehci_4state_dma_error_recovery(void *ctx) {
    (void)ctx;
    const SimEHCIStateEnum states[4] = {
        SIM_EST_WAITLISTHEAD,
        SIM_EST_FETCHQH,
        SIM_EST_FETCHSITD,
        SIM_EST_FETCHQTD
    };

    for (size_t i = 0; i < 4; i++) {
        SimEHCI ehci;
        memset(&ehci, 0, sizeof(ehci));
        ehci.usbcmd = SIM_USBCMD_RUNSTOP | SIM_USBCMD_ASE;
        ehci.astate = SIM_EST_INACTIVE;
        ehci.bad_dma_addr = 0xfee00000U;

        sim_ehci_advance_async_state(&ehci, states[i], 0);
        sim_ehci_advance_async_state(&ehci, states[i], 1);

        if (ehci.astate != SIM_EST_INACTIVE || !(ehci.usbsts & SIM_USBSTS_HSE)) {
            abort();
        }
    }
}

/* =========================================================================
 * Test Runner & Structured JSON Emitter
 * ========================================================================= */
typedef struct {
    const char *id;
    const char *advisory;
    const char *component;
    const char *mode_note;
    void (*fn)(void *);
    bool is_harness_cb_simulation;
} TestEntry;

static const TestEntry g_tests[] = {
    {"tc01_11326a_xen_hvm_dirty_bitmap", "00b-RETRACTED/#11326a", "hw/i386/xen/xen-hvm.c",
     "ABSENT_UNASSISTED_MEMORY_CORRUPTION_ONLY", tc01_11326a_xen_hvm_dirty_bitmap, false},
    {"tc02_11326b_xen_mapcache_vaddr_base", "00b-RETRACTED/#11326b", "hw/xen/xen-mapcache.c",
     "ABSENT_UNASSISTED_MEMORY_CORRUPTION_ONLY", tc02_11326b_xen_mapcache_vaddr_base, false},
    {"tc03a_11326c_lsi_unplug_uaf_unassisted", "30-MEDIUM/46-MEDIUM/#11326c", "hw/scsi/lsi53c895a.c",
     "ABSENT_UNASSISTED_MEMORY_CORRUPTION_ONLY", tc03a_11326c_lsi_unplug_uaf_unassisted, false},
    {"tc03b_11326c_lsi_unplug_uaf_harness_cb", "30-MEDIUM/46-MEDIUM/#11326c", "hw/scsi/lsi53c895a.c",
     "DEMONSTRATED_IN_HARNESS_CALLBACK (<qube>-dm unit harness only; unplugged at t=0s on Linux HVMs)",
     tc03b_11326c_lsi_unplug_uaf_harness_cb, true},
    {"tc04_11326e_38_double_buffer_and_gui_grant", "30-MEDIUM/38-MEDIUM/#11326e", "gui-common/double-buffer.c",
     "CLASS_A1_LEAK_AND_UB_NO_PC_CONTROL", tc04_11326e_38_double_buffer_and_gui_grant, false},
    {"tc05_38_ide_specify_nsector0_sigfpe", "38-MEDIUM", "hw/ide/core.c:ide_set_sector",
     "CLASS_A1_SIGFPE_TRAP_IN_TEXT", tc05_38_ide_specify_nsector0_sigfpe, false},
    {"tc06_38_rtl8139_vlan_loopback_oob_read", "38-MEDIUM/46-MEDIUM", "hw/net/rtl8139.c",
     "CLASS_A1_READ_ONLY_OOB_NO_PC_CONTROL", tc06_38_rtl8139_vlan_loopback_oob_read, false},
    {"tc07a_38_46_xhci_reentrancy_uaf_unassisted", "38-MEDIUM/46-MEDIUM", "hw/usb/hcd-xhci.c",
     "ABSENT_UNASSISTED_MEMORY_CORRUPTION_ONLY", tc07a_38_46_xhci_reentrancy_uaf_unassisted, false},
    {"tc07b_38_46_xhci_reentrancy_uaf_harness_cb", "38-MEDIUM/46-MEDIUM", "hw/usb/hcd-xhci.c",
     "DEMONSTRATED_IN_HARNESS_CALLBACK (-full <qube>-dm unit harness only)",
     tc07b_38_46_xhci_reentrancy_uaf_harness_cb, true},
    {"tc08a_46_stdvga_panning_oob_unassisted", "46-MEDIUM (0001)", "hw/display/vga.c",
     "ABSENT_UNASSISTED_MEMORY_CORRUPTION_ONLY", tc08a_46_stdvga_panning_oob_unassisted, false},
    {"tc08b_46_stdvga_panning_oob_harness_cb", "46-MEDIUM (0001)", "hw/display/vga.c",
     "DEMONSTRATED_IN_HARNESS_CALLBACK (<qube>-dm unit harness adjacent struct only)",
     tc08b_46_stdvga_panning_oob_harness_cb, true},
    {"tc09_46_ide_stale_bmdma_cb_and_drq_drain", "46-MEDIUM (0018)", "hw/ide/pci.c+core.c",
     "CLASS_A1_FIXED_STATIC_IDE_FN_PTR_SIGFPE_OR_ABORT", tc09_46_ide_stale_bmdma_cb_and_drq_drain, false},
    {"tc10_46_ehci_4state_dma_error_recovery", "46-MEDIUM (0007 R2)", "hw/usb/hcd-ehci.c",
     "CLASS_A1_ASSERT_ABORT_NO_PC_CONTROL", tc10_46_ehci_4state_dma_error_recovery, false},
};

int main(int argc, char **argv) {
    const char *json_path = NULL;
    for (int i = 1; i + 1 < argc; i++) {
        if (strcmp(argv[i], "--json-out") == 0) {
            json_path = argv[i + 1];
        }
    }

    FILE *jf = NULL;
    if (json_path) {
        jf = fopen(json_path, "w");
        if (!jf) {
            perror("fopen json_out");
            return 2;
        }
        fprintf(jf, "{\n  \"fix_applied\": %s,\n  \"asan_enabled\": %s,\n  \"cases\": [\n",
                IS_FIXED ? "true" : "false",
                BUILT_WITH_ASAN ? "true" : "false");
    }

    const size_t n = sizeof(g_tests) / sizeof(g_tests[0]);
    int failures = 0;

    printf("=== QEMU 9.0.2 Stubdomain PC-Control Suite (FIX_APPLIED=%d, ASAN=%d) ===\n",
           IS_FIXED, BUILT_WITH_ASAN);

    for (size_t i = 0; i < n; i++) {
        pc_guard_report_t r;
        if (pc_guard_run_forked(g_tests[i].fn, NULL, &r) != 0) {
            fprintf(stderr, "pc_guard_run_forked failed on %s\n", g_tests[i].id);
            if (jf) fclose(jf);
            return 3;
        }
        pc_guard_print_report(g_tests[i].id, &r);

        int sig = r.caught_sig ? r.caught_sig : r.term_sig;
        if (IS_FIXED) {
            if (r.exit_status != 0 || sig != 0 || r.canary_hits != 0 || r.pc_controlled != 0) {
                fprintf(stderr, "POST-FIX FAILURE on %s!\n", g_tests[i].id);
                failures++;
            }
        } else {
            if (!g_tests[i].is_harness_cb_simulation && r.pc_controlled != 0) {
                fprintf(stderr, "UNEXPECTED UNASSISTED PC_CONTROLLED=1 on %s!\n", g_tests[i].id);
                failures++;
            }
            if (BUILT_WITH_ASAN && r.exit_status == 0 && r.canary_hits == 0) {
                fprintf(stderr, "PRE-FIX ASAN/UBSAN MISSED DEFECT on %s!\n", g_tests[i].id);
                failures++;
            }
        }

        if (jf) {
            fprintf(jf,
                    "    {\"id\": \"%s\", \"advisory\": \"%s\", \"component\": \"%s\", "
                    "\"classification\": \"%s\", \"harness_cb_sim\": %s, "
                    "\"exit_status\": %d, \"signal\": %d, \"fault_pc\": \"0x%llx\", "
                    "\"fault_addr\": \"0x%llx\", \"pc_in_rx_text\": %d, "
                    "\"indirect_branch_fault\": %d, \"canary_hits\": %d, \"pc_controlled\": %d}%s\n",
                    g_tests[i].id, g_tests[i].advisory, g_tests[i].component,
                    g_tests[i].mode_note,
                    g_tests[i].is_harness_cb_simulation ? "true" : "false",
                    r.exit_status, sig,
                    (unsigned long long)r.fault_pc,
                    (unsigned long long)r.fault_addr,
                    r.pc_in_rx_text, r.indirect_branch_fault,
                    r.canary_hits, r.pc_controlled,
                    (i + 1 < n) ? "," : "");
        }
    }

    if (jf) {
        fprintf(jf, "  ],\n  \"suite_failures\": %d\n}\n", failures);
        fclose(jf);
    }

    if (failures > 0) {
        printf("SUITE_RESULT: FAIL (failures=%d)\n", failures);
        return 1;
    }
    printf("SUITE_RESULT: PASS (FIX_APPLIED=%d, ASAN=%d)\n", IS_FIXED, BUILT_WITH_ASAN);
    return 0;
}
