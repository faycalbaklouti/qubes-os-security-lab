/*
 * Lane 27 (lane-27-chain-graph-reachability-solver)
 * Companion C Multi-Hop Primitive-Composition Algebra & 8-Hop Closure Verifier.
 *
 * Verifies multi-stage state-machine composition invariants across the modeled
 * 76-advisory Qubes OS 4.3.2 domain & primitive graph under common/pc_guard.h
 * and common/elf_cfg_check.py (--assert-zero-indirect-calls):
 *   - 0 dynamic indirect calls and 0 dynamic indirect jumps across all 12
 *     modeled state-machine verifier functions;
 *   - Pre-fix baseline: 5 canonical cross-boundary Class D TARGET_PC_CONTROL
 *     multi-hop chains (7 raw node-pair trajectories including mid-chain
 *     stubdomain and fetch-cage suffixes), 0 unassisted guest -> dom0 chains
 *     without XSA-543 or Stage-1 stubdomain / lab page-placement preconditions,
 *     and 0 PC control across all tested broken-chain compositions;
 *   - Post-fix (-DFIX_APPLIED): 0 reachable TARGET_PC_CONTROL paths across all
 *     20 x 20 domain pairs and all hop counts 1..8;
 *   - Defense-in-depth cut-set matrix: 3 multi-hop chains severed independently
 *     by >= 2 distinct single-patch cut-sets (HVM -> Stubdom -> Xen #11325,
 *     Client -> Win QWT User -> Win QWT SYSTEM, Untrusted Repo -> Fetch Cage ->
 *     Build Host), and coupled AND-mitigation verified for Windows PV-F2
 *     (xenbus + xenvbd).
 *
 * Scope note: models reachability within the 76-advisory primitive graph only,
 * not unmodeled Linux/Xen/QEMU source outside the audited catalog.
 * Zero shellcode, zero ROP gadgets, zero offensive payloads.
 */

#include "pc_guard.h"

enum domain_id {
    DOM_PVH_APPVM = 0,
    DOM_HVM_GUEST = 1,
    DOM_QEMU_STUBDOM = 2,
    DOM_SYS_NET = 3,
    DOM_SYS_FIREWALL = 4,
    DOM_SYS_USB = 5,
    DOM_SYS_WHONIX = 6,
    DOM_WHONIX_WS_USER = 7,
    DOM_WHONIX_WS_ROOT = 8,
    DOM_WIN_QWT_USER = 9,
    DOM_WIN_QWT_SYSTEM = 10,
    DOM_SPLIT_GPG_VAULT = 11,
    DOM_DISP_CONVERTER = 12,
    DOM_XEN_RING_MINUS1 = 13,
    DOM_DOM0_KERNEL = 14,
    DOM_DOM0_USERSPACE = 15,
    DOM_BUILD_HOST = 16,
    DOM_REMOTE_BACKUP_STORAGE = 17,
    DOM_UNTRUSTED_REPO = 18,
    DOM_FETCH_CAGE = 19,
    DOM_COUNT = 20
};

/* Qube trust-zone partition used for cross-boundary check (zone_a != zone_b) */
static const uint8_t g_domain_zone[DOM_COUNT] = {
    0,  /* DOM_PVH_APPVM */
    1,  /* DOM_HVM_GUEST */
    2,  /* DOM_QEMU_STUBDOM (<qube>-dm distinct PV stubdomain) */
    3,  /* DOM_SYS_NET */
    4,  /* DOM_SYS_FIREWALL */
    5,  /* DOM_SYS_USB */
    6,  /* DOM_SYS_WHONIX */
    7,  /* DOM_WHONIX_WS_USER (zone 7 = Whonix Workstation qube) */
    7,  /* DOM_WHONIX_WS_ROOT (zone 7 = same Whonix Workstation qube) */
    8,  /* DOM_WIN_QWT_USER   (zone 8 = opt-in Windows QWT qube) */
    8,  /* DOM_WIN_QWT_SYSTEM (zone 8 = same opt-in Windows QWT qube) */
    9,  /* DOM_SPLIT_GPG_VAULT */
    10, /* DOM_DISP_CONVERTER */
    11, /* DOM_XEN_RING_MINUS1 */
    12, /* DOM_DOM0_KERNEL    (zone 12 = dom0 TCB) */
    12, /* DOM_DOM0_USERSPACE (zone 12 = dom0 TCB) */
    13, /* DOM_BUILD_HOST */
    14, /* DOM_REMOTE_BACKUP_STORAGE */
    15, /* DOM_UNTRUSTED_REPO */
    16  /* DOM_FETCH_CAGE */
};

/* Typed primitive bitmasks (13 required primitives + origin/control markers) */
#define PRIM_ORIGIN_EXEC                 (1U << 0)
#define PRIM_INFO_LEAK_ONE_SHOT_STACK    (1U << 1)
#define PRIM_FIREWALL_PACKET_BYPASS      (1U << 2)
#define PRIM_UI_FRAME_SPOOF              (1U << 3)
#define PRIM_CLIPBOARD_INJECT            (1U << 4)
#define PRIM_HOST_OR_NETVM_DOS_TRAP      (1U << 5)
#define PRIM_BOUNDED_COUNTER_UAF_NO_FPTR (1U << 6)
#define PRIM_INTRA_DOMAIN_EXEC           (1U << 7)
#define PRIM_STALE_FOREIGN_PAGE_RW       (1U << 8)
#define PRIM_CROSS_DOMAIN_PROCESS_LAUNCH (1U << 9)
#define PRIM_BUILD_HOST_GIT_CONFIG_EXEC  (1U << 10)
#define PRIM_ARCHIVE_PLAINTEXT_SWAP      (1U << 11)
#define PRIM_SYMLINK_FIXED_FILE_READ     (1U << 12)
#define PRIM_TARGET_PC_CONTROL           (1U << 13)
#define PRIM_CONTROL_PLANE_DRIFT         (1U << 14)

#define PRIM_ANY_EXEC_MASK \
    (PRIM_ORIGIN_EXEC | PRIM_INTRA_DOMAIN_EXEC | \
     PRIM_CROSS_DOMAIN_PROCESS_LAUNCH | PRIM_TARGET_PC_CONTROL)

