/*
 * Userspace pre-fix / post-fix models of the four drivers/xen/ changes.
 *
 * Every scenario runs twice: with the code as it was (fixed == false) and
 * with the patched logic (fixed == true).  The old and the new branches
 * copy the kernel statements one to one; only the kernel services (IRQ
 * table, grant table, delayed work, dma-buf core) are modelled.
 *
 *   gcc -Wall -Wextra -Werror -fsanitize=address,undefined -O1 -g \
 *       -o test_linux_xen_fixes test_linux_xen_fixes.c
 *   ASAN_OPTIONS=detect_leaks=0 ./test_linux_xen_fixes
 *
 * The parent runs with leak detection off, because the old-code models
 * leak on purpose in check mode; the children turn it on.
 *
 * "check" mode counts invariant violations without touching freed memory.
 * "crash" mode (child processes) performs the memory access the kernel
 * would do next, so AddressSanitizer reports the defect for the old code
 * and stays silent for the new code.
 */
#include <errno.h>
#include <limits.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>

#define container_of(p, t, m) ((t *)((char *)(p) - offsetof(t, m)))

struct lh { struct lh *next, *prev; };
static void lh_init(struct lh *h) { h->next = h->prev = h; }
static void lh_add_tail(struct lh *e, struct lh *h)
{
	e->prev = h->prev; e->next = h; h->prev->next = e; h->prev = e;
}
static void lh_del(struct lh *e)
{
	e->next->prev = e->prev;
	e->prev->next = e->next;
	e->next = e->prev = NULL;
}
static bool lh_empty(const struct lh *h) { return h->next == h; }

struct res { int violations; char first[200]; };
static void violate(struct res *r, const char *msg)
{
	if (!r->violations++)
		snprintf(r->first, sizeof(r->first), "%s", msg);
}
#define EXPECT(r, cond, msg) do { if (!(cond)) violate((r), (msg)); } while (0)

static volatile int sink;

/* ---------------------------------------------------------------- 01 */
enum irqt { IRQT_UNBOUND, IRQT_VIRQ, IRQT_IPI, IRQT_EVTCHN };
struct irq_info {
	enum irqt type;
	short refcnt;		/* 16 bits, as in the kernel's struct irq_info */
	bool is_static;
	bool has_handler, handler_shared;
	int nhandlers;
};
#define NPORT 16
static struct irq_info *tab[NPORT];
static int bug_hits;

/* irq_mapping_update_lock: a depth counter that also notes misuse */
static int lock_depth, lock_recursion, unlocked_access;
static void irq_lock(void)
{
	if (lock_depth)
		lock_recursion++;	/* would deadlock a real mutex */
	lock_depth++;
}
static void irq_unlock(void) { lock_depth--; }

static int bind_chip(bool fixed, int port, bool shared)
{
	struct irq_info *info = tab[port];

	if (!info) {
		info = calloc(1, sizeof(*info));
		info->type = IRQT_EVTCHN;
		info->refcnt = -1;
		tab[port] = info;
	} else if (!fixed) {
		/* old: warn, but carry on with the foreign IRQ */
		if (info->type == IRQT_EVTCHN && shared && info->refcnt >= 0)
			info->refcnt++;
	} else if (info->type != IRQT_EVTCHN ||
		   (shared ? (info->refcnt <= 0 || info->refcnt == SHRT_MAX) :
			     info->refcnt > 0)) {
		return -EBUSY;
	} else if (shared) {
		info->refcnt++;
	}
	return 0;
}

static int request_irq_m(struct irq_info *info, bool shared)
{
	if (info->has_handler && !(info->handler_shared && shared))
		return -EBUSY;
	info->has_handler = true;
	info->handler_shared = shared;
	info->nhandlers++;
	return 0;
}

static void unbind_from_irq(int port)
{
	struct irq_info *info = tab[port];

	if (info->refcnt > 0) {
		info->refcnt--;
		if (info->refcnt != 0)
			return;
	}
	tab[port] = NULL;
	free(info);
}

static int bind_irqhandler(bool fixed, int port, bool shared)
{
	int rc = bind_chip(fixed, port, shared);

	if (rc < 0)
		return rc;
	rc = request_irq_m(tab[port], shared);
	if (rc) {
		unbind_from_irq(port);
		return rc;
	}
	return 0;
}

