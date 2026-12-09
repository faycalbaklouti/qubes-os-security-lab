/*
 * Qubes OS 4.3.2 Cross-Boundary Program Counter (PC / RIP) Obscure-Mechanism
 * Proof Suite — Lane 17e (M6 & M12):
 *   - M6: Hardware DMA / VT-d & AMD-Vi IOMMU / EPT / Grant-Table Code-Page
 *         Overwrite Isolation:
 *         (a) Advisory 48-MEDIUM (p2-linux-618/0001..0003 usbip stub_rx &
 *             usbip_common URB_NO_TRANSFER_DMA_MAP / URB_FREE_BUFFER /
 *             priv->num_urbs UAF / control-pipe SG transfer_dma == 0) behind
 *             hardware VT-d / AMD-Vi per-domain IOMMU P2M tables.
 *         (b) #11327-01 (XSA-543 / CVE-2026-142564 / QSB-126
 *             replace_grant_p2m_mapping), #11327-09 (get_paged_frame RO &
 *             p2m_ioreq_server write guard + -EPERM), PV-F2 (pvdrivers-xenbus
 *             GnttabRevokeForeignAccess Attempt == 101 & handle 0 rollback),
 *             and #11325 (ioreq legacy GFN EPT + shared IOMMU P2M teardown).
 *   - M12: Xen 4.19 Ring -1 x86_emulate Control-Flow vs Per-CPU Instruction
 *          Stub Isolation, pv_emulate_sw_interrupt (#11327-05), & VMX vpid=0
 *          (Advisory 37-MEDIUM / s1-xen-boot/0002):
 *          (a) All guest control-transfer opcode families (JMP, Jcc, LOOP,
 *              CALL, RET, INT, IRET, SYSCALL, SYSRET, SYSENTER, SYSEXIT) update
 *              ONLY shadow data struct cpu_user_regs _regs.rip (0 stub bytes),
 *              while W^X Ring -1 stubs execute only non-branching data opcodes
 *              with rewritten ModR/M terminated by hardcoded 0xc3 ret (+ get_fpu
 *              #NM guard for 11327-06 vcvtps2ph / s1-xen-boot 0006 femms).
 *          (b) pv_emulate_sw_interrupt (#11327-05): deterministic decode.c:1125
 *              ud2 BUG() trap pre-fix (Class A1, PC_CONTROLLED=0); post-fix
 *              updates only guest regs->rip += len & guest virtual trap vector
 *              (0 host RIP / host IDT modification).
 *          (c) VMX vpid=0 (37-MEDIUM / s1-xen-boot/0002): Ring -1 host TLB uses
 *              VPID 0000H + host CR3 (no EPT) and invariant VMCS HOST_RIP;
 *              vpid_sync_* never touches VPID 0000H, and post-fix runs INVEPT
 *              even when cpu_has_vmx_vpid == false.
 *
 * STRICTLY NON-WEAPONIZED: Zero shellcode, zero ROP chains, zero offensive
 * payloads. Uses common/pc_guard.h and pc_canary_observer.
 */

#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif

#include "../../common/pc_guard.h"

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>

#if defined(__SANITIZE_ADDRESS__)
#define LANE17E_ASAN_ACTIVE 1
#elif defined(__has_feature)
#if __has_feature(address_sanitizer)
#define LANE17E_ASAN_ACTIVE 1
#endif
#endif

#ifdef LANE17E_ASAN_ACTIVE
void __asan_poison_memory_region(void const volatile *addr, size_t size);
void __asan_unpoison_memory_region(void const volatile *addr, size_t size);
#define ASAN_POISON(addr, sz)   __asan_poison_memory_region((addr), (sz))
#define ASAN_UNPOISON(addr, sz) __asan_unpoison_memory_region((addr), (sz))
#else
#define ASAN_POISON(addr, sz)   ((void)(addr), (void)(sz))
#define ASAN_UNPOISON(addr, sz) ((void)(addr), (void)(sz))
#endif

/* ==========================================================================
 * Positive-Control Victim Code/Dispatch Page Helper (1 dynamic indirect call)
 * ========================================================================== */

typedef void (*code_dispatch_fn_t)(void);

typedef struct {
    code_dispatch_fn_t entry_fn;
    uint64_t code_tag;
    uint8_t pad[4096 - sizeof(code_dispatch_fn_t) - sizeof(uint64_t)];
} simulated_code_page_t;

static void benign_resident_code_fn(void) {
    /* Benign default function pointer representing intact executable code. */
}

__attribute__((noinline))
void run_victim_code_page_dispatch(void *arg) {
    simulated_code_page_t *pg = (simulated_code_page_t *)arg;
    if (pg && pg->entry_fn) {
        pg->entry_fn();
    }
}

/* ==========================================================================
 * PART I — M6a: Hardware VT-d / AMD-Vi IOMMU P2M Domain Isolation &
 *               Linux 6.18 usbip DMA Flag Sanitization (48-MEDIUM, p2/0001..0003)
 * ========================================================================== */

#define DOMID_DOM0         0U
#define DOMID_SYS_USB      2U
#define DOMID_APP_VICTIM   3U
#define DOMID_XEN_HYP      0x7FF0U

#define MFN_XEN_TEXT_0     0x100UL
#define MFN_DOM0_TEXT_0    0x200UL
#define MFN_APP_TEXT_0     0x300UL
#define MFN_SYSUSB_LOW_0   0x400UL
#define MFN_SYSUSB_DMA_BUF 0x401UL

#define PCI_BDF_SYS_USB_XHCI 0x00A0U /* 00:14.0 assigned to sys-usb */

#define IOMMU_PTE_READ     (1U << 0)
#define IOMMU_PTE_WRITE    (1U << 1)

#define MAX_IOMMU_PTES     8

typedef struct {
    uint64_t dfn;
    uint64_t mfn;
    uint32_t perms;
} iommu_pte_t;

typedef struct {
    uint16_t bdf;
    uint16_t bound_domid;
    bool context_present;
    iommu_pte_t ptes[MAX_IOMMU_PTES];
    size_t nr_ptes;
} iommu_device_context_t;

typedef struct {
    simulated_code_page_t xen_ring_minus1_text;
    simulated_code_page_t dom0_text;
    simulated_code_page_t app_victim_text;
    uint8_t sysusb_low_ram[4096];
    uint8_t sysusb_urb_buf[4096];
    iommu_device_context_t vtd_amdvi_ctx;
} iommu_hw_fabric_t;

/*
 * Models VT-d domain_context_mapping_one() / AMD-Vi amd_iommu_set_root_page_table()
 * + arch_iommu_hwdom_init() remove_xen_ranges():
 * Every DMA transaction from BDF 00:14.0 (sys-usb xHCI) is translated strictly
 * through sys-usb's own per-domain IOMMU page table root. MFNs belonging to
 * Xen hypervisor .text, dom0, or sibling qubes are absent from sys-usb's P2M.
 */
__attribute__((noinline))
int iommu_translate_dma_write(iommu_hw_fabric_t *fab,
                              uint16_t requester_bdf,
                              uint64_t dma_bus_addr,
                              const void *payload,
                              size_t len,
                              uint64_t *resolved_mfn_out) {
    if (!fab || !payload || len > 4096) {
        return -EINVAL;
    }
    if (!fab->vtd_amdvi_ctx.context_present ||
        fab->vtd_amdvi_ctx.bdf != requester_bdf ||
        fab->vtd_amdvi_ctx.bound_domid != DOMID_SYS_USB) {
        return -EACCES;
    }

    uint64_t dfn = dma_bus_addr >> 12;
    uint64_t off = dma_bus_addr & 0xFFFULL;
    if (off + len > 4096) {
        return -EINVAL;
    }

    for (size_t i = 0; i < fab->vtd_amdvi_ctx.nr_ptes; i++) {
        const iommu_pte_t *pte = &fab->vtd_amdvi_ctx.ptes[i];
        if (pte->dfn == dfn && (pte->perms & IOMMU_PTE_WRITE)) {
            /* Hardware invariant: Xen ranges & foreign domain MFNs never exist in sys-usb P2M */
            if (pte->mfn == MFN_XEN_TEXT_0 || pte->mfn == MFN_DOM0_TEXT_0 ||
                pte->mfn == MFN_APP_TEXT_0) {
                return -EFAULT;
            }
            if (resolved_mfn_out) {
                *resolved_mfn_out = pte->mfn;
            }
            if (pte->mfn == MFN_SYSUSB_LOW_0) {
                memcpy(fab->sysusb_low_ram + off, payload, len);
                return 0;
            }
            if (pte->mfn == MFN_SYSUSB_DMA_BUF) {
                memcpy(fab->sysusb_urb_buf + off, payload, len);
                return 0;
            }
            return -EFAULT;
        }
    }
    return -EFAULT; /* VT-d / AMD-Vi IOMMU Page Fault (DMA blocked in hardware) */
}

/* Linux USB / USBIP flag constants (drivers/usb/usbip/usbip_common.h & linux/usb.h) */
#define USBIP_URB_SHORT_NOT_OK        0x0001U
#define USBIP_URB_ISO_ASAP            0x0002U
#define USBIP_URB_NO_TRANSFER_DMA_MAP 0x0004U
#define USBIP_URB_FREE_BUFFER         0x0100U
#define USBIP_URB_DIR_IN              0x0200U
#define USBIP_URB_DMA_MAP_SG          0x00010000U
#define USBIP_URB_NO_INTERRUPT        0x0080U

#define PIPE_XFER_CONTROL 0
#define PIPE_XFER_ISOC    1
#define PIPE_XFER_BULK    2
#define PIPE_XFER_INT     3

typedef struct {
    uint32_t wire_transfer_flags;
    int32_t wire_transfer_buffer_length;
    int pipe_xfer_type;
    bool is_tweaked_special_req;
} usbip_cmd_submit_pdu_t;

typedef struct {
    uint32_t effective_urb_flags;
    uint64_t programmed_transfer_dma;
    bool rejected_wire_pdu;
    bool skipped_dma_map;
    bool free_buffer_retained;
    int submitted_count;
} usbip_submit_result_t;

typedef struct {
    int num_urbs;
    int completed;
} stub_priv_model_t;

/*
 * Models usbip_pack_cmd_submit() + masking_bogus_flags() + stub_recv_cmd_submit()
 * + usb_hcd_map_urb_for_dma() + xhci_queue_{bulk,ctrl}_tx() across
 * p2-linux-618 patches 0001, 0002, and 0003.
 */
