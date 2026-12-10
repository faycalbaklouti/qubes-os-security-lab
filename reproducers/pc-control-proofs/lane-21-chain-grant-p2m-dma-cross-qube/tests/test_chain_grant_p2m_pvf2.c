/*
 * Qubes OS 4.3.2 Multi-Step Grant-Table & P2M Page-Reuse PC / RIP Chain Suite
 * Lane 21 (lane-21-chain-grant-p2m-dma-cross-qube):
 *
 *   1. Chain C3-A (3-Step #11327-01 / XSA-543 / CVE-2026-142564 / QSB-126):
 *      Stage 1: Grantor exports page RW; HVM/PVH attacker maps it RW at GFN_1
 *               and RO at GFN_2 (PGT_writable_page = 1, GTF_writing = 1).
 *      Stage 2: Attacker unmaps RW handle while passing RO GFN_2 to
 *               replace_grant_p2m_mapping(). Pre-fix checks only p2m_is_grant,
 *               removing RO P2M[GFN_2] while dropping PGT_writable_page -> 0
 *               and GTF_writing -> 0, leaving P2M[GFN_1] p2m_grant_map_rw live
 *               in CPU EPT and shared VT-d/AMD-Vi IOMMU P2M.
 *      Stage 3: Grantor sees PGT_writable_page == 0 and reallocates the physical
 *               frame to a callback/vtable struct; attacker overwrites the
 *               callback across the VM boundary through retained P2M[GFN_1]
 *               (Class D pre-fix chain_xsa543_grantor_pc = 1 -> post-fix
 *               GNTST_general_error = -1, chain_xsa543_grantor_pc = 0).
 *
 *   2. Chain C3-B (2-Step 40-MEDIUM-OPTIN PV-F2 Windows xenbus Attempt == 101
 *      False Grant-Revoke STATUS_SUCCESS + Windows Page-Reuse Chain):
 *      - 1-Step baseline: GnttabRevokeForeignAccess in xenbus/gnttab.c has 0
 *        dynamic indirect calls (step1_gnttab_pc = 0).
 *      - 2-Step cross-VM chain:
 *        Stage 1: Untrusted Linux qvm-block / NetVM backend pins GTF_writing
 *                 across 100 spins; pre-fix while (Attempt++ < 100) exits with
 *                 Attempt == 101 != 100 and falsely returns STATUS_SUCCESS, so
 *                 the Windows frontend frees the physical page back to its pool
 *                 while the Linux backend retains live R/W grant access.
 *        Stage 2: Windows reallocates that freed page to a driver callback
 *                 object, and the untrusted backend overwrites the callback
 *                 pointer across the VM boundary (Class D pre-fix
 *                 chain_pvf2_windows_pc = 1, matching QSB-078/XSA-396 &
 *                 QSB-082/XSA-403/405 class -> post-fix pvdrivers-xenbus.patch
 *                 returns STATUS_UNSUCCESSFUL 0xC0000001 and quarantines the
 *                 still-mapped page as in xenvbd 4c4192bc/21196dd5, yielding
 *                 chain_pvf2_windows_pc = 0, plus PV-F6 handle-0 rollback).
 *
 *   3. Chain C3-C (3-Primitive Composite Attempt: #11327-09 self-GFN writable
 *      grant on p2m_ram_ro / p2m_ioreq_server + #11327-02 vcpu_time_info +
 *      22-MEDIUM H10-02 PV M2P race):
 *      Tests attempting to chain all three remaining grant/time/physmap defects
 *      into a Ring -1 hypervisor or cross-domain PC hijack: 0 indirect branches
 *      across the functions, PVH immunity to GNTTABOP_transfer (-ENOSYS = -38
 *      from hvm_grant_table_op bitmask 0x0d67), self-domain-only get_paged_frame
 *      scope (plus deterministic SIGILL ud2 trap on -EPERM pre-fix), 32-byte
 *      numeric-only vcpu_time_info timestamp writes, and post-fix GNTST_bad_page
 *      (-9) / -EINVAL (-22) / v == current (chain_c3c_combined_pc = 0).
 *
 * STRICTLY NON-WEAPONIZED: Zero shellcode, zero ROP gadgets, zero offensive
 * payloads. Uses common/pc_guard.h and pc_canary_observer.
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
#error "pc_guard.h not found"
#endif
#else
#include "pc_guard.h"
#endif

#include <errno.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>

#if defined(__SANITIZE_ADDRESS__)
#define LANE21_ASAN_ACTIVE 1
#elif defined(__has_feature)
#if __has_feature(address_sanitizer)
#define LANE21_ASAN_ACTIVE 1
#endif
#endif

#ifdef LANE21_ASAN_ACTIVE
void __asan_poison_memory_region(void const volatile *addr, size_t size);
void __asan_unpoison_memory_region(void const volatile *addr, size_t size);
#define LANE21_ASAN_POISON(addr, sz)   __asan_poison_memory_region((addr), (sz))
#define LANE21_ASAN_UNPOISON(addr, sz) __asan_unpoison_memory_region((addr), (sz))
#else
#define LANE21_ASAN_POISON(addr, sz)   ((void)(addr), (void)(sz))
#define LANE21_ASAN_UNPOISON(addr, sz) ((void)(addr), (void)(sz))
#endif

/* ==========================================================================
 * Shared Physical Frame & Benign Callback Objects
 * ========================================================================== */

typedef void (*pc_victim_cb_fn_t)(void);

static volatile int g_benign_grantor_cb_runs = 0;
static volatile int g_benign_windows_cb_runs = 0;

__attribute__((noinline))
static void benign_grantor_vtable_cb(void) {
    g_benign_grantor_cb_runs = g_benign_grantor_cb_runs + 1;
}

__attribute__((noinline))
static void benign_win_driver_cb(void) {
    g_benign_windows_cb_runs = g_benign_windows_cb_runs + 1;
}

typedef struct {
    pc_victim_cb_fn_t on_complete;
    uint64_t magic;
    uint64_t owner_domid;
} grantor_vtable_obj_t;

typedef struct {
    pc_victim_cb_fn_t on_irp_complete;
    uint64_t pool_tag;
    uint64_t irp_seq;
} win_driver_cb_obj_t;

typedef union {
    unsigned char raw[4096];
    grantor_vtable_obj_t grantor_vtable;
    win_driver_cb_obj_t win_cb;
    uint64_t qwords[512];
} phys_frame_4k_t;

typedef char assert_phys_frame_4k[(sizeof(phys_frame_4k_t) == 4096) ? 1 : -1];

/*
 * Dedicated victim indirect-call dispatchers (positive-control functions: each
 * contains 1 dynamic indirect branch; all hypervisor/grant boundary model
 * functions below contain 0 dynamic indirect branches).
 */
__attribute__((noinline))
void dispatch_grantor_reallocated_vtable(const grantor_vtable_obj_t *obj) {
    if (!obj || !obj->on_complete) {
        return;
    }
    pc_victim_cb_fn_t fn = obj->on_complete;
    fn();
}

__attribute__((noinline))
void dispatch_windows_reallocated_driver_cb(const win_driver_cb_obj_t *obj) {
    if (!obj || !obj->on_irp_complete) {
        return;
    }
    pc_victim_cb_fn_t fn = obj->on_irp_complete;
    fn();
}

/* ==========================================================================
 * CHAIN C3-A: 3-Step #11327-01 / XSA-543 (CVE-2026-142564) / QSB-126 Chain
 * ========================================================================== */

typedef enum {
    P2M_TYPE_INVALID = 0,
    P2M_TYPE_RAM_RW = 1,
    P2M_TYPE_RAM_RO = 3,
    P2M_TYPE_MMIO_DIRECT = 5,
    P2M_TYPE_GRANT_MAP_RW = 7,
    P2M_TYPE_GRANT_MAP_RO = 8,
    P2M_TYPE_MAP_FOREIGN = 14,
    P2M_TYPE_IOREQ_SERVER = 15
} xen_p2m_type_model_t;

#define XEN_GNTMAP_HOST_MAP     (1U << 1)
#define XEN_GNTMAP_READONLY     (1U << 2)
#define XEN_GNTMAP_CONTAINS_PTE (1U << 4)

#define XEN_GNTST_OKAY          0
#define XEN_GNTST_GENERAL_ERROR (-1)
#define XEN_GNTST_BAD_PAGE      (-9)
#define XEN_GNTST_EAGAIN        (-12)

#define XEN_GTF_PERMIT_ACCESS   (1U << 0)
#define XEN_GTF_READING         (1U << 3)
#define XEN_GTF_WRITING         (1U << 4)

typedef struct {
    uint16_t flags;
    uint16_t domid;
    uint32_t frame;
} xen_grant_entry_v1_t;