static int make_refcounted(bool fixed, int port, bool is_static)
{
	struct irq_info *info;
	int rc = 0;

	if (fixed)
		irq_lock();
	if (!lock_depth)
		unlocked_access++;	/* evtchn_to_info() and refcnt below */
	info = tab[port];
	if (!info)
		rc = -ENOENT;
	else if (!fixed) {
		info->refcnt = 1;
		info->is_static = is_static;
	} else if (info->refcnt == -1) {
		info->refcnt = 1;
		info->is_static = is_static;
	}
	if (fixed)
		irq_unlock();
	return rc;
}

#define UNRESTRICTED 0xffff
static int evtchn_bind(bool fixed, int port, bool is_static, unsigned restrict_domid)
{
	int rc;

	if (is_static && fixed && restrict_domid != UNRESTRICTED)
		return -EACCES;
	rc = bind_irqhandler(fixed, port, true);
	if (rc == 0)
		rc = make_refcounted(fixed, port, is_static);
	return rc;
}

static int evtchn_unbind(int port)
{
	if (!tab[port]) {
		bug_hits++;	/* BUG_ON(irq < 0) */
		return -EFAULT;
	}
	unbind_from_irq(port);
	return 0;
}

static void reset_tab(void)
{
	for (int i = 0; i < NPORT; i++) {
		free(tab[i]);
		tab[i] = NULL;
	}
	bug_hits = 0;
	lock_depth = lock_recursion = unlocked_access = 0;
}

static void s01a_restrict(bool fixed, bool unsafe, struct res *r)
{
	(void)unsafe;
	reset_tab();
	int rc = evtchn_bind(fixed, 2, true, 42);
	EXPECT(r, rc == -EACCES, "restricted fd bound a port with BIND_STATIC");
	reset_tab();
}

static void s01b_foreign_kernel_irq(bool fixed, bool unsafe, struct res *r)
{
	reset_tab();
	/* a kernel driver owns port 3: non-shared handler, refcnt -1 */
	int rc = bind_irqhandler(true, 3, false);
	struct irq_info *victim = tab[3];

	sink = rc;
	rc = evtchn_bind(fixed, 3, true, UNRESTRICTED);
	EXPECT(r, rc == -EBUSY, "BIND_STATIC on a kernel-owned port did not fail with -EBUSY");
	EXPECT(r, tab[3] == victim, "the kernel driver's IRQ was freed by BIND_STATIC");
	if (unsafe && tab[3] != victim)
		sink = victim->nhandlers;	/* driver uses its IRQ again */
	reset_tab();
}

static void s01c_virq(bool fixed, bool unsafe, struct res *r)
{
	(void)unsafe;
	reset_tab();
	tab[4] = calloc(1, sizeof(struct irq_info));
	tab[4]->type = IRQT_VIRQ;
	tab[4]->refcnt = -1;
	int rc = evtchn_bind(fixed, 4, true, UNRESTRICTED);
	EXPECT(r, rc == -EBUSY, "BIND_STATIC took over a VIRQ IRQ");
	reset_tab();
}

static void s01d_shared_refcnt(bool fixed, bool unsafe, struct res *r)
{
	reset_tab();
	int rc = evtchn_bind(fixed, 5, false, UNRESTRICTED);	/* fd1 */
	sink = rc;
	struct irq_info *shared_irq = tab[5];

	rc = evtchn_bind(fixed, 5, true, UNRESTRICTED);		/* fd2, same port */
	EXPECT(r, rc == 0, "second descriptor could not share the IRQ");
	EXPECT(r, tab[5] && tab[5]->refcnt == 2, "refcnt of the shared IRQ is not 2");
	evtchn_unbind(5);					/* fd1 unbinds */
	EXPECT(r, tab[5] == shared_irq, "IRQ freed while fd2 still uses it");
	if (unsafe && tab[5] != shared_irq)
		sink = shared_irq->nhandlers;			/* fd2's handler */
	evtchn_unbind(5);					/* fd2 unbinds */
	EXPECT(r, bug_hits == 0, "second unbind found no IRQ (BUG_ON)");
	reset_tab();
}

static void s01e_regression(bool fixed, bool unsafe, struct res *r)
{
	(void)unsafe;
	reset_tab();
	EXPECT(r, evtchn_bind(fixed, 6, false, UNRESTRICTED) == 0, "plain bind failed");
	EXPECT(r, tab[6]->refcnt == 1 && !tab[6]->is_static, "plain bind refcnt/is_static wrong");
	EXPECT(r, evtchn_bind(fixed, 7, true, UNRESTRICTED) == 0, "static bind failed");
	EXPECT(r, tab[7]->refcnt == 1 && tab[7]->is_static, "static bind refcnt/is_static wrong");
	evtchn_unbind(6);
	evtchn_unbind(7);
	EXPECT(r, !tab[6] && !tab[7], "IRQs not freed on last unbind");
	EXPECT(r, bug_hits == 0, "unexpected BUG_ON");
	reset_tab();
}