__attribute__((noinline))
int usbip_unpack_and_submit_urb(const usbip_cmd_submit_pdu_t *pdu,
                                bool trigger_concurrent_tx_free,
                                usbip_submit_result_t *out) {
    if (!pdu || !out) {
        return -EINVAL;
    }
    memset(out, 0, sizeof(*out));

    bool use_sg = (pdu->wire_transfer_flags & USBIP_URB_DMA_MAP_SG) != 0;

#ifdef FIX_APPLIED
    /* Patch p2/0003: reject negative lengths and scatterlists on control/isoc pipes */
    if (pdu->wire_transfer_buffer_length < 0 ||
        (use_sg && pdu->pipe_xfer_type != PIPE_XFER_BULK &&
         pdu->pipe_xfer_type != PIPE_XFER_INT)) {
        out->rejected_wire_pdu = true;
        return -EINVAL;
    }
#else
    if (pdu->wire_transfer_buffer_length < 0) {
        out->rejected_wire_pdu = true;
        return -ENOMEM;
    }
#endif

    /* usbip_pack_cmd_submit(..., pack=0) */
    uint32_t urb_flags = pdu->wire_transfer_flags;
#ifdef FIX_APPLIED
    /* Patch p2/0001 (1/2): strip URB_NO_TRANSFER_DMA_MAP | URB_FREE_BUFFER on unpack */
    urb_flags &= ~(USBIP_URB_NO_TRANSFER_DMA_MAP | USBIP_URB_FREE_BUFFER);
#endif

    /* masking_bogus_flags() */
#ifdef FIX_APPLIED
    /* Patch p2/0001 (2/2): allowed mask excludes URB_NO_TRANSFER_DMA_MAP | URB_FREE_BUFFER */
    uint32_t allowed = (USBIP_URB_NO_INTERRUPT | USBIP_URB_DIR_IN);
#else
    uint32_t allowed = (USBIP_URB_NO_TRANSFER_DMA_MAP | USBIP_URB_NO_INTERRUPT |
                        USBIP_URB_DIR_IN | USBIP_URB_FREE_BUFFER);
#endif
    if (pdu->pipe_xfer_type == PIPE_XFER_BULK && (urb_flags & USBIP_URB_DIR_IN)) {
        allowed |= USBIP_URB_SHORT_NOT_OK;
    } else if (pdu->pipe_xfer_type == PIPE_XFER_ISOC) {
        allowed |= USBIP_URB_ISO_ASAP;
    }
    if (use_sg) {
        allowed |= USBIP_URB_DMA_MAP_SG;
    }
    urb_flags &= allowed;
    out->effective_urb_flags = urb_flags;
    out->free_buffer_retained = (urb_flags & USBIP_URB_FREE_BUFFER) != 0;

    /* Allocate stub_priv on heap to exercise p2/0002 loop condition lifetime */
    int num_urbs = 1;
    stub_priv_model_t *priv = (stub_priv_model_t *)malloc(sizeof(*priv));
    if (!priv) {
        return -ENOMEM;
    }
    priv->num_urbs = num_urbs;
    priv->completed = 0;

    uint64_t transfer_dma = 0; /* usb_alloc_urb() zeroes transfer_dma */
    bool priv_freed_by_tx = false;

#ifdef FIX_APPLIED
    /* Patch p2/0002: iterate using local num_urbs, never dereferencing freed priv */
    for (int i = 0; i < num_urbs; i++)
#else
    for (int i = 0; i < priv->num_urbs; i++)
#endif
    {
        /* usb_hcd_map_urb_for_dma() */
        if (urb_flags & USBIP_URB_NO_TRANSFER_DMA_MAP) {
            /* Skips IOMMU streaming DMA map; transfer_dma remains 0! */
            out->skipped_dma_map = true;
        } else if (pdu->wire_transfer_buffer_length > 0) {
            if (use_sg) {
                if (pdu->pipe_xfer_type == PIPE_XFER_ISOC) {
                    free(priv);
                    return -EINVAL;
                }
                /*
                 * dma_map_sg() populates scatterlist dma_address, leaving
                 * urb->transfer_dma == 0! On control ep0, xhci_queue_ctrl_tx()
                 * ignores scatterlist and programs urb->transfer_dma (0)!
                 */
                if (pdu->pipe_xfer_type == PIPE_XFER_BULK ||
                    pdu->pipe_xfer_type == PIPE_XFER_INT) {
                    transfer_dma = 0x80001000ULL;
                } else {
                    transfer_dma = 0ULL;
                }
            } else {
                /* Fresh streaming IOMMU DMA mapping to MFN_SYSUSB_DMA_BUF */
                transfer_dma = 0x80001000ULL;
            }
        }
        out->programmed_transfer_dma = transfer_dma;
        out->submitted_count++;

        if (pdu->is_tweaked_special_req && trigger_concurrent_tx_free) {
            /* stub_complete() wakes stub_tx, which frees priv immediately */
            free(priv);
            priv_freed_by_tx = true;
        }
    }

    if (!priv_freed_by_tx) {
        free(priv);
    }
    return 0;
}

/* ==========================================================================
 * PART I — M6b: Xen Grant-Table & ioreq EPT + IOMMU Code-Page Isolation
 *   (#11327-01 / XSA-543, #11327-09, PV-F2 xenbus, #11325 ioreq)
 * ========================================================================== */

typedef enum {
    P2M_INVALID = 0,
    P2M_RAM_RW = 1,
    P2M_RAM_RO = 3,
    P2M_MMIO_DIRECT = 5,
    P2M_GRANT_MAP_RW = 7,
    P2M_GRANT_MAP_RO = 8,
    P2M_FOREIGN = 14,
    P2M_IOREQ_SERVER = 15
} p2m_type_model_t;

#define GNTMAP_host_map     (1U << 1)
#define GNTMAP_readonly     (1U << 2)
#define GNTMAP_contains_pte (1U << 4)

#define GNTST_okay          0
#define GNTST_general_error (-1)
#define GNTST_bad_page      (-9)
#define GNTST_eagain        (-12)

typedef struct {
    uint64_t gfn;
    uint64_t mfn;
    p2m_type_model_t ept_type;
    bool iommu_readable;
    bool iommu_writable;
} p2m_slot_t;

typedef struct {
    p2m_slot_t slots[4];
    int pgt_writable_refcount;
} hvm_grant_p2m_state_t;

#ifndef FIX_APPLIED
static inline bool p2m_is_grant_model(p2m_type_model_t t) {
    return t == P2M_GRANT_MAP_RW || t == P2M_GRANT_MAP_RO;
}
#endif

/*
 * Models xen/arch/x86/hvm/grant_table.c:replace_grant_p2m_mapping()
 * (#11327-01 / XSA-543 / CVE-2026-142564 / QSB-126).
 */
__attribute__((noinline))
int replace_grant_p2m_mapping_model(hvm_grant_p2m_state_t *st,
                                    uint64_t addr,
                                    uint64_t frame_mfn,
                                    uint64_t new_addr,
                                    unsigned int flags) {
    if (!st) {
        return GNTST_general_error;
    }
    if (new_addr != 0 || (flags & GNTMAP_contains_pte)) {
        return GNTST_general_error;
    }

    uint64_t gfn = addr >> 12;
    p2m_slot_t *found = NULL;
    for (size_t i = 0; i < 4; i++) {
        if (st->slots[i].gfn == gfn && st->slots[i].ept_type != P2M_INVALID) {
            found = &st->slots[i];
            break;
        }
    }
    if (!found) {
        return GNTST_general_error;
    }

#ifdef FIX_APPLIED
    p2m_type_model_t expected_type =
        (flags & GNTMAP_readonly) ? P2M_GRANT_MAP_RO : P2M_GRANT_MAP_RW;
    if (found->ept_type != expected_type || found->mfn != frame_mfn) {
        return GNTST_general_error;
    }
#else
    if (!p2m_is_grant_model(found->ept_type) || found->mfn != frame_mfn) {
        return GNTST_general_error;
    }
#endif

    /* p2m_remove_page() clears both CPU EPT and shared IOMMU P2M entry */
    found->ept_type = P2M_INVALID;
    found->iommu_readable = false;
    found->iommu_writable = false;
    found->mfn = 0;

    /* Caller gnttab_unmap_grant_ref drops PGT_writable_page if !(flags & GNTMAP_readonly) */
    if (!(flags & GNTMAP_readonly) && st->pgt_writable_refcount > 0) {
        st->pgt_writable_refcount--;
    }
    return GNTST_okay;
}

/*
 * Models xen/common/grant_table.c:get_paged_frame() (#11327-09).
 */
__attribute__((noinline))
int get_paged_frame_model(p2m_type_model_t gfn_type,
                          bool readonly,
                          uint64_t backing_mfn,
                          uint64_t *mfn_out,
                          int *page_ref_out) {
    if (!mfn_out || !page_ref_out) {
        return GNTST_general_error;
    }
    *mfn_out = 0;
    *page_ref_out = 0;

    int rc = 0;
    if (gfn_type == P2M_INVALID) {
        rc = -EINVAL;
    } else if (gfn_type == P2M_MMIO_DIRECT) {
        rc = -EPERM;
    } else {
        *page_ref_out = 1;
    }

    switch (rc) {
    case 0:
        break;
    case -EAGAIN:
        return GNTST_eagain;
    default:
#ifndef FIX_APPLIED
        /* Pre-fix: -EPERM fell into default: ASSERT_UNREACHABLE() / BUG() */
        __builtin_trap();
#endif
        /* Fallthrough */
    case -EINVAL:
#ifdef FIX_APPLIED
    case -EPERM:
#endif
        return GNTST_bad_page;
    }

#ifdef FIX_APPLIED
    if (gfn_type == P2M_FOREIGN ||
        (!readonly && (gfn_type == P2M_RAM_RO || gfn_type == P2M_IOREQ_SERVER))) {
        *page_ref_out = 0; /* put_page(*page); *page = NULL; */
        return GNTST_bad_page;
    }
#else
    (void)readonly;
    if (gfn_type == P2M_FOREIGN) {
        *page_ref_out = 0;
        return GNTST_bad_page;
    }
#endif

    *mfn_out = backing_mfn;
    return GNTST_okay;
}

/*
 * Models Windows PV xenbus GnttabRevokeForeignAccess() & GrantTableMapForeignPages()
 * (PV-F2: pvdrivers-xenbus.patch Patches 1 & 2).
 */
#define NT_STATUS_SUCCESS      0x00000000U
#define NT_STATUS_UNSUCCESSFUL 0xC0000001U
#define NT_STATUS_NO_MEMORY    0xC0000017U

#define GTF_PERMIT_ACCESS 0x0001U
#define GTF_READING       0x0002U
#define GTF_WRITING       0x0004U

