/*
 * Defensive ASan/UBSan C regression model for XEN-419-W22-03:
 * Deterministic Ring -1 NULL pointer dereference in ioreq_server_set_state() /
 * hvmemul_do_io() / ioreq_send() when s->ioreq.va == NULL.
 *
 * Build pre-fix:  gcc -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -DVULNERABLE model_03_ioreq_null_va.c -o model_03_vuln
 * Build post-fix: gcc -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -DPATCHED    model_03_ioreq_null_va.c -o model_03_fixed
 */
#include <assert.h>
#include <errno.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define STATE_IOREQ_NONE  0
#define STATE_IOREQ_READY 1

#define IOREQ_STATUS_HANDLED   0
#define IOREQ_STATUS_UNHANDLED 1
#define IOREQ_STATUS_RETRY     2

typedef struct {
    uint64_t addr;
    uint32_t data;
    uint32_t count;
    uint32_t size;
    uint32_t vp_eport;
    uint8_t  state;
    uint8_t  dir;
    uint8_t  type;
} ioreq_t;

typedef struct {
    ioreq_t vcpu_ioreq[8];
} shared_iopage_t;

struct ioreq_page {
    void *va;
};

struct vcpu {
    unsigned int vcpu_id;
};

struct ioreq_server {
    struct ioreq_page ioreq;
    uint32_t vcpu0_evtchn;
    bool enabled;
};

static ioreq_t *get_ioreq(struct ioreq_server *s, struct vcpu *v)
{
    shared_iopage_t *p = s->ioreq.va;
    /* In NDEBUG production Xen builds, ASSERT(p != NULL) is compiled out. */
    return &p->vcpu_ioreq[v->vcpu_id];
}

static struct ioreq_server *ioreq_server_create(void)
{
    struct ioreq_server *s = calloc(1, sizeof(*s));
    assert(s != NULL);
    s->vcpu0_evtchn = 7;
    /* s->ioreq.va is NULL until get_ioreq_server_info or acquire_resource. */
    return s;
}

static int ioreq_server_set_state(struct ioreq_server *s, bool enabled)
{
#ifdef PATCHED
    if ( enabled && !s->ioreq.va )
        return -EINVAL;
#endif
    s->enabled = enabled;
    if ( enabled && s->ioreq.va != NULL )
    {
        struct vcpu v0 = { .vcpu_id = 0 };
        get_ioreq(s, &v0)->vp_eport = s->vcpu0_evtchn;
    }
    return 0;
}

static int ioreq_send(struct ioreq_server *s, ioreq_t *proto_p, struct vcpu *curr)
{
#ifdef PATCHED
    if ( !s->enabled || !s->ioreq.va )
        return IOREQ_STATUS_UNHANDLED;
#endif
    ioreq_t *p = get_ioreq(s, curr);

    if ( p->state != STATE_IOREQ_NONE )
        return IOREQ_STATUS_UNHANDLED;
    if ( p->vp_eport != s->vcpu0_evtchn )
        return IOREQ_STATUS_UNHANDLED;

    proto_p->state = STATE_IOREQ_NONE;
    proto_p->vp_eport = s->vcpu0_evtchn;
    *p = *proto_p;
    p->state = STATE_IOREQ_READY;
    return IOREQ_STATUS_RETRY;
}

int main(void)
{
    struct vcpu curr = { .vcpu_id = 0 };
    ioreq_t req = { .addr = 0x80, .size = 1, .count = 1 };

    /* Path 3A: create -> set_state(enabled=1) without mapping page -> ioreq_send */
    struct ioreq_server *s1 = ioreq_server_create();
    int rc = ioreq_server_set_state(s1, true);
#ifdef PATCHED
    assert(rc == -EINVAL);
    assert(!s1->enabled);
#else
    assert(rc == 0);
    assert(s1->enabled);
    (void)ioreq_send(s1, &req, &curr); /* NULL dereference here */
#endif
    free(s1);

    /* Path 3B: create -> map_mem_type (without enabling or mapping page) -> hvmemul_do_io -> ioreq_send */
    struct ioreq_server *s2 = ioreq_server_create();
    rc = ioreq_send(s2, &req, &curr);
    assert(rc == IOREQ_STATUS_UNHANDLED);
    free(s2);

    /* Legitimate workflow: allocate page -> enable -> ioreq_send succeeds. */
    struct ioreq_server *s3 = ioreq_server_create();
    s3->ioreq.va = calloc(1, sizeof(shared_iopage_t));
    assert(s3->ioreq.va != NULL);
    assert(ioreq_server_set_state(s3, true) == 0);
    assert(ioreq_send(s3, &req, &curr) == IOREQ_STATUS_RETRY);
    assert(((shared_iopage_t *)s3->ioreq.va)->vcpu_ioreq[0].state == STATE_IOREQ_READY);
    free(s3->ioreq.va);
    free(s3);

    printf("model_03_ioreq_null_va: PASS (Path 3A rejected -EINVAL, Path 3B unhandled safely, valid DM works)\n");
    return 0;
}