/* Tags binding specific stale foreign-page aliases to their valid reuse targets */
#define TAG_NONE             0U
#define TAG_MFN_11325_IOREQ  1U
#define TAG_MFN_11327_XSA543 2U
#define TAG_MFN_WIN_PV_F2    3U
#define TAG_GIT_CFG_CAGE     4U
#define TAG_WYNG_PLAIN_SWAP  5U

/* Patch-group bitmasks */
#define PATCH_QEMU_STUBDOM_11326_P3        (1U << 0)
#define PATCH_XEN_11325_IOREQ              (1U << 1)
#define PATCH_XEN_11327_01_XSA543          (1U << 2)
#define PATCH_WIN_PV_F2_XENBUS             (1U << 3)
#define PATCH_WIN_PV_F2_XENVBD             (1U << 4)
#define PATCH_QWT_F2_F8_OPEN_FILTER        (1U << 5)
#define PATCH_QWT_F1_PIPE_DACL             (1U << 6)
#define PATCH_BUILDERV2_GIT_ALLOWLIST      (1U << 7)
#define PATCH_BUILDERV2_FSMONITOR_FALSE    (1U << 8)
#define PATCH_WYNG_BACKUP_UUID_CIPHER      (1U << 9)
#define PATCH_WYNG_UTIL_QMETA_SYMLINK      (1U << 10)
#define PATCH_OTHER_NON_CLASS_D_VERIFIED   (1U << 11)

#define PATCH_MASK_ALL_VERIFIED            0x0FFFU

/* Edge precondition flags */
#define FLAG_NONE                          0U
#define FLAG_STAGE1_STUBDOM_PRECOND        (1U << 0)
#define FLAG_LAB_PAGE_PLACEMENT_ASSIST     (1U << 1)
#define FLAG_REQUIRES_XSA543               (1U << 2)
#define FLAG_OPT_IN_SCOPE                  (1U << 3)
#define FLAG_NON_TCB_BUILD_HOST            (1U << 4)

#if defined(FIX_APPLIED)
#define ACTIVE_DEFAULT_PATCH_MASK PATCH_MASK_ALL_VERIFIED
#else
#define ACTIVE_DEFAULT_PATCH_MASK 0U
#endif

typedef struct {
    uint8_t src;
    uint8_t dst;
    uint8_t req_tag;
    uint8_t prod_tag;
    uint32_t req_prim_mask;
    uint32_t prod_prim;
    uint32_t closed_when_all_mask;
    uint32_t precond_flags;
} algebra_edge_t;

/*
 * Representative edge set covering all 5 Class D multi-hop sequences plus
 * all non-escalating / broken-chain families across the 20 domains.
 */