static void s01f_kernel_nonshared_on_user_irq(bool fixed, bool unsafe, struct res *r)
{
	reset_tab();
	int rc = evtchn_bind(true, 10, false, UNRESTRICTED);	/* user fd owns port 10 */

	sink = rc;
	struct irq_info *user_irq = tab[10];

	rc = bind_irqhandler(fixed, 10, false);			/* a kernel driver binds it too */
	EXPECT(r, rc == -EBUSY, "non-shared kernel bind on a user-owned port did not fail");
	EXPECT(r, tab[10] == user_irq && user_irq->refcnt == 1, "user-owned IRQ was freed or its refcnt changed");
	if (unsafe && tab[10] != user_irq)
		sink = user_irq->nhandlers;
	reset_tab();
}

static void s01g_xenstore_rebind(bool fixed, bool unsafe, struct res *r)
{
	(void)unsafe;
	reset_tab();
	/* xenbus: bind the xenstore port, free_irq(), then bind it again non-shared */
	EXPECT(r, bind_irqhandler(fixed, 9, false) == 0, "first xenstore bind failed");
	struct irq_info *irq = tab[9];

	irq->has_handler = false;
	irq->nhandlers = 0;
	EXPECT(r, bind_irqhandler(fixed, 9, false) == 0, "xenstore rebind after free_irq() failed");
	EXPECT(r, tab[9] == irq && irq->refcnt == -1, "xenstore IRQ changed by the rebind");
	reset_tab();
}

static void s01h_shrt_max(bool fixed, bool unsafe, struct res *r)
{
	reset_tab();
	/* fd0 binds port 8; 32766 gntdev unmap-notify records add evtchn_get() refs */
	EXPECT(r, evtchn_bind(true, 8, false, UNRESTRICTED) == 0, "first bind failed");
	struct irq_info *victim = tab[8];

	victim->refcnt = SHRT_MAX;

	int rc = bind_chip(fixed, 8, true);		/* fd1: BIND_STATIC, shared */

	EXPECT(r, rc == -EBUSY, "shared bind at refcnt SHRT_MAX did not fail with -EBUSY");
	EXPECT(r, victim->refcnt == SHRT_MAX, "refcnt wrapped around");
	if (rc == 0) {
		unbind_from_irq(8);				/* fd1 closes */
		EXPECT(r, tab[8] == victim, "IRQ freed while fd0 and the notify records use it");
		if (unsafe && tab[8] != victim)
			sink = victim->nhandlers;		/* fd0 unbinds */
	}
	reset_tab();
}

static void s01i_make_refcounted_lock(bool fixed, bool unsafe, struct res *r)
{
	(void)unsafe;
	reset_tab();
	/* evtchn_bind_to_user() holds only u->bind_mutex when it calls it */
	EXPECT(r, evtchn_bind(fixed, 11, true, UNRESTRICTED) == 0, "static bind failed");
	EXPECT(r, unlocked_access == 0,
	       "evtchn_make_refcounted() used refcnt without irq_mapping_update_lock");
	EXPECT(r, lock_recursion == 0, "irq_mapping_update_lock taken while already held");
	EXPECT(r, lock_depth == 0, "irq_mapping_update_lock not released");
	EXPECT(r, tab[11]->refcnt == 1 && tab[11]->is_static, "static bind refcnt/is_static wrong");
	reset_tab();
}

/* ---------------------------------------------------------------- 02 */
struct gref {
	struct lh next_gref, next_file;
	void *page;
	unsigned users;
	unsigned gref_id;
	uint64_t file_index;
};
struct gfile { struct lh list; uint64_t index; };
struct gvma { int users, count; struct gref *gref; struct gref **grefs; };

static struct lh gref_list;
static int gref_size, del_count;
static unsigned next_id;

static void gref_reset(void)
{
	lh_init(&gref_list);
	gref_size = 0; del_count = 0; next_id = 100;
}

static void del_gref(bool fixed, struct gref *g)
{
	if (g->gref_id) {
		free(g->page);	/* gnttab_end_foreign_access() frees the page */
	} else if (fixed) {
		free(g->page);	/* new: no grant, free the page here */
	}
	gref_size--;
	del_count++;
	lh_del(&g->next_gref);
	free(g);
}

