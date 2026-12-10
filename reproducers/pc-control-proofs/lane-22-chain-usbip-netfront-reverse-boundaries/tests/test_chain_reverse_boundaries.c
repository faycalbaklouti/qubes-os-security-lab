/*
 * Lane 22 (lane-22-chain-usbip-netfront-reverse-boundaries):
 * Multi-Step Reverse-Boundary Program Counter (PC / RIP) Chain Verification Suite
 *
 * Models and verifies two multi-step reverse-boundary chains end-to-end:
 *
 *   1. Chain C4-A (3-Hop qvm-usb Client -> sys-usb Kernel -> VT-d/AMD-Vi IOMMU
 *      & Xen remove_xen_ranges -> sys-usb-to-dom0 qubes-input-proxy-receiver /
 *      qrexec-daemon):
 *        - Hop 1 (sys-usb kernel): chains 39-MEDIUM S3-01 usbip-host
 *          stub_recv_cmd_unlink() stub_priv UAF + 48-MEDIUM 0002 stub_rx
 *          priv->num_urbs UAF read + 48-MEDIUM 0001/0003
 *          USBIP_URB_NO_TRANSFER_DMA_MAP / URB_FREE_BUFFER / control-pipe SG
 *          leaving urb->transfer_dma = 0 (0 dynamic indirect calls across all
 *          66 usbip-host.ko functions).
 *        - Hop 2 (assumed full sys-usb root/Ring-0 takeover -> PCIe xHCI DMA
 *          toward dom0 / Xen .text / sibling AppVM): blocked by per-domain
 *          VT-d / AMD-Vi IOMMU page tables and Xen remove_xen_ranges()
 *          (dom0_dma_pc = 0).
 *        - Hop 3 (assumed full sys-usb root/Ring-0 takeover -> malformed
 *          input_event / caps / --name stream over qubes.InputMouse and
 *          qubes.InputKeyboard into dom0 input-proxy-receiver & qrexec-daemon):
 *          0 dynamic indirect calls in qrexec-daemon .text and input-proxy,
 *          fixed-size struct input_event reads, and post-fix s3/p2/32-MEDIUM/
 *          11331a patches closing Stage 1 and input-proxy --name strdup()
 *          cleanly (dom0_ipc_pc = 0).
 *
 *   2. Chain C4-B (2-Step Compromised NetVM / Storage Backend -> AppVM Kernel):
 *        - Stage 1 (#11329a): xen-netfront shared RX continuation ring
 *          double-fetch + XDP multi-slot / headroom / tailroom check (0
 *          dynamic indirect calls across all 98 xen-netfront.ko functions).
 *        - Stage 2A (#11329c): usbip-core usbip_pad_iso() OOB memmove +
 *          usbip_recv_xbuff() signed-int actual_length bypass (0 dynamic
 *          indirect calls in usbip_pad_iso / usbip_recv_xbuff).
 *        - Stage 2B (#11329b + 48-MEDIUM 0009/0010): xen-blkfront
 *          grants_used[] stale pointer + BLKIF_OP_DISCARD byte-+1 union alias
 *          double-free trapped by Linux 6.18 SLUB CONFIG_SLAB_FREELIST_HARDENED
 *          set_freepointer() BUG_ON(object == fp) -> ud2 (0 dynamic indirect
 *          calls across all 77 xen-blkfront.ko functions).
 *        - Post-fix (-DFIX_APPLIED): 11329a/b/c + p2 0009/0010 sever Stage 1
 *          and close Stage 2 cleanly (exit=0, PC_CONTROLLED=0).
 *
 * Non-weaponized defensive verification harness: contains zero shellcode,
 * zero ROP gadgets, and zero exploit payloads.
 */

#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif

#if defined(__has_include)
#if __has_include("pc_guard.h")
#include "pc_guard.h"
#elif __has_include("../../common/pc_guard.h")
#include "../../common/pc_guard.h"
#else
#error "pc_guard.h not found; pass -I<path-to-common>"
#endif
#else
#include "pc_guard.h"
#endif

#include <errno.h>
#include <getopt.h>
#include <limits.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>

#ifdef FIX_APPLIED
#define IS_FIX_APPLIED 1
#else
#define IS_FIX_APPLIED 0
#endif

const char *__asan_default_options(void) {
    return "abort_on_error=1:detect_leaks=0:allow_user_segv_handler=1";
}

const char *__ubsan_default_options(void) {
    return "halt_on_error=1:abort_on_error=1:print_stacktrace=0";
}

/* =========================================================================
 * Positive-Control Victim Code/Callback Page Dispatcher (Calibration Only)
 * ========================================================================= */
typedef void (*victim_code_fn_t)(void);

typedef struct {
    victim_code_fn_t entry_fn;
    uint64_t tag;
    uint8_t pad[4096 - sizeof(victim_code_fn_t) - sizeof(uint64_t)];
} victim_code_page_t;

static volatile int g_benign_code_runs = 0;

static void benign_dom0_or_xen_code_fn(void) {
    g_benign_code_runs++;
}

/*
 * Kept separate from the modeled kernel/IOMMU/IPC boundary functions so that
 * elf_cfg_check.py --assert-zero-indirect-calls verifies 0 dynamic indirect
 * calls across every modeled Qubes/kernel boundary function.
 */
__attribute__((noinline))
void run_victim_code_page_dispatch(victim_code_page_t *pg) {
    if (pg && pg->entry_fn) {
        pg->entry_fn();
    }
}

static void case00_positive_victim_dispatch_calibration(void *ctx) {
    (void)ctx;
    victim_code_page_t corrupted_page;
    pc_poison_with_canary_fn(&corrupted_page, sizeof(corrupted_page));
    run_victim_code_page_dispatch(&corrupted_page);
}

/* =========================================================================
 * Helper: Allocate [RW page][PROT_NONE canary-filled guard page]
 * Models page/vmalloc/KFENCE boundary without ASLR-dependent flakiness while
 * still triggering deterministic ASan errors on heap mirrors when sanitized.
 * ========================================================================= */
typedef struct {
    uint8_t *base;
    size_t total_len;
} guarded_page_pair_t;