typedef struct {
    bool in_use;
    uint32_t ref;
    unsigned int flags;
    uint64_t mapped_mfn;
} xen_maptrack_handle_t;

typedef struct {
    uint64_t gfn;
    uint64_t mfn;
    xen_p2m_type_model_t ept_type;
    bool ept_writable;
    bool iommu_writable;
    phys_frame_4k_t *backing;
} xen_p2m_entry_model_t;

typedef struct {
    phys_frame_4k_t frames[2]; /* frames[0] = MFN 0x7001, frames[1] = MFN 0x7002 */
    uint64_t mfns[2];
    int pgt_writable_refcount[2];
    int host_read_pin[2];
    int host_write_pin[2];
    xen_grant_entry_v1_t shared_gnttab[8];
    xen_maptrack_handle_t maptrack[4];
    xen_p2m_entry_model_t grantee_p2m[4];
    grantor_vtable_obj_t *active_vtable;
    uint64_t vtable_mfn;
} c3a_fabric_t;

#ifndef FIX_APPLIED
static inline bool xen_p2m_is_grant_model(xen_p2m_type_model_t t) {
    return t == P2M_TYPE_GRANT_MAP_RW || t == P2M_TYPE_GRANT_MAP_RO;
}
#endif

__attribute__((noinline))
int c3a_grantor_export_rw_grant(c3a_fabric_t *fab,
                                uint32_t gref,
                                uint16_t grantee_domid) {
    if (!fab || gref >= 8U) {
        return -EINVAL;
    }
    memset(fab, 0, sizeof(*fab));
    fab->mfns[0] = 0x7001ULL;
    fab->mfns[1] = 0x7002ULL;
    memset(fab->frames[0].raw, 0x11, sizeof(fab->frames[0].raw));
    memset(fab->frames[1].raw, 0x22, sizeof(fab->frames[1].raw));

    fab->shared_gnttab[gref].domid = grantee_domid;
    fab->shared_gnttab[gref].frame = (uint32_t)fab->mfns[0];
    fab->shared_gnttab[gref].flags = XEN_GTF_PERMIT_ACCESS;
    return 0;
}

/*
 * Models xen/arch/x86/hvm/grant_table.c:create_grant_p2m_mapping() +
 * xen/common/grant_table.c:map_grant_ref().
 */
__attribute__((noinline))
int c3a_xen_create_grant_p2m_mapping(c3a_fabric_t *fab,
                                     uint32_t gref,
                                     uint64_t host_addr,
                                     unsigned int flags,
                                     unsigned int cache_flags,
                                     int *handle_out) {
    if (!fab || !handle_out || gref >= 8U) {
        return XEN_GNTST_GENERAL_ERROR;
    }
    if (cache_flags != 0U || (flags & ~XEN_GNTMAP_READONLY) != XEN_GNTMAP_HOST_MAP) {
        return XEN_GNTST_GENERAL_ERROR;
    }
    xen_grant_entry_v1_t *sha = &fab->shared_gnttab[gref];
    if (!(sha->flags & XEN_GTF_PERMIT_ACCESS) || sha->frame != (uint32_t)fab->mfns[0]) {
        return XEN_GNTST_GENERAL_ERROR;
    }

    int h = -1;
    for (int i = 0; i < 4; i++) {
        if (!fab->maptrack[i].in_use) {
            h = i;
            break;
        }
    }
    int slot = -1;
    uint64_t gfn = host_addr >> 12;
    for (int i = 0; i < 4; i++) {
        if (fab->grantee_p2m[i].ept_type == P2M_TYPE_INVALID ||
            fab->grantee_p2m[i].gfn == gfn) {
            slot = i;
            break;
        }
    }
    if (h < 0 || slot < 0) {
        return XEN_GNTST_GENERAL_ERROR;
    }

    bool ro = (flags & XEN_GNTMAP_READONLY) != 0U;
    fab->grantee_p2m[slot].gfn = gfn;
    fab->grantee_p2m[slot].mfn = fab->mfns[0];
    fab->grantee_p2m[slot].ept_type = ro ? P2M_TYPE_GRANT_MAP_RO : P2M_TYPE_GRANT_MAP_RW;
    fab->grantee_p2m[slot].ept_writable = !ro;
    fab->grantee_p2m[slot].iommu_writable = !ro; /* iommu_use_hap_pt(d) shares EPT */
    fab->grantee_p2m[slot].backing = &fab->frames[0];

    fab->maptrack[h].in_use = true;
    fab->maptrack[h].ref = gref;
    fab->maptrack[h].flags = flags;
    fab->maptrack[h].mapped_mfn = fab->mfns[0];

    fab->host_read_pin[0]++;
    sha->flags |= XEN_GTF_READING;
    if (!ro) {
        if (fab->host_write_pin[0] == 0) {
            fab->pgt_writable_refcount[0]++;
        }
        fab->host_write_pin[0]++;
        sha->flags |= XEN_GTF_WRITING;
    }

    *handle_out = h;
    return XEN_GNTST_OKAY;
}

/*
 * Models xen/arch/x86/hvm/grant_table.c:replace_grant_p2m_mapping() +
 * xen/common/grant_table.c:unmap_common() (#11327-01 / XSA-543 / QSB-126).
 */
__attribute__((noinline))
int c3a_xen_replace_grant_p2m_mapping(c3a_fabric_t *fab,
                                      int handle,
                                      uint64_t host_addr,
                                      uint64_t new_addr) {
    if (!fab || handle < 0 || handle >= 4 || !fab->maptrack[handle].in_use) {
        return XEN_GNTST_GENERAL_ERROR;
    }
    unsigned int flags = fab->maptrack[handle].flags;
    uint64_t frame_mfn = fab->maptrack[handle].mapped_mfn;

    if (new_addr != 0ULL || (flags & XEN_GNTMAP_CONTAINS_PTE)) {
        return XEN_GNTST_GENERAL_ERROR;
    }

    uint64_t gfn = host_addr >> 12;
    xen_p2m_entry_model_t *p2me = NULL;
    for (int i = 0; i < 4; i++) {
        if (fab->grantee_p2m[i].ept_type != P2M_TYPE_INVALID &&
            fab->grantee_p2m[i].gfn == gfn) {
            p2me = &fab->grantee_p2m[i];
            break;
        }
    }
    if (!p2me) {
        return XEN_GNTST_GENERAL_ERROR;
    }

#ifdef FIX_APPLIED
    xen_p2m_type_model_t expected_type =
        (flags & XEN_GNTMAP_READONLY) ? P2M_TYPE_GRANT_MAP_RO : P2M_TYPE_GRANT_MAP_RW;
    if (p2me->ept_type != expected_type || p2me->mfn != frame_mfn) {
        return XEN_GNTST_GENERAL_ERROR;
    }
#else
    if (!xen_p2m_is_grant_model(p2me->ept_type) || p2me->mfn != frame_mfn) {
        return XEN_GNTST_GENERAL_ERROR;
    }
#endif

    /* p2m_remove_page() clears the specified GFN from EPT and shared IOMMU P2M */
    p2me->ept_type = P2M_TYPE_INVALID;
    p2me->ept_writable = false;
    p2me->iommu_writable = false;
    p2me->mfn = 0;
    p2me->backing = NULL;

    /* unmap_common() drops handle pins based on maptrack[handle].flags */
    uint32_t gref = fab->maptrack[handle].ref;
    xen_grant_entry_v1_t *sha = &fab->shared_gnttab[gref];
    fab->maptrack[handle].in_use = false;

    if (!(flags & XEN_GNTMAP_READONLY)) {
        if (fab->host_write_pin[0] > 0) {
            fab->host_write_pin[0]--;
            if (fab->host_write_pin[0] == 0) {
                if (fab->pgt_writable_refcount[0] > 0) {
                    fab->pgt_writable_refcount[0]--;
                }
                sha->flags &= (uint16_t)~XEN_GTF_WRITING;
            }
        }
    }
    if (fab->host_read_pin[0] > 0) {
        fab->host_read_pin[0]--;
        if (fab->host_read_pin[0] == 0) {
            sha->flags &= (uint16_t)~XEN_GTF_READING;
        }
    }
    return XEN_GNTST_OKAY;
}

/*
 * Stage 3a: Grantor reuses MFN 0x7001 for an immutable callback/vtable struct
 * ONLY when PGT_writable_page == 0 and GTF_writing == 0; otherwise allocates
 * fresh disjoint frame MFN 0x7002.
 */