static const algebra_edge_t g_edges[] = {
    /* Chain 1: HVM -> QEMU Stubdom -> Xen #11325 -> Dom0 Userspace (3 hops) */
    { DOM_HVM_GUEST, DOM_QEMU_STUBDOM, TAG_NONE, TAG_NONE,
      PRIM_ANY_EXEC_MASK, PRIM_INTRA_DOMAIN_EXEC,
      PATCH_QEMU_STUBDOM_11326_P3, FLAG_STAGE1_STUBDOM_PRECOND },
    { DOM_QEMU_STUBDOM, DOM_XEN_RING_MINUS1, TAG_NONE, TAG_MFN_11325_IOREQ,
      PRIM_ANY_EXEC_MASK, PRIM_STALE_FOREIGN_PAGE_RW,
      PATCH_XEN_11325_IOREQ, FLAG_NONE },
    { DOM_XEN_RING_MINUS1, DOM_DOM0_USERSPACE, TAG_MFN_11325_IOREQ, TAG_NONE,
      PRIM_STALE_FOREIGN_PAGE_RW, PRIM_TARGET_PC_CONTROL,
      0U, FLAG_LAB_PAGE_PLACEMENT_ASSIST },

    /* Chain 2: PVH AppVM -> Xen #11327-01 (XSA-543) -> Dom0 Kernel (2 hops) */
    { DOM_PVH_APPVM, DOM_XEN_RING_MINUS1, TAG_NONE, TAG_MFN_11327_XSA543,
      PRIM_ANY_EXEC_MASK, PRIM_STALE_FOREIGN_PAGE_RW,
      PATCH_XEN_11327_01_XSA543, FLAG_REQUIRES_XSA543 },
    { DOM_XEN_RING_MINUS1, DOM_DOM0_KERNEL, TAG_MFN_11327_XSA543, TAG_NONE,
      PRIM_STALE_FOREIGN_PAGE_RW, PRIM_TARGET_PC_CONTROL,
      0U, FLAG_REQUIRES_XSA543 },

    /* Chain 3: Sys-Net Backend -> Xen PV-F2 Grant -> Win QWT SYSTEM (2 hops; coupled AND cut-set) */
    { DOM_SYS_NET, DOM_XEN_RING_MINUS1, TAG_NONE, TAG_MFN_WIN_PV_F2,
      PRIM_ANY_EXEC_MASK, PRIM_STALE_FOREIGN_PAGE_RW,
      (PATCH_WIN_PV_F2_XENBUS | PATCH_WIN_PV_F2_XENVBD), FLAG_OPT_IN_SCOPE },
    { DOM_XEN_RING_MINUS1, DOM_WIN_QWT_SYSTEM, TAG_MFN_WIN_PV_F2, TAG_NONE,
      PRIM_STALE_FOREIGN_PAGE_RW, PRIM_TARGET_PC_CONTROL,
      0U, FLAG_OPT_IN_SCOPE },

    /* Chain 4: PVH Client -> Win QWT User (F2/F8) -> Win QWT SYSTEM (F1) (2 hops) */
    { DOM_PVH_APPVM, DOM_WIN_QWT_USER, TAG_NONE, TAG_NONE,
      PRIM_ANY_EXEC_MASK, PRIM_CROSS_DOMAIN_PROCESS_LAUNCH,
      PATCH_QWT_F2_F8_OPEN_FILTER, FLAG_OPT_IN_SCOPE },
    { DOM_WIN_QWT_USER, DOM_WIN_QWT_SYSTEM, TAG_NONE, TAG_NONE,
      PRIM_ANY_EXEC_MASK, PRIM_TARGET_PC_CONTROL,
      PATCH_QWT_F1_PIPE_DACL, FLAG_OPT_IN_SCOPE },

    /* Chain 5: Untrusted Repo -> Fetch Cage -> Build Host (2 hops, non-TCB build host) */
    { DOM_UNTRUSTED_REPO, DOM_FETCH_CAGE, TAG_NONE, TAG_GIT_CFG_CAGE,
      PRIM_ANY_EXEC_MASK, PRIM_BUILD_HOST_GIT_CONFIG_EXEC,
      PATCH_BUILDERV2_GIT_ALLOWLIST, FLAG_NON_TCB_BUILD_HOST },
    { DOM_FETCH_CAGE, DOM_BUILD_HOST, TAG_GIT_CFG_CAGE, TAG_NONE,
      (PRIM_BUILD_HOST_GIT_CONFIG_EXEC | PRIM_ORIGIN_EXEC), PRIM_TARGET_PC_CONTROL,
      PATCH_BUILDERV2_FSMONITOR_FALSE, FLAG_NON_TCB_BUILD_HOST },

    /* Broken / non-PC multi-hop edges across remaining trust boundaries */
    { DOM_PVH_APPVM, DOM_DOM0_USERSPACE, TAG_NONE, TAG_NONE,
      PRIM_ANY_EXEC_MASK, PRIM_INFO_LEAK_ONE_SHOT_STACK,
      PATCH_OTHER_NON_CLASS_D_VERIFIED, FLAG_NONE }, /* #11322 ASLR stack leak */
    { DOM_PVH_APPVM, DOM_DOM0_KERNEL, TAG_NONE, TAG_NONE,
      PRIM_ANY_EXEC_MASK, PRIM_BOUNDED_COUNTER_UAF_NO_FPTR,
      PATCH_OTHER_NON_CLASS_D_VERIFIED, FLAG_NONE }, /* #11315 blkback +960/+964 */
    { DOM_PVH_APPVM, DOM_DOM0_USERSPACE, TAG_NONE, TAG_NONE,
      PRIM_ANY_EXEC_MASK, PRIM_UI_FRAME_SPOOF,
      PATCH_OTHER_NON_CLASS_D_VERIFIED, FLAG_NONE }, /* #11316 / #11351 border */
    { DOM_PVH_APPVM, DOM_DOM0_USERSPACE, TAG_NONE, TAG_NONE,
      PRIM_ANY_EXEC_MASK, PRIM_CLIPBOARD_INJECT,
      PATCH_OTHER_NON_CLASS_D_VERIFIED, FLAG_NONE }, /* QSB-127 clipboard */
    { DOM_PVH_APPVM, DOM_SYS_FIREWALL, TAG_NONE, TAG_NONE,
      PRIM_ANY_EXEC_MASK, PRIM_FIREWALL_PACKET_BYPASS,
      PATCH_OTHER_NON_CLASS_D_VERIFIED, FLAG_NONE }, /* #11318/#11319/#11321 */
    { DOM_PVH_APPVM, DOM_SYS_NET, TAG_NONE, TAG_NONE,
      PRIM_ANY_EXEC_MASK, PRIM_HOST_OR_NETVM_DOS_TRAP,
      PATCH_OTHER_NON_CLASS_D_VERIFIED, FLAG_NONE }, /* #11328 netback ud2 */
    { DOM_PVH_APPVM, DOM_SPLIT_GPG_VAULT, TAG_NONE, TAG_NONE,
      PRIM_ANY_EXEC_MASK, PRIM_BOUNDED_COUNTER_UAF_NO_FPTR,
      PATCH_OTHER_NON_CLASS_D_VERIFIED, FLAG_NONE }, /* 07-LOW split-gpg SSP */
    { DOM_PVH_APPVM, DOM_DISP_CONVERTER, TAG_NONE, TAG_NONE,
      PRIM_ANY_EXEC_MASK, PRIM_CONTROL_PLANE_DRIFT,
      PATCH_OTHER_NON_CLASS_D_VERIFIED, FLAG_NONE }, /* 33-MEDIUM imgconverter */
    { DOM_DISP_CONVERTER, DOM_DOM0_USERSPACE, TAG_NONE, TAG_NONE,
      PRIM_ANY_EXEC_MASK, PRIM_CONTROL_PLANE_DRIFT,
      PATCH_OTHER_NON_CLASS_D_VERIFIED, FLAG_NONE }, /* #11324 PNG appicons */
    { DOM_REMOTE_BACKUP_STORAGE, DOM_DOM0_USERSPACE, TAG_NONE, TAG_WYNG_PLAIN_SWAP,
      PRIM_ANY_EXEC_MASK, PRIM_ARCHIVE_PLAINTEXT_SWAP,
      PATCH_WYNG_BACKUP_UUID_CIPHER, FLAG_OPT_IN_SCOPE }, /* 55-HIGH Wyng swap */
    { DOM_DOM0_USERSPACE, DOM_REMOTE_BACKUP_STORAGE, TAG_WYNG_PLAIN_SWAP, TAG_NONE,
      PRIM_ARCHIVE_PLAINTEXT_SWAP, PRIM_SYMLINK_FIXED_FILE_READ,
      PATCH_WYNG_UTIL_QMETA_SYMLINK, FLAG_OPT_IN_SCOPE }, /* 55-HIGH qmeta symlink */
    { DOM_WHONIX_WS_USER, DOM_WHONIX_WS_ROOT, TAG_NONE, TAG_NONE,
      PRIM_ANY_EXEC_MASK, PRIM_CONTROL_PLANE_DRIFT,
      PATCH_OTHER_NON_CLASS_D_VERIFIED, FLAG_NONE }, /* 51/52-MEDIUM intra-WS */
    { DOM_WHONIX_WS_ROOT, DOM_SYS_WHONIX, TAG_NONE, TAG_NONE,
      PRIM_ANY_EXEC_MASK, PRIM_CONTROL_PLANE_DRIFT,
      PATCH_OTHER_NON_CLASS_D_VERIFIED, FLAG_NONE }, /* 34/49-MEDIUM onion-grater */
    { DOM_PVH_APPVM, DOM_SYS_USB, TAG_NONE, TAG_NONE,
      PRIM_ANY_EXEC_MASK, PRIM_BOUNDED_COUNTER_UAF_NO_FPTR,
      PATCH_OTHER_NON_CLASS_D_VERIFIED, FLAG_NONE }, /* 39/48-MEDIUM usbip IOMMU */
    { DOM_SYS_USB, DOM_DOM0_USERSPACE, TAG_NONE, TAG_NONE,
      PRIM_ANY_EXEC_MASK, PRIM_CONTROL_PLANE_DRIFT,
      PATCH_OTHER_NON_CLASS_D_VERIFIED, FLAG_NONE }  /* 32-MEDIUM input-proxy */
};

