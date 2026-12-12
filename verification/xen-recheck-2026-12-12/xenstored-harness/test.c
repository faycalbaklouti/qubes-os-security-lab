/*
 * Drives the real xen.git C xenstored code (core.c, domain.c, ...) through
 * the XS_INTRODUCE / XS_SET_TARGET / XS_RELEASE sequences that libxl uses for
 * an HVM guest (domid 2) with a device-model stubdomain (domid 3).
 * Rings, grant mapping and event channels are mocked in stubs.c.
 *
 * usage: test <mode>
 *   1  guest soft reset with stubdom: guest leaves a partial request,
 *      libxl does XS_RELEASE(2), stubdom dies, XS_INTRODUCE(2), guest writes
 *   2  dom0 re-introduces an already introduced domain with a partial
 *      request pending (no stubdom, no release)
 *   3  XS_RELEASE(2) while stubdom 3 targets it, then domain 2 dies and the
 *      stubdom sends a request
 *   4  functional: after XS_RELEASE(2) with a stubdom, the guest connection
 *      must be gone and the stubdom target cleared
 *   5  control: domain 2 dies while stubdom 3 is alive (no XS_RELEASE),
 *      stubdom sends a request, then the stubdom dies
 *   6  dom0 retargets a stubdom (XS_SET_TARGET 3->2, then 3->4) and sets a
 *      cycle (2->3); then all three die
 *   7  dom0 retargets only (3->2, then 3->4); all die
 *   8  dom0 sets a target cycle only (3->2, 2->3); all die
 *   9  dom0 starts a live update, guest sends XS_TRANSACTION_START (delayed),
 *      guest connection is ignored, live update aborted, delayed requests run
 * Exit 0 and "PASS" only when no sanitizer error and all checks hold.
 */
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "core.h"
#include "domain.h"
#include "talloc.h"
#include "lu.h"

void test_handle_input(struct connection *conn);
void test_handle_output(struct connection *conn);

extern struct xenstore_domain_interface mock_rings[16];
extern bool mock_dom_alive[16];
extern bool mock_dom_dying[16];
extern void mock_reset_all(void);
extern struct list_head connections;

static void ring_push(unsigned int domid, const void *buf, size_t len)
{
	struct xenstore_domain_interface *intf = &mock_rings[domid];
	const char *p = buf;

	for (size_t i = 0; i < len; i++)
		intf->req[MASK_XENSTORE_IDX(intf->req_prod++)] = p[i];
}

static struct connection *conn_of(unsigned int domid)
{
	struct connection *c;

	list_for_each_entry(c, &connections, list)
		if (c->domain && c->id == domid)
			return c;
	return NULL;
}

static void pump(struct connection *conn)
{
	while (conn->funcs->can_read(conn))
		test_handle_input(conn);
	while (conn->funcs->can_write(conn) && !list_empty(&conn->out_list)) {
		test_handle_output(conn);
		mock_rings[conn->id].rsp_cons = mock_rings[conn->id].rsp_prod;
	}
}

static uint32_t last_rsp_type(unsigned int domid)
{
	struct xsd_sockmsg h;

	memcpy(&h, mock_rings[domid].rsp, sizeof(h));
	return h.type;
}

static void msg(unsigned int from, enum xsd_sockmsg_type type,
		const char *payload, uint32_t len)
{
	struct xsd_sockmsg hdr = { .type = type, .len = len };

	mock_rings[from].rsp_prod = mock_rings[from].rsp_cons = 0;
	ring_push(from, &hdr, sizeof(hdr));
	if (len)
		ring_push(from, payload, len);
	pump(conn_of(from));
}

static uint32_t args(char *buf, const char *a, const char *b, const char *c)
{
	uint32_t n = 0;
	const char *v[3] = { a, b, c };

	for (int i = 0; i < 3 && v[i]; i++) {
		strcpy(buf + n, v[i]);
		n += strlen(v[i]) + 1;
	}
	return n;
}

static void introduce(unsigned int domid)
{
	char b[64], d[8];

	mock_dom_alive[domid] = true;
	mock_dom_dying[domid] = false;
	snprintf(d, sizeof(d), "%u", domid);
	msg(0, XS_INTRODUCE, b, args(b, d, "100", "1"));
}

static void set_target(const char *dm, const char *guest)
{
	char b[64];

	msg(0, XS_SET_TARGET, b, args(b, dm, guest, NULL));
}

static void release(const char *domid)
{
	char b[64];

	msg(0, XS_RELEASE, b, args(b, domid, NULL, NULL));
}

static void dies(unsigned int domid)
{
	mock_dom_alive[domid] = false;
	check_domains();
}

static const char *rsp_name(uint32_t t)
{
	return t == XS_ERROR ? "XS_ERROR" : t == XS_READ ? "XS_READ" :
	       t == XS_GET_DOMAIN_PATH ? "XS_GET_DOMAIN_PATH" : "other";
}

static int fails;

static void check(bool ok, const char *what)
{
	fprintf(stderr, "%s: %s\n", ok ? "ok  " : "FAIL", what);
	if (!ok)
		fails++;
}