enum fail { F_NONE, F_KZALLOC, F_PAGE, F_GRANT };
static int add_grefs(bool fixed, struct gfile *f, int count, int fail_at, enum fail kind)
{
	struct lh qg, qf;
	int i, queued = 0;

	lh_init(&qg); lh_init(&qf);
	gref_size += count;		/* done by the ioctl before add_grefs() */
	for (i = 0; i < count; i++) {
		struct gref *g;

		if (i == fail_at && kind == F_KZALLOC)
			goto undo;
		g = calloc(1, sizeof(*g));
		lh_add_tail(&g->next_gref, &qg);
		lh_add_tail(&g->next_file, &qf);
		queued++;
		g->users = 1;
		g->file_index = f->index + i * 4096ULL;
		if (i == fail_at && kind == F_PAGE)
			goto undo;
		g->page = malloc(4096);
		if (i == fail_at && kind == F_GRANT)
			goto undo;
		g->gref_id = next_id++;
	}
	if (qg.next != &qg) {
		qg.prev->next = &gref_list; qg.next->prev = gref_list.prev;
		gref_list.prev->next = qg.next; gref_list.prev = qg.prev;
		qf.prev->next = &f->list; qf.next->prev = f->list.prev;
		f->list.prev->next = qf.next; f->list.prev = qf.prev;
	}
	f->index += count * 4096ULL;
	return 0;
undo:
	gref_size -= fixed ? (count - queued) : (count - i);
	while (!lh_empty(&qf)) {
		struct gref *g = container_of(qf.next, struct gref, next_file);

		lh_del(&g->next_file);
		del_gref(fixed, g);
	}
	return -ENOMEM;
}

static struct gref *find_grefs(struct gfile *f, uint64_t index, int count)
{
	struct gref *rv = NULL;

	for (struct lh *p = f->list.next; p != &f->list; p = p->next) {
		struct gref *g = container_of(p, struct gref, next_file);

		if (g->file_index == index && !rv)
			rv = g;
		if (rv) {
			if (g->file_index != index)
				return NULL;
			index += 4096;
			if (--count == 0)
				return rv;
		}
	}
	return NULL;
}

static struct gvma *gmmap(bool fixed, struct gfile *f, uint64_t index, int count, int insert_fail_at)
{
	struct gref *g = find_grefs(f, index, count);
	struct gvma *v;
	int i;

	if (!g)
		return NULL;
	if (!fixed) {
		v = calloc(1, sizeof(*v));
		v->gref = g; v->users = 1; v->count = count;
		for (i = 0; i < count; i++) {
			g->users++;
			if (i == insert_fail_at)
				return NULL;	/* old: vm_priv and users leaked */
			g = container_of(g->next_file.next, struct gref, next_file);
		}
		return v;
	}
	v = calloc(1, sizeof(*v));
	v->grefs = calloc(count, sizeof(*v->grefs));
	v->users = 1; v->count = count;
	for (i = 0; i < count; i++) {
		v->grefs[i] = g;
		if (i == insert_fail_at) {
			free(v->grefs); free(v);
			return NULL;
		}
		g = container_of(g->next_file.next, struct gref, next_file);
	}
	for (i = 0; i < count; i++)
		v->grefs[i]->users++;
	return v;
}

static void gvma_close(bool fixed, struct gvma *v)
{
	struct gref *g;
	int i;

	if (--v->users)
		return;
	if (!fixed) {
		g = v->gref;
		for (i = 0; i < v->count; i++) {
			struct gref *next = container_of(g->next_gref.next, struct gref, next_gref);

			g->users--;
			if (g->users == 0)
				del_gref(false, g);
			g = next;
		}
	} else {
		for (i = 0; i < v->count; i++) {
			g = v->grefs[i];
			g->users--;
			if (g->users == 0)
				del_gref(true, g);
		}
		free(v->grefs);
	}
	free(v);
}

static void gfile_release(bool fixed, struct gfile *f)
{
	while (!lh_empty(&f->list)) {
		struct gref *g = container_of(f->list.next, struct gref, next_file);

		lh_del(&g->next_file);
		g->users--;
		if (g->users == 0)
			del_gref(fixed, g);
	}
}

static void gfile_init(struct gfile *f) { lh_init(&f->list); f->index = 0; }