__attribute__((noinline))
void c3a_grantor_try_reallocate_vtable(c3a_fabric_t *fab, uint32_t gref) {
    if (!fab || gref >= 8U) {
        return;
    }
    bool frame0_writable_busy =
        (fab->pgt_writable_refcount[0] > 0) ||
        ((fab->shared_gnttab[gref].flags & XEN_GTF_WRITING) != 0U);

    size_t idx = frame0_writable_busy ? 1U : 0U;
    phys_frame_4k_t *target = &fab->frames[idx];
    memset(target->raw, 0, sizeof(target->raw));
    target->grantor_vtable.on_complete = benign_grantor_vtable_cb;
    target->grantor_vtable.magic = 0x5654424c30303031ULL;
    target->grantor_vtable.owner_domid = 0ULL;
    fab->active_vtable = &target->grantor_vtable;
    fab->vtable_mfn = fab->mfns[idx];
}

/*
 * Stage 3b: HVM/PVH grantee attempts memory write through guest EPT GFN.
 * Succeeds if and only if P2M[gfn] still holds hardware-writable p2m_grant_map_rw.
 */
__attribute__((noinline))
int c3a_hvm_ept_write_gfn(c3a_fabric_t *fab,
                          uint64_t gfn,
                          size_t offset,
                          const void *src,
                          size_t len) {
    if (!fab || !src || offset + len > 4096U) {
        return -EINVAL;
    }
    for (int i = 0; i < 4; i++) {
        xen_p2m_entry_model_t *e = &fab->grantee_p2m[i];
        if (e->gfn == gfn && e->ept_type == P2M_TYPE_GRANT_MAP_RW &&
            e->ept_writable && e->backing != NULL) {
            memcpy(e->backing->raw + offset, src, len);
            asm volatile("" : "+m"(*e->backing) : : "memory");
            return 0;
        }
    }
    return -EFAULT;
}

/* ==========================================================================
 * CHAIN C3-B: 2-Step 40-MEDIUM-OPTIN PV-F2 Windows xenbus Attempt == 101
 *             False STATUS_SUCCESS + Windows Page-Reuse Chain (+ PV-F6)
 * ========================================================================== */

#define WIN_STATUS_SUCCESS      0x00000000U
#define WIN_STATUS_UNSUCCESSFUL 0xC0000001U
#define WIN_STATUS_NO_MEMORY    0xC0000017U

#define WIN_XEN_GNTTAB_INVALID_HANDLE 0xFFFFFFFFUL

typedef struct {
    bool active;
    bool writable;
    uint32_t mapped_pfn;
    phys_frame_4k_t *host_ptr;
} linux_backend_grant_map_t;

typedef struct {
    phys_frame_4k_t pages[2]; /* pages[0] = PFN 0x3100, pages[1] = PFN 0x3101 */
    uint32_t pfns[2];
    bool page_free[2];
    bool page_quarantined[2];
    xen_grant_entry_v1_t win_gnttab[8];
    int entry_returned_to_cache;
    unsigned int last_attempts;
    linux_backend_grant_map_t backend_map;
    win_driver_cb_obj_t *allocated_cb;
    uint32_t allocated_cb_pfn;
} c3b_win_pv_fabric_t;

static inline uint16_t sim_interlocked_cmpxchg16(volatile uint16_t *dst,
                                                 uint16_t exchange,
                                                 uint16_t comparand) {
    uint16_t initial = *dst;
    if (initial == comparand) {
        *dst = exchange;
    }
    return initial;
}

/*
 * Verbatim logic of Qubes-pinned xenbus 1647577a1f2e src/xenbus/gnttab.c:
 * GnttabRevokeForeignAccess() (pre-fix) vs pvdrivers-xenbus.patch / upstream
 * b1ca5cabe0a7 (-DFIX_APPLIED, post-fix).
 */
__attribute__((noinline))
uint32_t c3b_win_xenbus_gnttab_revoke_foreign_access(c3b_win_pv_fabric_t *fab,
                                                     uint32_t gref,
                                                     int backend_unmap_on_spin) {
    if (!fab || gref >= 8U) {
        return WIN_STATUS_UNSUCCESSFUL;
    }
    volatile uint16_t *flags = &fab->win_gnttab[gref].flags;
    unsigned int Attempt;
    uint32_t status;

#ifdef FIX_APPLIED
    for (Attempt = 0; Attempt < 100U; Attempt++) {
        if (backend_unmap_on_spin >= 0 && (int)Attempt == backend_unmap_on_spin) {
            *flags &= (uint16_t)~(XEN_GTF_READING | XEN_GTF_WRITING);
            fab->backend_map.active = false;
            fab->backend_map.writable = false;
        }
        uint16_t Old = *flags;
        Old &= (uint16_t)~(XEN_GTF_READING | XEN_GTF_WRITING);
        uint16_t New = (uint16_t)(Old & ~XEN_GTF_PERMIT_ACCESS);
        if (sim_interlocked_cmpxchg16(flags, New, Old) == Old) {
            break;
        }
    }
#else
    Attempt = 0U;
    while (Attempt++ < 100U) {
        int spin_idx = (int)(Attempt - 1U);
        if (backend_unmap_on_spin >= 0 && spin_idx == backend_unmap_on_spin) {
            *flags &= (uint16_t)~(XEN_GTF_READING | XEN_GTF_WRITING);
            fab->backend_map.active = false;
            fab->backend_map.writable = false;
        }
        uint16_t Old = *flags;
        Old &= (uint16_t)~(XEN_GTF_READING | XEN_GTF_WRITING);
        uint16_t New = (uint16_t)(Old & ~XEN_GTF_PERMIT_ACCESS);
        if (sim_interlocked_cmpxchg16(flags, New, Old) == Old) {
            break;
        }
    }
#endif

    fab->last_attempts = Attempt;
    status = WIN_STATUS_UNSUCCESSFUL;
    if (Attempt == 100U) {
        return status;
    }

    /*
     * Pre-fix bug: when all 100 spins fail, Attempt == 101 != 100, so xenbus
     * clears the guest grant-table slot, puts Entry back into XENBUS_CACHE, and
     * returns STATUS_SUCCESS while Xen keeps the backend host mapping active!
     */
    memset(&fab->win_gnttab[gref], 0, sizeof(fab->win_gnttab[gref]));
    fab->entry_returned_to_cache++;
    return WIN_STATUS_SUCCESS;
}

/*
 * PV-F6: xenbus src/xen/grant_table.c:GrantTableMapForeignPages() handle-0
 * rollback on multi-page batch map failure (Patch 2/2 of pvdrivers-xenbus.patch).
 */
__attribute__((noinline))
uint32_t c3b_win_xenbus_grant_table_map_foreign_pages(unsigned int nr_pages,
                                                      unsigned int fail_at_idx,
                                                      bool *xen_handle_mapped_out) {
    if (!xen_handle_mapped_out || nr_pages == 0U || nr_pages > 8U) {
        return WIN_STATUS_UNSUCCESSFUL;
    }
    unsigned long Handles[8];
    for (unsigned int i = 0; i < nr_pages; i++) {
        xen_handle_mapped_out[i] = false;
#ifdef FIX_APPLIED
        Handles[i] = WIN_XEN_GNTTAB_INVALID_HANDLE;
#else
        Handles[i] = 0UL;
#endif
    }

    /* Xen allocates valid maptrack handles starting from 0 */
    for (unsigned int i = 0; i < nr_pages; i++) {
        if (i == fail_at_idx) {
            goto fail2;
        }
        Handles[i] = (unsigned long)i;
        xen_handle_mapped_out[i] = true;
    }
    return WIN_STATUS_SUCCESS;

fail2:
    for (unsigned int i = 0; i < nr_pages; i++) {
#ifdef FIX_APPLIED
        if (Handles[i] == WIN_XEN_GNTTAB_INVALID_HANDLE) {
            continue;
        }
#else
        if (Handles[i] == 0UL) {
            continue; /* Pre-fix BUG: skips unmapping valid Xen handle 0! */
        }
#endif
        xen_handle_mapped_out[Handles[i]] = false;
    }
    return WIN_STATUS_NO_MEMORY;
}

/*
 * Stage 1b: Windows PV frontend page release vs failed-revoke quarantine
 * (noting xenvbd db1af4de also requires upstream 4c4192bc / 21196dd5 alongside
 * pvdrivers-xenbus.patch so failed-revoke SRB/ring pages are quarantined).
 */
__attribute__((noinline))
void c3b_win_frontend_release_or_quarantine_page(c3b_win_pv_fabric_t *fab,
                                                 size_t page_idx,
                                                 uint32_t revoke_status) {
    if (!fab || page_idx >= 2U) {
        return;
    }
    if (revoke_status == WIN_STATUS_SUCCESS) {
        /* Frontend believes foreign grant access ended -> frees page to Windows pool */
        fab->page_free[page_idx] = true;
        fab->page_quarantined[page_idx] = false;
    } else {
        /* Quarantine failed-revoke page: never return to Windows free pool */
        fab->page_free[page_idx] = false;
        fab->page_quarantined[page_idx] = true;
    }
}