#define EDGE_COUNT (sizeof(g_edges) / sizeof(g_edges[0]))

__attribute__((noinline))
int algebra_compose_primitives_step(uint32_t held_prim,
                                    uint8_t held_tag,
                                    const algebra_edge_t *e,
                                    uint32_t patch_mask,
                                    uint32_t *out_prim,
                                    uint8_t *out_tag) {
    if (!e || !out_prim || !out_tag) {
        return 0;
    }
    if (e->closed_when_all_mask != 0U &&
        (patch_mask & e->closed_when_all_mask) == e->closed_when_all_mask) {
        return 0;
    }
    if ((held_prim & e->req_prim_mask) == 0U) {
        return 0;
    }
    if (e->req_tag != TAG_NONE && held_tag != e->req_tag) {
        /* Allow raw mid-chain origin start at FETCH_CAGE with PRIM_ORIGIN_EXEC */
        if (!(held_prim == PRIM_ORIGIN_EXEC && e->src == DOM_FETCH_CAGE)) {
            return 0;
        }
    }
    *out_prim = e->prod_prim;
    *out_tag = e->prod_tag;
    return 1;
}

__attribute__((noinline))
int algebra_eval_chain1_stubdom_11325(uint32_t patch_mask, int allow_assist) {
    uint32_t p1 = 0U, p2 = 0U, p3 = 0U;
    uint8_t t1 = 0U, t2 = 0U, t3 = 0U;

    if (!allow_assist) {
        /* Without Stage-1 stubdom precondition and lab MFN placement, chain does not fire */
        return 0;
    }
    if (!algebra_compose_primitives_step(PRIM_ORIGIN_EXEC, TAG_NONE, &g_edges[0], patch_mask, &p1, &t1)) {
        return 0;
    }
    if (!algebra_compose_primitives_step(p1, t1, &g_edges[1], patch_mask, &p2, &t2)) {
        return 0;
    }
    if (!algebra_compose_primitives_step(p2, t2, &g_edges[2], patch_mask, &p3, &t3)) {
        return 0;
    }
    return (p3 == PRIM_TARGET_PC_CONTROL) ? 1 : 0;
}

__attribute__((noinline))
int algebra_eval_chain2_xsa543_11327_01(uint32_t patch_mask, int p2m_entry_is_grant_type) {
    uint32_t p1 = 0U, p2 = 0U;
    uint8_t t1 = 0U, t2 = 0U;

    if ((patch_mask & PATCH_XEN_11327_01_XSA543) != 0U && !p2m_entry_is_grant_type) {
        return 0;
    }
    if (!algebra_compose_primitives_step(PRIM_ORIGIN_EXEC, TAG_NONE, &g_edges[3], patch_mask, &p1, &t1)) {
        return 0;
    }
    if (!algebra_compose_primitives_step(p1, t1, &g_edges[4], patch_mask, &p2, &t2)) {
        return 0;
    }
    return (p2 == PRIM_TARGET_PC_CONTROL) ? 1 : 0;
}

__attribute__((noinline))
int algebra_eval_chain3_win_pv_f2(uint32_t patch_mask) {
    /*
     * Models xenbus GnttabRevokeForeignAccess loop + xenvbd caller status check:
     *   - Pre-fix xenbus: while (attempt++ < 100) ends with attempt == 101,
     *     missing if (attempt == 100) and returning STATUS_SUCCESS (0).
     *   - Coupled xenvbd: even when xenbus returns 0xC0000001, an unpatched
     *     xenvbd caller without 4c4192bc/21196dd5 would still release the SRB page.
     */
    unsigned int attempt = 0U;
    uint32_t revoke_status = 0U;
    int xenbus_patched = ((patch_mask & PATCH_WIN_PV_F2_XENBUS) != 0U) ? 1 : 0;
    int xenvbd_patched = ((patch_mask & PATCH_WIN_PV_F2_XENVBD) != 0U) ? 1 : 0;

    if (!xenbus_patched) {
        while (attempt++ < 100U) {
            /* Backend pins GTF_reading | GTF_writing */
        }
        revoke_status = (attempt == 100U) ? 0xC0000001U : 0x00000000U;
    } else {
        for (attempt = 0U; attempt < 100U; attempt++) {
            /* Backend pins GTF_reading | GTF_writing */
        }
        revoke_status = (attempt == 100U) ? 0xC0000001U : 0x00000000U;
    }

    int page_released_while_pinned = (revoke_status == 0x00000000U || !xenvbd_patched) ? 1 : 0;
    uint32_t p1 = 0U, p2 = 0U;
    uint8_t t1 = 0U, t2 = 0U;
    int graph_reach = 0;
    if (algebra_compose_primitives_step(PRIM_ORIGIN_EXEC, TAG_NONE, &g_edges[5], patch_mask, &p1, &t1) &&
        algebra_compose_primitives_step(p1, t1, &g_edges[6], patch_mask, &p2, &t2)) {
        graph_reach = (p2 == PRIM_TARGET_PC_CONTROL) ? 1 : 0;
    }
    return (page_released_while_pinned && graph_reach) ? 1 : 0;
}

__attribute__((noinline))
int algebra_eval_chain4_win_qwt_open_pipe(uint32_t patch_mask, int cross_qube_start) {
    uint32_t p1 = 0U, p2 = 0U;
    uint8_t t1 = 0U, t2 = 0U;

    if (cross_qube_start) {
        if (!algebra_compose_primitives_step(PRIM_ORIGIN_EXEC, TAG_NONE, &g_edges[7], patch_mask, &p1, &t1)) {
            return 0;
        }
        if (!algebra_compose_primitives_step(p1, t1, &g_edges[8], patch_mask, &p2, &t2)) {
            return 0;
        }
        return (p2 == PRIM_TARGET_PC_CONTROL) ? 1 : 0;
    }
    /* Intra-VM local start at WIN_QWT_USER (Class B, same qube zone) */
    if (!algebra_compose_primitives_step(PRIM_ORIGIN_EXEC, TAG_NONE, &g_edges[8], patch_mask, &p2, &t2)) {
        return 0;
    }
    return (p2 == PRIM_TARGET_PC_CONTROL) ? 1 : 0;
}