static void s02a_cross_file_close(bool fixed, bool unsafe, struct res *r)
{
	struct gfile A, B;

	gref_reset(); gfile_init(&A); gfile_init(&B);
	add_grefs(fixed, &A, 1, -1, F_NONE);
	add_grefs(fixed, &B, 1, -1, F_NONE);
	add_grefs(fixed, &A, 1, -1, F_NONE);
	struct gref *a0 = find_grefs(&A, 0, 1), *a1 = find_grefs(&A, 4096, 1);
	struct gref *b0 = find_grefs(&B, 0, 1);
	struct gvma *v = gmmap(fixed, &A, 0, 2, -1);

	EXPECT(r, v != NULL, "mmap of two grefs failed");
	gvma_close(fixed, v);
	EXPECT(r, del_count == 0, "close freed a gref that is still in use");
	EXPECT(r, a0->users == 1 && a1->users == 1, "grefs of the mapping were not released");
	if (del_count == 0 && b0->users != 1)
		violate(r, "gref of the other file lost its user count");
	if (unsafe)
		gfile_release(fixed, &B);	/* file B closes and walks its list */
	else if (del_count)
		return;				/* b0 is gone: do not touch it */
	gfile_release(fixed, &A);
	gfile_release(fixed, &B);
	EXPECT(r, gref_size == 0, "gref_size not back to 0");
}

static void s02b_undo(bool fixed, enum fail kind, bool unsafe, struct res *r)
{
	struct gfile A;

	(void)unsafe;
	gref_reset(); gfile_init(&A);
	add_grefs(fixed, &A, 4, 2, kind);
	EXPECT(r, gref_size == 0, "gref_size is not 0 after a failed add_grefs");
	EXPECT(r, lh_empty(&gref_list), "grefs left on gref_list");
	gref_size = 0;
}

static void s02c_mmap_fail(bool fixed, bool unsafe, struct res *r)
{
	struct gfile A;

	(void)unsafe;
	gref_reset(); gfile_init(&A);
	add_grefs(fixed, &A, 3, -1, F_NONE);
	struct gref *g0 = find_grefs(&A, 0, 1), *g1 = find_grefs(&A, 4096, 1);
	struct gvma *v = gmmap(fixed, &A, 0, 3, 1);	/* 2nd vm_insert_page() fails */

	EXPECT(r, v == NULL, "mmap should have failed");
	EXPECT(r, g0->users == 1 && g1->users == 1, "failed mmap left use counts raised");
	if (g0->users != 1)
		g0->users = 1;
	if (g1->users != 1)
		g1->users = 1;
	gfile_release(fixed, &A);
	EXPECT(r, gref_size == 0, "gref_size not back to 0");
}

static void s02d_regression(bool fixed, bool unsafe, struct res *r)
{
	struct gfile A;

	(void)unsafe;
	gref_reset(); gfile_init(&A);
	EXPECT(r, add_grefs(fixed, &A, 3, -1, F_NONE) == 0, "alloc failed");
	EXPECT(r, gref_size == 3, "gref_size != 3 after alloc");
	struct gvma *v = gmmap(fixed, &A, 0, 3, -1);
	EXPECT(r, v != NULL, "mmap failed");
	gfile_release(fixed, &A);			/* close(fd) before munmap */
	EXPECT(r, del_count == 0, "grefs freed while still mapped");
	gvma_close(fixed, v);
	EXPECT(r, del_count == 3 && gref_size == 0, "grefs not freed by the last unmap");
	/* kzalloc failure: gref_size was already right */
	gfile_init(&A);
	add_grefs(fixed, &A, 4, 2, F_KZALLOC);
	EXPECT(r, gref_size == 0, "kzalloc failure accounting changed");
}

/* ---------------------------------------------------------------- 03 */
struct uitem {
	bool armed;		/* delayed work armed */
	int offset, count;
	bool used;
};
struct gmap {
	int count, users, live_grants;
	bool *being_removed, *unmapped;
	bool pinned;			/* page_count() > 1: unmap is deferred */
	struct uitem embedded;		/* old */
	struct uitem *items;		/* new: one per page */
	struct uitem *pending[16];
	int npending, reinit_armed;
};

static void do_unmap(struct gmap *m, struct uitem *it)
{
	for (int i = 0; i < it->count; i++)
		if (!m->unmapped[it->offset + i]) {
			m->unmapped[it->offset + i] = true;
			m->live_grants--;
		}
	m->users--;		/* gntdev_put_map() in the done callback */
}