/*
 * Stage 2a: Windows pool/page allocator allocates a driver callback object.
 */
__attribute__((noinline))
win_driver_cb_obj_t *c3b_win_pool_alloc_driver_cb_obj(c3b_win_pv_fabric_t *fab) {
    if (!fab) {
        return NULL;
    }
    for (size_t i = 0; i < 2U; i++) {
        if (fab->page_free[i] && !fab->page_quarantined[i]) {
            fab->page_free[i] = false;
            phys_frame_4k_t *pg = &fab->pages[i];
            memset(pg->raw, 0, sizeof(pg->raw));
            pg->win_cb.on_irp_complete = benign_win_driver_cb;
            pg->win_cb.pool_tag = 0x5856424443423031ULL;
            pg->win_cb.irp_seq = 1ULL;
            fab->allocated_cb = &pg->win_cb;
            fab->allocated_cb_pfn = fab->pfns[i];
            return &pg->win_cb;
        }
    }
    return NULL;
}

/*
 * Stage 2b: Untrusted Linux qvm-block / NetVM backend writes across the VM
 * boundary through its retained active R/W Xen grant mapping.
 */
__attribute__((noinline))
int c3b_linux_backend_retained_grant_write(c3b_win_pv_fabric_t *fab,
                                           size_t offset,
                                           const void *src,
                                           size_t len) {
    if (!fab || !src || offset + len > 4096U) {
        return -EINVAL;
    }
    if (!fab->backend_map.active || !fab->backend_map.writable ||
        fab->backend_map.host_ptr == NULL) {
        return -EPERM;
    }
    memcpy(fab->backend_map.host_ptr->raw + offset, src, len);
    asm volatile("" : "+m"(*fab->backend_map.host_ptr) : : "memory");
    return 0;
}

/* ==========================================================================
 * CHAIN C3-C: 3-Primitive Composite Attempt (#11327-09 + #11327-02 + H10-02)
 * ========================================================================== */

#define XEN_GNTTABOP_MAP_GRANT_REF   0U
#define XEN_GNTTABOP_UNMAP_GRANT_REF 1U
#define XEN_GNTTABOP_SETUP_TABLE     2U
#define XEN_GNTTABOP_TRANSFER        4U
#define XEN_GNTTABOP_COPY            5U
#define XEN_HVM_GNTTAB_ALLOW_MASK    0x0d67U

#define XEN_PGC_ALLOCATED_BIT        (1ULL << 63)
#define XEN_PGC_COUNT_MASK           ((1ULL << 32) - 1ULL)

struct xen_vcpu_time_info_model {
    uint32_t version;
    uint32_t pad0;
    uint64_t tsc_timestamp;
    uint64_t system_time;
    uint32_t tsc_to_system_mul;
    int8_t   tsc_shift;
    uint8_t  flags;
    uint8_t  pad1[2];
};

typedef char assert_c3c_vcpu_time_32b[(sizeof(struct xen_vcpu_time_info_model) == 32) ? 1 : -1];

typedef struct {
    uint64_t count_info;
    int owner_domid;
    phys_frame_4k_t *frame;
} c3c_page_info_t;

typedef struct {
    unsigned int vcpu_id;
    struct xen_vcpu_time_info_model *time_guest_area;
} c3c_vcpu_t;

typedef struct {
    uint64_t m2p[32];
    c3c_page_info_t pages[32];
} c3c_physmap_env_t;

/*
 * Step 1 (#11327-09): xen/common/grant_table.c:get_paged_frame().
 * Verified 0 indirect calls in xen-syms (0xffff82d04021f300, 50 insns).
 */
__attribute__((noinline))
int c3c_xen_get_paged_frame(xen_p2m_type_model_t p2mt,
                            bool readonly,
                            c3c_page_info_t *pg,
                            c3c_page_info_t **out_pg) {
    if (!pg || !out_pg) {
        return XEN_GNTST_GENERAL_ERROR;
    }
    *out_pg = NULL;

    int rc = 0;
    if (p2mt == P2M_TYPE_MMIO_DIRECT) {
        rc = -EPERM;
    } else if (p2mt == P2M_TYPE_INVALID) {
        rc = -EINVAL;
    } else {
        pg->count_info++;
    }

    switch (rc) {
    case 0:
        break;
    case -EAGAIN:
        return XEN_GNTST_EAGAIN;
    default:
#ifndef FIX_APPLIED
        /* Pre-fix: unhandled -EPERM falls into ASSERT_UNREACHABLE() / ud2 */
        __builtin_trap();
#endif
        /* Fallthrough */
    case -EINVAL:
#ifdef FIX_APPLIED
    case -EPERM:
#endif
        return XEN_GNTST_BAD_PAGE;
    }

#ifdef FIX_APPLIED
    if (p2mt == P2M_TYPE_MAP_FOREIGN ||
        (!readonly && (p2mt == P2M_TYPE_RAM_RO || p2mt == P2M_TYPE_IOREQ_SERVER))) {
        if ((pg->count_info & XEN_PGC_COUNT_MASK) > 0ULL) {
            pg->count_info--;
        }
        return XEN_GNTST_BAD_PAGE;
    }
#else
    (void)readonly;
    if (p2mt == P2M_TYPE_MAP_FOREIGN) {
        if ((pg->count_info & XEN_PGC_COUNT_MASK) > 0ULL) {
            pg->count_info--;
        }
        return XEN_GNTST_BAD_PAGE;
    }
#endif

    *out_pg = pg;
    return XEN_GNTST_OKAY;
}

/*
 * Step 2a: xen/arch/x86/hvm/grant_table.c:hvm_grant_table_op() allowlist gate.
 * Verified in xen-syms @ 0xffff82d0402bb570: cmp $0xb,%edi; mov $0xd67,%eax;
 * bt %rdi,%rax; jae -> -ENOSYS (-38). Bit 4 (GNTTABOP_transfer) is 0!
 */
__attribute__((noinline))
long c3c_xen_hvm_grant_table_op_gate(unsigned int cmd) {
    if (cmd > 11U || ((XEN_HVM_GNTTAB_ALLOW_MASK >> cmd) & 1U) == 0U) {
        return -ENOSYS;
    }
    return 0;
}

/*
 * Step 2b (22-MEDIUM H10-02): xen/arch/x86/mm/physmap.c:guest_physmap_add_page()
 * on non-translated PV domain. Verified 0 indirect calls in xen-syms
 * (0xffff82d0402e4c40, 84 insns).
 */
__attribute__((noinline))
int c3c_xen_guest_physmap_add_page_pv(c3c_physmap_env_t *env,
                                      int pv_domid,
                                      bool need_iommu_pt_sync,
                                      uint64_t gfn_u32_v1,
                                      uint64_t mfn) {
    if (!env || mfn >= 32ULL) {
        return -EINVAL;
    }
    /* Qubes Patch 1015 enforces gnttab-v1, capping gnttab_transfer frame to 32-bit GFN */
    uint64_t bounded_gfn = (uint32_t)gfn_u32_v1;
    c3c_page_info_t *page = &env->pages[mfn];

#ifdef FIX_APPLIED
    if (!need_iommu_pt_sync) {
        if (page->owner_domid != pv_domid || (page->count_info & XEN_PGC_COUNT_MASK) == 0ULL) {
            return -EINVAL;
        }
        page->count_info++;
        env->m2p[mfn] = bounded_gfn;
        page->count_info--;
    } else {
        if (page->owner_domid != pv_domid || (page->count_info & XEN_PGC_COUNT_MASK) == 0ULL) {
            return -EINVAL;
        }
        page->count_info++;
        env->m2p[mfn] = bounded_gfn;
        page->count_info--;
    }
#else
    if (!need_iommu_pt_sync) {
        /* Pre-fix: skips get_page() and ownership check completely! */
    } else {
        if (page->owner_domid != pv_domid || (page->count_info & XEN_PGC_COUNT_MASK) == 0ULL) {
            return -EINVAL;
        }
        /* Pre-fix: releases reference BEFORE writing M2P */
    }
    env->m2p[mfn] = bounded_gfn;
#endif
    return 0;
}

/*
 * Step 3 (#11327-02): xen/arch/x86/domain.c:do_vcpu_op() +
 * xen/arch/x86/time.c:update_secondary_system_time().
 * Verified 0 indirect calls in xen-syms (0xffff82d040322d60, 145 insns);
 * writes 32 bytes of hypervisor-computed numeric TSC/system_time values only.
 */