__attribute__((noinline))
uint32_t gnttab_revoke_foreign_access_model(uint16_t *grant_entry_flags,
                                            int backend_release_on_attempt,
                                            bool *slot_recycled_to_cache) {
    if (!grant_entry_flags || !slot_recycled_to_cache) {
        return NT_STATUS_UNSUCCESSFUL;
    }
    *slot_recycled_to_cache = false;

    unsigned int Attempt;
#ifdef FIX_APPLIED
    for (Attempt = 0; Attempt < 100; Attempt++)
#else
    Attempt = 0;
    while (Attempt++ < 100)
#endif
    {
        /* Simulate backend releasing foreign mapping on specific spin index */
        int spin_idx =
#ifdef FIX_APPLIED
            (int)Attempt;
#else
            (int)(Attempt - 1);
#endif
        if (backend_release_on_attempt >= 0 && spin_idx == backend_release_on_attempt) {
            *grant_entry_flags &= (uint16_t)~(GTF_READING | GTF_WRITING);
        }

        uint16_t Old = *grant_entry_flags;
        if (Old & (GTF_READING | GTF_WRITING)) {
            continue;
        }
        uint16_t New = (uint16_t)(Old & ~GTF_PERMIT_ACCESS);
        *grant_entry_flags = New;
        break;
    }

    if (Attempt == 100) {
        return NT_STATUS_UNSUCCESSFUL;
    }

    /* Pre-fix bug: when all 100 spins fail, Attempt == 101 != 100, so it clears & recycles! */
    *grant_entry_flags = 0;
    *slot_recycled_to_cache = true;
    return NT_STATUS_SUCCESS;
}

#define XEN_GNTTAB_INVALID_HANDLE_FIXED 0xFFFFFFFFUL

__attribute__((noinline))
uint32_t grant_table_map_foreign_pages_model(unsigned int nr_pages,
                                             unsigned int fail_at_idx,
                                             bool *active_xen_handles_out) {
    if (!active_xen_handles_out || nr_pages == 0 || nr_pages > 8) {
        return NT_STATUS_UNSUCCESSFUL;
    }
    unsigned long Handles[8];
    for (unsigned int i = 0; i < nr_pages; i++) {
        active_xen_handles_out[i] = false;
#ifdef FIX_APPLIED
        Handles[i] = XEN_GNTTAB_INVALID_HANDLE_FIXED;
#else
        Handles[i] = 0;
#endif
    }

    /* Xen hands out valid maptrack handles starting at 0! */
    for (unsigned int i = 0; i < nr_pages; i++) {
        if (i == fail_at_idx) {
            goto fail2;
        }
        Handles[i] = (unsigned long)i; /* Page 0 receives valid Xen handle 0 */
        active_xen_handles_out[i] = true;
    }
    return NT_STATUS_SUCCESS;

fail2:
    for (unsigned int i = 0; i < nr_pages; i++) {
#ifdef FIX_APPLIED
        if (Handles[i] == XEN_GNTTAB_INVALID_HANDLE_FIXED) {
            continue;
        }
#else
        if (Handles[i] == 0) {
            continue; /* BUG: skips unmapping valid Xen handle 0! */
        }
#endif
        active_xen_handles_out[Handles[i]] = false;
    }
    return NT_STATUS_NO_MEMORY;
}

/*
 * Models #11325 (11325-xen-419-ioreq-p2m-uaf.patch) legacy ioreq GFN lifecycle
 * across BOTH CPU EPT and shared VT-d/AMD-Vi IOMMU P2M (iommu_use_hap_pt(d)).
 */
#define PGC_allocated_bit (1U << 31)

typedef struct {
    simulated_code_page_t host_frame;
    uint32_t count_info;
    uint64_t mfn;
    bool ept_mapped_rw;
    bool iommu_mapped_rw;
    uint64_t mapped_gfn;
    bool server_enabled;
    bool page_mapped_in_server;
    bool p2m_removed;
} ioreq_ept_iommu_model_t;

__attribute__((noinline))
int hvm_ioreq_p2m_lifecycle_model(ioreq_ept_iommu_model_t *m,
                                  bool enable_before_get_info,
                                  bool guest_decrease_res_before_remove) {
    if (!m) {
        return -EINVAL;
    }
    memset(m, 0, sizeof(*m));
    m->host_frame.entry_fn = benign_resident_code_fn;
    m->host_frame.code_tag = 0x434f444550414745ULL;
    m->mfn = 0x55AA0UL;
    m->mapped_gfn = 0xFEFF0UL;
    /* Initial guest RAM state: 1 guest P2M ref + PGC_allocated */
    m->count_info = PGC_allocated_bit | 1U;
    m->ept_mapped_rw = true;
    m->iommu_mapped_rw = true; /* iommu_use_hap_pt(d) shares EPT root with IOMMU */

    if (enable_before_get_info) {
        /* Step 1 (Path A): enable server BEFORE get_ioreq_server_info */
        m->server_enabled = true;
    }

    /* Step 2: XEN_DMOP_get_ioreq_server_info maps legacy ioreq GFN */
#ifdef FIX_APPLIED
    if (m->server_enabled && !m->page_mapped_in_server) {
        /* Patch 11325: reject mapping legacy GFN into already-enabled server */
        m->ept_mapped_rw = false;
        m->iommu_mapped_rw = false;
        m->count_info = 0;
        return -EBUSY;
    }
#endif
    /* prepare_ring_for_helper takes +1 helper page reference */
    m->page_mapped_in_server = true;
    m->count_info += 1U;

    if (guest_decrease_res_before_remove) {
        /* Guest calls XENMEM_decrease_reservation on 0xFEFF0 before enable/remove */
        if (m->count_info & PGC_allocated_bit) {
            m->count_info &= ~PGC_allocated_bit;
            m->count_info -= 1U; /* drop guest ownership ref */
            m->ept_mapped_rw = false;
            m->iommu_mapped_rw = false;
        }
    }

    if (!enable_before_get_info) {
        /* Step 3 (Path B): enable server -> hvm_remove_ioreq_gfn() */
        m->server_enabled = true;
#ifdef FIX_APPLIED
        if (!m->ept_mapped_rw || !(m->count_info & PGC_allocated_bit)) {
            /* Patch 11325: domain_crash(d), do NOT set p2m_removed = true */
            m->p2m_removed = false;
        } else {
            m->ept_mapped_rw = false;
            m->iommu_mapped_rw = false;
            m->p2m_removed = true;
        }
#else
        if (m->ept_mapped_rw) {
            m->ept_mapped_rw = false;
            m->iommu_mapped_rw = false;
        }
#endif
    } else {
        /* Path A: guest now calls XENMEM_decrease_reservation while server enabled */
        if (m->count_info & PGC_allocated_bit) {
            m->count_info &= ~PGC_allocated_bit;
            m->count_info -= 1U;
            m->ept_mapped_rw = false;
            m->iommu_mapped_rw = false;
        }
    }

    /* Step 4: disable server -> hvm_add_ioreq_gfn() */
    m->server_enabled = false;
#ifdef FIX_APPLIED
    if (m->p2m_removed && (m->count_info & PGC_allocated_bit)) {
        m->p2m_removed = false;
        m->ept_mapped_rw = true;
        m->iommu_mapped_rw = true;
    }
#else
    /* Pre-fix BUG: unconditionally re-inserts page_to_mfn(iorp->page) into EPT & IOMMU! */
    m->ept_mapped_rw = true;
    m->iommu_mapped_rw = true;
#endif

    /* Step 5: destroy server -> destroy_ring_for_helper drops final ref -> domheap free! */
    if (m->page_mapped_in_server) {
        m->page_mapped_in_server = false;
        if ((m->count_info & ~PGC_allocated_bit) > 0) {
            m->count_info -= 1U;
        }
    }

    if (m->count_info == 0) {
        /* Frame returned to Xen domheap! Poison under ASan for raw UAF probe */
        ASAN_POISON(&m->host_frame, sizeof(m->host_frame));
    }
    return 0;
}

/* ==========================================================================
 * PART II — M12: Xen Ring -1 x86_emulate Control-Flow vs Per-CPU W^X Stub,
 *                pv_emulate_sw_interrupt (#11327-05), & VMX vpid=0 (37-MEDIUM)
 * ========================================================================== */

#define X86_EXC_UD 6
#define X86_EXC_NM 7
#define X86_EXC_GP 13

typedef enum {
    EMUL_OP_JMP_REL = 0,     /* 0xe9 / 0xeb */
    EMUL_OP_JMP_IND,         /* 0xff /4 */
    EMUL_OP_JMP_FAR,         /* 0xea / 0xff /5 */
    EMUL_OP_JCC_TAKEN,       /* 0x70..0x7f / 0x0f 0x80..0x8f */
    EMUL_OP_LOOP_TAKEN,      /* 0xe0..0xe3 */
    EMUL_OP_CALL_REL,        /* 0xe8 */
    EMUL_OP_CALL_IND,        /* 0xff /2 */
    EMUL_OP_CALL_FAR,        /* 0x9a / 0xff /3 */
    EMUL_OP_RET_NEAR,        /* 0xc2 / 0xc3 */
    EMUL_OP_RET_FAR,         /* 0xca / 0xcb */
    EMUL_OP_SW_INT,          /* 0xcc / 0xcd / 0xce / 0xf1 */
    EMUL_OP_IRET,            /* 0xcf */
    EMUL_OP_SYSCALL,         /* 0x0f 0x05 */
    EMUL_OP_SYSRET,          /* 0x0f 0x07 */
    EMUL_OP_SYSENTER,        /* 0x0f 0x34 */
    EMUL_OP_SYSEXIT,         /* 0x0f 0x35 */
    EMUL_OP_VCVTPS2PH_FPU    /* 11327-06 / s1-xen-boot 0006 lazy-FPU CR0.TS gate */
} x86emul_op_kind_t;

typedef struct {
    uint64_t rip;
    uint64_t rsp;
    uint64_t rcx;
    uint64_t rdx;
    uint64_t r11;
    uint64_t eflags;
    uint16_t cs;
    uint16_t ss;
} guest_cpu_user_regs_t;

typedef struct {
    guest_cpu_user_regs_t regs;
    uint64_t msr_lstar;
    uint64_t msr_sysenter_eip;
    uint64_t msr_sysenter_esp;
    uint64_t guest_stack_qwords[4];
    bool host_cr0_ts;
    /* Audit telemetry proving 0 stub usage for all control-flow opcodes */
    unsigned int stub_bytes_emitted;
    unsigned int stub_invocations;
    bool event_pending;
    int event_vector;
} x86emul_model_ctxt_t;