static void unmap_refs_async(struct gmap *m, struct uitem *it)
{
	if (it->armed) {	/* INIT_DELAYED_WORK() on an armed timer */
		m->reinit_armed++;
		for (int i = 0; i < m->npending; i++)
			if (m->pending[i] == it)
				m->pending[i] = m->pending[--m->npending];
		it->armed = false;
	}
	if (m->pinned) {
		it->armed = true;
		m->pending[m->npending++] = it;
		return;
	}
	do_unmap(m, it);
}

static void unmap_one_range(bool fixed, struct gmap *m, int offset, int pages)
{
	struct uitem *it = fixed ? &m->items[offset] : &m->embedded;

	it->offset = offset; it->count = pages;
	m->users++;
	unmap_refs_async(m, it);
}

static void unmap_grant_pages(bool fixed, struct gmap *m, int offset, int pages)
{
	int range;

	if (m->live_grants == 0)
		return;
	while (pages) {
		while (pages && m->being_removed[offset]) {
			offset++; pages--;
		}
		range = 0;
		while (range < pages) {
			if (m->being_removed[offset + range])
				break;
			m->being_removed[offset + range] = true;
			range++;
		}
		if (range)
			unmap_one_range(fixed, m, offset, range);
		offset += range;
		pages -= range;
	}
}

static void fire_pending(struct gmap *m)
{
	m->pinned = false;
	while (m->npending) {
		struct uitem *it = m->pending[--m->npending];

		it->armed = false;
		do_unmap(m, it);
	}
}

static struct gmap *gmap_new(int count)
{
	struct gmap *m = calloc(1, sizeof(*m));

	m->count = count; m->users = 1; m->live_grants = count;
	m->being_removed = calloc(count, sizeof(bool));
	m->unmapped = calloc(count, sizeof(bool));
	m->items = calloc(count, sizeof(*m->items));
	return m;
}
static void gmap_free(struct gmap *m)
{
	free(m->being_removed); free(m->unmapped); free(m->items); free(m);
}

static void s03a_two_ranges(bool fixed, bool unsafe, struct res *r)
{
	(void)unsafe;
	struct gmap *m = gmap_new(8);

	/* page 3 was unmapped earlier: a hole in the requested range */
	m->being_removed[3] = true; m->unmapped[3] = true; m->live_grants--;
	m->pinned = true;
	unmap_grant_pages(fixed, m, 0, 8);
	fire_pending(m);
	EXPECT(r, m->reinit_armed == 0, "INIT_DELAYED_WORK() ran on an armed work item");
	EXPECT(r, m->live_grants == 0, "grants of the first range were never unmapped");
	EXPECT(r, m->users == 1, "map reference leaked");
	gmap_free(m);
}

static void s03b_two_calls(bool fixed, bool unsafe, struct res *r)
{
	(void)unsafe;
	struct gmap *m = gmap_new(8);

	m->pinned = true;
	unmap_grant_pages(fixed, m, 0, 2);	/* VMA split: two separate calls */
	unmap_grant_pages(fixed, m, 4, 2);
	fire_pending(m);
	EXPECT(r, m->reinit_armed == 0, "INIT_DELAYED_WORK() ran on an armed work item");
	EXPECT(r, m->live_grants == 4, "wrong set of grants unmapped");
	EXPECT(r, m->unmapped[0] && m->unmapped[1] && m->unmapped[4] && m->unmapped[5],
	       "a requested range stayed mapped");
	gmap_free(m);
}

static void s03c_regression(bool fixed, bool unsafe, struct res *r)
{
	(void)unsafe;
	struct gmap *m = gmap_new(8);

	unmap_grant_pages(fixed, m, 0, 8);		/* not pinned: done at once */
	EXPECT(r, m->live_grants == 0 && m->users == 1, "plain unmap changed");
	m->pinned = true;
	struct gmap *n = gmap_new(4);
	n->pinned = true;
	unmap_grant_pages(fixed, n, 0, 4);		/* one deferred range */
	fire_pending(n);
	EXPECT(r, n->live_grants == 0 && n->users == 1 && n->reinit_armed == 0,
	       "single deferred range changed");
	gmap_free(n);
	gmap_free(m);
}

/* ---------------------------------------------------------------- 04 */
struct dmap { struct lh next; int users; bool freed_flag; };
static struct lh priv_maps;
static int dmap_puts;

static void dput(struct dmap *m)
{
	dmap_puts++;
	if (--m->users == 0)
		free(m);
}

static struct dmap *dmabuf_export(bool fixed)
{
	struct dmap *m = calloc(1, sizeof(*m));

	m->users = 1;
	if (!fixed)
		lh_add_tail(&m->next, &priv_maps);	/* old: map on priv->maps */
	return m;
}