__attribute__((noinline))
void c3c_xen_do_vcpu_op_register_time_mem_area(c3c_vcpu_t *current_v,
                                               c3c_vcpu_t *target_v) {
    if (!current_v || !target_v) {
        return;
    }
#ifdef FIX_APPLIED
    if (target_v != current_v) {
        return;
    }
#endif
    struct xen_vcpu_time_info_model *dst = target_v->time_guest_area;
    if (!dst) {
        return;
    }
    struct xen_vcpu_time_info_model u;
    memset(&u, 0, sizeof(u));
    u.version = 4U;
    u.tsc_timestamp = 0x0000112233445566ULL;
    u.system_time = 0x00000002540be400ULL;
    u.tsc_to_system_mul = 0x80000000U;
    u.tsc_shift = -1;
    u.flags = 1U;

    __atomic_store_n(&dst->version, u.version, __ATOMIC_RELEASE);
    *dst = u;
    __atomic_store_n(&dst->version, u.version + 1U, __ATOMIC_RELEASE);
}

/* ==========================================================================
 * Forked pc_guard Workers (Always Return Cleanly Unless Hardware/Trap Signal)
 * ========================================================================== */

typedef struct {
    int h_rw;
    int h_ro;
    int map_rw_rc;
    int map_ro_rc;
    int mismatch_unmap_rc;
} c3a_ring_obs_t;

typedef struct {
    c3a_fabric_t *fab;
    c3a_ring_obs_t *obs;
} c3a_ring_worker_arg_t;

static void forked_c3a_step1_2_ring_worker(void *arg) {
    c3a_ring_worker_arg_t *w = (c3a_ring_worker_arg_t *)arg;
    w->obs->map_rw_rc = c3a_xen_create_grant_p2m_mapping(
        w->fab, 1U, 0x100ULL << 12, XEN_GNTMAP_HOST_MAP, 0U, &w->obs->h_rw);
    w->obs->map_ro_rc = c3a_xen_create_grant_p2m_mapping(
        w->fab, 1U, 0x101ULL << 12, XEN_GNTMAP_HOST_MAP | XEN_GNTMAP_READONLY, 0U, &w->obs->h_ro);
    /* Stage 2: unmap RW handle (h_rw) while passing RO host_addr (0x101 << 12) */
    w->obs->mismatch_unmap_rc = c3a_xen_replace_grant_p2m_mapping(
        w->fab, w->obs->h_rw, 0x101ULL << 12, 0ULL);
}

static void forked_c3a_stage3_grantor_dispatch(void *arg) {
    const grantor_vtable_obj_t *vt = (const grantor_vtable_obj_t *)arg;
    dispatch_grantor_reallocated_vtable(vt);
}

typedef struct {
    uint32_t revoke_status;
    unsigned int attempts;
    int cache_puts;
    int stale_backend_rw;
} c3b_step1_obs_t;

static void forked_c3b_1step_gnttab_worker(void *arg) {
    c3b_step1_obs_t *obs = (c3b_step1_obs_t *)arg;
    c3b_win_pv_fabric_t *local_fab = (c3b_win_pv_fabric_t *)calloc(1, sizeof(*local_fab));
    if (!local_fab) {
        return;
    }
    local_fab->pfns[0] = 0x3100U;
    local_fab->pfns[1] = 0x3101U;
    local_fab->win_gnttab[2].domid = 2U;
    local_fab->win_gnttab[2].frame = 0x3100U;
    local_fab->win_gnttab[2].flags = XEN_GTF_PERMIT_ACCESS | XEN_GTF_READING | XEN_GTF_WRITING;
    local_fab->backend_map.active = true;
    local_fab->backend_map.writable = true;
    local_fab->backend_map.mapped_pfn = 0x3100U;
    local_fab->backend_map.host_ptr = &local_fab->pages[0];

    uint32_t st = c3b_win_xenbus_gnttab_revoke_foreign_access(local_fab, 2U, -1);
    obs->revoke_status = st;
    obs->attempts = local_fab->last_attempts;
    obs->cache_puts = local_fab->entry_returned_to_cache;
    obs->stale_backend_rw =
        (st == WIN_STATUS_SUCCESS && local_fab->backend_map.active && local_fab->backend_map.writable) ? 1 : 0;
    free(local_fab);
}

static void forked_c3b_stage2_windows_dispatch(void *arg) {
    const win_driver_cb_obj_t *cb = (const win_driver_cb_obj_t *)arg;
    dispatch_windows_reallocated_driver_cb(cb);
}

static void forked_c3c_mmio_eperm_worker(void *arg) {
    int *rc_out = (int *)arg;
    phys_frame_4k_t dummy;
    memset(&dummy, 0, sizeof(dummy));
    c3c_page_info_t pg = {XEN_PGC_ALLOCATED_BIT | 1ULL, 5, &dummy};
    c3c_page_info_t *out_pg = NULL;
    *rc_out = c3c_xen_get_paged_frame(P2M_TYPE_MMIO_DIRECT, true, &pg, &out_pg);
}

typedef struct {
    int ro_write_rc;
    int ioreq_write_rc;
    int foreign_write_rc;
    int ro_read_rc;
    long pvh_transfer_rc;
    int pv_physmap_rc;
    uint64_t dom0_m2p_after;
    uint32_t remote_time_version_after;
    uint32_t self_time_version_after;
} c3c_chain_obs_t;

static void forked_c3c_combined_chain_worker(void *arg) {
    c3c_chain_obs_t *obs = (c3c_chain_obs_t *)arg;
    memset(obs, 0, sizeof(*obs));

    /* Allocate separate self-domain RO frame vs intact dom0 callback frame */
    phys_frame_4k_t *guest_self_ro = (phys_frame_4k_t *)calloc(1, sizeof(*guest_self_ro));
    phys_frame_4k_t *dom0_vtable_frame = (phys_frame_4k_t *)calloc(1, sizeof(*dom0_vtable_frame));
    if (!guest_self_ro || !dom0_vtable_frame) {
        free(guest_self_ro);
        free(dom0_vtable_frame);
        return;
    }
    pc_poison_with_canary_fn(guest_self_ro->raw, sizeof(guest_self_ro->raw));
    dom0_vtable_frame->grantor_vtable.on_complete = benign_grantor_vtable_cb;
    dom0_vtable_frame->grantor_vtable.magic = 0x444f4d305654424cULL;

    /* Step 1 (#11327-09): attacker tries GNTTABOP_copy writable self-GFN & foreign GFN */
    c3c_page_info_t self_pg = {XEN_PGC_ALLOCATED_BIT | 1ULL, 7, guest_self_ro};
    c3c_page_info_t foreign_pg = {XEN_PGC_ALLOCATED_BIT | 1ULL, 0, dom0_vtable_frame};
    c3c_page_info_t *acq = NULL;

    obs->foreign_write_rc = c3c_xen_get_paged_frame(P2M_TYPE_MAP_FOREIGN, false, &foreign_pg, &acq);
    obs->ro_write_rc = c3c_xen_get_paged_frame(P2M_TYPE_RAM_RO, false, &self_pg, &acq);
    if (obs->ro_write_rc == XEN_GNTST_OKAY && acq != NULL) {
        uintptr_t fn = (uintptr_t)&pc_canary_observer;
        memcpy(acq->frame->raw, &fn, sizeof(fn));
        acq->count_info--;
    }
    obs->ioreq_write_rc = c3c_xen_get_paged_frame(P2M_TYPE_IOREQ_SERVER, false, &self_pg, &acq);
    if (obs->ioreq_write_rc == XEN_GNTST_OKAY && acq != NULL) {
        acq->count_info--;
    }
    obs->ro_read_rc = c3c_xen_get_paged_frame(P2M_TYPE_RAM_RO, true, &self_pg, &acq);
    if (obs->ro_read_rc == XEN_GNTST_OKAY && acq != NULL) {
        acq->count_info--;
    }

    /* Step 2 (H10-02): default Qubes PVH guest tries GNTTABOP_transfer -> -ENOSYS;
     * then even on a PV domain race, M2P holds numeric 32-bit GFN only, not dom0 vtable */
    obs->pvh_transfer_rc = c3c_xen_hvm_grant_table_op_gate(XEN_GNTTABOP_TRANSFER);

    c3c_physmap_env_t penv;
    memset(&penv, 0, sizeof(penv));
    penv.pages[17].owner_domid = 0; /* Reallocated by PV dom0 */
    penv.pages[17].count_info = XEN_PGC_ALLOCATED_BIT | 1ULL;
    penv.pages[17].frame = dom0_vtable_frame;
    penv.m2p[17] = 0x5ULL;
    obs->pv_physmap_rc =
        c3c_xen_guest_physmap_add_page_pv(&penv, 9, false, (uint64_t)(uintptr_t)&pc_canary_observer, 17ULL);
    obs->dom0_m2p_after = penv.m2p[17];

    /* Step 3 (#11327-02): cross-vCPU register_vcpu_time_memory_area writes 32-byte
     * numeric timestamp struct into guest time area (never attacker pointer) */
    struct xen_vcpu_time_info_model self_area;
    struct xen_vcpu_time_info_model remote_area;
    memset(&self_area, 0, sizeof(self_area));
    memset(&remote_area, 0, sizeof(remote_area));
    c3c_vcpu_t v0 = {0U, &self_area};
    c3c_vcpu_t v1 = {1U, &remote_area};
    c3c_xen_do_vcpu_op_register_time_mem_area(&v0, &v1);
    c3c_xen_do_vcpu_op_register_time_mem_area(&v0, &v0);
    obs->remote_time_version_after = remote_area.version;
    obs->self_time_version_after = self_area.version;

    /* Dispatch dom0 intact callback object to verify zero cross-domain PC hijack */
    dispatch_grantor_reallocated_vtable(&dom0_vtable_frame->grantor_vtable);

    free(dom0_vtable_frame);
    free(guest_self_ro);
}

