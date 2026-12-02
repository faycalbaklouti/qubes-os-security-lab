#include <stdint.h>
#include <stddef.h>
#include <stdlib.h>
#include <string.h>
#include <stdbool.h>
#include <stdio.h>
#include <syslog.h>

#define main xenstored_orig_main
#include "core.c"
#undef main

extern struct xenstore_domain_interface mock_rings[16];
extern bool mock_dom_alive[16];
extern bool mock_dom_dying[16];
extern bool mock_dom_shutdown[16];
extern void mock_reset_all(void);

static void ring_push_req(unsigned int domid, const void *buf, size_t len) {
    struct xenstore_domain_interface *intf = &mock_rings[domid];
    const uint8_t *p = buf;
    for (size_t i = 0; i < len; i++) {
        intf->req[MASK_XENSTORE_IDX(intf->req_prod)] = p[i];
        intf->req_prod++;
    }
}

static void ring_drain_rsp(unsigned int domid) {
    struct xenstore_domain_interface *intf = &mock_rings[domid];
    intf->rsp_cons = intf->rsp_prod;
}

static struct connection *find_conn_by_domid(unsigned int domid) {
    struct connection *c;
    list_for_each_entry(c, &connections, list) {
        if (c->id == domid && c->domain)
            return c;
    }
    return NULL;
}

static void send_dom_msg(struct connection *conn, enum xsd_sockmsg_type type,
                         uint32_t tx_id, const void *payload, uint32_t len) {
    struct xsd_sockmsg hdr;
    memset(&hdr, 0, sizeof(hdr));
    hdr.type = type;
    hdr.tx_id = tx_id;
    hdr.len = len;
    unsigned int domid = conn->id;
    ring_push_req(domid, &hdr, sizeof(hdr));
    if (len) ring_push_req(domid, payload, len);
    while (conn_can_read(conn))
        handle_input(conn);
    while (conn_can_write(conn) && !list_empty(&conn->out_list)) {
        handle_output(conn);
        ring_drain_rsp(domid);
    }
}

static void init_env(struct connection **dom0_out) {
    trace_flags = 0;
    mock_reset_all();
    talloc_enable_null_tracking();
    domain_early_init();
    domain_init(-1);
    dom0_init();
    *dom0_out = find_conn_by_domid(0);
    const char mk[] = "/local/domain";
    send_dom_msg(*dom0_out, XS_MKDIR, 0, mk, sizeof(mk));
}

static void xs_intro(struct connection *dom0, unsigned int domid, unsigned int port) {
    mock_dom_alive[domid] = true;
    mock_dom_dying[domid] = false;
    char buf[64];
    int n1 = snprintf(buf, sizeof(buf), "%u", domid) + 1;
    int n2 = snprintf(buf + n1, sizeof(buf) - n1, "100") + 1;
    int n3 = snprintf(buf + n1 + n2, sizeof(buf) - n1 - n2, "%u", port) + 1;
    send_dom_msg(dom0, XS_INTRODUCE, 0, buf, n1 + n2 + n3);
}

static void xs_set_tgt(struct connection *dom0, unsigned int domid, unsigned int target) {
    char buf[64];
    int n1 = snprintf(buf, sizeof(buf), "%u", domid) + 1;
    int n2 = snprintf(buf + n1, sizeof(buf) - n1, "%u", target) + 1;
    send_dom_msg(dom0, XS_SET_TARGET, 0, buf, n1 + n2);
}

static void xs_rel(struct connection *dom0, unsigned int domid) {
    char buf[32];
    int n1 = snprintf(buf, sizeof(buf), "%u", domid) + 1;
    send_dom_msg(dom0, XS_RELEASE, 0, buf, n1);
}