/* IOCTL_GNTDEV_UNMAP_GRANT_REF: finds the map in priv->maps by index */
static int ioctl_unmap_grant_ref(struct dmap *target)
{
	for (struct lh *p = priv_maps.next; p != &priv_maps; p = p->next)
		if (container_of(p, struct dmap, next) == target) {
			lh_del(p);
			dput(target);
			return 0;
		}
	return -ENOENT;
}

static void dmabuf_release(bool fixed, struct dmap *m)
{
	if (!fixed)
		lh_del(&m->next);	/* dmabuf_exp_remove_map(): list_del() */
	dput(m);
}

static void s04a_premature_unmap(bool fixed, bool unsafe, struct res *r)
{
	lh_init(&priv_maps); dmap_puts = 0;
	struct dmap *m = dmabuf_export(fixed);
	int rc = ioctl_unmap_grant_ref(m);

	EXPECT(r, rc == -ENOENT, "ioctl found and released the dma-buf's map");
	if (rc == 0 && !unsafe)
		return;			/* map is freed: the release would be a UAF */
	dmabuf_release(fixed, m);
	EXPECT(r, dmap_puts == 1, "map reference dropped more than once");
}

static void s04b_regression(bool fixed, bool unsafe, struct res *r)
{
	(void)unsafe;
	lh_init(&priv_maps); dmap_puts = 0;
	struct dmap *m = dmabuf_export(fixed);

	dmabuf_release(fixed, m);
	EXPECT(r, dmap_puts == 1, "normal release did not drop the one reference");
	EXPECT(r, lh_empty(&priv_maps), "map left on priv->maps");
	/* export error path: map_grant_pages() failed */
	m = dmabuf_export(fixed);
	if (fixed)
		dput(m);
	else {
		lh_del(&m->next);
		dput(m);
	}
	EXPECT(r, lh_empty(&priv_maps), "map left on priv->maps after export error");
}

/* ------------------------------------------------------------ driver */
typedef void (*scn)(bool fixed, bool unsafe, struct res *r);
static void s02b_page(bool f, bool u, struct res *r) { s02b_undo(f, F_PAGE, u, r); }
static void s02b_grant(bool f, bool u, struct res *r) { s02b_undo(f, F_GRANT, u, r); }

static const struct {
	const char *id, *what;
	scn fn;
	bool memdefect;	/* old code is a memory error in unsafe mode */
	const char *san;	/* sanitizer expected for the old code */
} scn_tab[] = {
	{ "evtchn-a", "BIND_STATIC on a restricted descriptor", s01a_restrict, false, NULL },
	{ "evtchn-b", "BIND_STATIC on a kernel-owned port", s01b_foreign_kernel_irq, true, "heap-use-after-free" },
	{ "evtchn-c", "BIND_STATIC on a VIRQ port", s01c_virq, false, NULL },
	{ "evtchn-d", "shared IRQ refcnt overwritten", s01d_shared_refcnt, true, "heap-use-after-free" },
	{ "evtchn-e", "regression: normal and static binds", s01e_regression, false, NULL },
	{ "evtchn-f", "kernel non-shared bind on a user-owned port", s01f_kernel_nonshared_on_user_irq, true, "heap-use-after-free" },
	{ "evtchn-g", "regression: xenstore port rebind after free_irq", s01g_xenstore_rebind, false, NULL },
	{ "evtchn-h", "shared bind at refcnt SHRT_MAX wraps refcnt", s01h_shrt_max, true, "heap-use-after-free" },
	{ "evtchn-i", "evtchn_make_refcounted() holds irq_mapping_update_lock", s01i_make_refcounted_lock, false, NULL },
	{ "gntalloc-a", "munmap walks the global gref list", s02a_cross_file_close, true, "heap-use-after-free" },
	{ "gntalloc-b", "add_grefs undo, alloc_page() failure", s02b_page, false, NULL },
	{ "gntalloc-c", "add_grefs undo, grant failure (page leak)", s02b_grant, true, "LeakSanitizer" },
	{ "gntalloc-d", "mmap error path", s02c_mmap_fail, true, "LeakSanitizer" },
	{ "gntalloc-e", "regression: alloc, map, close, unmap", s02d_regression, false, NULL },
	{ "gntdev-unmap-a", "two ranges with a hole, work armed", s03a_two_ranges, false, NULL },
	{ "gntdev-unmap-b", "two unmap calls, first still armed", s03b_two_calls, false, NULL },
	{ "gntdev-unmap-c", "regression: single range, immediate and deferred", s03c_regression, false, NULL },
	{ "dmabuf-a", "UNMAP_GRANT_REF on an exported map", s04a_premature_unmap, true, "heap-use-after-free" },
	{ "dmabuf-b", "regression: export, release, error path", s04b_regression, false, NULL },
};
#define NSCN (sizeof(scn_tab) / sizeof(scn_tab[0]))