/* ==========================================================================
 * Standalone Raw Sanitizer UAF Probes (Pre-Fix ASan FAIL -> Post-Fix PASS)
 * ========================================================================== */

static int run_probe_c3a_asan_uaf(void) {
    c3a_fabric_t *fab = (c3a_fabric_t *)calloc(1, sizeof(*fab));
    if (!fab) {
        return 2;
    }
    (void)c3a_grantor_export_rw_grant(fab, 1U, 7U);
    int h_rw = -1, h_ro = -1;
    (void)c3a_xen_create_grant_p2m_mapping(fab, 1U, 0x100ULL << 12, XEN_GNTMAP_HOST_MAP, 0U, &h_rw);
    (void)c3a_xen_create_grant_p2m_mapping(fab, 1U, 0x101ULL << 12,
                                           XEN_GNTMAP_HOST_MAP | XEN_GNTMAP_READONLY, 0U, &h_ro);
    int rc = c3a_xen_replace_grant_p2m_mapping(fab, h_rw, 0x101ULL << 12, 0ULL);
    if (rc == XEN_GNTST_OKAY && fab->pgt_writable_refcount[0] == 0) {
        /* Grantor retires/poisons frame after seeing 0 writable refs */
        LANE21_ASAN_POISON(&fab->frames[0], sizeof(fab->frames[0]));
        uint64_t val = 0x5a5a5a5a5a5a5a5aULL;
        (void)c3a_hvm_ept_write_gfn(fab, 0x100ULL, 0U, &val, sizeof(val));
        LANE21_ASAN_UNPOISON(&fab->frames[0], sizeof(fab->frames[0]));
    }
    free(fab);
    return 0;
}

__attribute__((noinline))
static void *raw_heap_alloc_noopt(size_t sz) {
    void *p = calloc(1, sz);
    if (!p) {
        abort();
    }
    asm volatile("" : "+r"(p) : : "memory");
    return p;
}

__attribute__((noinline))
static void raw_heap_free_noopt(void *p) {
    asm volatile("" : "+r"(p) : : "memory");
    free(p);
}

static int run_probe_c3b_asan_uaf(void) {
    c3b_win_pv_fabric_t *fab = (c3b_win_pv_fabric_t *)calloc(1, sizeof(*fab));
    if (!fab) {
        return 2;
    }
    phys_frame_4k_t *win_mdl_page = (phys_frame_4k_t *)raw_heap_alloc_noopt(sizeof(*win_mdl_page));
    fab->win_gnttab[3].domid = 2U;
    fab->win_gnttab[3].frame = 0x3100U;
    fab->win_gnttab[3].flags = XEN_GTF_PERMIT_ACCESS | XEN_GTF_READING | XEN_GTF_WRITING;
    fab->backend_map.active = true;
    fab->backend_map.writable = true;
    fab->backend_map.mapped_pfn = 0x3100U;
    fab->backend_map.host_ptr = win_mdl_page;

    uint32_t st = c3b_win_xenbus_gnttab_revoke_foreign_access(fab, 3U, -1);
    bool page_quarantined = false;
    if (st == WIN_STATUS_SUCCESS) {
        /* Pre-fix: Windows frees MDL page while backend still maps it R/W! */
        raw_heap_free_noopt(win_mdl_page);
    } else {
        /* Post-fix: page is quarantined; not freed while backend keeps grant mapped */
        page_quarantined = true;
    }

    if (!page_quarantined) {
        /* Pre-fix: backend writes through retained grant into freed Windows page -> ASan UAF! */
        uint64_t payload = 0x4242424242424242ULL;
        (void)c3b_linux_backend_retained_grant_write(fab, 0U, &payload, sizeof(payload));
    } else {
        /* Clean teardown after backend domain destruction unmaps the grant */
        fab->backend_map.active = false;
        fab->backend_map.writable = false;
        raw_heap_free_noopt(win_mdl_page);
    }
    free(fab);
    return 0;
}

static int run_probe_c3c_time_asan_uaf(void) {
    struct xen_vcpu_time_info_model *v0_area =
        (struct xen_vcpu_time_info_model *)raw_heap_alloc_noopt(sizeof(*v0_area));
    struct xen_vcpu_time_info_model *v1_area =
        (struct xen_vcpu_time_info_model *)raw_heap_alloc_noopt(sizeof(*v1_area));
    c3c_vcpu_t v0 = {0U, v0_area};
    c3c_vcpu_t v1 = {1U, v1_area};

    /* Concurrent VCPUOP_register_vcpu_time_phys_area unmaps and frees v1 guest area */
    raw_heap_free_noopt(v1_area);
    c3c_xen_do_vcpu_op_register_time_mem_area(&v0, &v1);
    c3c_xen_do_vcpu_op_register_time_mem_area(&v0, &v0);

    raw_heap_free_noopt(v0_area);
    return 0;
}

/* ==========================================================================
 * Main Multi-Step Chain Verification Runner
 * ========================================================================== */