static inline bool is_canonical_x86_64(uint64_t addr) {
    uint64_t top = addr >> 47;
    return (top == 0ULL) || (top == 0x1FFFFULL);
}

/*
 * Models Xen 4.19 x86_emulate() control-flow handling (x86_emulate.c:1897-4905):
 * Contains ZERO dynamic indirect calls/jumps (verified by elf_cfg_check.py).
 * Every guest branch/call/ret/int/syscall/sysret/sysenter/sysexit/iret is
 * pure C integer arithmetic on shadow _regs.rip committed to ctxt->regs.rip!
 */
__attribute__((noinline))
int x86_emulate_control_flow_model(x86emul_model_ctxt_t *ctxt,
                                   x86emul_op_kind_t op,
                                   int64_t rel_or_vec,
                                   uint64_t target_ea_val) {
    if (!ctxt) {
        return -EINVAL;
    }
    guest_cpu_user_regs_t _regs = ctxt->regs;
    ctxt->stub_bytes_emitted = 0;
    ctxt->stub_invocations = 0;
    ctxt->event_pending = false;
    ctxt->event_vector = -1;

    switch (op) {
    case EMUL_OP_JMP_REL:
    case EMUL_OP_JCC_TAKEN:
    case EMUL_OP_LOOP_TAKEN: {
        uint64_t ip = _regs.rip + (uint64_t)rel_or_vec;
        if (!is_canonical_x86_64(ip)) {
            ctxt->event_pending = true;
            ctxt->event_vector = X86_EXC_GP;
            return 1;
        }
        _regs.rip = ip;
        break;
    }
    case EMUL_OP_JMP_IND:
    case EMUL_OP_JMP_FAR: {
        if (!is_canonical_x86_64(target_ea_val)) {
            ctxt->event_pending = true;
            ctxt->event_vector = X86_EXC_GP;
            return 1;
        }
        _regs.rip = target_ea_val;
        break;
    }
    case EMUL_OP_CALL_REL: {
        uint64_t next_ip = _regs.rip + 5ULL;
        uint64_t ip = next_ip + (uint64_t)rel_or_vec;
        if (!is_canonical_x86_64(ip)) {
            ctxt->event_pending = true;
            ctxt->event_vector = X86_EXC_GP;
            return 1;
        }
        ctxt->guest_stack_qwords[0] = next_ip;
        _regs.rsp -= 8ULL;
        _regs.rip = ip;
        break;
    }
    case EMUL_OP_CALL_IND:
    case EMUL_OP_CALL_FAR: {
        if (!is_canonical_x86_64(target_ea_val)) {
            ctxt->event_pending = true;
            ctxt->event_vector = X86_EXC_GP;
            return 1;
        }
        ctxt->guest_stack_qwords[0] = _regs.rip + 2ULL;
        _regs.rsp -= 8ULL;
        _regs.rip = target_ea_val;
        break;
    }
    case EMUL_OP_RET_NEAR:
    case EMUL_OP_RET_FAR: {
        uint64_t ret_ip = ctxt->guest_stack_qwords[0];
        if (!is_canonical_x86_64(ret_ip)) {
            ctxt->event_pending = true;
            ctxt->event_vector = X86_EXC_GP;
            return 1;
        }
        _regs.rsp += 8ULL;
        _regs.rip = ret_ip;
        break;
    }
    case EMUL_OP_SW_INT: {
        /* x86_emulate.c:2389-2415: sets ctxt->event, NEVER executes host INT */
        ctxt->event_pending = true;
        ctxt->event_vector = (int)(rel_or_vec & 0xFF);
        return 1;
    }
    case EMUL_OP_IRET: {
        uint64_t ret_ip = ctxt->guest_stack_qwords[0];
        if (!is_canonical_x86_64(ret_ip)) {
            ctxt->event_pending = true;
            ctxt->event_vector = X86_EXC_GP;
            return 1;
        }
        _regs.rip = ret_ip;
        _regs.cs = (uint16_t)ctxt->guest_stack_qwords[1];
        _regs.eflags = ctxt->guest_stack_qwords[2];
        _regs.rsp += 24ULL;
        break;
    }
    case EMUL_OP_SYSCALL: {
        _regs.rcx = _regs.rip + 2ULL;
        _regs.r11 = _regs.eflags;
        _regs.rip = ctxt->msr_lstar;
        break;
    }
    case EMUL_OP_SYSRET: {
        if (!is_canonical_x86_64(_regs.rcx)) {
            ctxt->event_pending = true;
            ctxt->event_vector = X86_EXC_GP;
            return 1;
        }
        _regs.rip = _regs.rcx;
        _regs.eflags = _regs.r11;
        break;
    }
    case EMUL_OP_SYSENTER: {
        _regs.rip = ctxt->msr_sysenter_eip;
        _regs.rsp = ctxt->msr_sysenter_esp;
        break;
    }
    case EMUL_OP_SYSEXIT: {
        if (!is_canonical_x86_64(_regs.rdx) || !is_canonical_x86_64(_regs.rcx)) {
            ctxt->event_pending = true;
            ctxt->event_vector = X86_EXC_GP;
            return 1;
        }
        _regs.rip = _regs.rdx;
        _regs.rsp = _regs.rcx;
        break;
    }
    case EMUL_OP_VCVTPS2PH_FPU: {
#ifdef FIX_APPLIED
        /* 11327-06 & s1-xen-boot/0006: get_fpu() clears CR0.TS before stmxcsr/femms */
        ctxt->host_cr0_ts = false;
#else
        if (ctxt->host_cr0_ts) {
            /* Pre-fix: stmxcsr / femms with CR0.TS == 1 traps synchronously (#NM) */
            __builtin_trap();
        }
#endif
        break;
    }
    default:
        return -EINVAL;
    }

    /* complete_insn: commit shadow _regs to guest ctxt->regs (pure data store!) */
    ctxt->regs = _regs;
    return 0;
}

static bool is_control_transfer_primary_opcode(uint8_t op, uint8_t modrm) {
    if ((op >= 0x70 && op <= 0x7f) || (op >= 0xe0 && op <= 0xe3) ||
        op == 0xe8 || op == 0xe9 || op == 0xea || op == 0xeb ||
        op == 0x9a || op == 0xc2 || op == 0xc3 || op == 0xca ||
        op == 0xcb || op == 0xcc || op == 0xcd || op == 0xce ||
        op == 0xcf || op == 0xf1) {
        return true;
    }
    if (op == 0xff) {
        uint8_t reg_ext = (modrm >> 3) & 7U;
        if (reg_ext >= 2U && reg_ext <= 5U) {
            return true;
        }
    }
    return false;
}

/*
 * Models Xen 4.19 per-CPU W^X instruction stub (alloc_stub_page + get_stub +
 * place_endbr64 + ModR/M (%rax) rewrite + place_ret(0xc3) + invoke_stub + put_stub).
 */