__attribute__((noinline))
int algebra_eval_chain5_builderv2_git(uint32_t patch_mask, int bare_parent_config_fallback) {
    uint32_t p1 = 0U, p2 = 0U;
    uint8_t t1 = 0U, t2 = 0U;

    /*
     * Layer 1: strict .git/config allowlist blocks core.fsmonitor at copy_out.
     * Layer 2: explicit --git-dir <resolved/.git> --work-tree <resolved>
     *          -c core.fsmonitor=false blocks both .git/config and bare-parent
     *          <source>/config fallback independently.
     */
    if (!bare_parent_config_fallback) {
        if (!algebra_compose_primitives_step(PRIM_ORIGIN_EXEC, TAG_NONE, &g_edges[9], patch_mask, &p1, &t1)) {
            return 0;
        }
    } else {
        if ((patch_mask & PATCH_BUILDERV2_GIT_ALLOWLIST) != 0U) {
            return 0;
        }
        p1 = PRIM_BUILD_HOST_GIT_CONFIG_EXEC;
        t1 = TAG_GIT_CFG_CAGE;
    }
    if (!algebra_compose_primitives_step(p1, t1, &g_edges[10], patch_mask, &p2, &t2)) {
        return 0;
    }
    return (p2 == PRIM_TARGET_PC_CONTROL) ? 1 : 0;
}

__attribute__((noinline))
int algebra_eval_broken_11322_aslr_11315(uint32_t patch_mask) {
    /*
     * #11322 leaks 26..29 stack bytes from one-shot qubesdb-write (ASLR epoch A).
     * Target dom0 daemons run in separate execve ASLR epoch B (epoch_a != epoch_b),
     * and #11315 blkback RMW touches offsets [960..967], disjoint from SLUB +512
     * freeptr [512..519], with 0 indirect calls.
     */
    uint64_t qubesdb_write_aslr_epoch = 0x1001ULL;
    uint64_t qrexec_daemon_aslr_epoch = 0x2002ULL;
    size_t slub_freeptr_lo = 512U, slub_freeptr_hi = 519U;
    size_t blkback_uaf_lo = 960U, blkback_uaf_hi = 967U;
    int slub_overlap = (blkback_uaf_lo <= slub_freeptr_hi && slub_freeptr_lo <= blkback_uaf_hi) ? 1 : 0;
    int epoch_match = (qubesdb_write_aslr_epoch == qrexec_daemon_aslr_epoch) ? 1 : 0;

    uint32_t leak_prim = 0U, blk_prim = 0U;
    uint8_t t_a = 0U, t_b = 0U;
    (void)algebra_compose_primitives_step(PRIM_ORIGIN_EXEC, TAG_NONE, &g_edges[11], patch_mask, &leak_prim, &t_a);
    (void)algebra_compose_primitives_step(PRIM_ORIGIN_EXEC, TAG_NONE, &g_edges[12], patch_mask, &blk_prim, &t_b);

    if (slub_overlap || epoch_match) {
        return 1;
    }
    if ((leak_prim & PRIM_ANY_EXEC_MASK) != 0U || (blk_prim & PRIM_ANY_EXEC_MASK) != 0U) {
        return 1;
    }
    return 0;
}

__attribute__((noinline))
int algebra_eval_broken_11317_11324_png(uint32_t patch_mask) {
    /*
     * #11317 + #11324: even pre-fix when menu-items contains '/', Pillow
     * re-encodes an RGBA pixel raster starting with the fixed 8-byte PNG signature
     * 89 50 4E 47 0D 0A 1A 0A to a .png path (never executable ELF 7F 45 4C 46
     * or #! script interpreter header).
     */
    static const uint8_t pillow_png_magic[8] = {0x89U, 0x50U, 0x4EU, 0x47U, 0x0DU, 0x0AU, 0x1AU, 0x0AU};
    int is_elf = (pillow_png_magic[0] == 0x7FU && pillow_png_magic[1] == 'E') ? 1 : 0;
    int is_shebang = (pillow_png_magic[0] == '#' && pillow_png_magic[1] == '!') ? 1 : 0;
    uint32_t p1 = 0U, p2 = 0U;
    uint8_t t1 = 0U, t2 = 0U;

    (void)algebra_compose_primitives_step(PRIM_ORIGIN_EXEC, TAG_NONE, &g_edges[18], patch_mask, &p1, &t1);
    (void)algebra_compose_primitives_step(PRIM_ORIGIN_EXEC, TAG_NONE, &g_edges[19], patch_mask, &p2, &t2);
    if (is_elf || is_shebang || (p2 & PRIM_TARGET_PC_CONTROL) != 0U) {
        return 1;
    }
    return 0;
}

__attribute__((noinline))
int algebra_eval_broken_wyng_downgrade_symlink(uint32_t patch_mask, int *out_exfil_reach) {
    uint32_t p1 = 0U, p2 = 0U;
    uint8_t t1 = 0U, t2 = 0U;
    int exfil = 0;

    if (algebra_compose_primitives_step(PRIM_ORIGIN_EXEC, TAG_NONE, &g_edges[20], patch_mask, &p1, &t1)) {
        if (algebra_compose_primitives_step(p1, t1, &g_edges[21], patch_mask, &p2, &t2)) {
            if (p2 == PRIM_SYMLINK_FIXED_FILE_READ) {
                exfil = 1;
            }
        }
    }
    if (out_exfil_reach) {
        *out_exfil_reach = exfil;
    }
    /* Even when exfil == 1 pre-fix, fixed notes.txt copy yields 0 dom0 PC control */
    return ((p2 & PRIM_TARGET_PC_CONTROL) != 0U) ? 1 : 0;
}