int main(int argc, char **argv)
{
	int mode = argc > 1 ? atoi(argv[1]) : 1;
	struct connection *g, *s;
	const char byte = 0x41;
	const char root[] = "/";

	mock_reset_all();
	talloc_enable_null_tracking();
	domain_early_init();
	domain_init(-1);
	init_domains(false);
	check_store();
	assert(conn_of(0));

	introduce(2);			/* HVM guest */
	g = conn_of(2);
	assert(g);
	fprintf(stderr, "mode %d\n", mode);

	switch (mode) {
	case 1:
		introduce(3);		/* its device-model stubdomain */
		set_target("3", "2");
		assert(conn_of(3)->target == g);
		/* Guest leaves an incomplete request header in its ring. */
		ring_push(2, &byte, 1);
		pump(g);
		assert(g->in && g->in->used == 1);
		/* Guest asks for SHUTDOWN_soft_reset; libxl then does: */
		release("2");
		fprintf(stderr, "after XS_RELEASE(2): guest conn still listed: %s\n",
			conn_of(2) ? "yes" : "no");
		dies(3);		/* old stubdomain destroyed */
		introduce(3);		/* new stubdomain */
		if (conn_of(2))
			set_target("3", "2");
		introduce(2);		/* guest re-introduced */
		fprintf(stderr, "re-introduced: same conn %s, conn->in=%p\n",
			conn_of(2) == g ? "yes" : "no", (void *)conn_of(2)->in);
		/* The new guest kernel talks to xenstored again. */
		msg(2, XS_GET_DOMAIN_PATH, "2", 2);
		check(last_rsp_type(2) == XS_GET_DOMAIN_PATH,
		      "guest request after soft reset answered");
		break;
	case 2:
		ring_push(2, &byte, 1);
		pump(g);
		assert(g->in && g->in->used == 1);
		introduce(2);		/* dom0: XS_INTRODUCE of a live domain */
		msg(2, XS_GET_DOMAIN_PATH, "2", 2);
		check(last_rsp_type(2) == XS_GET_DOMAIN_PATH,
		      "guest request after re-introduce answered");
		break;
	case 3:
		introduce(3);
		set_target("3", "2");
		release("2");
		dies(2);
		s = conn_of(3);
		fprintf(stderr, "stubdom target after guest death: %p\n",
			(void *)s->target);
		msg(3, XS_READ, root, sizeof(root));
		fprintf(stderr, "stubdom XS_READ / -> %s\n",
			rsp_name(last_rsp_type(3)));
		dies(3);
		check(true, "no sanitizer error up to stubdom death");
		break;
	case 4:
		introduce(3);
		set_target("3", "2");
		release("2");
		check(conn_of(2) == NULL, "XS_RELEASE(2) removed guest connection");
		check(conn_of(3)->target == NULL,
		      "stubdom no longer targets released guest");
		dies(3);
		dies(2);
		introduce(2);
		check(conn_of(2) && conn_of(2) != g,
		      "guest can be introduced again with a fresh connection");
		break;
	case 5:
		introduce(3);
		set_target("3", "2");
		dies(2);
		msg(3, XS_READ, root, sizeof(root));
		fprintf(stderr, "stubdom XS_READ / -> %s\n",
			rsp_name(last_rsp_type(3)));
		dies(3);
		check(conn_of(2) == NULL && conn_of(3) == NULL,
		      "both connections gone after both domains died");
		break;
	case 6:
		introduce(3);
		introduce(4);
		set_target("3", "2");
		set_target("3", "4");
		set_target("2", "3");
		fprintf(stderr, "3->target=%p (dom4 conn %p)\n",
			(void *)conn_of(3)->target, (void *)conn_of(4));
		dies(2);
		dies(4);
		dies(3);
		fprintf(stderr, "connections left for 2/3/4: %d/%d/%d\n",
			!!conn_of(2), !!conn_of(3), !!conn_of(4));
		check(!conn_of(2) && !conn_of(3) && !conn_of(4),
		      "all connections freed after all domains died");
		break;
	case 7:		/* retarget only */
	case 8:		/* cycle only */
		introduce(3);
		introduce(4);
		set_target("3", "2");
		if (mode == 7)
			set_target("3", "4");
		else
			set_target("2", "3");
		dies(2);
		dies(4);
		dies(3);
		fprintf(stderr, "connections left for 2/3/4: %d/%d/%d\n",
			!!conn_of(2), !!conn_of(3), !!conn_of(4));
		check(!conn_of(2) && !conn_of(3) && !conn_of(4),
		      "all connections freed after all domains died");
		break;
	case 9: {	/* delayed request on an ignored connection */
		extern void test_run_delayed(void);
		const char none[] = "";

		check(lu_begin(conn_of(0)) == NULL, "dom0 starts a live update");
		msg(2, XS_TRANSACTION_START, none, sizeof(none));
		fprintf(stderr, "guest XS_TRANSACTION_START delayed: %s\n",
			list_empty(&g->delayed) ? "no" : "yes");
		ignore_connection(g, 0);
		fprintf(stderr, "after ignore_connection: delayed list %s\n",
			list_empty(&g->delayed) ? "empty" : "NOT empty");
		talloc_free(lu_status);		/* live update aborted */
		test_run_delayed();
		fprintf(stderr, "ignored guest conn has a transaction: %s\n",
			list_empty(&g->transaction_list) ? "no" : "yes");
		check(list_empty(&g->transaction_list),
		      "no transaction created on an ignored connection");
		break;
	}
	default:
		return 2;
	}

	if (fails) {
		fprintf(stderr, "RESULT: FAIL (%d check(s))\n", fails);
		return 1;
	}
	fprintf(stderr, "RESULT: PASS (no sanitizer error, checks hold)\n");
	return 0;
}