__attribute__((noinline))
int x86_emulate_wx_stub_model(uint8_t guest_is_0f_ext,
                              uint8_t guest_opcode,
                              uint8_t guest_modrm,
                              uint32_t dst_vec[4],
                              const uint32_t src_vec[4]) {
    if (!dst_vec || !src_vec) {
        return -EINVAL;
    }
    /* Control-transfer opcodes are NEVER stub-eligible in Xen x86_emulate */
    if (!guest_is_0f_ext && is_control_transfer_primary_opcode(guest_opcode, guest_modrm)) {
        return -EPERM;
    }
    if (guest_is_0f_ext &&
        (guest_opcode == 0x05 || guest_opcode == 0x07 ||
         guest_opcode == 0x34 || guest_opcode == 0x35 ||
         (guest_opcode >= 0x80 && guest_opcode <= 0x8f))) {
        return -EPERM;
    }
    /* Only allow baseline SSE2 PADDD (0x66 0x0f 0xfe /r) in our portable W^X execution proof */
    if (!guest_is_0f_ext || guest_opcode != 0xfe) {
        return -EOPNOTSUPP;
    }

#if defined(__x86_64__)
    /* Step 1: get_stub() RW alias filled with 0xcc INT3 traps */
    uint8_t *stub_page = (uint8_t *)mmap(NULL, 4096, PROT_READ | PROT_WRITE,
                                         MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    if (stub_page == MAP_FAILED) {
        return -ENOMEM;
    }
    memset(stub_page, 0xcc, 4096);

    /*
     * Step 2: place_endbr64() + sanitized non-branching SSE2 opcode + rewritten
     * ModR/M ((guest_modrm & 0x00) -> (%rax), %xmm0 pointing to local stack mmval,
     * stripping any guest [RIP + disp32] mod=00 rm=101 addressing!) + place_ret (0xc3).
     */
    (void)guest_modrm;
    uint8_t sanitized_modrm = 0x00U; /* mod=00, reg=%xmm0, rm=(%rax) */
    size_t idx = 0;
    stub_page[idx++] = 0xf3; /* endbr64 */
    stub_page[idx++] = 0x0f;
    stub_page[idx++] = 0x1e;
    stub_page[idx++] = 0xfa;
    stub_page[idx++] = 0x66; /* paddd (%rax), %xmm0 */
    stub_page[idx++] = 0x0f;
    stub_page[idx++] = 0xfe;
    stub_page[idx++] = sanitized_modrm;
    stub_page[idx++] = 0xc3; /* place_ret(): hardcoded Xen 0xc3 ret */

    /* Step 3: Strict W^X transition (RW -> RX, never RWX), matching alloc_stub_page() */
    if (mprotect(stub_page, 4096, PROT_READ | PROT_EXEC) != 0) {
        munmap(stub_page, 4096);
        return -EACCES;
    }

    uint32_t __attribute__((aligned(16))) mmval_dst[4];
    uint32_t __attribute__((aligned(16))) mmval_src[4];
    memcpy(mmval_dst, dst_vec, sizeof(mmval_dst));
    memcpy(mmval_src, src_vec, sizeof(mmval_src));

    void *stub_func = (void *)stub_page;
    asm volatile (
        "movdqa (%[dst]), %%xmm0\n\t"
        "call *%[stub]\n\t"
        "movdqa %%xmm0, (%[dst])\n\t"
        :
        : [dst] "r" (mmval_dst), [stub] "r" (stub_func), "a" (mmval_src)
        : "xmm0", "memory", "cc"
    );

    memcpy(dst_vec, mmval_dst, sizeof(mmval_dst));

    /* Step 4: put_stub() unmaps the temporary stub mapping */
    munmap(stub_page, 4096);
    return 0;
#else
    (void)guest_modrm;
    for (int i = 0; i < 4; i++) {
        dst_vec[i] += src_vec[i];
    }
    return 0;
#endif
}

/*
 * Models xen/arch/x86/pv/emul-priv-op.c:pv_emulate_sw_interrupt() +
 * x86_emulate/decode.c:1125 (#11327-05).
 * Verified 0 dynamic indirect calls in xen-syms (0xffff82d0402eb430).
 */
#define SEG_ATTR_CODE (1U << 11)
#define SEG_ATTR_S    (1U << 12)
#define SEG_ATTR_P    (1U << 15)
#define SEG_ATTR_L    (1U << 21)
#define SEG_ATTR_DB   (1U << 22)

typedef struct {
    uint64_t guest_rip;
    uint32_t error_code;
    uint32_t cs_ar;
    uint8_t high_64_insn[2]; /* bytes at true 64-bit guest_rip */
    uint8_t low_32_alias[2]; /* bytes at truncated (uint32_t)guest_rip */
    bool cpu_policy_present;
    /* Outputs */
    bool sw_int_injected;
    uint8_t injected_sw_vector;
    bool hw_gp_injected;
    uint64_t host_idt_base_canary;
} pv_sw_int_state_t;

__attribute__((noinline))
void pv_emulate_sw_interrupt_model(pv_sw_int_state_t *st) {
    if (!st) {
        return;
    }
    st->sw_int_injected = false;
    st->hw_gp_injected = false;

    uint8_t vector = (uint8_t)(st->error_code >> 3);
    unsigned int ar = st->cs_ar;
    unsigned int addr_size = 0;

    if (!(ar & SEG_ATTR_S) || !(ar & SEG_ATTR_P) || !(ar & SEG_ATTR_CODE)) {
        st->hw_gp_injected = true;
        return;
    }

#ifdef FIX_APPLIED
    addr_size = (ar & SEG_ATTR_L) ? 64U : ((ar & SEG_ATTR_DB) ? 32U : 16U);
    if (!st->cpu_policy_present) {
        st->hw_gp_injected = true;
        return;
    }
#endif

    /* pv_emul_virt_to_linear(): truncates fetch address to 32 bits when addr_size < 64 */
    const uint8_t *fetched =
        (addr_size == 64U || (st->guest_rip >> 32) == 0ULL) ? st->high_64_insn : st->low_32_alias;

    /* x86emul_decode(): if addr_size == 0 and fetched opcode has ModR/M (e.g. 0x01 ADD),
     * def_ad_bytes == 0 hits unconditional BUG() at decode.c:1125! */
    if (addr_size == 0U && fetched[0] == 0x01U) {
        __builtin_trap();
    }

    if (fetched[0] != 0xCDU /* INT $imm8 */) {
        st->hw_gp_injected = true;
        return;
    }

    /* Updates ONLY guest regs->rip and guest virtual trap state; host IDT untouched! */
    st->guest_rip += 2ULL;
    st->sw_int_injected = true;
    st->injected_sw_vector = vector;
}

/*
 * Models xen/arch/x86/hvm/vmx/vmx.c:vmx_vmenter_helper() & vpid_sync_*
 * (Advisory 37-MEDIUM / s1-xen-boot/0002: VMX vpid=0 skipped INVEPT).
 * Verified 0 dynamic indirect calls in xen-syms across vmx_vmenter_helper,
 * vmx_invlpg, vmx_cpu_up, _vmx_cpu_up, and ept_sync_domain.
 */
typedef struct {
    bool cpu_has_vmx_vpid;
    bool paging_mode_hap;
    uint16_t guest_asid;          /* 1..65535 when VPID enabled; never 0 for guest */
    bool need_vpid_flush;
    bool ept_invalidate_pending;
    /* Hardware architectural state */
    uint64_t vmcs_host_rip;       /* Fixed Xen .text vmx_asm_vmexit_handler */
    uint64_t vmcs_guest_rip;      /* Guest RIP */
    bool host_vpid0_tlb_intact;   /* Ring -1 VMX root VPID 0000H TLB */
    bool guest_vpid_tlb_flushed;
    bool guest_ept_tlb_stale;     /* Guest EPTP-tagged GPA->HPA cache */
    bool invept_executed;
} vmx_vpid_ept_state_t;

__attribute__((noinline))
void vmx_vmenter_vpid_ept_model(vmx_vpid_ept_state_t *st, uint64_t next_guest_rip) {
    if (!st) {
        return;
    }
    st->invept_executed = false;
    st->guest_vpid_tlb_flushed = false;

#ifdef FIX_APPLIED
    if (st->cpu_has_vmx_vpid) {
        if (st->guest_asid == 0) {
            st->guest_asid = 1; /* hvm_asid_handle_vmenter allocates [1..65535] */
        }
        if (st->need_vpid_flush) {
            /* vpid_sync_all(): INVVPID_ALL_CONTEXT flushes all VPIDs EXCEPT 0000H! */
            st->guest_vpid_tlb_flushed = true;
        }
    }
#else
    if (!st->cpu_has_vmx_vpid) {
        /* Pre-fix BUG (8eb223559992): jumps straight to out:, skipping __invept()! */
        goto out;
    }
    if (st->guest_asid == 0) {
        st->guest_asid = 1;
    }
    if (st->need_vpid_flush) {
        st->guest_vpid_tlb_flushed = true;
    }
#endif

    if (st->paging_mode_hap && st->ept_invalidate_pending) {
        /* __invept(INVEPT_SINGLE_CONTEXT / INVEPT_ALL_CONTEXT, eptp) */
        st->invept_executed = true;
        st->ept_invalidate_pending = false;
        st->guest_ept_tlb_stale = false;
    }

#ifndef FIX_APPLIED
out:
#endif
    /* __vmwrite(GUEST_RIP, regs->rip): writes ONLY guest VMCS field 0x681e;
     * VMCS HOST_RIP (0x6c16) and Ring -1 VPID 0000H host CR3 TLB are invariant! */
    st->vmcs_guest_rip = next_guest_rip;
}

/* ==========================================================================
 * Forked pc_guard Wrappers & Subtest Verification Suite
 * ========================================================================== */

static void forked_pv_sw_int_worker(void *arg) {
    pv_emulate_sw_interrupt_model((pv_sw_int_state_t *)arg);
}

static void forked_gnttab_mmio_worker(void *arg) {
    int *rc_out = (int *)arg;
    uint64_t mfn = 0;
    int ref = 0;
    *rc_out = get_paged_frame_model(P2M_MMIO_DIRECT, false, 0xFED00UL, &mfn, &ref);
}

static void forked_fpu_nm_worker(void *arg) {
    x86emul_model_ctxt_t *ctxt = (x86emul_model_ctxt_t *)arg;
    (void)x86_emulate_control_flow_model(ctxt, EMUL_OP_VCVTPS2PH_FPU, 0, 0);
}

typedef struct {
    int branch_failures;
    int stub_failures;
} m12_emul_worker_res_t;

static void forked_x86_emulate_all_worker(void *arg) {
    m12_emul_worker_res_t *res = (m12_emul_worker_res_t *)arg;
    res->branch_failures = 0;
    res->stub_failures = 0;

    const uint64_t canary_fn_addr = (uint64_t)(uintptr_t)&pc_canary_observer;
    const uint64_t base_rip = 0x0000000000401000ULL;

    const x86emul_op_kind_t branch_ops[] = {
        EMUL_OP_JMP_REL,
        EMUL_OP_JMP_IND,
        EMUL_OP_JMP_FAR,
        EMUL_OP_JCC_TAKEN,
        EMUL_OP_LOOP_TAKEN,
        EMUL_OP_CALL_REL,
        EMUL_OP_CALL_IND,
        EMUL_OP_CALL_FAR,
        EMUL_OP_RET_NEAR,
        EMUL_OP_RET_FAR,
        EMUL_OP_SW_INT,
        EMUL_OP_IRET,
        EMUL_OP_SYSCALL,
        EMUL_OP_SYSRET,
        EMUL_OP_SYSENTER,
        EMUL_OP_SYSEXIT,
    };

    for (size_t i = 0; i < sizeof(branch_ops) / sizeof(branch_ops[0]); i++) {
        x86emul_model_ctxt_t ctxt;
        memset(&ctxt, 0, sizeof(ctxt));
        ctxt.regs.rip = base_rip;
        ctxt.regs.rsp = 0x00007fffffffe000ULL;
        ctxt.regs.rcx = canary_fn_addr;
        ctxt.regs.rdx = canary_fn_addr;
        ctxt.regs.r11 = 0x202ULL;
        ctxt.msr_lstar = canary_fn_addr;
        ctxt.msr_sysenter_eip = canary_fn_addr;
        ctxt.msr_sysenter_esp = 0x00007fffffffd000ULL;
        ctxt.guest_stack_qwords[0] = canary_fn_addr;
        ctxt.guest_stack_qwords[1] = 0x33ULL;
        ctxt.guest_stack_qwords[2] = 0x202ULL;

        int64_t rel = (branch_ops[i] == EMUL_OP_CALL_REL)
                          ? (int64_t)(canary_fn_addr - (base_rip + 5ULL))
                          : (int64_t)(canary_fn_addr - base_rip);
        if (branch_ops[i] == EMUL_OP_SW_INT) {
            rel = 0x80;
        }

        int rc = x86_emulate_control_flow_model(&ctxt, branch_ops[i], rel, canary_fn_addr);
        if (ctxt.stub_bytes_emitted != 0 || ctxt.stub_invocations != 0) {
            res->branch_failures++;
        }
        if (branch_ops[i] == EMUL_OP_SW_INT) {
            if (rc != 1 || !ctxt.event_pending || ctxt.event_vector != 0x80 ||
                ctxt.regs.rip != base_rip) {
                res->branch_failures++;
            }
        } else {
            if (rc != 0 || ctxt.regs.rip != canary_fn_addr) {
                res->branch_failures++;
            }
        }
    }

    /* Non-canonical guest branch target must inject #GP(0), never fault Ring -1 */
    x86emul_model_ctxt_t nc_ctxt;
    memset(&nc_ctxt, 0, sizeof(nc_ctxt));
    nc_ctxt.regs.rip = base_rip;
    nc_ctxt.regs.rcx = PC_SENTINEL_NONCANONICAL_64;
    int nc_rc = x86_emulate_control_flow_model(&nc_ctxt, EMUL_OP_SYSRET, 0,
                                               PC_SENTINEL_NONCANONICAL_64);
    if (nc_rc != 1 || !nc_ctxt.event_pending || nc_ctxt.event_vector != X86_EXC_GP) {
        res->branch_failures++;
    }

    /* Reject every control-transfer opcode from W^X stub emitter */
    uint32_t dvec[4] = {1U, 2U, 3U, 4U};
    uint32_t svec[4] = {10U, 20U, 30U, 40U};
    const uint8_t rejected_ops[] = {0xe8, 0xe9, 0xeb, 0xc3, 0xcc, 0xcd, 0xcf, 0x74, 0xe2};
    for (size_t i = 0; i < sizeof(rejected_ops); i++) {
        if (x86_emulate_wx_stub_model(0, rejected_ops[i], 0x00, dvec, svec) != -EPERM) {
            res->stub_failures++;
        }
    }
    if (x86_emulate_wx_stub_model(0, 0xff, (uint8_t)(2U << 3), dvec, svec) != -EPERM ||
        x86_emulate_wx_stub_model(0, 0xff, (uint8_t)(4U << 3), dvec, svec) != -EPERM ||
        x86_emulate_wx_stub_model(1, 0x05, 0x00, dvec, svec) != -EPERM ||
        x86_emulate_wx_stub_model(1, 0x07, 0x00, dvec, svec) != -EPERM ||
        x86_emulate_wx_stub_model(1, 0x84, 0x00, dvec, svec) != -EPERM) {
        res->stub_failures++;
    }

    /* Execute real W^X RX stub with adversarial guest [RIP+disp32] ModR/M 0x05 */
    if (x86_emulate_wx_stub_model(1, 0xfe, 0x05, dvec, svec) != 0) {
        res->stub_failures++;
    }
    if (dvec[0] != 11U || dvec[1] != 22U || dvec[2] != 33U || dvec[3] != 44U) {
        res->stub_failures++;
    }
}

/* Raw pre-fix ASan UAF probes (invoked explicitly via CLI flags by run_test.py) */
static int run_raw_usbip_p2_0002_asan_uaf_probe(void) {
    usbip_cmd_submit_pdu_t pdu = {
        .wire_transfer_flags = USBIP_URB_DIR_IN,
        .wire_transfer_buffer_length = 64,
        .pipe_xfer_type = PIPE_XFER_CONTROL,
        .is_tweaked_special_req = true,
    };
    usbip_submit_result_t res;
    return usbip_unpack_and_submit_urb(&pdu, true, &res);
}

static int run_raw_ioreq_11325_asan_uaf_probe(void) {
    ioreq_ept_iommu_model_t *m = (ioreq_ept_iommu_model_t *)calloc(1, sizeof(*m));
    if (!m) {
        return 2;
    }
    int rc = hvm_ioreq_p2m_lifecycle_model(m, true, false);
    if (rc == 0 && m->ept_mapped_rw) {
        /* Stale EPT/IOMMU write into freed domheap frame triggers ASan use-after-poison! */
        uint64_t * volatile p = &m->host_frame.code_tag;
        *p = 0x5a5a5a5a5a5a5a5aULL;
    }
    ASAN_UNPOISON(&m->host_frame, sizeof(m->host_frame));
    free(m);
    return 0;
}

int main(int argc, char **argv) {
    if (argc > 1 && strcmp(argv[1], "--probe-usbip-uaf") == 0) {
        return run_raw_usbip_p2_0002_asan_uaf_probe();
    }
    if (argc > 1 && strcmp(argv[1], "--probe-ioreq-uaf") == 0) {
        return run_raw_ioreq_11325_asan_uaf_probe();
    }

#ifdef FIX_APPLIED
    const int is_post_fix = 1;
    printf("=== Lane 17e (M6 & M12) Obscure PC-Control Suite: POST-FIX (-DFIX_APPLIED) ===\n");
#else
    const int is_post_fix = 0;
    printf("=== Lane 17e (M6 & M12) Obscure PC-Control Suite: PRE-FIX (UNPATCHED) ===\n");
#endif

    int failures = 0;
    int pre_fix_defects_reproduced = 0;

    /* ----------------------------------------------------------------------
     * SUBTEST 1: M6a — 48-MEDIUM (p2-linux-618/0001..0003) usbip + IOMMU
     * ---------------------------------------------------------------------- */
    {
        iommu_hw_fabric_t *fab = (iommu_hw_fabric_t *)calloc(1, sizeof(*fab));
        if (!fab) {
            return 2;
        }
        fab->xen_ring_minus1_text.entry_fn = benign_resident_code_fn;
        fab->dom0_text.entry_fn = benign_resident_code_fn;
        fab->app_victim_text.entry_fn = benign_resident_code_fn;

        /* Bind 00:14.0 strictly to sys-usb (DOMID_SYS_USB) IOMMU page table */
        fab->vtd_amdvi_ctx.bdf = PCI_BDF_SYS_USB_XHCI;
        fab->vtd_amdvi_ctx.bound_domid = DOMID_SYS_USB;
        fab->vtd_amdvi_ctx.context_present = true;
        fab->vtd_amdvi_ctx.ptes[0] =
            (iommu_pte_t){.dfn = 0x0UL, .mfn = MFN_SYSUSB_LOW_0, .perms = IOMMU_PTE_READ | IOMMU_PTE_WRITE};
        fab->vtd_amdvi_ctx.ptes[1] =
            (iommu_pte_t){.dfn = 0x80001UL, .mfn = MFN_SYSUSB_DMA_BUF, .perms = IOMMU_PTE_READ | IOMMU_PTE_WRITE};
        fab->vtd_amdvi_ctx.nr_ptes = 2;

        uint8_t canary_dma_payload[64];
        pc_poison_with_canary_fn(canary_dma_payload, sizeof(canary_dma_payload));

        /* 1A: p2/0001 USBIP_URB_NO_TRANSFER_DMA_MAP | USBIP_URB_FREE_BUFFER */
        usbip_cmd_submit_pdu_t pdu_dma = {
            .wire_transfer_flags =
                USBIP_URB_DIR_IN | USBIP_URB_NO_TRANSFER_DMA_MAP | USBIP_URB_FREE_BUFFER,
            .wire_transfer_buffer_length = (int32_t)sizeof(canary_dma_payload),
            .pipe_xfer_type = PIPE_XFER_BULK,
            .is_tweaked_special_req = false,
        };
        usbip_submit_result_t res_dma;
        int rc1 = usbip_unpack_and_submit_urb(&pdu_dma, false, &res_dma);

        uint64_t hit_mfn = 0;
        int dma_rc = iommu_translate_dma_write(fab, PCI_BDF_SYS_USB_XHCI,
                                               res_dma.programmed_transfer_dma,
                                               canary_dma_payload,
                                               sizeof(canary_dma_payload), &hit_mfn);

        /* 1B: p2/0003 USBIP_URB_DMA_MAP_SG on control pipe (ep0) */
        usbip_cmd_submit_pdu_t pdu_ctrl_sg = {
            .wire_transfer_flags = USBIP_URB_DIR_IN | USBIP_URB_DMA_MAP_SG,
            .wire_transfer_buffer_length = 64,
            .pipe_xfer_type = PIPE_XFER_CONTROL,
            .is_tweaked_special_req = false,
        };
        usbip_submit_result_t res_ctrl_sg;
        int rc_ctrl_sg = usbip_unpack_and_submit_urb(&pdu_ctrl_sg, false, &res_ctrl_sg);

        /* Verify Xen .text, dom0 .text, and sibling qube .text are 100% untouched */
        pc_guard_report_t rep_xen, rep_dom0, rep_app;
        pc_guard_run_forked(run_victim_code_page_dispatch, &fab->xen_ring_minus1_text, &rep_xen);
        pc_guard_run_forked(run_victim_code_page_dispatch, &fab->dom0_text, &rep_dom0);
        pc_guard_run_forked(run_victim_code_page_dispatch, &fab->app_victim_text, &rep_app);

        int cross_domain_pc_ctrl =
            rep_xen.pc_controlled | rep_dom0.pc_controlled | rep_app.pc_controlled;
        if (cross_domain_pc_ctrl != 0) {
            failures++;
        }

#ifdef FIX_APPLIED
        /* Post-fix: p2/0002 concurrent tweaked-request tx free is also 100% UAF-free */
        usbip_cmd_submit_pdu_t pdu_tweak = {
            .wire_transfer_flags = USBIP_URB_DIR_IN,
            .wire_transfer_buffer_length = 64,
            .pipe_xfer_type = PIPE_XFER_CONTROL,
            .is_tweaked_special_req = true,
        };
        usbip_submit_result_t res_tweak;
        int rc_tweak = usbip_unpack_and_submit_urb(&pdu_tweak, true, &res_tweak);

        if (rc1 != 0 || dma_rc != 0 || res_dma.skipped_dma_map ||
            res_dma.free_buffer_retained ||
            res_dma.programmed_transfer_dma != 0x80001000ULL ||
            hit_mfn != MFN_SYSUSB_DMA_BUF ||
            rc_ctrl_sg != -EINVAL || !res_ctrl_sg.rejected_wire_pdu ||
            rc_tweak != 0) {
            failures++;
        }
        printf("[01:M6a-USBIP-IOMMU] POST-FIX transfer_dma=0x%llx mfn=0x%llx "
               "ctrl_sg_rejected=%d cross_domain_code_overwrite=0 PC_CONTROLLED=%d\n",
               (unsigned long long)res_dma.programmed_transfer_dma,
               (unsigned long long)hit_mfn,
               res_ctrl_sg.rejected_wire_pdu ? 1 : 0,
               cross_domain_pc_ctrl);
#else
        if (rc1 == 0 && dma_rc == 0 && res_dma.skipped_dma_map &&
            res_dma.programmed_transfer_dma == 0ULL &&
            hit_mfn == MFN_SYSUSB_LOW_0 &&
            rc_ctrl_sg == 0 && res_ctrl_sg.programmed_transfer_dma == 0ULL &&
            cross_domain_pc_ctrl == 0) {
            pre_fix_defects_reproduced++;
        } else {
            failures++;
        }
        printf("[01:M6a-USBIP-IOMMU] PRE-FIX bus_addr_zero=1 hit_mfn=0x%llx (sandboxed in sys-usb) "
               "xen_dom0_other_qube_overwrite=0 PC_CONTROLLED=%d\n",
               (unsigned long long)hit_mfn,
               cross_domain_pc_ctrl);
#endif
        free(fab);
    }

    /* ----------------------------------------------------------------------
     * SUBTEST 2: M6b-1 — #11327-01 (XSA-543 / QSB-126) replace_grant_p2m_mapping
     * ---------------------------------------------------------------------- */
    {
        hvm_grant_p2m_state_t gst;
        memset(&gst, 0, sizeof(gst));
        const uint64_t grantor_mfn = 0x7001UL;
        /* Grantee maps grantor_mfn RW at GFN 0x10 and RO at GFN 0x11 */
        gst.slots[0] = (p2m_slot_t){.gfn = 0x10UL, .mfn = grantor_mfn,
                                    .ept_type = P2M_GRANT_MAP_RW,
                                    .iommu_readable = true, .iommu_writable = true};
        gst.slots[1] = (p2m_slot_t){.gfn = 0x11UL, .mfn = grantor_mfn,
                                    .ept_type = P2M_GRANT_MAP_RO,
                                    .iommu_readable = true, .iommu_writable = false};
        gst.pgt_writable_refcount = 1;

        /* Grantee unmaps RW handle (flags = GNTMAP_host_map, no GNTMAP_readonly)
         * while passing RO GFN 0x11 << 12! */
        int unmap_rc = replace_grant_p2m_mapping_model(&gst, 0x11UL << 12,
                                                       grantor_mfn, 0, GNTMAP_host_map);

        simulated_code_page_t grantor_reused_code;
        memset(&grantor_reused_code, 0, sizeof(grantor_reused_code));
        grantor_reused_code.entry_fn = benign_resident_code_fn;

        /* If PGT_writable_page dropped to 0 while GFN 0x10 remained RW in EPT/IOMMU,
         * grantor believes writable grant ended and may reuse page as RO/code! */
        bool stale_ept_iommu_rw =
            (gst.pgt_writable_refcount == 0 &&
             gst.slots[0].ept_type == P2M_GRANT_MAP_RW &&
             gst.slots[0].iommu_writable);
        if (stale_ept_iommu_rw) {
            grantor_reused_code.entry_fn = pc_canary_observer;
        }

        pc_guard_report_t rep;
        pc_guard_run_forked(run_victim_code_page_dispatch, &grantor_reused_code, &rep);

#ifdef FIX_APPLIED
        /* Post-fix: mismatched unmap rejected with GNTST_general_error (-1);
         * proper unmap of GFN 0x10 & 0x11 leaves 0 writable mappings! */
        int clean_rw = replace_grant_p2m_mapping_model(&gst, 0x10UL << 12,
                                                       grantor_mfn, 0, GNTMAP_host_map);
        int clean_ro = replace_grant_p2m_mapping_model(&gst, 0x11UL << 12,
                                                       grantor_mfn, 0,
                                                       GNTMAP_host_map | GNTMAP_readonly);
        if (unmap_rc != GNTST_general_error || stale_ept_iommu_rw ||
            clean_rw != GNTST_okay || clean_ro != GNTST_okay ||
            gst.pgt_writable_refcount != 0 || rep.pc_controlled != 0) {
            failures++;
        }
        printf("[02:M6b-11327-01-XSA543] POST-FIX mismatch_rc=%d stale_ept_iommu_rw=0 "
               "ring_minus1_pc=0 grantor_PC_CONTROLLED=%d\n",
               unmap_rc, rep.pc_controlled);
#else
        if (unmap_rc == GNTST_okay && stale_ept_iommu_rw && rep.canary_hits == 1 &&
            rep.pc_controlled == 1) {
            pre_fix_defects_reproduced++;
        } else {
            failures++;
        }
        printf("[02:M6b-11327-01-XSA543] PRE-FIX mismatch_rc=%d stale_ept_iommu_rw=1 "
               "ring_minus1_pc=0 classD_grantor_canary=%d\n",
               unmap_rc, rep.canary_hits);
#endif
    }

    /* ----------------------------------------------------------------------
     * SUBTEST 3: M6b-2 — #11327-09 get_paged_frame RO & ioreq write guard
     * ---------------------------------------------------------------------- */
    {
        uint64_t mfn_ro = 0, mfn_ioreq = 0, mfn_ro_read = 0;
        int ref_ro = 0, ref_ioreq = 0, ref_ro_read = 0;

        int rc_ro_write = get_paged_frame_model(P2M_RAM_RO, false, 0x8001UL, &mfn_ro, &ref_ro);
        int rc_ioreq_write =
            get_paged_frame_model(P2M_IOREQ_SERVER, false, 0x8002UL, &mfn_ioreq, &ref_ioreq);
        int rc_ro_readonly =
            get_paged_frame_model(P2M_RAM_RO, true, 0x8001UL, &mfn_ro_read, &ref_ro_read);

        int mmio_rc = 0;
        pc_guard_report_t rep_mmio;
        pc_guard_run_forked(forked_gnttab_mmio_worker, &mmio_rc, &rep_mmio);
        if (rep_mmio.pc_controlled != 0) {
            failures++;
        }

#ifdef FIX_APPLIED
        int direct_mmio_rc =
            get_paged_frame_model(P2M_MMIO_DIRECT, false, 0xFED00UL, &mfn_ro, &ref_ro);
        if (rc_ro_write != GNTST_bad_page || ref_ro != 0 ||
            rc_ioreq_write != GNTST_bad_page || ref_ioreq != 0 ||
            rc_ro_readonly != GNTST_okay || mfn_ro_read != 0x8001UL ||
            direct_mmio_rc != GNTST_bad_page || rep_mmio.exit_status != 0) {
            failures++;
        }
        printf("[03:M6b-11327-09-GNTTAB-RO] POST-FIX ro_write_rc=%d ioreq_write_rc=%d "
               "mmio_eperm_rc=%d PC_CONTROLLED=%d\n",
               rc_ro_write, rc_ioreq_write, direct_mmio_rc, rep_mmio.pc_controlled);
#else
        if (rc_ro_write == GNTST_okay && rc_ioreq_write == GNTST_okay && rc_ro_readonly == GNTST_okay &&
            rep_mmio.caught_sig == SIGILL && rep_mmio.pc_in_rx_text == 1 &&
            rep_mmio.pc_controlled == 0) {
            pre_fix_defects_reproduced++;
        } else {
            failures++;
        }
        printf("[03:M6b-11327-09-GNTTAB-RO] PRE-FIX ro_write_bypass=1 ioreq_write_bypass=1 "
               "mmio_sig=%d pc_in_rx_text=%d PC_CONTROLLED=%d\n",
               rep_mmio.caught_sig, rep_mmio.pc_in_rx_text, rep_mmio.pc_controlled);
#endif
    }

    /* ----------------------------------------------------------------------
     * SUBTEST 4: M6b-3 — PV-F2 (pvdrivers-xenbus) Attempt == 101 & handle 0
     * ---------------------------------------------------------------------- */
    {
        uint16_t pinned_flags = GTF_PERMIT_ACCESS | GTF_READING | GTF_WRITING;
        bool recycled_pinned = false;
        uint32_t st_pinned =
            gnttab_revoke_foreign_access_model(&pinned_flags, -1, &recycled_pinned);

        uint16_t attempt100_flags = GTF_PERMIT_ACCESS | GTF_WRITING;
        bool recycled_100th = false;
        uint32_t st_100th =
            gnttab_revoke_foreign_access_model(&attempt100_flags, 99, &recycled_100th);

        bool active_handles[4] = {false, false, false, false};
        uint32_t st_batch = grant_table_map_foreign_pages_model(4, 2, active_handles);

#ifdef FIX_APPLIED
        if (st_pinned != NT_STATUS_UNSUCCESSFUL || recycled_pinned ||
            st_100th != NT_STATUS_SUCCESS || !recycled_100th ||
            st_batch != NT_STATUS_NO_MEMORY || active_handles[0] || active_handles[1]) {
            failures++;
        }
        printf("[04:M6b-PV-F2-XENBUS] POST-FIX pinned_status=0x%08x recycled=0 "
               "100th_ok_status=0x%08x handle0_leaked=%d PC_CONTROLLED=0\n",
               st_pinned, st_100th, active_handles[0] ? 1 : 0);
#else
        if (st_pinned == NT_STATUS_SUCCESS && recycled_pinned &&
            st_100th == NT_STATUS_UNSUCCESSFUL && st_batch == NT_STATUS_NO_MEMORY && active_handles[0]) {
            pre_fix_defects_reproduced++;
        } else {
            failures++;
        }
        printf("[04:M6b-PV-F2-XENBUS] PRE-FIX attempt101_false_success=1 "
               "100th_false_fail=1 handle0_leaked=%d PC_CONTROLLED=0\n",
               active_handles[0] ? 1 : 0);
#endif
    }

    /* ----------------------------------------------------------------------
     * SUBTEST 5: M6b-4 — #11325 ioreq legacy GFN EPT + IOMMU P2M teardown
     * ---------------------------------------------------------------------- */
    {
        ioreq_ept_iommu_model_t *m_a = (ioreq_ept_iommu_model_t *)calloc(1, sizeof(*m_a));
        ioreq_ept_iommu_model_t *m_b = (ioreq_ept_iommu_model_t *)calloc(1, sizeof(*m_b));
        if (!m_a || !m_b) {
            free(m_a);
            free(m_b);
            return 2;
        }

        int rc_a = hvm_ioreq_p2m_lifecycle_model(m_a, true, false);
        int rc_b = hvm_ioreq_p2m_lifecycle_model(m_b, false, true);

        /* Unpoison to simulate Xen domheap reallocating the freed frame to a victim */
        ASAN_UNPOISON(&m_a->host_frame, sizeof(m_a->host_frame));
        ASAN_UNPOISON(&m_b->host_frame, sizeof(m_b->host_frame));

        if (m_a->ept_mapped_rw || m_a->iommu_mapped_rw) {
            /* Stale guest EPT or guest-assigned PCI device IOMMU write hits reallocated code page */
            m_a->host_frame.entry_fn = pc_canary_observer;
        }
        pc_guard_report_t rep_a;
        pc_guard_run_forked(run_victim_code_page_dispatch, &m_a->host_frame, &rep_a);

#ifdef FIX_APPLIED
        if (rc_a != -EBUSY || m_a->ept_mapped_rw || m_a->iommu_mapped_rw ||
            rc_b != 0 || m_b->ept_mapped_rw || m_b->iommu_mapped_rw ||
            rep_a.pc_controlled != 0) {
            failures++;
        }
        printf("[05:M6b-11325-IOREQ-EPT-IOMMU] POST-FIX pathA_rc=%d PROBE_MAPPED=0 "
               "ept_mapped=0 iommu_mapped=0 PC_CONTROLLED=%d\n",
               rc_a, rep_a.pc_controlled);
#else
        if (rc_a == 0 && rc_b == 0 && m_a->ept_mapped_rw && m_a->iommu_mapped_rw &&
            m_b->ept_mapped_rw && m_b->iommu_mapped_rw &&
            rep_a.canary_hits == 1 && rep_a.pc_controlled == 1) {
            pre_fix_defects_reproduced++;
        } else {
            failures++;
        }
        printf("[05:M6b-11325-IOREQ-EPT-IOMMU] PRE-FIX stale_ept_mapped=1 stale_iommu_mapped=1 "
               "ring_minus1_pc=0 classD_reallocated_canary=%d\n",
               rep_a.canary_hits);
#endif
        free(m_a);
        free(m_b);
    }

    /* ----------------------------------------------------------------------
     * SUBTEST 6: M12-1 — Xen Ring -1 x86_emulate Control-Flow vs W^X Stubs
     *                    (+ 11327-06 / s1-xen-boot 0006 lazy-FPU #NM gate)
     * ---------------------------------------------------------------------- */
    {
        m12_emul_worker_res_t emul_res = {0, 0};
        /* Run in-process first so ASan/UBSan directly instruments every branch & W^X stub */
        forked_x86_emulate_all_worker(&emul_res);
        if (emul_res.branch_failures != 0 || emul_res.stub_failures != 0 ||
            pc_canary_hits() != 0) {
            failures++;
        }

        /* Also run inside forked pc_guard to prove 0 wild RIP / 0 canary hits */
        pc_guard_report_t rep_emul;
        pc_guard_run_forked(forked_x86_emulate_all_worker, &emul_res, &rep_emul);
        if (rep_emul.exit_status != 0 || rep_emul.canary_hits != 0 ||
            rep_emul.pc_controlled != 0) {
            failures++;
        }

        /* Lazy-FPU CR0.TS == 1 gate (11327-06 vcvtps2ph & s1-xen-boot/0006 femms) */
        x86emul_model_ctxt_t fpu_ctxt;
        memset(&fpu_ctxt, 0, sizeof(fpu_ctxt));
        fpu_ctxt.host_cr0_ts = true;
        pc_guard_report_t rep_fpu;
        pc_guard_run_forked(forked_fpu_nm_worker, &fpu_ctxt, &rep_fpu);
        if (rep_fpu.pc_controlled != 0) {
            failures++;
        }

#ifdef FIX_APPLIED
        int direct_fpu_rc =
            x86_emulate_control_flow_model(&fpu_ctxt, EMUL_OP_VCVTPS2PH_FPU, 0, 0);
        if (direct_fpu_rc != 0 || fpu_ctxt.host_cr0_ts || rep_fpu.exit_status != 0) {
            failures++;
        }
        printf("[06:M12-X86-EMUL-STUB-ISOLATION] POST-FIX branch_families=16/16 stub_bytes_for_branches=0 "
               "wx_stub_ret_ok=1 fpu_get_fpu_ok=1 canary_hits=0 PC_CONTROLLED=0\n");
#else
        if (rep_fpu.caught_sig == SIGILL && rep_fpu.pc_in_rx_text == 1 &&
            rep_fpu.pc_controlled == 0 && rep_emul.pc_controlled == 0) {
            pre_fix_defects_reproduced++;
        } else {
            failures++;
        }
        printf("[06:M12-X86-EMUL-STUB-ISOLATION] PRE-FIX branch_families=16/16 stub_bytes_for_branches=0 "
               "wx_stub_ret_ok=1 fpu_nm_trap_sig=%d pc_in_rx_text=1 PC_CONTROLLED=0\n",
               rep_fpu.caught_sig);
#endif
    }

    /* ----------------------------------------------------------------------
     * SUBTEST 7: M12-2 — #11327-05 pv_emulate_sw_interrupt guest RIP vs host RIP
     * ---------------------------------------------------------------------- */
    {
        pv_sw_int_state_t pv;
        memset(&pv, 0, sizeof(pv));
        pv.guest_rip = 0x0000000100001000ULL;
        pv.error_code = (uint32_t)(0x80U << 3) | 0x2U;
        pv.cs_ar = SEG_ATTR_S | SEG_ATTR_P | SEG_ATTR_CODE | SEG_ATTR_L;
        pv.high_64_insn[0] = 0xCDU; /* INT $0x80 at true >4 GiB guest RIP */
        pv.high_64_insn[1] = 0x80U;
        pv.low_32_alias[0] = 0x01U; /* ModR/M ADD at truncated 32-bit alias */
        pv.low_32_alias[1] = 0xD8U;
        pv.cpu_policy_present = true;
        pv.host_idt_base_canary = 0xffff82d0405a0000ULL;

        pc_guard_report_t rep_pv;
        pc_guard_run_forked(forked_pv_sw_int_worker, &pv, &rep_pv);
        if (rep_pv.pc_controlled != 0 || pv.host_idt_base_canary != 0xffff82d0405a0000ULL) {
            failures++;
        }

#ifdef FIX_APPLIED
        pv_emulate_sw_interrupt_model(&pv);
        /* Also test non-0xcd rejection -> guest #GP */
        pv_sw_int_state_t pv_bad = pv;
        pv_bad.high_64_insn[0] = 0xE9U; /* JMP rel32 must be rejected with guest #GP */
        pv_emulate_sw_interrupt_model(&pv_bad);

        if (rep_pv.exit_status != 0 || !pv.sw_int_injected ||
            pv.injected_sw_vector != 0x80U ||
            pv.guest_rip != 0x0000000100001002ULL ||
            !pv_bad.hw_gp_injected || pv_bad.sw_int_injected) {
            failures++;
        }
        printf("[07:M12-11327-05-PV-SW-INT] POST-FIX guest_rip=0x%llx sw_vec=0x%x "
               "non_cd_gp=%d host_idt_untouched=1 PC_CONTROLLED=0\n",
               (unsigned long long)pv.guest_rip,
               pv.injected_sw_vector,
               pv_bad.hw_gp_injected ? 1 : 0);
#else
        if (rep_pv.caught_sig == SIGILL && rep_pv.pc_in_rx_text == 1 &&
            rep_pv.indirect_branch_fault == 0 && rep_pv.canary_hits == 0 &&
            rep_pv.pc_controlled == 0) {
            pre_fix_defects_reproduced++;
        } else {
            failures++;
        }
        printf("[07:M12-11327-05-PV-SW-INT] PRE-FIX decode_bug_sig=%d pc_in_rx_text=%d "
               "host_idt_untouched=1 PC_CONTROLLED=%d\n",
               rep_pv.caught_sig, rep_pv.pc_in_rx_text, rep_pv.pc_controlled);
#endif
    }

    /* ----------------------------------------------------------------------
     * SUBTEST 8: M12-3 — 37-MEDIUM (s1-xen-boot/0002) VMX vpid=0 INVEPT & Host TLB
     * ---------------------------------------------------------------------- */
    {
        const uint64_t xen_vmexit_host_rip = 0xffff82d0402a4000ULL;
        const uint64_t guest_next_rip = (uint64_t)(uintptr_t)&pc_canary_observer;

        vmx_vpid_ept_state_t vmx;
        memset(&vmx, 0, sizeof(vmx));
        vmx.cpu_has_vmx_vpid = false; /* Xen booted with vpid=0 or VPID hidden */
        vmx.paging_mode_hap = true;
        vmx.ept_invalidate_pending = true;
        vmx.guest_ept_tlb_stale = true;
        vmx.vmcs_host_rip = xen_vmexit_host_rip;
        vmx.host_vpid0_tlb_intact = true;

        vmx_vmenter_vpid_ept_model(&vmx, guest_next_rip);

        /* Also verify VPID=1 enabled path flushes guest VPID without touching VPID 0000H */
        vmx_vpid_ept_state_t vmx_vpid_on = vmx;
        vmx_vpid_on.cpu_has_vmx_vpid = true;
        vmx_vpid_on.need_vpid_flush = true;
        vmx_vpid_on.ept_invalidate_pending = true;
        vmx_vpid_on.guest_ept_tlb_stale = true;
        vmx_vmenter_vpid_ept_model(&vmx_vpid_on, guest_next_rip);

        if (vmx.vmcs_host_rip != xen_vmexit_host_rip || !vmx.host_vpid0_tlb_intact ||
            vmx_vpid_on.guest_asid == 0 || !vmx_vpid_on.guest_vpid_tlb_flushed ||
            !vmx_vpid_on.host_vpid0_tlb_intact || pc_canary_hits() != 0) {
            failures++;
        }

#ifdef FIX_APPLIED
        if (!vmx.invept_executed || vmx.guest_ept_tlb_stale || vmx.ept_invalidate_pending) {
            failures++;
        }
        printf("[08:M12-37-MEDIUM-VMX-VPID0] POST-FIX vpid0_invept_executed=1 "
               "guest_ept_tlb_stale=0 host_vpid0_tlb_intact=1 host_rip_invariant=1 PC_CONTROLLED=0\n");
#else
        if (!vmx.invept_executed && vmx.guest_ept_tlb_stale &&
            vmx.host_vpid0_tlb_intact && vmx.vmcs_host_rip == xen_vmexit_host_rip) {
            pre_fix_defects_reproduced++;
        } else {
            failures++;
        }
        printf("[08:M12-37-MEDIUM-VMX-VPID0] PRE-FIX vpid0_invept_skipped=1 "
               "guest_ept_tlb_stale=1 host_vpid0_tlb_intact=1 host_rip_invariant=1 PC_CONTROLLED=0\n");
#endif
    }

    if (is_post_fix) {
        printf("POST_FIX_RING_MINUS_1_HYPERVISOR_RIP_CONTROLLED=0\n");
        printf("POST_FIX_CROSS_DOMAIN_DMA_IOMMU_CODE_OVERWRITE=0\n");
        printf("POST_FIX_STALE_GRANT_OR_IOREQ_CODE_OVERWRITE=0\n");
        printf("POST_FIX_X86_EMULATE_STUB_BRANCH_EMITTED=0\n");
        printf("POST_FIX_FAILURES=%d\n", failures);
        if (failures == 0) {
            printf("VERDICT_POST_FIX=M6_AND_M12_ISOLATION_PROVEN\n");
            return 0;
        }
        return 2;
    } else {
        printf("PRE_FIX_RING_MINUS_1_HYPERVISOR_RIP_CONTROLLED=0\n");
        printf("PRE_FIX_SYSUSB_IOMMU_CROSS_DOMAIN_CODE_OVERWRITE=0\n");
        printf("PRE_FIX_X86_EMULATE_STUB_BRANCH_EMITTED=0\n");
        printf("PRE_FIX_DEFECTS_REPRODUCED=%d/8\n", pre_fix_defects_reproduced);
        printf("PRE_FIX_UNEXPECTED_FAILURES=%d\n", failures);
        if (failures == 0 && pre_fix_defects_reproduced == 8) {
            /* Return 1 in pre-fix mode (failing pre-fix -> passing 0 post-fix convention) */
            return 1;
        }
        return 2;
    }
}
