
#include <xtf.h>

const char test_title[] = "EXP-U19-ver stubdom ioreq_server_alloc_pages invariant & QA check";

#ifndef __HYPERVISOR_dm_op
#define __HYPERVISOR_dm_op 41
#endif

#define XEN_DMOP_create_ioreq_server    1
#define XEN_DMOP_get_ioreq_server_info  2
#define XEN_DMOP_set_ioreq_server_state 5
#define XEN_DMOP_destroy_ioreq_server   6
#define XEN_DMOP_inject_event           13

#define XEN_DMOP_EVENT_ext_int    0
#define XEN_DMOP_EVENT_nmi        2
#define XEN_DMOP_EVENT_hw_exc     3
#define XEN_DMOP_EVENT_sw_int     4
#define XEN_DMOP_EVENT_pri_sw_exc 5
#define XEN_DMOP_EVENT_sw_exc     6

#define XENMEM_current_reservation   3
#define XENMEM_acquire_resource      28
#define XENMEM_resource_ioreq_server 0

#ifndef HVMOP_set_param
#define HVMOP_set_param 0
#define HVMOP_get_param 1
#endif
#define HVMOP_get_mem_type     15
#define HVMMEM_ram_rw          0
#define HVM_PARAM_ACPI_S_STATE 14

struct my_dm_op_buf { void *h; uint64_t size; };
struct my_dm_op {
    uint32_t op;
    uint32_t pad;
    union {
        struct { uint8_t handle_bufioreq; uint8_t pad[3]; uint16_t id; } create;
        struct { uint16_t id; uint16_t flags; uint32_t bufioreq_port; uint64_t ioreq_gfn; uint64_t bufioreq_gfn; } get_info;
        struct { uint16_t id; uint8_t enabled; uint8_t pad; } set_state;
        struct { uint16_t id; uint16_t pad; } destroy;
        struct { uint32_t vcpuid; uint8_t vector; uint8_t type; uint8_t insn_len; uint8_t pad0; uint32_t error_code; uint32_t pad1; uint64_t cr2; } inject_event;
        uint8_t raw[64];
    } u;
};
struct my_acquire_resource {
    uint16_t domid; uint16_t type; uint32_t id; uint32_t nr_frames; uint32_t pad; uint64_t frame; uint64_t *frame_list;
};
struct my_mem_domain { uint16_t domid; };
struct my_get_mem_type { uint16_t domid; uint16_t mem_type; uint16_t pad[2]; uint64_t pfn; };
struct my_hvm_param { uint16_t domid; uint16_t pad; uint32_t index; uint64_t value; };

static long do_dm_op(uint16_t domid, struct my_dm_op *op, size_t bytes)
{
    struct my_dm_op_buf buf = { .h = op, .size = bytes };
    return HYPERCALL3(long, __HYPERVISOR_dm_op, domid, 1, &buf);
}

static unsigned int parse_uint_after(const char *s, const char *key)
{
    size_t klen = strlen(key);
    while ( *s ) {
        if ( !strncmp(s, key, klen) ) {
            s += klen;
            unsigned int v = 0;
            while ( *s >= '0' && *s <= '9' ) { v = v * 10 + (unsigned int)(*s - '0'); s++; }
            return v;
        }
        s++;
    }
    return 0;
}

static long query_tot_pages(uint16_t domid)
{
    struct my_mem_domain md = { .domid = domid };
    return hypercall_memory_op(XENMEM_current_reservation, &md);
}

static long call_inject_event(uint16_t domid, uint8_t type, uint8_t vector, uint32_t ec)
{
    struct my_dm_op op;
    memset(&op, 0, sizeof(op));
    op.op = XEN_DMOP_inject_event;
    op.u.inject_event.vcpuid = 0;
    op.u.inject_event.type = type;
    op.u.inject_event.vector = vector;
    op.u.inject_event.error_code = ec;
    return do_dm_op(domid, &op, 8 + sizeof(op.u.inject_event));
}