int main(int argc, char **argv) {
    int mode = (argc > 1) ? atoi(argv[1]) : 1;
    struct connection *dom0 = NULL;
    init_env(&dom0);

    if (mode == 1) {
        /* Case 1: domain_conn_reset() frees conn->in without setting conn->in = NULL */
        fprintf(stderr, "[Case 1] Testing domain_conn_reset() dangling conn->in UAF\n");
        xs_intro(dom0, 2, 1);
        struct connection *c2 = find_conn_by_domid(2);
        /* Guest writes 1 byte of a partial xsd_sockmsg header */
        uint8_t byte = 0x41;
        ring_push_req(2, &byte, 1);
        handle_input(c2);
        fprintf(stderr, "  After partial read: c2->in = %p (used=%u)\n", (void *)c2->in, c2->in->used);
        /* Re-introduce domid 2 -> calls domain_conn_reset() -> talloc_free(conn->in) without NULLing */
        xs_intro(dom0, 2, 2);
        fprintf(stderr, "  After re-introduce: c2->in = %p (dangling if non-NULL!)\n", (void *)c2->in);
        /* Guest sends next byte on ring -> handle_input() dereferences freed c2->in */
        ring_push_req(2, &byte, 1);
        handle_input(c2);
        fprintf(stderr, "[Case 1] PASS (no sanitizer error)\n");
    } else if (mode == 2) {
        /* Case 2: do_release() calls talloc_free(domain->conn) on target-referenced guest */
        fprintf(stderr, "[Case 2] Testing do_release() talloc_free() -> dangling target UAF\n");
        xs_intro(dom0, 2, 1); /* HVM guest */
        xs_intro(dom0, 3, 1); /* Stubdomain */
        const char p2[] = "/local/domain/2";
        send_dom_msg(dom0, XS_MKDIR, 0, p2, sizeof(p2));
        char perm[64];
        memcpy(perm, p2, sizeof(p2));
        int l2 = snprintf(perm + sizeof(p2), sizeof(perm) - sizeof(p2), "n2") + 1;
        send_dom_msg(dom0, XS_SET_PERMS, 0, perm, sizeof(p2) + l2);

        xs_set_tgt(dom0, 3, 2);
        struct connection *c3 = find_conn_by_domid(3);
        fprintf(stderr, "  c3->target = %p\n", (void *)c3->target);

        /* First XS_RELEASE(2): strips c3 reference instead of unlinking autofree_context! */
        xs_rel(dom0, 2);
        fprintf(stderr, "  After XS_RELEASE(2): find_conn_by_domid(2) = %p (still alive!)\n",
                (void *)find_conn_by_domid(2));

        /* Guest 2 dies while stubdom 3 is still alive -> check_domains() frees c2! */
        mock_dom_dying[2] = true;
        mock_dom_alive[2] = false;
        check_domains();
        fprintf(stderr, "  After dom2 dies: find_conn_by_domid(2) = %p, c3->target = %p (DANGLING!)\n",
                (void *)find_conn_by_domid(2), (void *)c3->target);

        /* Stubdom 3 issues XS_READ on /local/domain/2 -> perm_for_conn reads c3->target->id! */
        send_dom_msg(c3, XS_READ, 0, p2, sizeof(p2));
        /* Also test stubdom teardown */
        mock_dom_dying[3] = true;
        mock_dom_alive[3] = false;
        check_domains();
        fprintf(stderr, "[Case 2] PASS (no sanitizer error)\n");
    } else if (mode == 3) {
        /* Case 3: Chained soft-reset sequence: set_target -> partial header -> XS_RELEASE(guest) -> stubdom dies -> XS_INTRODUCE(guest) -> guest writes ring */
        fprintf(stderr, "[Case 3] Testing chained soft-reset sequence (do_release + domain_conn_reset UAF)\n");
        xs_intro(dom0, 2, 1); /* HVM guest */
        xs_intro(dom0, 3, 1); /* Stubdomain */
        xs_set_tgt(dom0, 3, 2);
        struct connection *c2 = find_conn_by_domid(2);

        /* Guest 2 writes 1 byte of a partial header */
        uint8_t byte = 0x42;
        ring_push_req(2, &byte, 1);
        handle_input(c2);

        /* libxl soft_reset_dm_suspended() calls xs_release_domain(guest) BEFORE destroying stubdom */
        xs_rel(dom0, 2);

        /* libxl__domain_destroy destroys stubdom (soft_reset=false) while keeping guest (soft_reset=true) */
        mock_dom_dying[3] = true;
        mock_dom_alive[3] = false;
        check_domains();

        /* libxl__build_post re-introduces guest -> hits domain_conn_reset() because XS_RELEASE failed to free c2! */
        xs_intro(dom0, 2, 2);

        /* Guest 2 writes to ring after unpause -> handle_input() dereferences freed c2->in! */
        c2 = find_conn_by_domid(2);
        ring_push_req(2, &byte, 1);
        handle_input(c2);
        fprintf(stderr, "[Case 3] PASS (no sanitizer error)\n");
    }
    return 0;
}