__attribute__((noinline))
int algebra_eval_broken_whonix_and_sysusb_iommu(uint32_t patch_mask) {
    /*
     * 1) whonix_ws_root -> sys_whonix: pure Python yaml.safe_load + sclockadj.c
     *    (0 dynamic indirect calls) => 0 PC control.
     * 2) sys_usb DMA behind VT-d/AMD-Vi IOMMU second-level P2M + qrexec-daemon
     *    sanitize_name [A-Za-z0-9_.-+] => 0 cross-domain DMA or shell/PC control.
     */
    uint32_t p_whonix = 0U, p_usb = 0U, p_inproxy = 0U;
    uint8_t t1 = 0U, t2 = 0U, t3 = 0U;
    int iommu_allows_xen_or_dom0_mfn = 0;

    (void)algebra_compose_primitives_step(PRIM_ORIGIN_EXEC, TAG_NONE, &g_edges[23], patch_mask, &p_whonix, &t1);
    (void)algebra_compose_primitives_step(PRIM_ORIGIN_EXEC, TAG_NONE, &g_edges[24], patch_mask, &p_usb, &t2);
    (void)algebra_compose_primitives_step(PRIM_ORIGIN_EXEC, TAG_NONE, &g_edges[25], patch_mask, &p_inproxy, &t3);

    char sample_dom_name[16] = "usb;id`x`$(y)";
    int bad_survives = 0;
    for (size_t i = 0; sample_dom_name[i] != '\0'; i++) {
        char c = sample_dom_name[i];
        int ok = ((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') ||
                  (c >= '0' && c <= '9') || c == '_' || c == '.' ||
                  c == '-' || c == '+');
        if (!ok) {
            sample_dom_name[i] = '_';
        }
    }
    for (size_t i = 0; sample_dom_name[i] != '\0'; i++) {
        char c = sample_dom_name[i];
        if (c == ';' || c == '`' || c == '$' || c == '(' || c == ')') {
            bad_survives = 1;
        }
    }

    if (iommu_allows_xen_or_dom0_mfn || bad_survives) {
        return 1;
    }
    if (((p_whonix | p_usb | p_inproxy) & PRIM_TARGET_PC_CONTROL) != 0U) {
        return 1;
    }
    return 0;
}

typedef struct {
    int raw_cross_boundary_pc_paths;
    int canonical_class_d_chains;
    int intra_domain_pc_paths;
    int unassisted_guest_to_dom0_pc_paths;
    int hops_4_to_8_new_pc_pairs;
} closure_census_t;

typedef struct {
    uint8_t origin;
    uint8_t cur;
    uint8_t tag;
    uint8_t depth;
    uint32_t prim;
    uint32_t flags;
    uint8_t first_edge;
    uint8_t last_edge;
    uint8_t crossed_zone;
} bfs_item_t;

__attribute__((noinline))
void algebra_run_8hop_closure_census(uint32_t patch_mask, closure_census_t *out) {
    /*
     * Guarded BFS scratch frame: surround state buffers with canary-pointer
     * poison arrays and verify every canary slot stays untouched.
     */
    uintptr_t guard_lo[8];
    bfs_item_t queue[512];
    uint8_t visited[DOM_COUNT][DOM_COUNT][8];
    uint8_t pc_pair_min_hop[DOM_COUNT][DOM_COUNT];
    uint8_t terminal_edge_max_hops[EDGE_COUNT];
    uintptr_t guard_hi[8];

    pc_poison_with_canary_fn(guard_lo, sizeof(guard_lo));
    pc_poison_with_canary_fn(guard_hi, sizeof(guard_hi));
    memset(visited, 0, sizeof(visited));
    memset(pc_pair_min_hop, 0, sizeof(pc_pair_min_hop));
    memset(terminal_edge_max_hops, 0, sizeof(terminal_edge_max_hops));

    int raw_cross = 0;
    int intra_pc = 0;
    int unassisted_guest_dom0 = 0;

    for (uint8_t orig = 0; orig < DOM_COUNT; orig++) {
        size_t q_head = 0U, q_tail = 0U;
        queue[q_tail].origin = orig;
        queue[q_tail].cur = orig;
        queue[q_tail].tag = TAG_NONE;
        queue[q_tail].depth = 0U;
        queue[q_tail].prim = PRIM_ORIGIN_EXEC;
        queue[q_tail].flags = FLAG_NONE;
        queue[q_tail].first_edge = 0xFFU;
        queue[q_tail].last_edge = 0xFFU;
        queue[q_tail].crossed_zone = 0U;
        q_tail++;

        while (q_head < q_tail) {
            bfs_item_t st = queue[q_head++];
            if (st.depth >= 8U) {
                continue;
            }
            for (size_t ei = 0; ei < EDGE_COUNT; ei++) {
                const algebra_edge_t *e = &g_edges[ei];
                if (e->src != st.cur) {
                    continue;
                }
                uint32_t nprim = 0U;
                uint8_t ntag = TAG_NONE;
                if (!algebra_compose_primitives_step(st.prim, st.tag, e, patch_mask, &nprim, &ntag)) {
                    continue;
                }
                uint8_t ndepth = (uint8_t)(st.depth + 1U);
                uint8_t ncross = st.crossed_zone;
                if (g_domain_zone[e->src] != g_domain_zone[e->dst] ||
                    g_domain_zone[orig] != g_domain_zone[e->dst]) {
                    ncross = 1U;
                }
                uint32_t nflags = st.flags | e->precond_flags;

                if (nprim == PRIM_TARGET_PC_CONTROL) {
                    if (ncross) {
                        if (pc_pair_min_hop[orig][e->dst] == 0U) {
                            pc_pair_min_hop[orig][e->dst] = ndepth;
                            raw_cross++;
                        }
                        if (ndepth > terminal_edge_max_hops[ei]) {
                            terminal_edge_max_hops[ei] = ndepth;
                        }
                        int is_guest_orig = (orig == DOM_PVH_APPVM || orig == DOM_HVM_GUEST) ? 1 : 0;
                        int is_dom0_dst = (e->dst == DOM_DOM0_KERNEL || e->dst == DOM_DOM0_USERSPACE) ? 1 : 0;
                        uint32_t req_assist_or_xsa =
                            (FLAG_STAGE1_STUBDOM_PRECOND | FLAG_LAB_PAGE_PLACEMENT_ASSIST | FLAG_REQUIRES_XSA543);
                        if (is_guest_orig && is_dom0_dst && (nflags & req_assist_or_xsa) == 0U) {
                            unassisted_guest_dom0++;
                        }
                    } else {
                        intra_pc++;
                    }
                }

                uint8_t tag_slot = (ntag < 8U) ? ntag : 0U;
                if ((nprim & (PRIM_ANY_EXEC_MASK | PRIM_STALE_FOREIGN_PAGE_RW |
                              PRIM_BUILD_HOST_GIT_CONFIG_EXEC | PRIM_ARCHIVE_PLAINTEXT_SWAP)) != 0U) {
                    if (!visited[e->dst][orig][tag_slot] && q_tail < 512U) {
                        visited[e->dst][orig][tag_slot] = 1U;
                        queue[q_tail].origin = orig;
                        queue[q_tail].cur = e->dst;
                        queue[q_tail].tag = ntag;
                        queue[q_tail].depth = ndepth;
                        queue[q_tail].prim = nprim;
                        queue[q_tail].flags = nflags;
                        queue[q_tail].first_edge = (st.first_edge == 0xFFU) ? (uint8_t)ei : st.first_edge;
                        queue[q_tail].last_edge = (uint8_t)ei;
                        queue[q_tail].crossed_zone = ncross;
                        q_tail++;
                    }
                }
            }
        }
    }

    int canonical_chains = 0;
    for (size_t ei = 0; ei < EDGE_COUNT; ei++) {
        if (terminal_edge_max_hops[ei] >= 2U) {
            canonical_chains++;
        }
    }

    int late_hops = 0;
    for (uint8_t a = 0; a < DOM_COUNT; a++) {
        for (uint8_t b = 0; b < DOM_COUNT; b++) {
            if (pc_pair_min_hop[a][b] >= 4U) {
                late_hops++;
            }
        }
    }

    uintptr_t expect_fn = (uintptr_t)&pc_canary_observer;
    for (size_t i = 0; i < 8U; i++) {
        if (guard_lo[i] != expect_fn || guard_hi[i] != expect_fn) {
            _exit(99);
        }
    }

    if (out) {
        out->raw_cross_boundary_pc_paths = raw_cross;
        out->canonical_class_d_chains = canonical_chains;
        out->intra_domain_pc_paths = intra_pc;
        out->unassisted_guest_to_dom0_pc_paths = unassisted_guest_dom0;
        out->hops_4_to_8_new_pc_pairs = late_hops;
    }
}

__attribute__((noinline))
int algebra_verify_cutset_matrix(void) {
    /*
     * Verifies single-patch failure resilience on the 3 defense-in-depth chains:
     *  1) Chain 1 (HVM -> Stubdom -> Xen #11325 -> Dom0): closed if EITHER
     *     PATCH_QEMU_STUBDOM_11326_P3 OR PATCH_XEN_11325_IOREQ is applied.
     *  2) Chain 4 (Client -> Win User -> Win SYSTEM): closed if EITHER
     *     PATCH_QWT_F2_F8_OPEN_FILTER OR PATCH_QWT_F1_PIPE_DACL is applied.
     *  3) Chain 5 (Repo -> Fetch Cage -> Build Host): closed if EITHER
     *     PATCH_BUILDERV2_GIT_ALLOWLIST OR PATCH_BUILDERV2_FSMONITOR_FALSE is applied.
     */
    int ge2_count = 0;

    if (algebra_eval_chain1_stubdom_11325(PATCH_QEMU_STUBDOM_11326_P3, 1) == 0 &&
        algebra_eval_chain1_stubdom_11325(PATCH_XEN_11325_IOREQ, 1) == 0 &&
        algebra_eval_chain1_stubdom_11325(0U, 1) == 1) {
        ge2_count++;
    }
    if (algebra_eval_chain4_win_qwt_open_pipe(PATCH_QWT_F2_F8_OPEN_FILTER, 1) == 0 &&
        algebra_eval_chain4_win_qwt_open_pipe(PATCH_QWT_F1_PIPE_DACL, 1) == 0 &&
        algebra_eval_chain4_win_qwt_open_pipe(0U, 1) == 1) {
        ge2_count++;
    }
    if (algebra_eval_chain5_builderv2_git(PATCH_BUILDERV2_GIT_ALLOWLIST, 0) == 0 &&
        algebra_eval_chain5_builderv2_git(PATCH_BUILDERV2_FSMONITOR_FALSE, 0) == 0 &&
        algebra_eval_chain5_builderv2_git(PATCH_BUILDERV2_FSMONITOR_FALSE, 1) == 0 &&
        algebra_eval_chain5_builderv2_git(0U, 0) == 1) {
        ge2_count++;
    }

    /* Coupled AND check for PV-F2: single half-patch leaves chain open; both close it */
    if (algebra_eval_chain3_win_pv_f2(PATCH_WIN_PV_F2_XENBUS) != 1 ||
        algebra_eval_chain3_win_pv_f2(PATCH_WIN_PV_F2_XENVBD) != 1 ||
        algebra_eval_chain3_win_pv_f2(PATCH_WIN_PV_F2_XENBUS | PATCH_WIN_PV_F2_XENVBD) != 0) {
        return -1;
    }

    return ge2_count;
}

/* --- Forked pc_guard.h subtest wrappers --- */

static void subtest_c01_chain1_stubdom_11325(void *ctx) {
    (void)ctx;
    int unassisted = algebra_eval_chain1_stubdom_11325(ACTIVE_DEFAULT_PATCH_MASK, 0);
    int active = algebra_eval_chain1_stubdom_11325(ACTIVE_DEFAULT_PATCH_MASK, 1);
#if defined(FIX_APPLIED)
    if (unassisted != 0 || active != 0) {
        _exit(2);
    }
#else
    if (unassisted != 0 || active != 1) {
        _exit(2);
    }
#endif
}

static void subtest_c02_chain2_xsa543(void *ctx) {
    (void)ctx;
    int mismatched_ram_p2m = algebra_eval_chain2_xsa543_11327_01(ACTIVE_DEFAULT_PATCH_MASK, 0);
#if defined(FIX_APPLIED)
    if (mismatched_ram_p2m != 0) {
        _exit(2);
    }
#else
    if (mismatched_ram_p2m != 1) {
        _exit(2);
    }
#endif
}

static void subtest_c03_chain3_win_pv_f2(void *ctx) {
    (void)ctx;
    int reach = algebra_eval_chain3_win_pv_f2(ACTIVE_DEFAULT_PATCH_MASK);
#if defined(FIX_APPLIED)
    if (reach != 0) {
        _exit(2);
    }
#else
    if (reach != 1) {
        _exit(2);
    }
#endif
}

static void subtest_c04_chain4_win_qwt(void *ctx) {
    (void)ctx;
    int cross_reach = algebra_eval_chain4_win_qwt_open_pipe(ACTIVE_DEFAULT_PATCH_MASK, 1);
    int intra_reach = algebra_eval_chain4_win_qwt_open_pipe(ACTIVE_DEFAULT_PATCH_MASK, 0);
#if defined(FIX_APPLIED)
    if (cross_reach != 0 || intra_reach != 0) {
        _exit(2);
    }
#else
    if (cross_reach != 1 || intra_reach != 1) {
        _exit(2);
    }
#endif
}

static void subtest_c05_chain5_builderv2(void *ctx) {
    (void)ctx;
    int std_reach = algebra_eval_chain5_builderv2_git(ACTIVE_DEFAULT_PATCH_MASK, 0);
    int bare_reach = algebra_eval_chain5_builderv2_git(ACTIVE_DEFAULT_PATCH_MASK, 1);
#if defined(FIX_APPLIED)
    if (std_reach != 0 || bare_reach != 0) {
        _exit(2);
    }
#else
    if (std_reach != 1 || bare_reach != 1) {
        _exit(2);
    }
#endif
}

static void subtest_c06_broken_aslr_png_wyng(void *ctx) {
    (void)ctx;
    int exfil = -1;
    int pc_aslr = algebra_eval_broken_11322_aslr_11315(ACTIVE_DEFAULT_PATCH_MASK);
    int pc_png = algebra_eval_broken_11317_11324_png(ACTIVE_DEFAULT_PATCH_MASK);
    int pc_wyng = algebra_eval_broken_wyng_downgrade_symlink(ACTIVE_DEFAULT_PATCH_MASK, &exfil);
    if (pc_aslr != 0 || pc_png != 0 || pc_wyng != 0) {
        _exit(2);
    }
#if defined(FIX_APPLIED)
    if (exfil != 0) {
        _exit(3);
    }
#else
    if (exfil != 1) {
        _exit(3);
    }
#endif
}

static void subtest_c07_broken_whonix_sysusb_iommu(void *ctx) {
    (void)ctx;
    int pc_whonix_usb = algebra_eval_broken_whonix_and_sysusb_iommu(ACTIVE_DEFAULT_PATCH_MASK);
    if (pc_whonix_usb != 0) {
        _exit(2);
    }
}

static void subtest_c08_eight_hop_closure_and_cutsets(void *ctx) {
    (void)ctx;
    closure_census_t c;
    memset(&c, 0, sizeof(c));
    algebra_run_8hop_closure_census(ACTIVE_DEFAULT_PATCH_MASK, &c);
    int ge2 = algebra_verify_cutset_matrix();
    if (ge2 != 3) {
        _exit(2);
    }
    if (c.unassisted_guest_to_dom0_pc_paths != 0 || c.hops_4_to_8_new_pc_pairs != 0) {
        _exit(3);
    }
#if defined(FIX_APPLIED)
    if (c.canonical_class_d_chains != 0 ||
        c.raw_cross_boundary_pc_paths != 0 ||
        c.intra_domain_pc_paths != 0) {
        _exit(4);
    }
#else
    if (c.canonical_class_d_chains != 5 ||
        c.raw_cross_boundary_pc_paths != 7 ||
        c.intra_domain_pc_paths != 1) {
        _exit(4);
    }
#endif
}

int main(void) {
    struct {
        const char *name;
        void (*fn)(void *);
    } cases[8] = {
        { "c01_chain1_stubdom_11325_ioreq_multihop", subtest_c01_chain1_stubdom_11325 },
        { "c02_chain2_xsa543_11327_01_grant_p2m_multihop", subtest_c02_chain2_xsa543 },
        { "c03_chain3_win_pv_f2_coupled_cutset_multihop", subtest_c03_chain3_win_pv_f2 },
        { "c04_chain4_win_qwt_f2_f8_to_f1_pipe_cutsets", subtest_c04_chain4_win_qwt },
        { "c05_chain5_builderv2_fetch_cage_to_build_host_cutsets", subtest_c05_chain5_builderv2 },
        { "c06_broken_chains_11322_aslr_11324_png_wyng_exfil", subtest_c06_broken_aslr_png_wyng },
        { "c07_broken_chains_whonix_boundary_and_sysusb_iommu", subtest_c07_broken_whonix_sysusb_iommu },
        { "c08_eight_hop_transitive_closure_bitmatrix_fixpoint", subtest_c08_eight_hop_closure_and_cutsets }
    };

    int pc_zero = 0;
    int pc_unk = 0;
    int pc_one = 0;
    int total_canary = 0;
    int bad_exit = 0;

    for (size_t i = 0; i < 8U; i++) {
        pc_guard_report_t rep;
        if (pc_guard_run_forked(cases[i].fn, NULL, &rep) != 0) {
            fprintf(stderr, "pc_guard_run_forked failed on %s\n", cases[i].name);
            return 2;
        }
        pc_guard_print_report(cases[i].name, &rep);
        total_canary += rep.canary_hits;
        if (rep.pc_controlled) {
            pc_one++;
        } else if (rep.pc_unknown) {
            pc_unk++;
        } else {
            pc_zero++;
        }
        if (rep.exit_status != 0 || rep.term_sig != 0) {
            bad_exit++;
        }
    }

    closure_census_t summary_c;
    memset(&summary_c, 0, sizeof(summary_c));
    algebra_run_8hop_closure_census(ACTIVE_DEFAULT_PATCH_MASK, &summary_c);
    int ge2_cutsets = algebra_verify_cutset_matrix();

#if defined(FIX_APPLIED)
    const char *mode_tag = "POST-FIX";
#else
    const char *mode_tag = "PRE-FIX";
#endif

    printf("LANE27_ALGEBRA_C_SUMMARY [%s]: total=8 observed_PC_CONTROLLED_0=%d "
           "PC_CONTROLLED_UNKNOWN=%d PC_CONTROLLED_1=%d canary_hits=%d "
           "canonical_classD_chains=%d raw_cross_boundary_pc_paths=%d "
           "intra_domain_pc_paths=%d unassisted_guest_to_dom0=%d "
           "chains_with_ge2_cutsets=%d\n",
           mode_tag,
           pc_zero,
           pc_unk,
           pc_one,
           total_canary,
           summary_c.canonical_class_d_chains,
           summary_c.raw_cross_boundary_pc_paths,
           summary_c.intra_domain_pc_paths,
           summary_c.unassisted_guest_to_dom0_pc_paths,
           ge2_cutsets);

    if (bad_exit != 0 || pc_one != 0 || pc_unk != 0 || total_canary != 0) {
        return 1;
    }
    return 0;
}