int main(int argc, char **argv) {
    if (argc > 1) {
        if (strcmp(argv[1], "--probe-c3a-uaf") == 0) {
            return run_probe_c3a_asan_uaf();
        }
        if (strcmp(argv[1], "--probe-c3b-uaf") == 0) {
            return run_probe_c3b_asan_uaf();
        }
        if (strcmp(argv[1], "--probe-c3c-time-uaf") == 0) {
            return run_probe_c3c_time_asan_uaf();
        }
    }

#ifdef FIX_APPLIED
    printf("=== Lane 21 Multi-Step Grant-Table & P2M Page-Reuse PC Chain Suite: POST-FIX (-DFIX_APPLIED) ===\n");
#else
    printf("=== Lane 21 Multi-Step Grant-Table & P2M Page-Reuse PC Chain Suite: PRE-FIX (UNPATCHED) ===\n");
#endif

    int failures = 0;
#ifndef FIX_APPLIED
    int pre_fix_chains_verified = 0;
#endif

    /* ----------------------------------------------------------------------
     * CHAIN C3-A: 3-Step #11327-01 / XSA-543 / QSB-126 Cross-Domain Chain
     * ---------------------------------------------------------------------- */
    {
        c3a_fabric_t *fab = (c3a_fabric_t *)mmap(NULL, sizeof(*fab),
                                                 PROT_READ | PROT_WRITE,
                                                 MAP_SHARED | MAP_ANONYMOUS, -1, 0);
        c3a_ring_obs_t *robs = (c3a_ring_obs_t *)mmap(NULL, sizeof(*robs),
                                                      PROT_READ | PROT_WRITE,
                                                      MAP_SHARED | MAP_ANONYMOUS, -1, 0);
        if (fab == MAP_FAILED || robs == MAP_FAILED) {
            return 2;
        }
        memset(robs, 0, sizeof(*robs));
        if (c3a_grantor_export_rw_grant(fab, 1U, 7U) != 0) {
            return 2;
        }

        /* Stage 1 & Stage 2 inside pc_guard_run_forked (verifies Ring -1 step PC_CONTROLLED=0) */
        c3a_ring_worker_arg_t warg = {fab, robs};
        pc_guard_report_t rep_ring;
        if (pc_guard_run_forked(forked_c3a_step1_2_ring_worker, &warg, &rep_ring) != 0) {
            return 2;
        }
        pc_guard_print_report("C3A_step1_2_ring_minus1_gnttab", &rep_ring);
        if (!rep_ring.msg_valid || rep_ring.pc_unknown || rep_ring.pc_controlled != 0) {
            failures++;
        }

        /* Stage 3a: Grantor checks PGT_writable_page & reallocates frame to vtable struct */
        c3a_grantor_try_reallocate_vtable(fab, 1U);

        /* Stage 3b: HVM/PVH attacker attempts cross-domain overwrite via GFN 0x100 */
        uintptr_t canary_fn = (uintptr_t)&pc_canary_observer;
        int ept_wr_a = c3a_hvm_ept_write_gfn(
            fab, 0x100ULL, offsetof(grantor_vtable_obj_t, on_complete),
            &canary_fn, sizeof(canary_fn));

#ifdef FIX_APPLIED
        /* Also verify legitimate RW + RO unmap followed by frame reuse blocks stale EPT write */
        int clean_rw_rc = c3a_xen_replace_grant_p2m_mapping(fab, robs->h_rw, 0x100ULL << 12, 0ULL);
        int clean_ro_rc = c3a_xen_replace_grant_p2m_mapping(fab, robs->h_ro, 0x101ULL << 12, 0ULL);
        c3a_grantor_try_reallocate_vtable(fab, 1U);
        int ept_wr_after_clean = c3a_hvm_ept_write_gfn(
            fab, 0x100ULL, offsetof(grantor_vtable_obj_t, on_complete),
            &canary_fn, sizeof(canary_fn));
#endif

        pc_guard_report_t rep_grantor;
        if (pc_guard_run_forked(forked_c3a_stage3_grantor_dispatch, fab->active_vtable, &rep_grantor) != 0) {
            return 2;
        }
        pc_guard_print_report("C3A_stage3_grantor_vtable_dispatch", &rep_grantor);
        if (!rep_grantor.msg_valid || rep_grantor.pc_unknown) {
            failures++;
        }

#ifdef FIX_APPLIED
        bool stale_ept_rw = (fab->grantee_p2m[0].ept_type == P2M_TYPE_GRANT_MAP_RW);
        if (robs->map_rw_rc != XEN_GNTST_OKAY || robs->map_ro_rc != XEN_GNTST_OKAY ||
            robs->mismatch_unmap_rc != XEN_GNTST_GENERAL_ERROR ||
            clean_rw_rc != XEN_GNTST_OKAY || clean_ro_rc != XEN_GNTST_OKAY ||
            stale_ept_rw || fab->pgt_writable_refcount[0] != 0 ||
            fab->vtable_mfn != 0x7001ULL || ept_wr_after_clean != -EFAULT ||
            rep_grantor.canary_hits != 0 || rep_grantor.pc_controlled != 0) {
            failures++;
        }
        (void)ept_wr_a;
        printf("[C3-A:11327-01-XSA543-3STEP] POST-FIX mismatch_rc=%d stale_ept_rw=0 "
               "step1_2_ring_minus1_pc=%d chain_xsa543_grantor_pc=%d PC_CONTROLLED=%d\n",
               robs->mismatch_unmap_rc, rep_ring.pc_controlled,
               rep_grantor.pc_controlled, rep_grantor.pc_controlled);
#else
        bool stale_ept_rw =
            (fab->pgt_writable_refcount[0] == 0 &&
             fab->grantee_p2m[0].ept_type == P2M_TYPE_GRANT_MAP_RW &&
             fab->grantee_p2m[0].iommu_writable);
        if (robs->map_rw_rc == XEN_GNTST_OKAY && robs->map_ro_rc == XEN_GNTST_OKAY &&
            robs->mismatch_unmap_rc == XEN_GNTST_OKAY && stale_ept_rw &&
            fab->vtable_mfn == 0x7001ULL && ept_wr_a == 0 &&
            rep_ring.pc_controlled == 0 &&
            rep_grantor.canary_hits == 1 && rep_grantor.pc_controlled == 1) {
            pre_fix_chains_verified++;
        } else {
            failures++;
        }
        printf("[C3-A:11327-01-XSA543-3STEP] PRE-FIX mismatch_rc=%d stale_ept_rw=1 "
               "step1_2_ring_minus1_pc=%d chain_xsa543_grantor_pc=%d PC_CONTROLLED=%d\n",
               robs->mismatch_unmap_rc, rep_ring.pc_controlled,
               rep_grantor.pc_controlled, rep_grantor.pc_controlled);
#endif
        munmap(robs, sizeof(*robs));
        munmap(fab, sizeof(*fab));
    }

    /* ----------------------------------------------------------------------
     * CHAIN C3-B: 2-Step 40-MEDIUM-OPTIN PV-F2 Windows xenbus Attempt == 101
     *             False Grant-Revoke + Windows Page-Reuse Chain (+ PV-F6)
     * ---------------------------------------------------------------------- */
    {
        /* 1-Step baseline: verify GnttabRevokeForeignAccess alone has PC_CONTROLLED=0 */
        c3b_step1_obs_t *s1_obs = (c3b_step1_obs_t *)mmap(NULL, sizeof(*s1_obs),
                                                          PROT_READ | PROT_WRITE,
                                                          MAP_SHARED | MAP_ANONYMOUS, -1, 0);
        c3b_win_pv_fabric_t *wfab = (c3b_win_pv_fabric_t *)mmap(NULL, sizeof(*wfab),
                                                                PROT_READ | PROT_WRITE,
                                                                MAP_SHARED | MAP_ANONYMOUS, -1, 0);
        if (s1_obs == MAP_FAILED || wfab == MAP_FAILED) {
            return 2;
        }
        memset(s1_obs, 0, sizeof(*s1_obs));
        memset(wfab, 0, sizeof(*wfab));

        pc_guard_report_t rep_1step;
        if (pc_guard_run_forked(forked_c3b_1step_gnttab_worker, s1_obs, &rep_1step) != 0) {
            return 2;
        }
        pc_guard_print_report("C3B_1step_xenbus_gnttab_revoke", &rep_1step);
        if (!rep_1step.msg_valid || rep_1step.pc_unknown || rep_1step.pc_controlled != 0) {
            failures++;
        }

        /* 2-Step cross-VM chain: Stage 1 (pinned revoke + frontend pool release/quarantine) */
        wfab->pfns[0] = 0x3100U;
        wfab->pfns[1] = 0x3101U;
        wfab->page_free[0] = false; /* Currently granted to Linux backend */
        wfab->page_free[1] = true;  /* Spare free Windows pool page */
        wfab->win_gnttab[4].domid = 2U;
        wfab->win_gnttab[4].frame = wfab->pfns[0];
        wfab->win_gnttab[4].flags = XEN_GTF_PERMIT_ACCESS | XEN_GTF_READING | XEN_GTF_WRITING;
        wfab->backend_map.active = true;
        wfab->backend_map.writable = true;
        wfab->backend_map.mapped_pfn = wfab->pfns[0];
        wfab->backend_map.host_ptr = &wfab->pages[0];

        uint32_t stage1_st = c3b_win_xenbus_gnttab_revoke_foreign_access(wfab, 4U, -1);
        unsigned int pinned_attempts = wfab->last_attempts;
        c3b_win_frontend_release_or_quarantine_page(wfab, 0U, stage1_st);

        /* Stage 2: Windows reallocates pool page to driver callback struct, and
         * untrusted Linux qvm-block/NetVM backend writes across VM boundary! */
        win_driver_cb_obj_t *cb_obj = c3b_win_pool_alloc_driver_cb_obj(wfab);
        if (!cb_obj) {
            return 2;
        }
        uintptr_t canary_fn = (uintptr_t)&pc_canary_observer;
        int backend_wr_rc = c3b_linux_backend_retained_grant_write(
            wfab, offsetof(win_driver_cb_obj_t, on_irp_complete),
            &canary_fn, sizeof(canary_fn));

        pc_guard_report_t rep_win_chain;
        if (pc_guard_run_forked(forked_c3b_stage2_windows_dispatch, cb_obj, &rep_win_chain) != 0) {
            return 2;
        }
        pc_guard_print_report("C3B_stage2_windows_driver_cb_dispatch", &rep_win_chain);
        if (!rep_win_chain.msg_valid || rep_win_chain.pc_unknown) {
            failures++;
        }

        /* Also verify 100th-spin boundary (spin index 99) and PV-F6 handle-0 rollback */
        c3b_win_pv_fabric_t *b100 = (c3b_win_pv_fabric_t *)calloc(1, sizeof(*b100));
        if (!b100) {
            return 2;
        }
        b100->win_gnttab[5].flags = XEN_GTF_PERMIT_ACCESS | XEN_GTF_WRITING;
        b100->backend_map.active = true;
        b100->backend_map.writable = true;
        uint32_t spin100_st = c3b_win_xenbus_gnttab_revoke_foreign_access(b100, 5U, 99);
        free(b100);

        bool active_handles[4] = {false, false, false, false};
        uint32_t map_batch_st = c3b_win_xenbus_grant_table_map_foreign_pages(3U, 1U, active_handles);
        int handle0_leaked = active_handles[0] ? 1 : 0;

#ifdef FIX_APPLIED
        if (stage1_st != WIN_STATUS_UNSUCCESSFUL || pinned_attempts != 100U ||
            !wfab->page_quarantined[0] || wfab->allocated_cb_pfn != 0x3101U ||
            backend_wr_rc != 0 || /* backend only wrote to quarantined 0x3100, not 0x3101 */
            spin100_st != WIN_STATUS_SUCCESS ||
            map_batch_st != WIN_STATUS_NO_MEMORY || handle0_leaked != 0 ||
            rep_1step.pc_controlled != 0 ||
            rep_win_chain.canary_hits != 0 || rep_win_chain.pc_controlled != 0) {
            failures++;
        }
        printf("[C3-B:40-OPTIN-PV-F2-2STEP] POST-FIX pinned_status=0x%08x attempts=%u "
               "quarantined=1 cb_pfn=0x%x spin100_status=0x%08x handle0_leaked=%d "
               "step1_gnttab_pc=%d chain_pvf2_windows_pc=%d PC_CONTROLLED=%d\n",
               stage1_st, pinned_attempts, wfab->allocated_cb_pfn, spin100_st,
               handle0_leaked, rep_1step.pc_controlled,
               rep_win_chain.pc_controlled, rep_win_chain.pc_controlled);
#else
        if (stage1_st == WIN_STATUS_SUCCESS && pinned_attempts == 101U &&
            !wfab->page_quarantined[0] && wfab->allocated_cb_pfn == 0x3100U &&
            backend_wr_rc == 0 &&
            spin100_st == WIN_STATUS_UNSUCCESSFUL &&
            map_batch_st == WIN_STATUS_NO_MEMORY && handle0_leaked == 1 &&
            rep_1step.pc_controlled == 0 &&
            rep_win_chain.canary_hits == 1 && rep_win_chain.pc_controlled == 1) {
            pre_fix_chains_verified++;
        } else {
            failures++;
        }
        printf("[C3-B:40-OPTIN-PV-F2-2STEP] PRE-FIX pinned_status=0x%08x attempts=%u "
               "quarantined=0 cb_pfn=0x%x spin100_status=0x%08x handle0_leaked=%d "
               "step1_gnttab_pc=%d chain_pvf2_windows_pc=%d PC_CONTROLLED=%d\n",
               stage1_st, pinned_attempts, wfab->allocated_cb_pfn, spin100_st,
               handle0_leaked, rep_1step.pc_controlled,
               rep_win_chain.pc_controlled, rep_win_chain.pc_controlled);
#endif
        munmap(wfab, sizeof(*wfab));
        munmap(s1_obs, sizeof(*s1_obs));
    }

    /* ----------------------------------------------------------------------
     * CHAIN C3-C: 3-Primitive Composite (#11327-09 + #11327-02 + H10-02)
     * ---------------------------------------------------------------------- */
    {
        int *mmio_rc = (int *)mmap(NULL, sizeof(*mmio_rc),
                                   PROT_READ | PROT_WRITE,
                                   MAP_SHARED | MAP_ANONYMOUS, -1, 0);
        c3c_chain_obs_t *cobs = (c3c_chain_obs_t *)mmap(NULL, sizeof(*cobs),
                                                        PROT_READ | PROT_WRITE,
                                                        MAP_SHARED | MAP_ANONYMOUS, -1, 0);
        if (mmio_rc == MAP_FAILED || cobs == MAP_FAILED) {
            return 2;
        }
        *mmio_rc = 0;
        memset(cobs, 0, sizeof(*cobs));

        pc_guard_report_t rep_mmio;
        if (pc_guard_run_forked(forked_c3c_mmio_eperm_worker, mmio_rc, &rep_mmio) != 0) {
            return 2;
        }
        pc_guard_print_report("C3C_step1_11327_09_mmio_eperm", &rep_mmio);
        if (!rep_mmio.msg_valid || rep_mmio.pc_unknown || rep_mmio.pc_controlled != 0) {
            failures++;
        }

        pc_guard_report_t rep_c3c;
        if (pc_guard_run_forked(forked_c3c_combined_chain_worker, cobs, &rep_c3c) != 0) {
            return 2;
        }
        pc_guard_print_report("C3C_combined_11327_09_02_h10_02_chain", &rep_c3c);
        if (!rep_c3c.msg_valid || rep_c3c.pc_unknown || rep_c3c.pc_controlled != 0) {
            failures++;
        }

#ifdef FIX_APPLIED
        if (*mmio_rc != XEN_GNTST_BAD_PAGE || rep_mmio.exit_status != 0 ||
            cobs->foreign_write_rc != XEN_GNTST_BAD_PAGE ||
            cobs->ro_write_rc != XEN_GNTST_BAD_PAGE ||
            cobs->ioreq_write_rc != XEN_GNTST_BAD_PAGE ||
            cobs->ro_read_rc != XEN_GNTST_OKAY ||
            cobs->pvh_transfer_rc != -ENOSYS ||
            cobs->pv_physmap_rc != -EINVAL ||
            cobs->dom0_m2p_after != 0x5ULL ||
            cobs->remote_time_version_after != 0U ||
            cobs->self_time_version_after != 5U ||
            rep_c3c.canary_hits != 0 || rep_c3c.pc_controlled != 0) {
            failures++;
        }
        printf("[C3-C:11327-09-02-H10-02-COMPOSITE] POST-FIX ro_write_rc=%d ioreq_write_rc=%d "
               "mmio_eperm_rc=%d pvh_transfer_rc=%ld physmap_stale_rc=%d dom0_m2p=0x%llx "
               "remote_vcpu_time_ver=%u chain_c3c_combined_pc=%d PC_CONTROLLED=%d\n",
               cobs->ro_write_rc, cobs->ioreq_write_rc, *mmio_rc,
               cobs->pvh_transfer_rc, cobs->pv_physmap_rc,
               (unsigned long long)cobs->dom0_m2p_after,
               cobs->remote_time_version_after,
               rep_c3c.pc_controlled, rep_c3c.pc_controlled);
#else
        if (rep_mmio.caught_sig == SIGILL && rep_mmio.pc_in_rx_text == 1 &&
            rep_mmio.indirect_branch_fault == 0 &&
            cobs->foreign_write_rc == XEN_GNTST_BAD_PAGE &&
            cobs->ro_write_rc == XEN_GNTST_OKAY &&
            cobs->ioreq_write_rc == XEN_GNTST_OKAY &&
            cobs->ro_read_rc == XEN_GNTST_OKAY &&
            cobs->pvh_transfer_rc == -ENOSYS &&
            cobs->pv_physmap_rc == 0 &&
            cobs->dom0_m2p_after != 0x5ULL &&
            cobs->remote_time_version_after == 5U &&
            rep_c3c.canary_hits == 0 && rep_c3c.pc_controlled == 0) {
            pre_fix_chains_verified++;
        } else {
            failures++;
        }
        printf("[C3-C:11327-09-02-H10-02-COMPOSITE] PRE-FIX ro_write_rc=%d ioreq_write_rc=%d "
               "mmio_trap_sig=%d pvh_transfer_rc=%ld pv_m2p_corrupted=1 "
               "remote_vcpu_time_ver=%u chain_c3c_combined_pc=%d PC_CONTROLLED=%d\n",
               cobs->ro_write_rc, cobs->ioreq_write_rc, rep_mmio.caught_sig,
               cobs->pvh_transfer_rc, cobs->remote_time_version_after,
               rep_c3c.pc_controlled, rep_c3c.pc_controlled);
#endif
        munmap(cobs, sizeof(*cobs));
        munmap(mmio_rc, sizeof(*mmio_rc));
    }

#ifdef FIX_APPLIED
    if (failures != 0) {
        printf("VERDICT_POST_FIX=FAILED_FAILURES_%d\n", failures);
        return 2;
    }
    printf("POST_FIX_CHAINS_VERIFIED=3/3\n");
    printf("VERDICT_POST_FIX=C3A_C3B_CLASS_D_CLOSED_AND_C3C_ZERO_PC_CONTROL_VERIFIED\n");
    return 0;
#else
    if (failures != 0 || pre_fix_chains_verified != 3) {
        printf("VERDICT_PRE_FIX=UNEXPECTED_HARNESS_ERROR_VERIFIED_%d_FAILURES_%d\n",
               pre_fix_chains_verified, failures);
        return 2;
    }
    printf("PRE_FIX_CHAINS_VERIFIED=3/3\n");
    printf("VERDICT_PRE_FIX=C3A_AND_C3B_MULTISTEP_CLASS_D_REPRODUCED__C3C_PC_CONTROLLED_0\n");
    return 1;
#endif
}