static int run_child(const char *self, size_t idx, bool fixed, char *out, size_t outsz)
{
	int pfd[2], status;
	pid_t pid;
	char arg[32];
	ssize_t n, tot = 0;

	if (pipe(pfd))
		return -1;
	snprintf(arg, sizeof(arg), "%zu:%d", idx, fixed);
	pid = fork();
	if (pid == 0) {
		dup2(pfd[1], 2); dup2(pfd[1], 1);
		close(pfd[0]); close(pfd[1]);
		setenv("ASAN_OPTIONS", "detect_leaks=1:halt_on_error=1", 1);
		execl(self, self, "--crash", arg, (char *)NULL);
		_exit(127);
	}
	close(pfd[1]);
	while ((n = read(pfd[0], out + tot, outsz - 1 - tot)) > 0)
		tot += n;
	out[tot] = 0;
	close(pfd[0]);
	waitpid(pid, &status, 0);
	return WIFEXITED(status) ? WEXITSTATUS(status) : 128 + WTERMSIG(status);
}

int main(int argc, char **argv)
{
	int bad = 0;

	if (argc == 3 && !strcmp(argv[1], "--crash")) {
		size_t idx = strtoul(argv[2], NULL, 10);
		bool fixed = strchr(argv[2], ':')[1] == '1';
		struct res r = { 0 };

		scn_tab[idx].fn(fixed, true, &r);
		return r.violations ? 1 : 0;
	}

	printf("== check mode: invariants, no access to freed memory\n");
	for (size_t i = 0; i < NSCN; i++) {
		struct res pre = { 0 }, post = { 0 };

		scn_tab[i].fn(false, false, &pre);
		scn_tab[i].fn(true, false, &post);
		/* regression cases (".e", "c" of 03, "b" of 04) must pass on both */
		bool regress = strstr(scn_tab[i].what, "regression") != NULL;
		bool pre_ok = regress ? pre.violations == 0 : pre.violations > 0;
		bool post_ok = post.violations == 0;

		printf("%s %s\n    pre-fix : %s%s\n    post-fix: %s%s\n", scn_tab[i].id,
		       scn_tab[i].what,
		       regress ? "PASS" : (pre.violations ? "FAIL (defect reproduced): " : "NOT REPRODUCED"),
		       pre.violations && !regress ? pre.first : "",
		       post_ok ? "PASS" : "FAIL: ", post_ok ? "" : post.first);
		if (!pre_ok || !post_ok)
			bad++;
	}

	printf("\n== crash mode: AddressSanitizer/LeakSanitizer in a child process\n");
	for (size_t i = 0; i < NSCN; i++) {
		if (!scn_tab[i].memdefect)
			continue;
		char out[8192];
		int rc = run_child(argv[0], i, false, out, sizeof(out));
		char *line = strstr(out, "ERROR: ");
		bool seen = strstr(out, scn_tab[i].san) != NULL;
		bool seen_pre = rc != 0 && seen;

		printf("%s pre-fix : exit %d, %.*s\n", scn_tab[i].id, rc,
		       line ? (int)strcspn(line, "\n") : 0, line ? line : "no sanitizer report");
		rc = run_child(argv[0], i, true, out, sizeof(out));
		bool post_clean = rc == 0 && !strstr(out, "Sanitizer") && !strstr(out, "runtime error");

		printf("%s post-fix: exit %d, %s\n", scn_tab[i].id, rc,
		       post_clean ? "no sanitizer report" : out);
		if (!seen_pre || !post_clean)
			bad++;
	}
	/* every post-fix scenario once more in crash mode (unsafe accesses on) */
	for (size_t i = 0; i < NSCN; i++) {
		char out[8192];
		int rc = run_child(argv[0], i, true, out, sizeof(out));

		if (rc != 0 || strstr(out, "Sanitizer") || strstr(out, "runtime error")) {
			printf("%s post-fix crash-mode run FAILED: %s\n", scn_tab[i].id, out);
			bad++;
		}
	}
	printf("\n%s: %d unexpected result(s)\n", bad ? "FAIL" : "PASS", bad);
	return bad ? 1 : 0;
}