void test_main(void)
{
    const char *cmd = (const char *)pv_start_info->cmd_line;
    uint16_t domid = (uint16_t)parse_uint_after(cmd, "target=");
    unsigned int do_all = parse_uint_after(cmd, "all=");
    if ( !domid )
        return xtf_error("Missing target=<domid> in cmdline: %s\n", cmd);

    printk("EXP-U19-ver stubdom check: target=dom%u all=%u\n", domid, do_all);

    /* 1. Normal resource-mapped ioreq_server lifecycle (regression check) */
    struct my_dm_op op;
    memset(&op, 0, sizeof(op));
    op.op = XEN_DMOP_create_ioreq_server;
    op.u.create.handle_bufioreq = 1;
    long rc = do_dm_op(domid, &op, 8 + sizeof(op.u.create));
    if ( rc )
        return xtf_failure("Normal create_ioreq_server failed: rc=%ld\n", rc);
    uint16_t id1 = op.u.create.id;

    uint64_t mfns[2] = { 0, 0 };
    struct my_acquire_resource mar = {
        .domid = domid, .type = XENMEM_resource_ioreq_server,
        .id = id1, .nr_frames = 2, .frame = 0, .frame_list = mfns,
    };
    rc = hypercall_memory_op(XENMEM_acquire_resource, &mar);
    if ( rc != 0 || !mfns[0] || !mfns[1] )
        return xtf_failure("Normal acquire_resource failed: rc=%ld\n", rc);

    memset(&op, 0, sizeof(op));
    op.op = XEN_DMOP_set_ioreq_server_state;
    op.u.set_state.id = id1; op.u.set_state.enabled = 1;
    if ( (rc = do_dm_op(domid, &op, 8 + sizeof(op.u.set_state))) != 0 )
        return xtf_failure("Normal enable failed: rc=%ld\n", rc);

    memset(&op, 0, sizeof(op));
    op.op = XEN_DMOP_destroy_ioreq_server;
    op.u.destroy.id = id1;
    if ( (rc = do_dm_op(domid, &op, 8 + sizeof(op.u.destroy))) != 0 )
        return xtf_failure("Normal destroy failed: rc=%ld\n", rc);
    printk("PASS 1: normal acquire_resource ioreq_server lifecycle (id=%u)\n", id1);

    /* 2. EXP-U19-01 invariant check: get_info -> acquire_resource must NOT free guest RAM page */
    memset(&op, 0, sizeof(op));
    op.op = XEN_DMOP_create_ioreq_server;
    op.u.create.handle_bufioreq = 1;
    if ( (rc = do_dm_op(domid, &op, 8 + sizeof(op.u.create))) != 0 )
        return xtf_failure("Create server 2 failed: rc=%ld\n", rc);
    uint16_t id2 = op.u.create.id;

    memset(&op, 0, sizeof(op));
    op.op = XEN_DMOP_get_ioreq_server_info;
    op.u.get_info.id = id2;
    if ( (rc = do_dm_op(domid, &op, 8 + sizeof(op.u.get_info))) != 0 )
        return xtf_failure("get_ioreq_server_info failed: rc=%ld\n", rc);
    uint64_t ioreq_gfn = op.u.get_info.ioreq_gfn;
    uint64_t bufioreq_gfn = op.u.get_info.bufioreq_gfn;

    long pages_before = query_tot_pages(domid);
    struct my_get_mem_type gmt_b = { .domid = domid, .pfn = ioreq_gfn };
    long gmt_b_rc = hypercall_hvm_op(HVMOP_get_mem_type, &gmt_b);

    uint64_t mfn_out = 0;
    struct my_acquire_resource mar_bad = {
        .domid = domid, .type = XENMEM_resource_ioreq_server,
        .id = id2, .nr_frames = 1, .frame = 1, .frame_list = &mfn_out,
    };
    long acq_rc = hypercall_memory_op(XENMEM_acquire_resource, &mar_bad);

    long pages_after = query_tot_pages(domid);
    struct my_get_mem_type gmt_a = { .domid = domid, .pfn = ioreq_gfn };
    long gmt_a_rc = hypercall_hvm_op(HVMOP_get_mem_type, &gmt_a);

    printk("EXP-U19-01: gfn=%#lx buf_gfn=%#lx acq_rc=%ld pages_before=%ld pages_after=%ld delta=%ld mem_type_before=%u(rc=%ld) mem_type_after=%u(rc=%ld)\n",
           ioreq_gfn, bufioreq_gfn, acq_rc, pages_before, pages_after,
           pages_after - pages_before, gmt_b.mem_type, gmt_b_rc, gmt_a.mem_type, gmt_a_rc);

    if ( pages_after != pages_before )
    {
        /* Cleanly destroy disabled server without enabling (avoids NULL deref panic) */
        memset(&op, 0, sizeof(op));
        op.op = XEN_DMOP_destroy_ioreq_server;
        op.u.destroy.id = id2;
        long drc = do_dm_op(domid, &op, 8 + sizeof(op.u.destroy));
        long pages_final = query_tot_pages(domid);
        struct my_get_mem_type gmt_f = { .domid = domid, .pfn = ioreq_gfn };
        long gmt_f_rc = hypercall_hvm_op(HVMOP_get_mem_type, &gmt_f);
        printk("INVARIANT_VIOLATION: target tot_pages dropped %ld -> %ld (destroy rc=%ld, final=%ld) while GFN %#lx remains mem_type=%u(rc=%ld, HVMMEM_ram_rw=0)\n",
               pages_before, pages_after, drc, pages_final, ioreq_gfn, gmt_f.mem_type, gmt_f_rc);
        return xtf_failure("EXP-U19-01 bug reproduced: guest RAM page freed on rejected acquire_resource while GFN remains p2m_ram_rw\n");
    }

    if ( acq_rc != -EPERM || gmt_a_rc != 0 || gmt_a.mem_type != HVMMEM_ram_rw )
        return xtf_failure("Unexpected post-fix state: acq_rc=%ld mem_type=%u\n", acq_rc, gmt_a.mem_type);

    /* Post-fix lifecycle regression: enable -> disable -> destroy */
    memset(&op, 0, sizeof(op));
    op.op = XEN_DMOP_set_ioreq_server_state;
    op.u.set_state.id = id2; op.u.set_state.enabled = 1;
    if ( (rc = do_dm_op(domid, &op, 8 + sizeof(op.u.set_state))) != 0 )
        return xtf_failure("Enable after rejected acquire_resource failed: rc=%ld\n", rc);

    op.u.set_state.enabled = 0;
    if ( (rc = do_dm_op(domid, &op, 8 + sizeof(op.u.set_state))) != 0 )
        return xtf_failure("Disable after rejected acquire_resource failed: rc=%ld\n", rc);

    memset(&op, 0, sizeof(op));
    op.op = XEN_DMOP_destroy_ioreq_server;
    op.u.destroy.id = id2;
    if ( (rc = do_dm_op(domid, &op, 8 + sizeof(op.u.destroy))) != 0 )
        return xtf_failure("Destroy after rejected acquire_resource failed: rc=%ld\n", rc);

    long pages_final = query_tot_pages(domid);
    if ( pages_final != pages_before )
        return xtf_failure("Reservation changed after destroy: %ld -> %ld\n", pages_before, pages_final);
    printk("PASS 2: EXP-U19-01 GFN-mapped ioreq page preserved (pages=%ld -> %ld -> %ld, mem_type=0)\n",
           pages_before, pages_after, pages_final);

    if ( do_all )
    {
        /* 3. EXP-U19-05 enhanced XEN_DMOP_inject_event validation (including cases EXP-U19 missed) */
        long r_bad_type  = call_inject_event(domid, 7, 0, ~0U);
        long r_rsvd_type = call_inject_event(domid, 1, 0, ~0U);
        long r_bad_vec   = call_inject_event(domid, XEN_DMOP_EVENT_hw_exc, 32, ~0U);
        long r_hw_nmi    = call_inject_event(domid, XEN_DMOP_EVENT_hw_exc, 2, ~0U);
        long r_bad_nmi   = call_inject_event(domid, XEN_DMOP_EVENT_nmi, 3, ~0U);
        long r_pri_pf    = call_inject_event(domid, XEN_DMOP_EVENT_pri_sw_exc, 14, ~0U);
        long r_sw_pf     = call_inject_event(domid, XEN_DMOP_EVENT_sw_exc, 14, ~0U);
        long r_ud_ec     = call_inject_event(domid, XEN_DMOP_EVENT_hw_exc, 6, 0);
        long r_gp_noec   = call_inject_event(domid, XEN_DMOP_EVENT_hw_exc, 13, ~0U);
        long r_gp_bigec  = call_inject_event(domid, XEN_DMOP_EVENT_hw_exc, 13, 0x10000U);
        long r_valid_ext = call_inject_event(domid, XEN_DMOP_EVENT_ext_int, 14, ~0U);
        printk("EXP-U19-05: bad_type=%ld rsvd=%ld bad_vec=%ld hw_nmi=%ld bad_nmi=%ld pri_pf=%ld sw_pf=%ld ud_ec=%ld gp_noec=%ld gp_bigec=%ld valid_ext14=%ld\n",
               r_bad_type, r_rsvd_type, r_bad_vec, r_hw_nmi, r_bad_nmi, r_pri_pf, r_sw_pf,
               r_ud_ec, r_gp_noec, r_gp_bigec, r_valid_ext);
        if ( r_bad_type != -EINVAL || r_rsvd_type != -EINVAL || r_bad_vec != -EINVAL ||
             r_hw_nmi != -EINVAL || r_bad_nmi != -EINVAL || r_pri_pf != -EINVAL ||
             r_sw_pf != -EINVAL || r_ud_ec != -EINVAL || r_gp_noec != -EINVAL ||
             r_gp_bigec != -EINVAL || r_valid_ext != 0 )
            return xtf_failure("EXP-U19-05 validation mismatch\n");
        printk("PASS 3: EXP-U19-05 enhanced XEN_DMOP_inject_event validation passed\n");

        /* 4. EXP-U19-03 S3 suspend/resume cycle under domain_lock(d) */
        struct my_hvm_param hp = { .domid = domid, .index = HVM_PARAM_ACPI_S_STATE, .value = 3 };
        long s3_rc = hypercall_hvm_op(HVMOP_set_param, &hp);
        struct my_hvm_param gp = { .domid = domid, .index = HVM_PARAM_ACPI_S_STATE, .value = 99 };
        long g3_rc = hypercall_hvm_op(HVMOP_get_param, &gp);
        hp.value = 0;
        long s0_rc = hypercall_hvm_op(HVMOP_set_param, &hp);
        struct my_hvm_param gp0 = { .domid = domid, .index = HVM_PARAM_ACPI_S_STATE, .value = 99 };
        long g0_rc = hypercall_hvm_op(HVMOP_get_param, &gp0);
        printk("EXP-U19-03: s3_rc=%ld state=%lu(rc=%ld) -> s0_rc=%ld state=%lu(rc=%ld)\n",
               s3_rc, gp.value, g3_rc, s0_rc, gp0.value, g0_rc);
        if ( s3_rc != 0 || g3_rc != 0 || gp.value != 3 || s0_rc != 0 || g0_rc != 0 || gp0.value != 0 )
            return xtf_failure("EXP-U19-03 S3 suspend/resume failed\n");
        printk("PASS 4: EXP-U19-03 S3 suspend/resume cycle passed\n");
    }

    xtf_success("Success: EXP-U19-ver stubdom checks passed\n");
}