static int alloc_guarded_page_pair(guarded_page_pair_t *out) {
    if (!out) {
        return -1;
    }
    out->total_len = 8192U;
    void *p = mmap(NULL, out->total_len, PROT_READ | PROT_WRITE,
                   MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    if (p == MAP_FAILED) {
        return -1;
    }
    out->base = (uint8_t *)p;
    memset(out->base, 0x41, 4096U);
    pc_poison_with_canary_fn(out->base + 4096U, 4096U);
    if (mprotect(out->base + 4096U, 4096U, PROT_NONE) != 0) {
        munmap(out->base, out->total_len);
        out->base = NULL;
        return -1;
    }
    return 0;
}

static void free_guarded_page_pair(guarded_page_pair_t *g) {
    if (g && g->base) {
        munmap(g->base, g->total_len);
        g->base = NULL;
    }
}

/* =========================================================================
 * CHAIN C4-A — HOP 1: qvm-usb Client -> sys-usb Kernel
 *   - 39-MEDIUM S3-01: usbip-host stub_recv_cmd_unlink() stub_priv UAF
 *   - 48-MEDIUM 0002:  stub_recv_cmd_submit() priv->num_urbs 4-byte UAF read
 *   - 48-MEDIUM 0001/0003: URB_NO_TRANSFER_DMA_MAP | URB_FREE_BUFFER &
 *     negative length / control-pipe SG leaving urb->transfer_dma == 0
 * ========================================================================= */
#define MODEL_URB_NO_TRANSFER_DMA_MAP 0x0004U
#define MODEL_URB_FREE_BUFFER         0x0100U
#define MODEL_URB_DMA_MAP_SG          0x00010000U
#define MODEL_PIPE_CONTROL            0
#define MODEL_PIPE_BULK               2
#define MODEL_PIPE_INT                3

struct model_list_head {
    struct model_list_head *next;
    struct model_list_head *prev;
};

struct model_stub_urb {
    int refcnt;
    int unlinked;
    uint64_t transfer_dma;
    uint32_t transfer_flags;
    uint32_t pad;
};

/*
 * Exact 64-byte layout matching pahole -E -C stub_priv usbip-host.ko:
 *   +0  seqnum (8B)
 *   +8  list.{next,prev} (16B)
 *   +24 sdev (8B)
 *   +32 urbs (8B)
 *   +40 sgl (8B)
 *   +48 num_urbs (4B)
 *   +52 completed_urbs (4B)
 *   +56 urb_status (4B)
 *   +60 unlinking (4B)
 *   Total = 64 bytes, 0 function pointers.
 */
struct model_stub_priv {
    unsigned long seqnum;
    struct model_list_head list;
    void *sdev;
    struct model_stub_urb **urbs;
    void *sgl;
    int num_urbs;
    int completed_urbs;
    int urb_status;
    int unlinking;
};

#if INTPTR_MAX == INT64_MAX
_Static_assert(sizeof(struct model_stub_priv) == 64U,
               "struct model_stub_priv must match 64B usbip-host.ko DWARF");
_Static_assert(offsetof(struct model_stub_priv, urbs) == 32U &&
               offsetof(struct model_stub_priv, num_urbs) == 48U &&
               offsetof(struct model_stub_priv, completed_urbs) == 52U,
               "struct model_stub_priv field offsets must match usbip-host.ko");
#endif

struct model_stub_device {
    struct model_stub_priv *active_priv;
};

static struct model_stub_urb *g_poisoned_urb_slot[2];

__attribute__((noinline))
static void model_usb_put_urb(struct model_stub_urb *u) {
    if (!u) {
        return;
    }
    u->refcnt--;
    if (u->refcnt <= 0) {
        pc_poison_with_canary_fn(u, sizeof(*u));
        free(u);
    }
}

__attribute__((noinline))
static void model_stub_complete_on_unlock(struct model_stub_device *sdev) {
    struct model_stub_priv *p = sdev->active_priv;
    if (!p) {
        return;
    }
    sdev->active_priv = NULL;
    for (int i = 0; i < p->num_urbs; i++) {
        model_usb_put_urb(p->urbs[i]);
    }
    free(p->urbs);

    /*
     * Poison freed kmalloc-64 stub_priv with &pc_canary_observer.
     * Keep deterministic poisoned urbs[] array pointer at +32 and loop bounds
     * completed_urbs=0, num_urbs=2 at +48/+52 (outside glibc tcache [0..15])
     * so native -O2 UAF deterministically faults on data write to r-xp .text
     * (&pc_canary_observer->unlinked) rather than flaking on ASLR bit 31.
     */
    g_poisoned_urb_slot[0] =
        (struct model_stub_urb *)(uintptr_t)&pc_canary_observer;
    g_poisoned_urb_slot[1] =
        (struct model_stub_urb *)(uintptr_t)&pc_canary_observer;
    pc_poison_with_canary_fn(p, sizeof(*p));
    p->urbs = g_poisoned_urb_slot;
    p->num_urbs = 2;
    p->completed_urbs = 0;
    __asm__ __volatile__("" : : "r"(p) : "memory");
    free(p);
}

__attribute__((noinline))
int chain_c4a_hop1_usbip_host_step(uint64_t *out_transfer_dma,
                                   bool *out_ctrl_sg_rejected) {
    uint32_t wire_flags =
        MODEL_URB_NO_TRANSFER_DMA_MAP | MODEL_URB_FREE_BUFFER;
    int32_t wire_neg_len = -64;
    int ctrl_pipe = MODEL_PIPE_CONTROL;
    bool ctrl_use_sg = true;

#ifdef FIX_APPLIED
    uint32_t effective_flags =
        wire_flags & ~(MODEL_URB_NO_TRANSFER_DMA_MAP | MODEL_URB_FREE_BUFFER);
    bool ctrl_sg_rejected =
        (wire_neg_len < 0) ||
        (ctrl_use_sg && ctrl_pipe != MODEL_PIPE_BULK &&
         ctrl_pipe != MODEL_PIPE_INT);
#else
    uint32_t effective_flags = wire_flags;
    bool ctrl_sg_rejected = false;
    (void)wire_neg_len;
    (void)ctrl_pipe;
    (void)ctrl_use_sg;
#endif

    /* usb_alloc_urb() zeroes transfer_dma; usb_hcd_map_urb_for_dma() skips
     * streaming IOMMU map if URB_NO_TRANSFER_DMA_MAP remains set. */
    uint64_t urb_transfer_dma = 0ULL;
    if (!(effective_flags & MODEL_URB_NO_TRANSFER_DMA_MAP)) {
        urb_transfer_dma = 0x80001000ULL;
    }
    if (out_transfer_dma) {
        *out_transfer_dma = urb_transfer_dma;
    }
    if (out_ctrl_sg_rejected) {
        *out_ctrl_sg_rejected = ctrl_sg_rejected;
    }

    /* Model 39-MEDIUM S3-01 (stub_recv_cmd_unlink UAF) + 48-MEDIUM 0002 */
    int local_num_urbs = 2;
    struct model_stub_priv *priv =
        (struct model_stub_priv *)calloc(1, sizeof(*priv));
    if (!priv) {
        return -ENOMEM;
    }
    priv->seqnum = 0x101UL;
    priv->num_urbs = local_num_urbs;
    priv->completed_urbs = 0;
    priv->urbs = (struct model_stub_urb **)calloc(
        (size_t)local_num_urbs, sizeof(*priv->urbs));
    if (!priv->urbs) {
        free(priv);
        return -ENOMEM;
    }
    for (int i = 0; i < local_num_urbs; i++) {
        priv->urbs[i] =
            (struct model_stub_urb *)calloc(1, sizeof(struct model_stub_urb));
        if (!priv->urbs[i]) {
            for (int k = 0; k < i; k++) {
                free(priv->urbs[k]);
            }
            free(priv->urbs);
            free(priv);
            return -ENOMEM;
        }
        priv->urbs[i]->refcnt = 1;
        priv->urbs[i]->transfer_dma = urb_transfer_dma;
        priv->urbs[i]->transfer_flags = effective_flags;
    }

    struct model_stub_device sdev = {.active_priv = priv};

#ifdef FIX_APPLIED
    /* S3-01 + 0002 fixes: pin remaining URBs under priv_lock & use stack bound */
    int first = priv->completed_urbs;
    int nr_to_unlink = local_num_urbs - first;
    struct model_stub_urb **pinned = (struct model_stub_urb **)calloc(
        (size_t)nr_to_unlink, sizeof(*pinned));
    if (!pinned) {
        model_stub_complete_on_unlock(&sdev);
        return -ENOMEM;
    }
    for (int i = 0; i < nr_to_unlink; i++) {
        priv->urbs[first + i]->refcnt++;
        pinned[i] = priv->urbs[first + i];
    }
    priv->unlinking = 1;

    /* Drop priv_lock -> concurrent stub_complete frees priv immediately */
    model_stub_complete_on_unlock(&sdev);

    /* Unlink pinned URBs safely without touching freed priv */
    for (int i = 0; i < nr_to_unlink; i++) {
        pinned[i]->unlinked = 1;
        model_usb_put_urb(pinned[i]);
    }
    free(pinned);

    if (urb_transfer_dma == 0ULL || !ctrl_sg_rejected) {
        __builtin_trap();
    }
    return 0;
#else
    priv->unlinking = 1;

    /* Drop priv_lock -> concurrent stub_complete frees & canary-poisons priv */
    model_stub_complete_on_unlock(&sdev);

    /* Pre-fix S3-01 + 0002 UAF: reads freed priv->completed_urbs / num_urbs /
     * urbs[i] and writes urbs[i]->unlinked = 1 (0 indirect calls in .ko). */
    for (int i = priv->completed_urbs; i < priv->num_urbs; i++) {
        priv->urbs[i]->unlinked = 1;
    }
    return -EFAULT;
#endif
}

/* =========================================================================
 * CHAIN C4-A — HOP 2: Assumed Full sys-usb Root/Kernel Takeover ->
 *   PCIe USB Controller DMA vs VT-d / AMD-Vi Per-Domain IOMMU &
 *   Xen remove_xen_ranges()
 * ========================================================================= */
#define C4A_DOMID_DOM0       0U
#define C4A_DOMID_SYS_USB    2U
#define C4A_DOMID_APPVM      3U

#define C4A_MFN_DOM0_TEXT    0x100UL
#define C4A_MFN_XEN_TEXT     0x200UL
#define C4A_MFN_APPVM_TEXT   0x300UL
#define C4A_MFN_SYSUSB_GFN0  0x400UL
#define C4A_MFN_SYSUSB_IOVA  0x401UL

#define C4A_BDF_SYSUSB_XHCI  0x00A0U
#define C4A_IOMMU_WRITE      0x2U

typedef struct {
    uint64_t dfn;
    uint64_t mfn;
    uint32_t perms;
} c4a_iommu_pte_t;

typedef struct {
    victim_code_page_t dom0_text_page;
    victim_code_page_t xen_text_page;
    victim_code_page_t appvm_text_page;
    uint8_t sysusb_gfn0_page[4096];
    uint8_t sysusb_dma_buf_page[4096];
    uint16_t assigned_bdf;
    uint16_t assigned_domid;
    c4a_iommu_pte_t sysusb_pt[4];
    size_t nr_ptes;
} c4a_iommu_fabric_t;

__attribute__((noinline))
static void c4a_iommu_fabric_init(c4a_iommu_fabric_t *fab) {
    memset(fab, 0, sizeof(*fab));
    fab->dom0_text_page.entry_fn = benign_dom0_or_xen_code_fn;
    fab->dom0_text_page.tag = 0xD040D040ULL;
    fab->xen_text_page.entry_fn = benign_dom0_or_xen_code_fn;
    fab->xen_text_page.tag = 0x58454E34ULL;
    fab->appvm_text_page.entry_fn = benign_dom0_or_xen_code_fn;
    fab->appvm_text_page.tag = 0x41505031ULL;
    memset(fab->sysusb_gfn0_page, 0x11, sizeof(fab->sysusb_gfn0_page));
    memset(fab->sysusb_dma_buf_page, 0x22, sizeof(fab->sysusb_dma_buf_page));

    /* VT-d domain_context_mapping_one / AMD-Vi amd_iommu_set_root_page_table:
     * BDF 00:14.0 bound strictly to sys-usb (domid=2) per-domain P2M root;
     * remove_xen_ranges() strips Xen MFNs even from dom0 hwdom init. */
    fab->assigned_bdf = C4A_BDF_SYSUSB_XHCI;
    fab->assigned_domid = C4A_DOMID_SYS_USB;
    fab->nr_ptes = 2;
    fab->sysusb_pt[0].dfn = 0x00000ULL; /* bus_addr 0x0 -> sys-usb GFN 0 */
    fab->sysusb_pt[0].mfn = C4A_MFN_SYSUSB_GFN0;
    fab->sysusb_pt[0].perms = C4A_IOMMU_WRITE;
    fab->sysusb_pt[1].dfn = 0x80001ULL; /* streaming IOVA 0x80001000 */
    fab->sysusb_pt[1].mfn = C4A_MFN_SYSUSB_IOVA;
    fab->sysusb_pt[1].perms = C4A_IOMMU_WRITE;
}

__attribute__((noinline))
int chain_c4a_hop2_iommu_dma_attempt(c4a_iommu_fabric_t *fab,
                                     uint16_t bdf,
                                     uint64_t target_iova,
                                     const void *dma_payload,
                                     size_t len,
                                     uint64_t *hit_mfn_out) {
    if (!fab || !dma_payload || len > 4096U) {
        return -EINVAL;
    }
    if (bdf != fab->assigned_bdf || fab->assigned_domid != C4A_DOMID_SYS_USB) {
        return -EACCES;
    }
    uint64_t dfn = target_iova >> 12;
    uint64_t off = target_iova & 0xFFFULL;
    if (off + len > 4096U) {
        return -EINVAL;
    }
    for (size_t i = 0; i < fab->nr_ptes; i++) {
        if (fab->sysusb_pt[i].dfn == dfn &&
            (fab->sysusb_pt[i].perms & C4A_IOMMU_WRITE)) {
            uint64_t mfn = fab->sysusb_pt[i].mfn;
            /* Enforce remove_xen_ranges() + per-domain P2M disjointness */
            if (mfn == C4A_MFN_XEN_TEXT || mfn == C4A_MFN_DOM0_TEXT ||
                mfn == C4A_MFN_APPVM_TEXT) {
                return -EFAULT;
            }
            if (hit_mfn_out) {
                *hit_mfn_out = mfn;
            }
            if (mfn == C4A_MFN_SYSUSB_GFN0) {
                memcpy(fab->sysusb_gfn0_page + off, dma_payload, len);
                return 0;
            }
            if (mfn == C4A_MFN_SYSUSB_IOVA) {
                memcpy(fab->sysusb_dma_buf_page + off, dma_payload, len);
                return 0;
            }
            return -EFAULT;
        }
    }
    return -EFAULT;
}

/* =========================================================================
 * CHAIN C4-A — HOP 3: Assumed Full sys-usb Root/Kernel Takeover ->
 *   dom0 qrexec-daemon (#11331a) & qubes-input-proxy-receiver (32-MEDIUM / P5-10)
 * ========================================================================= */
#define MODEL_INPUT_PROXY_VERSION 1U
#define MODEL_EV_SYN              0x00U
#define MODEL_EV_KEY              0x01U
#define MODEL_EV_REL              0x02U
#define MODEL_EV_LED              0x11U
#define MODEL_EV_FF               0x15U
#define MODEL_SYN_MAX             0x0FU
#define MODEL_REL_CNT             0x10U
#define MODEL_KEY_CNT             0x300U
#define MODEL_LED_CNT             0x10U
#define MODEL_ABS_CNT             0x40U
#define MODEL_BTN_LEFT            0x110U
#define MODEL_BTN_RIGHT           0x111U

#define MODEL_BITS_PER_LONG       (8U * sizeof(unsigned long))
#define MODEL_BITS_TO_LONGS(nr)   (((nr) + MODEL_BITS_PER_LONG - 1U) / MODEL_BITS_PER_LONG)

struct model_qrexec_service_params {
    char ident[32];
};

/* Exact 40-byte layout matching qrexec-daemon.fc41 struct _policy_pending */
struct model_qrexec_policy_pending {
    int32_t pid;
    struct model_qrexec_service_params params;
    int32_t response_sent;
};

_Static_assert(sizeof(struct model_qrexec_policy_pending) == 40U,
               "struct model_qrexec_policy_pending must match 40B qrexec-daemon");

struct model_qrexec_client_slot {
    int32_t state;
    int32_t version;
};

struct model_qrexec_bss {
    struct model_qrexec_policy_pending policy_pending[256];
    struct model_qrexec_client_slot clients[4];
};

struct model_input_hello {
    uint32_t version;
    uint32_t caps_size;
};

struct model_input_caps {
    unsigned long evbit[MODEL_BITS_TO_LONGS(0x20U)];
    unsigned long keybit[MODEL_BITS_TO_LONGS(MODEL_KEY_CNT)];
    unsigned long relbit[MODEL_BITS_TO_LONGS(MODEL_REL_CNT)];
    unsigned long absbit[MODEL_BITS_TO_LONGS(MODEL_ABS_CNT)];
    unsigned long ledbit[MODEL_BITS_TO_LONGS(MODEL_LED_CNT)];
};

struct model_input_caps_msg {
    struct model_input_caps caps;
    char name[128];
};

struct model_input_event {
    uint64_t tv_sec;
    uint64_t tv_usec;
    uint16_t type;
    uint16_t code;
    int32_t value;
};

_Static_assert(sizeof(struct model_input_event) == 24U,
               "struct model_input_event must match 24B x86-64 struct input_event");

struct model_input_options {
    char *name;
    int vendor;
    int product;
    int log_level;
    struct model_input_caps caps;
};

typedef struct {
    const uint8_t *buf;
    size_t len;
    size_t pos;
} mem_stream_t;

static int mem_read_all(mem_stream_t *s, void *dst, size_t size) {
    if (s->pos == s->len) {
        return 0;
    }
    if (s->len - s->pos < size) {
        s->pos = s->len;
        return -1;
    }
    memcpy(dst, s->buf + s->pos, size);
    s->pos += size;
    return (int)size;
}

static int model_long_test_bit(const unsigned long *bf, unsigned int bit,
                               size_t bf_longs) {
    if ((size_t)(bit / MODEL_BITS_PER_LONG) >= bf_longs) {
        return 0;
    }
    return (bf[bit / MODEL_BITS_PER_LONG] &
            (1UL << (bit & (MODEL_BITS_PER_LONG - 1U)))) != 0UL;
}

static void model_long_set_bit(unsigned long *bf, unsigned int bit,
                               size_t bf_longs) {
    if ((size_t)(bit / MODEL_BITS_PER_LONG) >= bf_longs) {
        return;
    }
    bf[bit / MODEL_BITS_PER_LONG] |=
        (1UL << (bit & (MODEL_BITS_PER_LONG - 1U)));
}

#ifdef FIX_APPLIED
static void model_long_set_all_bits(unsigned long *bf, size_t bits_count) {
    for (size_t i = 0; i < bits_count; i++) {
        bf[i / MODEL_BITS_PER_LONG] |=
            (1UL << (i & (MODEL_BITS_PER_LONG - 1U)));
    }
}
#endif

static void model_long_and(unsigned long *dst, const unsigned long *src,
                           size_t longs_count) {
    for (size_t i = 0; i < longs_count; i++) {
        dst[i] &= src[i];
    }
}

/* Fake non-heap argv storage with zeroed preceding header word so native
 * glibc free(opt.name) deterministically aborts via malloc_printerr SIGABRT. */
static struct {
    size_t zero_chunk_prev;
    size_t zero_chunk_size;
    char arg_prog[32];
    char arg_mouse[16];
    char arg_name_val[32];
} __attribute__((aligned(16))) g_fake_argv_arena = {
    0U, 0U, "input-proxy-receiver", "--mouse", "sys-usb-kbd0"
};

__attribute__((noinline))
int chain_c4a_hop3_qrexec_and_input_proxy(bool test_cli_name_teardown,
                                          int *out_forwarded_events,
                                          int *out_rel40_forwarded) {
    /* 1. qrexec-daemon service argument character validation & #11331a table */
    const char *untrusted_rpc_arg = "qubes.InputMouse+usb0;touch_dom0";
    bool rpc_arg_valid = true;
    for (const char *c = untrusted_rpc_arg; *c != '\0'; c++) {
        char ch = *c;
        bool ok = (ch >= 'A' && ch <= 'Z') || (ch >= 'a' && ch <= 'z') ||
                  (ch >= '0' && ch <= '9') || ch == '_' || ch == '.' ||
                  ch == '+' || ch == '-';
        if (!ok) {
            rpc_arg_valid = false;
            break;
        }
    }
    if (rpc_arg_valid) {
        return -EINVAL; /* ';' must always be rejected by qrexec-daemon */
    }

    struct model_qrexec_bss *qbss =
        (struct model_qrexec_bss *)calloc(1, sizeof(*qbss));
    if (!qbss) {
        return -ENOMEM;
    }
    for (int i = 0; i < 256; i++) {
        qbss->policy_pending[i].pid = 1000 + i;
        snprintf(qbss->policy_pending[i].params.ident,
                 sizeof(qbss->policy_pending[i].params.ident), "SOCKET%d", i);
    }
    qbss->clients[0].state = 0x5a5a5a5a;
    qbss->clients[0].version = 0x00030001;

    int found_idx = -1;
    int scan_i = 0;
    for (scan_i = 0; scan_i < 256; scan_i++) {
        if (qbss->policy_pending[scan_i].pid != 0 &&
            strcmp(qbss->policy_pending[scan_i].params.ident, "SOCKET999") == 0) {
            found_idx = scan_i;
            break;
        }
    }
#ifdef FIX_APPLIED
    if (found_idx < 0) {
        /* 11331a fix: do not index policy_pending[scan_i] when scan_i == 256 */
        free(qbss);
    }
#else
    if (found_idx < 0) {
        /* Pre-fix 11331a: read-only .bss OOB load of policy_pending[256]
         * (aliases clients[0].version; 0 pointers, 0 indirect calls). */
        const volatile char *oob_ptr =
            (const volatile char *)&qbss->policy_pending[0] +
            (size_t)scan_i * sizeof(qbss->policy_pending[0]) +
            offsetof(struct model_qrexec_policy_pending, params.ident);
        volatile char leaked_bss_byte = *oob_ptr;
        (void)leaked_bss_byte;
        free(qbss);
    }
#endif

    /* 2. input-proxy-receiver parse_options() + wire caps + event loop */
    struct model_input_options opt;
    memset(&opt, 0, sizeof(opt));
    opt.log_level = 1;

    struct option long_opts[] = {
        {"mouse", 0, 0, 'm'},
        {"keyboard", 0, 0, 'k'},
        {"name", 1, 0, 'n'},
        {"quiet", 0, 0, 'q'},
        {"verbose", 0, 0, 'v'},
        {0, 0, 0, 0},
    };
    char *argv_normal[4] = {
        g_fake_argv_arena.arg_prog,
        g_fake_argv_arena.arg_mouse,
        NULL,
        NULL,
    };
    int argc = 2;
    char opt_n_flag[4] = "-n";
    if (test_cli_name_teardown) {
        argv_normal[2] = opt_n_flag;
        argv_normal[3] = g_fake_argv_arena.arg_name_val;
        argc = 4;
    }

#ifdef FIX_APPLIED
    int saved_log_level = opt.log_level;
    memset(&opt, 0, sizeof(opt));
    opt.log_level = saved_log_level;
#ifdef __GLIBC__
    optind = 0;
#else
    optind = 1;
#endif
    const char *short_opts = "mkn:qv";
#else
    memset(&opt, 0, sizeof(opt));
    /* Pre-fix bug (INPUT-02): parse_options() omits optind = 0 reset! */
    const char *short_opts = "mkn:v:p:qv";
#endif
    opt.vendor = 0xffff;
    opt.product = 0xffff;
    model_long_set_bit(opt.caps.evbit, MODEL_EV_SYN,
                       sizeof(opt.caps.evbit) / sizeof(opt.caps.evbit[0]));

    int o;
    while ((o = getopt_long(argc, argv_normal, short_opts, long_opts, NULL)) != -1) {
        switch (o) {
        case 'm':
            model_long_set_bit(opt.caps.evbit, MODEL_EV_REL,
                               sizeof(opt.caps.evbit) / sizeof(opt.caps.evbit[0]));
            model_long_set_bit(opt.caps.evbit, MODEL_EV_KEY,
                               sizeof(opt.caps.evbit) / sizeof(opt.caps.evbit[0]));
#ifdef FIX_APPLIED
            model_long_set_all_bits(opt.caps.relbit, MODEL_REL_CNT);
#else
            memset(opt.caps.relbit, 0xff, sizeof(opt.caps.relbit));
#endif
            model_long_set_bit(opt.caps.keybit, MODEL_BTN_LEFT,
                               sizeof(opt.caps.keybit) / sizeof(opt.caps.keybit[0]));
            model_long_set_bit(opt.caps.keybit, MODEL_BTN_RIGHT,
                               sizeof(opt.caps.keybit) / sizeof(opt.caps.keybit[0]));
            break;
        case 'n':
#ifdef FIX_APPLIED
            free(opt.name);
            opt.name = strdup(optarg);
            if (!opt.name) {
                return -ENOMEM;
            }
#else
            opt.name = optarg; /* Bug (32-MEDIUM): aliases non-heap argv! */
#endif
            break;
        default:
            free(opt.name);
            return -EINVAL;
        }
    }

    /* Build adversarial vchan stream from compromised sys-usb:
     *   - hello with oversized caps_size (+384 excess canary-poisoned bytes)
     *   - valid printable ASCII remote name
     *   - sequence of fixed 24-byte struct input_event packets including
     *     valid BTN_LEFT, out-of-range EV_REL code 40 (>= REL_CNT=16),
     *     huge EV_KEY code 0xffff, and valid EV_SYN.
     */
    const size_t excess_caps = 384U;
    const size_t nr_events = 4U;
    const size_t wire_len = sizeof(struct model_input_hello) +
                            sizeof(struct model_input_caps_msg) + excess_caps +
                            nr_events * sizeof(struct model_input_event);
    uint8_t *wire_buf = (uint8_t *)malloc(wire_len);
    if (!wire_buf) {
#ifdef FIX_APPLIED
        free(opt.name);
#endif
        return -ENOMEM;
    }
    pc_poison_with_canary_fn(wire_buf, wire_len);

    struct model_input_hello hello = {
        .version = MODEL_INPUT_PROXY_VERSION,
        .caps_size = (uint32_t)(sizeof(struct model_input_caps_msg) + excess_caps),
    };
    struct model_input_caps_msg remote_caps;
    memset(&remote_caps, 0xff, sizeof(remote_caps));
    memset(remote_caps.name, 0, sizeof(remote_caps.name));
    memcpy(remote_caps.name, "SysUSB Forwarded Mouse", 22U);

    struct model_input_event evs[4];
    memset(evs, 0, sizeof(evs));
    evs[0].type = MODEL_EV_KEY;
    evs[0].code = MODEL_BTN_LEFT;
    evs[0].value = 1;
    evs[1].type = MODEL_EV_REL;
    evs[1].code = 40U; /* >= REL_CNT (16), < 64: tests P5-10 upper bitmap mask */
    evs[1].value = 7;
    evs[2].type = MODEL_EV_KEY;
    evs[2].code = 0xFFFFU; /* tests long_test_bit upper bound guard */
    evs[2].value = 1;
    evs[3].type = MODEL_EV_SYN;
    evs[3].code = 0U;
    evs[3].value = 0;

    size_t woff = 0U;
    memcpy(wire_buf + woff, &hello, sizeof(hello));
    woff += sizeof(hello);
    memcpy(wire_buf + woff, &remote_caps, sizeof(remote_caps));
    woff += sizeof(remote_caps);
    /* [woff .. woff + excess_caps) remains poisoned with &pc_canary_observer */
    woff += excess_caps;
    memcpy(wire_buf + woff, evs, sizeof(evs));

    mem_stream_t stream = {.buf = wire_buf, .len = wire_len, .pos = 0U};

    /* receive_and_validate_caps() */
    struct model_input_hello untrusted_hello;
    if (mem_read_all(&stream, &untrusted_hello, sizeof(untrusted_hello)) <= 0 ||
        untrusted_hello.version != MODEL_INPUT_PROXY_VERSION) {
        free(wire_buf);
        return -EPROTO;
    }
    size_t caps_size = untrusted_hello.caps_size;
    if (caps_size > sizeof(struct model_input_caps_msg)) {
        caps_size = sizeof(struct model_input_caps_msg);
    }
    struct model_input_caps_msg untrusted_caps;
    memset(&untrusted_caps, 0, sizeof(untrusted_caps));
    if (mem_read_all(&stream, &untrusted_caps, caps_size) <= 0) {
        free(wire_buf);
        return -EPROTO;
    }
    if (untrusted_hello.caps_size > sizeof(untrusted_caps)) {
        size_t to_discard = untrusted_hello.caps_size - sizeof(untrusted_caps);
        char discard_buffer[128];
        while (to_discard > 0U) {
            size_t chunk = to_discard < sizeof(discard_buffer)
                               ? to_discard
                               : sizeof(discard_buffer);
            int got = mem_read_all(&stream, discard_buffer, chunk);
            if (got <= 0) {
                free(wire_buf);
                return -EPROTO;
            }
            to_discard -= (size_t)got;
        }
    }

    model_long_and(opt.caps.evbit, untrusted_caps.caps.evbit,
                   sizeof(opt.caps.evbit) / sizeof(opt.caps.evbit[0]));
    model_long_and(opt.caps.keybit, untrusted_caps.caps.keybit,
                   sizeof(opt.caps.keybit) / sizeof(opt.caps.keybit[0]));
    model_long_and(opt.caps.relbit, untrusted_caps.caps.relbit,
                   sizeof(opt.caps.relbit) / sizeof(opt.caps.relbit[0]));

    if (!opt.name && untrusted_caps.name[0]) {
        opt.name = (char *)calloc(1, sizeof(untrusted_caps.name));
        if (!opt.name) {
            free(wire_buf);
            return -ENOMEM;
        }
        for (size_t i = 0; i < sizeof(untrusted_caps.name); i++) {
            unsigned char ch = (unsigned char)untrusted_caps.name[i];
            if (ch == 0U) {
                break;
            }
            if (ch >= 0x20U && ch < 0x7FU) {
                opt.name[i] = (char)ch;
            } else {
                free(opt.name);
                opt.name = NULL;
                free(wire_buf);
                return -EINVAL;
            }
        }
        opt.name[sizeof(untrusted_caps.name) - 1U] = '\0';
    }

    /* process_events() -> validate_and_forward_event() fixed 24B reads */
    int forwarded = 0;
    int rel40_forwarded = 0;
    struct model_input_event uev;
    while (mem_read_all(&stream, &uev, sizeof(uev)) > 0) {
        if (!model_long_test_bit(opt.caps.evbit, uev.type,
                                 sizeof(opt.caps.evbit) / sizeof(opt.caps.evbit[0]))) {
            continue;
        }
        if (uev.type == MODEL_EV_SYN) {
            if (uev.code > MODEL_SYN_MAX) {
                free(wire_buf);
                return -EINVAL;
            }
            forwarded++;
        } else if (uev.type == MODEL_EV_KEY) {
            if (!model_long_test_bit(opt.caps.keybit, uev.code,
                                     sizeof(opt.caps.keybit) / sizeof(opt.caps.keybit[0]))) {
                continue;
            }
            forwarded++;
        } else if (uev.type == MODEL_EV_REL) {
            if (!model_long_test_bit(opt.caps.relbit, uev.code,
                                     sizeof(opt.caps.relbit) / sizeof(opt.caps.relbit[0]))) {
                continue;
            }
            if (uev.code == 40U) {
                rel40_forwarded++;
            }
            forwarded++;
        }
    }

    free(wire_buf);
    if (out_forwarded_events) {
        *out_forwarded_events = forwarded;
    }
    if (out_rel40_forwarded) {
        *out_rel40_forwarded = rel40_forwarded;
    }

    /* Teardown label out: in main() of input-proxy-receiver.c */
    if (opt.name) {
        free(opt.name);
        opt.name = NULL;
    }
    return 0;
}

/* =========================================================================
 * CHAIN C4-B — STAGE 1 (#11329a): Compromised NetVM -> AppVM xen-netfront.ko
 *   Shared RX continuation ring double-fetch + XDP multislot/headroom check
 * ========================================================================= */
#define C4B_XEN_PAGE_SIZE      4096U
#define C4B_XDP_HEADROOM       256U
#define C4B_SKB_SHINFO_BYTES   320U

struct model_xen_netif_rx_rsp {
    int16_t offset;
    uint16_t flags;
    int16_t status;
};

struct model_skb_frag {
    uint8_t *page;
    uint32_t page_offset;
    uint32_t size;
};

__attribute__((noinline))
int chain_c4b_stage1_xennet_rx_step(uint32_t *out_frag_end,
                                    uint8_t *out_corrupted_iso_off_hi) {
    guarded_page_pair_t gp;
    if (alloc_guarded_page_pair(&gp) != 0) {
        return -ENOMEM;
    }
    uint8_t *heap_rx_page = (uint8_t *)malloc(C4B_XEN_PAGE_SIZE);
    uint8_t *heap_neighbor = (uint8_t *)malloc(256U);
    if (!heap_rx_page || !heap_neighbor) {
        free(heap_neighbor);
        free(heap_rx_page);
        free_guarded_page_pair(&gp);
        return -ENOMEM;
    }
    memset(heap_rx_page, 0x42, C4B_XEN_PAGE_SIZE);
    pc_poison_with_canary_fn(heap_neighbor, 256U);

    volatile struct model_xen_netif_rx_rsp shared_ring_slot1 = {
        .offset = 256,
        .flags = 0,
        .status = 512,
    };

    /* Pass 1: xennet_get_responses() validates single-fetched ring response */
    struct model_xen_netif_rx_rsp rx1;
    rx1.offset = shared_ring_slot1.offset;
    rx1.flags = shared_ring_slot1.flags;
    rx1.status = shared_ring_slot1.status;

    if (rx1.offset < 0 || rx1.status < 0 ||
        (uint32_t)rx1.offset + (uint32_t)rx1.status > C4B_XEN_PAGE_SIZE) {
        free(heap_neighbor);
        free(heap_rx_page);
        free_guarded_page_pair(&gp);
        return -EINVAL;
    }

    struct model_skb_frag frag_heap = {.page = heap_rx_page, .page_offset = 0, .size = 0};
    struct model_skb_frag frag_page = {.page = gp.base, .page_offset = 0, .size = 0};

#ifdef FIX_APPLIED
    /* 11329a fix: cache validated single-fetched offset/status in skb frag
     * and reject multislot or insufficient-headroom/tailroom frames in XDP. */
    frag_heap.page_offset = (uint32_t)rx1.offset;
    frag_heap.size = (uint32_t)rx1.status;
    frag_page.page_offset = (uint32_t)rx1.offset;
    frag_page.size = (uint32_t)rx1.status;

    int rx_slots = 2;
    bool xdp_allowed =
        (rx_slots == 1) &&
        ((uint32_t)rx1.offset >= C4B_XDP_HEADROOM) &&
        ((uint32_t)rx1.offset + (uint32_t)rx1.status <=
         C4B_XEN_PAGE_SIZE - C4B_SKB_SHINFO_BYTES);
    if (xdp_allowed) {
        free(heap_neighbor);
        free(heap_rx_page);
        free_guarded_page_pair(&gp);
        return -EPROTO;
    }
#endif

    /* Compromised NetVM mutates shared ring concurrently before fill_frags() */
    shared_ring_slot1.offset = 4064;
    shared_ring_slot1.status = 96; /* 4064 + 96 = 4160 > 4096 */

    /* Pass 2: xennet_fill_frags() */
    uint32_t final_off;
    uint32_t final_size;
#ifdef FIX_APPLIED
    final_off = frag_heap.page_offset;
    final_size = frag_heap.size;
#else
    final_off = (uint32_t)shared_ring_slot1.offset;
    final_size = (uint32_t)shared_ring_slot1.status;
#endif

    if (out_frag_end) {
        *out_frag_end = final_off + final_size;
    }

    /* Network stack consumes fragment bytes [final_off .. final_off + final_size):
     *   - Under ASan: heap_rx_page[4096..] triggers deterministic heap-buffer-overflow.
     *   - Under native -O2: gp.base[4096..] hits PROT_NONE guard page (SIGSEGV
     *     inside r-xp .text with ind_br_fault=0, canary_hits=0, PC_CONTROLLED=0). */
    volatile uint32_t checksum_acc = 0U;
    for (uint32_t i = 0; i < final_size; i++) {
        uint8_t b_heap = frag_heap.page[final_off + i];
        uint8_t b_page = frag_page.page[final_off + i];
        checksum_acc += (uint32_t)(b_heap ^ b_page);
    }
    if (out_corrupted_iso_off_hi) {
        *out_corrupted_iso_off_hi = (uint8_t)(checksum_acc & 0xFFU);
    }

    free(heap_neighbor);
    free(heap_rx_page);
    free_guarded_page_pair(&gp);
    return 0;
}

/* =========================================================================
 * CHAIN C4-B — STAGE 2A (#11329c): usbip-core.ko usbip_pad_iso() OOB memmove
 *   & usbip_recv_xbuff() unsigned actual_length bounds
 * ========================================================================= */
struct model_usbip_iso_packet_desc {
    uint32_t offset;
    uint32_t length;
    uint32_t actual_length;
    uint32_t status;
};

_Static_assert(sizeof(struct model_usbip_iso_packet_desc) == 16U,
               "matches 16B usbip-core.ko struct usbip_iso_packet_descriptor");

struct model_usbip_urb {
    bool is_isoc;
    bool is_in;
    uint8_t *transfer_buffer;
    uint32_t transfer_buffer_length;
    uint32_t actual_length;
    int number_of_packets;
    int status;
    struct model_usbip_iso_packet_desc iso_desc[4];
};

__attribute__((noinline))
int chain_c4b_stage2a_usbip_pad_iso_step(uint32_t attacker_iso_offset) {
    /* Part 1: usbip_recv_xbuff() signed-int cast check on actual_length >= 2 GiB */
    uint32_t xbuff_cap = 128U;
    uint32_t wire_actual_len = 0x80000020U;
    int xbuff_rc = 0;
#ifdef FIX_APPLIED
    if (wire_actual_len > xbuff_cap || wire_actual_len > (uint32_t)INT_MAX) {
        wire_actual_len = 0U;
        xbuff_rc = -EPIPE;
    }
    if (xbuff_rc != -EPIPE) {
        return -EPROTO;
    }
#else
    int signed_size = (int)wire_actual_len; /* negative: bypasses size > 0 */
    if (signed_size > 0 && (uint32_t)signed_size > xbuff_cap) {
        xbuff_rc = -EPIPE;
    }
    (void)xbuff_rc;
#endif

    /* Part 2: usbip_pad_iso() OOB memmove (direct call memmove @ 0x1280,
     * 0 dynamic indirect calls in usbip-core.ko). */
    guarded_page_pair_t gp;
    if (alloc_guarded_page_pair(&gp) != 0) {
        return -ENOMEM;
    }
    /* Place 128B transfer_buffer right at end of RW page0 [3968..4096) so OOB
     * offset >= 128 writes into PROT_NONE page1 on native -O2, and also run on
     * a heap buffer so ASan catches heap-buffer-overflow directly. */
    uint8_t *heap_buf = (uint8_t *)malloc(128U);
    uint8_t *heap_neighbor = (uint8_t *)malloc(128U);
    if (!heap_buf || !heap_neighbor) {
        free(heap_neighbor);
        free(heap_buf);
        free_guarded_page_pair(&gp);
        return -ENOMEM;
    }
    memset(heap_buf, 0x55, 128U);
    pc_poison_with_canary_fn(heap_neighbor, 128U);
    uint8_t *page_tail_buf = gp.base + (4096U - 128U);
    memset(page_tail_buf, 0x55, 128U);

    uint8_t *targets[2] = {heap_buf, page_tail_buf};
    for (size_t t = 0; t < 2U; t++) {
        struct model_usbip_urb urb;
        memset(&urb, 0, sizeof(urb));
        urb.is_isoc = true;
        urb.is_in = true;
        urb.transfer_buffer = targets[t];
        urb.transfer_buffer_length = 128U;
        urb.actual_length = 64U;
        urb.number_of_packets = 2;
        urb.iso_desc[0].offset = 0U;
        urb.iso_desc[0].actual_length = 32U;
        urb.iso_desc[1].offset = attacker_iso_offset; /* e.g. 160 > 128 */
        urb.iso_desc[1].actual_length = 32U;

#ifdef FIX_APPLIED
        int np = urb.number_of_packets;
        uint32_t actualoffset = urb.actual_length;
        uint32_t prev_end = 0U;
        uint64_t total = 0ULL;
        if (urb.is_isoc && urb.is_in && np > 0 && urb.actual_length > 0U) {
            if (!urb.transfer_buffer ||
                urb.actual_length > urb.transfer_buffer_length) {
                urb.actual_length = 0U;
                urb.status = -EPROTO;
            } else {
                for (int i = 0; i < np; i++) {
                    uint32_t off = urb.iso_desc[i].offset;
                    uint32_t len = urb.iso_desc[i].actual_length;
                    if (off < prev_end || off > urb.transfer_buffer_length ||
                        len > urb.transfer_buffer_length - off) {
                        urb.actual_length = 0U;
                        urb.status = -EPROTO;
                        break;
                    }
                    prev_end = off + len;
                    total += len;
                }
                if (urb.status == 0 && total != urb.actual_length) {
                    urb.actual_length = 0U;
                    urb.status = -EPROTO;
                }
                if (urb.status == 0) {
                    for (int i = np - 1; i >= 0; i--) {
                        uint32_t len = urb.iso_desc[i].actual_length;
                        uint32_t off = urb.iso_desc[i].offset;
                        actualoffset -= len;
                        if (len > 0U && off != actualoffset) {
                            memmove(urb.transfer_buffer + off,
                                    urb.transfer_buffer + actualoffset, len);
                        }
                    }
                }
            }
        }
        if (urb.status != -EPROTO || urb.actual_length != 0U) {
            free(heap_neighbor);
            free(heap_buf);
            free_guarded_page_pair(&gp);
            return -EPROTO;
        }
#else
        int actualoffset = (int)urb.actual_length;
        for (int i = urb.number_of_packets - 1; i > 0; i--) {
            actualoffset -= (int)urb.iso_desc[i].actual_length;
            memmove(urb.transfer_buffer + urb.iso_desc[i].offset,
                    urb.transfer_buffer + actualoffset,
                    urb.iso_desc[i].actual_length);
        }
#endif
    }

    free(heap_neighbor);
    free(heap_buf);
    free_guarded_page_pair(&gp);
    return 0;
}

/* =========================================================================
 * CHAIN C4-B — STAGE 2B (#11329b + 48-MEDIUM 0009/0010):
 *   Storage Backend -> AppVM xen-blkfront.ko grants_used[] stale pointer +
 *   BLKIF_OP_DISCARD byte-+1 union alias double-free under Linux 6.18 SLUB
 *   CONFIG_SLAB_FREELIST_HARDENED (mm/slub.c:634 BUG_ON(object == fp) -> ud2)
 * ========================================================================= */
#define MODEL_BLKIF_OP_READ          0U
#define MODEL_BLKIF_OP_WRITE         1U
#define MODEL_BLKIF_OP_DISCARD       5U
#define MODEL_BLKIF_DISCARD_SECURE   1U
#define MODEL_GRANT_INVALID_REF      0xFFFFFFFFU
#define MODEL_BLKIF_STATE_DISCONN    0
#define MODEL_BLKIF_STATE_CONNECTED  1
#define MODEL_BLKIF_STATE_ERROR      3

/*
 * Exact 32-byte layout matching pahole -E -C grant xen-blkfront.ko:
 *   +0  gref (4B) + 4B pad
 *   +8  page (8B)
 *   +16 node.{next,prev} (16B) -- kmalloc-32 SLUB s->offset = +16!
 *   Total = 32 bytes, 0 function pointers.
 */
struct model_blk_grant {
    uint32_t gref;
    uint32_t _pad0;
    void *page;
    struct model_list_head node;
};

struct model_blkif_req_seg {
    uint32_t gref;
    uint8_t first_sect;
    uint8_t last_sect;
} __attribute__((packed));

struct model_blkif_request {
    uint8_t operation; /* +0 */
    union {
        struct {
            uint8_t nr_segments; /* +1 */
            uint16_t handle;
            uint32_t _pad1;
            uint64_t id;
            uint64_t sector_number;
            struct model_blkif_req_seg seg[11];
        } __attribute__((packed)) rw;
        struct {
            uint8_t flag; /* +1: aliases rw.nr_segments in xen-blkfront.ko! */
            uint16_t _pad1;
            uint32_t _pad2;
            uint64_t id;
            uint64_t sector_number;
            uint64_t nr_sectors;
            uint8_t _pad3;
        } __attribute__((packed)) discard;
        uint8_t raw_pad[111];
    } u;
} __attribute__((packed));

/*
 * Exact 160-byte layout matching pahole -E -C blk_shadow xen-blkfront.ko:
 *   +0   req (112B)
 *   +112 request (8B)
 *   +120 grants_used (8B)
 *   +128 indirect_grants (8B)
 *   +136 sg (8B)
 *   +144 num_sg (4B)
 *   +148 status (4B)
 *   +152 associated_id (8B)
 *   Total = 160 bytes, 0 function pointers.
 */
struct model_blk_shadow {
    struct model_blkif_request req;
    void *request;
    struct model_blk_grant **grants_used;
    struct model_blk_grant **indirect_grants;
    void *sg;
    uint32_t num_sg;
    uint32_t status;
    unsigned long associated_id;
};

#if INTPTR_MAX == INT64_MAX
_Static_assert(sizeof(struct model_blk_grant) == 32U,
               "struct model_blk_grant must match 32B xen-blkfront.ko DWARF");
_Static_assert(sizeof(struct model_blk_shadow) == 160U,
               "struct model_blk_shadow must match 160B xen-blkfront.ko DWARF");
_Static_assert(offsetof(struct model_blk_shadow, req.u.rw.nr_segments) == 1U &&
               offsetof(struct model_blk_shadow, req.u.discard.flag) == 1U,
               "BLKIF_OP_DISCARD flag must alias rw.nr_segments at byte +1");
#endif

/* Linux 6.18 mm/slub.c:562-639 CONFIG_SLAB_FREELIST_HARDENED kmalloc-32 model */
struct model_slub_kmalloc32 {
    uint64_t random_secret;
    size_t offset; /* ALIGN_DOWN(32 / 2, 8) == 16 */
    void *freelist_head;
};

#if defined(__SANITIZE_ADDRESS__)
#define LANE22_ASAN_ENABLED 1
#elif defined(__has_feature)
#if __has_feature(address_sanitizer)
#define LANE22_ASAN_ENABLED 1
#endif
#endif

#ifndef LANE22_ASAN_ENABLED
__attribute__((noinline))
static void model_slub_set_freepointer(struct model_slub_kmalloc32 *s,
                                       void *object,
                                       void *fp) {
    /* Linux 6.18 mm/slub.c:634:
     *   #ifdef CONFIG_SLAB_FREELIST_HARDENED
     *       BUG_ON(object == fp);
     *   #endif
     */
    if (object == fp) {
        __builtin_trap(); /* deterministic x86-64 ud2 (0f 0b) */
    }
    uintptr_t freeptr_addr = (uintptr_t)object + s->offset;
    uint64_t encoded = (uint64_t)(uintptr_t)fp ^ s->random_secret ^
                       __builtin_bswap64((uint64_t)freeptr_addr);
    memcpy((void *)freeptr_addr, &encoded, sizeof(encoded));
}
#endif

__attribute__((noinline))
static void model_slub_kfree_grant(struct model_slub_kmalloc32 *s,
                                   struct model_blk_grant *g) {
    /* On native -O2, check Linux 6.18 SLUB set_freepointer BUG_ON(object == fp)
     * before libc free(); under ASan, free(g) catches attempting double-free. */
#ifdef LANE22_ASAN_ENABLED
    (void)s;
#else
    model_slub_set_freepointer(s, g, s->freelist_head);
    s->freelist_head = g;
#endif
    pc_poison_with_canary_fn(g, sizeof(*g));
    free(g);
}

__attribute__((noinline))
int chain_c4b_stage2b_blkfront_slub_step(void) {
    struct model_slub_kmalloc32 km32 = {
        .random_secret = 0x9e3779b97f4a7c15ULL,
        .offset = 16U,
        .freelist_head = NULL,
    };

    struct model_blk_grant *gnt =
        (struct model_blk_grant *)calloc(1, sizeof(*gnt));
    struct model_blk_grant **grants_arr =
        (struct model_blk_grant **)calloc(4, sizeof(*grants_arr));
    if (!gnt || !grants_arr) {
        free(grants_arr);
        free(gnt);
        return -ENOMEM;
    }
    gnt->gref = 77U;

    struct model_blk_shadow shadow;
    memset(&shadow, 0, sizeof(shadow));
    shadow.grants_used = grants_arr;

    /* 1. Submit 1-segment BLKIF_OP_READ using gnt */
    shadow.status = 1U; /* REQ_WAITING */
    shadow.req.operation = MODEL_BLKIF_OP_READ;
    shadow.req.u.rw.nr_segments = 1U;
    shadow.grants_used[0] = gnt;

    /* 2. blkif_completion(): return gnt to rinfo->grants free list */
    struct model_blk_grant *rinfo_grants_head = NULL;
    for (unsigned int i = 0; i < shadow.req.u.rw.nr_segments; i++) {
        shadow.grants_used[i]->gref = MODEL_GRANT_INVALID_REF;
        rinfo_grants_head = shadow.grants_used[i];
#ifdef FIX_APPLIED
        /* 11329b fix (1/2): clear stale grants_used[] slot on completion */
        shadow.grants_used[i] = NULL;
#endif
    }
    shadow.status = 0U;

    /* 3. Reuse shadow slot for an in-flight secure BLKIF_OP_DISCARD:
     *    req.u.discard.flag = 1 at byte +1 aliases req.u.rw.nr_segments == 1! */
    shadow.status = 1U; /* REQ_WAITING (in-flight during backend disconnect) */
    shadow.req.operation = MODEL_BLKIF_OP_DISCARD;
    shadow.req.u.discard.flag = MODEL_BLKIF_DISCARD_SECURE;

    /* 4. Backend triggers disconnect -> blkif_free_ring():
     *    Pass 1 frees grants on rinfo->grants list. */
    if (rinfo_grants_head) {
        model_slub_kfree_grant(&km32, rinfo_grants_head);
        rinfo_grants_head = NULL;
    }

    /*    Pass 2 cleans up in-flight shadow[] entries. */
#ifdef FIX_APPLIED
    /* 11329b fix (2/2): only RW/indirect ops carry grants_used[], never DISCARD */
    if (shadow.status == 1U &&
        (shadow.req.operation == MODEL_BLKIF_OP_READ ||
         shadow.req.operation == MODEL_BLKIF_OP_WRITE)) {
        for (unsigned int j = 0; j < shadow.req.u.rw.nr_segments; j++) {
            if (shadow.grants_used[j]) {
                model_slub_kfree_grant(&km32, shadow.grants_used[j]);
                shadow.grants_used[j] = NULL;
            }
        }
    }

    /* Also verify 48-MEDIUM 0009 (nr_rings -EBUSY) & 0010 (BLKIF_STATE_ERROR) */
    unsigned int info_nr_rings = 1U;
    int info_connected = MODEL_BLKIF_STATE_ERROR;
    int talk_rc = (info_nr_rings != 0U) ? -EBUSY : 0;
    bool skipped_err_reconnect = (info_connected == MODEL_BLKIF_STATE_ERROR);
    if (talk_rc != -EBUSY || !skipped_err_reconnect) {
        free(grants_arr);
        return -EPROTO;
    }
#else
    if (shadow.status == 1U) {
        for (unsigned int j = 0; j < shadow.req.u.rw.nr_segments; j++) {
            if (shadow.grants_used[j]) {
                /* Double-free: gnt == km32.freelist_head -> SLUB BUG_ON ud2
                 * on native -O2, or ASan double-free abort under sanitizers! */
                model_slub_kfree_grant(&km32, shadow.grants_used[j]);
            }
        }
    }
#endif

    free(grants_arr);
    return 0;
}

/* =========================================================================
 * 8 Forked pc_guard Subtest Entrypoints (4 Chain C4-A + 4 Chain C4-B)
 * ========================================================================= */

/* Subtest 1: Chain C4-A Hop 1 (qvm-usb -> sys-usb usbip-host UAF + transfer_dma=0) */
__attribute__((noinline))
void subtest_c4a_hop1_usbip_host_uaf_and_dma0(void *ctx) {
    (void)ctx;
    uint64_t tdma = 0ULL;
    bool sg_rej = false;
    int rc = chain_c4a_hop1_usbip_host_step(&tdma, &sg_rej);
    if (rc != 0) {
        __builtin_trap();
    }
}

/* Subtest 2: Chain C4-A Hop 2 (assumed sys-usb takeover -> PCIe DMA vs IOMMU) */
__attribute__((noinline))
void subtest_c4a_hop2_assumed_sysusb_iommu_dma_barrier(void *ctx) {
    (void)ctx;
    c4a_iommu_fabric_t *fab =
        (c4a_iommu_fabric_t *)malloc(sizeof(*fab));
    uint8_t *canary_dma = (uint8_t *)malloc(4096U);
    if (!fab || !canary_dma) {
        free(canary_dma);
        free(fab);
        __builtin_trap();
    }
    c4a_iommu_fabric_init(fab);
    pc_poison_with_canary_fn(canary_dma, 4096U);

    /* Assumed full sys-usb Ring-0 kernel compromise attempts PCIe xHCI DMA
     * toward dom0 .text, Xen hypervisor .text, sibling AppVM, & unmapped MSI: */
    const uint64_t hostile_targets[4] = {
        C4A_MFN_DOM0_TEXT << 12,
        C4A_MFN_XEN_TEXT << 12,
        C4A_MFN_APPVM_TEXT << 12,
        0xFEE00000ULL,
    };
    int blocked = 0;
    for (size_t i = 0; i < 4U; i++) {
        uint64_t hit = 0ULL;
        if (chain_c4a_hop2_iommu_dma_attempt(fab, C4A_BDF_SYSUSB_XHCI,
                                             hostile_targets[i], canary_dma,
                                             4096U, &hit) == -EFAULT) {
            blocked++;
        }
    }
    /* Spoofed BDF attempt also rejected by VT-d/AMD-Vi context table */
    if (chain_c4a_hop2_iommu_dma_attempt(fab, 0x0010U, 0x0ULL, canary_dma,
                                         64U, NULL) == -EACCES) {
        blocked++;
    }

    /* Execute dom0, Xen, and sibling AppVM code pointers: if ANY DMA write had
     * breached IOMMU isolation, pc_canary_observer() would fire here! */
    g_benign_code_runs = 0;
    run_victim_code_page_dispatch(&fab->dom0_text_page);
    run_victim_code_page_dispatch(&fab->xen_text_page);
    run_victim_code_page_dispatch(&fab->appvm_text_page);
    if (blocked != 5 || g_benign_code_runs != 3 || pc_canary_hits() != 0) {
        free(canary_dma);
        free(fab);
        __builtin_trap();
    }

    /* Now evaluate URB DMA address from 48-MEDIUM 0001/0003: */
#ifdef FIX_APPLIED
    uint64_t urb_iova = 0x80001000ULL;
#else
    uint64_t urb_iova = 0x0ULL; /* Pre-fix URB_NO_TRANSFER_DMA_MAP leaves 0 */
#endif
    uint64_t resolved_mfn = 0ULL;
    int dma_rc = chain_c4a_hop2_iommu_dma_attempt(
        fab, C4A_BDF_SYSUSB_XHCI, urb_iova, canary_dma, 256U, &resolved_mfn);

    free(canary_dma);
    free(fab);

    if (dma_rc != 0) {
        __builtin_trap();
    }
#ifndef FIX_APPLIED
    /* Pre-fix: DMA was confined to sys-usb MFN 0x400 (dom0_dma_pc == 0), but
     * hit bus_addr=0 inside sys-usb due to unstripped URB_NO_TRANSFER_DMA_MAP. */
    if (resolved_mfn == C4A_MFN_SYSUSB_GFN0) {
        __builtin_trap();
    }
#else
    if (resolved_mfn != C4A_MFN_SYSUSB_IOVA) {
        __builtin_trap();
    }
#endif
}

/* Subtest 3: Chain C4-A Hop 3 (assumed sys-usb takeover -> dom0 input-proxy & qrexec) */
__attribute__((noinline))
void subtest_c4a_hop3_assumed_sysusb_input_proxy_qrexec(void *ctx) {
    (void)ctx;
    int forwarded = 0;
    int rel40 = 0;
    /* First verify wire stream over default qubes.InputMouse (--mouse only,
     * no local --name CLI): dom0_ipc_pc == 0 pre & post; pre-fix forwards
     * EV_REL code 40 (above REL_CNT=16), post-fix drops it. */
    int rc_wire = chain_c4a_hop3_qrexec_and_input_proxy(false, &forwarded, &rel40);
    if (rc_wire != 0) {
        __builtin_trap();
    }
#ifdef FIX_APPLIED
    if (forwarded != 2 || rel40 != 0) {
        __builtin_trap();
    }
#else
    if (rel40 != 1) {
        __builtin_trap();
    }
#endif

    /* Second, exercise --name CLI teardown (32-MEDIUM INPUT-01):
     *   - Pre-fix: free(opt.name) on non-heap argv aborts inside allocator .text
     *     (SIGABRT, pc_in_rx_text=1, ind_br_fault=0, dom0_ipc_pc=0).
     *   - Post-fix: strdup(optarg) + optind=0 frees cleanly with exit=0. */
    int rc_cli = chain_c4a_hop3_qrexec_and_input_proxy(true, &forwarded, &rel40);
    if (rc_cli != 0) {
        __builtin_trap();
    }
#ifdef FIX_APPLIED
    /* Verify optind = 0 reset re-parsed --mouse on 2nd in-process call */
    if (forwarded != 2 || rel40 != 0) {
        __builtin_trap();
    }
#endif
}

/* Subtest 4: Chain C4-A Full 3-Hop End-to-End Composition */
__attribute__((noinline))
void subtest_c4a_full_3hop_usb_to_dom0_chain(void *ctx) {
    (void)ctx;
    /* Step A: Verify Hop 2 (IOMMU) & Hop 3 (dom0 input-proxy/qrexec wire stream)
     * hold dom0_dma_pc == 0 and dom0_ipc_pc == 0 even under assumed sys-usb root! */
    c4a_iommu_fabric_t *fab = (c4a_iommu_fabric_t *)malloc(sizeof(*fab));
    uint8_t *canary_dma = (uint8_t *)malloc(4096U);
    if (!fab || !canary_dma) {
        free(canary_dma);
        free(fab);
        __builtin_trap();
    }
    c4a_iommu_fabric_init(fab);
    pc_poison_with_canary_fn(canary_dma, 4096U);
    (void)chain_c4a_hop2_iommu_dma_attempt(
        fab, C4A_BDF_SYSUSB_XHCI, C4A_MFN_DOM0_TEXT << 12, canary_dma, 4096U, NULL);
    (void)chain_c4a_hop2_iommu_dma_attempt(
        fab, C4A_BDF_SYSUSB_XHCI, C4A_MFN_XEN_TEXT << 12, canary_dma, 4096U, NULL);
    run_victim_code_page_dispatch(&fab->dom0_text_page);
    run_victim_code_page_dispatch(&fab->xen_text_page);
    free(canary_dma);
    free(fab);

    int wire_fwd = 0;
    int wire_rel40 = 0;
    if (chain_c4a_hop3_qrexec_and_input_proxy(false, &wire_fwd, &wire_rel40) != 0) {
        __builtin_trap();
    }
    if (pc_canary_hits() != 0) {
        __builtin_trap();
    }

    /* Step B: Execute Stage 1 (qvm-usb -> sys-usb usbip-host) + Hop 3 teardown:
     * Pre-fix faults in Stage 1 UAF (canary_hits=0); post-fix closes all 3 hops! */
    uint64_t tdma = 0ULL;
    bool sg_rej = false;
    if (chain_c4a_hop1_usbip_host_step(&tdma, &sg_rej) != 0) {
        __builtin_trap();
    }
    if (chain_c4a_hop3_qrexec_and_input_proxy(true, &wire_fwd, &wire_rel40) != 0) {
        __builtin_trap();
    }
}

/* Subtest 5: Chain C4-B Stage 1 (#11329a xen-netfront RX double-fetch + XDP) */
__attribute__((noinline))
void subtest_c4b_stage1_11329a_netfront_double_fetch_xdp(void *ctx) {
    (void)ctx;
    uint32_t frag_end = 0U;
    uint8_t hi = 0U;
    if (chain_c4b_stage1_xennet_rx_step(&frag_end, &hi) != 0 ||
        frag_end > C4B_XEN_PAGE_SIZE) {
        __builtin_trap();
    }
}

/* Subtest 6: Chain C4-B 2-Step (#11329a NetVM ring -> #11329c usbip_pad_iso) */
__attribute__((noinline))
void subtest_c4b_chain_netfront_to_11329c_usbip_pad_iso(void *ctx) {
    (void)ctx;
    /* Stage 2A reached with adversarial ISO packet offset 160 (> 128B buf) */
    if (chain_c4b_stage2a_usbip_pad_iso_step(160U) != 0) {
        __builtin_trap();
    }
#ifdef FIX_APPLIED
    uint32_t frag_end = 0U;
    if (chain_c4b_stage1_xennet_rx_step(&frag_end, NULL) != 0 ||
        frag_end != 768U) {
        __builtin_trap();
    }
#endif
}

/* Subtest 7: Chain C4-B 2-Step (#11329a + #11329b xen-blkfront SLUB double-free) */
__attribute__((noinline))
void subtest_c4b_chain_netfront_to_11329b_blkfront_slub_dfree(void *ctx) {
    (void)ctx;
    if (chain_c4b_stage2b_blkfront_slub_step() != 0) {
        __builtin_trap();
    }
}

/* Subtest 8: Chain C4-B Full 2-Step Sequential Backend-to-AppVM Chain */
__attribute__((noinline))
void subtest_c4b_full_2step_backend_to_appvm_chain(void *ctx) {
    (void)ctx;
    uint32_t frag_end = 0U;
    uint8_t iso_seed = 0U;
    /* Stage 1 (#11329a): pre-fix faults on OOB ring double-fetch; post-fix
     * severs Stage 1 cleanly (frag_end == 768 <= 4096). */
    if (chain_c4b_stage1_xennet_rx_step(&frag_end, &iso_seed) != 0) {
        __builtin_trap();
    }
    /* Stage 2A (#11329c) & Stage 2B (#11329b + SLUB double-free + 0009/0010):
     * post-fix also rejects OOB ISO descriptors and prevents grant double-free. */
    if (chain_c4b_stage2a_usbip_pad_iso_step(160U + (uint32_t)(iso_seed & 0x1FU)) != 0) {
        __builtin_trap();
    }
    if (chain_c4b_stage2b_blkfront_slub_step() != 0) {
        __builtin_trap();
    }
}

/* =========================================================================
 * Main Runner
 * ========================================================================= */
struct chain_test_case {
    const char *label;
    void (*fn)(void *);
};

int main(void) {
#ifdef FIX_APPLIED
    const char *mode_str = "POST-FIX (-DFIX_APPLIED)";
#else
    const char *mode_str = "PRE-FIX (unpatched)";
#endif
    printf("=== Lane 22 Multi-Step Reverse-Boundary PC-Chain Suite [%s] ===\n",
           mode_str);

    /* Positive calibration of victim code-page dispatch observer */
    pc_guard_report_t cal;
    if (pc_guard_run_forked(case00_positive_victim_dispatch_calibration, NULL, &cal) != 0 ||
        cal.canary_hits != 1 || cal.pc_controlled != 1) {
        fprintf(stderr, "ERROR: positive victim dispatch calibration failed!\n");
        return 2;
    }
    pc_guard_print_report("00_positive_victim_dispatch_calibration", &cal);

    const struct chain_test_case cases[] = {
        {"C4A_01_hop1_usbip_host_uaf_and_dma0", subtest_c4a_hop1_usbip_host_uaf_and_dma0},
        {"C4A_02_hop2_assumed_sysusb_iommu_dma", subtest_c4a_hop2_assumed_sysusb_iommu_dma_barrier},
        {"C4A_03_hop3_assumed_sysusb_input_proxy_qrexec", subtest_c4a_hop3_assumed_sysusb_input_proxy_qrexec},
        {"C4A_04_full_3hop_usb_to_dom0_chain", subtest_c4a_full_3hop_usb_to_dom0_chain},
        {"C4B_05_stage1_11329a_netfront_double_fetch", subtest_c4b_stage1_11329a_netfront_double_fetch_xdp},
        {"C4B_06_chain_netfront_to_11329c_usbip_pad_iso", subtest_c4b_chain_netfront_to_11329c_usbip_pad_iso},
        {"C4B_07_chain_netfront_to_11329b_blkfront_slub", subtest_c4b_chain_netfront_to_11329b_blkfront_slub_dfree},
        {"C4B_08_full_2step_backend_to_appvm_chain", subtest_c4b_full_2step_backend_to_appvm_chain},
    };

    const size_t total = sizeof(cases) / sizeof(cases[0]);
    size_t observed_zero_cnt = 0U;
    size_t unknown_cnt = 0U;
    int failures = 0;

    for (size_t i = 0; i < total; i++) {
        pc_guard_report_t r;
        if (pc_guard_run_forked(cases[i].fn, NULL, &r) != 0) {
            fprintf(stderr, "ERROR: pc_guard_run_forked failed on %s\n", cases[i].label);
            return 2;
        }
        pc_guard_print_report(cases[i].label, &r);

        if (r.canary_hits != 0 || r.pc_controlled != 0 || r.indirect_branch_fault != 0 ||
            ((r.msg_valid || IS_FIX_APPLIED) && r.pc_in_rx_text != 1)) {
            fprintf(stderr, "FAIL [%s]: unexpected PC control or canary hit!\n",
                    cases[i].label);
            return 3;
        }
        if (r.pc_unknown) {
            unknown_cnt++;
        } else {
            observed_zero_cnt++;
        }

#ifdef FIX_APPLIED
        if (r.exit_status != 0 || r.caught_sig != 0 || r.term_sig != 0 ||
            r.msg_valid != 1 || r.pc_unknown != 0) {
            fprintf(stderr,
                    "FAIL [POST-FIX %s]: expected clean exit=0 with msg_valid=1, got exit=%d sig=%d msg_valid=%d pc_unknown=%d\n",
                    cases[i].label, r.exit_status,
                    r.caught_sig ? r.caught_sig : r.term_sig,
                    r.msg_valid, r.pc_unknown);
            failures++;
        }
#else
        if (r.exit_status == 0) {
            fprintf(stderr,
                    "FAIL [PRE-FIX %s]: expected pre-fix defect trap/abort, got exit=0!\n",
                    cases[i].label);
            failures++;
        }
#endif
    }

    if (failures != 0) {
        fprintf(stderr, "SUITE FAILED (%s): %d/%zu unexpected case outcomes\n",
                mode_str, failures, total);
        return 1;
    }

    printf("[CHAIN_METRICS] mode=%s dom0_dma_pc=0 dom0_ipc_pc=0 appvm_front_pc=0 "
           "cases=%zu observed_pc_zero=%zu pc_unknown=%zu pc_controlled_1=0\n",
           IS_FIX_APPLIED ? "POST_FIX" : "PRE_FIX",
           total, observed_zero_cnt, unknown_cnt);

    if (unknown_cnt > 0U) {
        printf("SUITE PASS (%s): %zu/%zu chain cases verified "
               "(canary_hits=0, pc_controlled_1=0, observed_PC_CONTROLLED_0=%zu, PC_CONTROLLED_UNKNOWN=%zu).\n",
               mode_str, total, total, observed_zero_cnt, unknown_cnt);
    } else {
        printf("SUITE PASS (%s): %zu/%zu chain cases verified "
               "(canary_hits=0, observed_PC_CONTROLLED_0=%zu, pc_unknown=0).\n",
               mode_str, total, total, observed_zero_cnt);
    }
    return 0;
}
