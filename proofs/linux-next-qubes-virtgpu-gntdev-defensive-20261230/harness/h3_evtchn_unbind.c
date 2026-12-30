/*
 * evtchn eventfd teardown on IOCTL_EVTCHN_UNBIND and on close. Compiles the
 * real eventfd teardown functions, the UNBIND ioctl case and evtchn_release().
 * usage: h3 unbind|other-port|close|unknown
 */
#include "kshim.h"

typedef u32 evtchn_port_t;
typedef u16 domid_t;
#define NPORTS 16
#define IOCTL_EVTCHN_UNBIND 2

struct eventfd_ctx { int refs; };
struct work_struct {
	void (*func)(struct work_struct *);
	bool pending;
};
struct workqueue_struct { int unused; };
typedef struct { int unused; } wait_queue_entry_t;
typedef struct { int unused; } poll_table;
typedef struct { int unused; } spinlock_t;
struct srcu_struct { int unused; };
struct inode { int unused; };
struct rb_node { struct rb_node *rb_left; };
struct rb_root { struct rb_node *rb_node; };
#define rb_entry(p, t, m) container_of(p, t, m)

struct per_user_data {
	struct rb_root evtchns;
	evtchn_port_t *ring;
	const char *name;
};
struct file { void *private_data; };
struct user_evtchn {
	struct rb_node node;
	struct per_user_data *user;
	evtchn_port_t port;
};
struct ioctl_evtchn_unbind { evtchn_port_t port; };

/* The Xen event channel layer: one reference count per open port. */
static struct { int refcnt; bool open; } info[NPORTS];

static int evtchn_get(evtchn_port_t port)
{
	if (port >= NPORTS || info[port].refcnt <= 0)
		return -EINVAL;
	info[port].refcnt++;
	return 0;
}

static void evtchn_put(evtchn_port_t port)
{
	if (--info[port].refcnt == 0)
		info[port].open = false;
}

static unsigned int xen_evtchn_nr_channels(void) { return NPORTS; }
static int irq_from_evtchn(evtchn_port_t port) { return (int)port; }
static void disable_irq(int irq) { (void)irq; }
static void evtchn_free_ring(evtchn_port_t *ring) { free(ring); }
static int copy_from_user(void *to, const void *from, size_t n)
{
	memcpy(to, from, n);
	return 0;
}

static struct user_evtchn *find_evtchn(struct per_user_data *u,
				       evtchn_port_t port)
{
	struct rb_node *n;

	for (n = u->evtchns.rb_node; n; n = n->rb_left)
		if (rb_entry(n, struct user_evtchn, node)->port == port)
			return rb_entry(n, struct user_evtchn, node);
	return NULL;
}

static void evtchn_unbind_from_user(struct per_user_data *u,
				    struct user_evtchn *evtchn)
{
	struct rb_node **pp = &u->evtchns.rb_node;

	while (*pp != &evtchn->node)
		pp = &(*pp)->rb_left;
	*pp = evtchn->node.rb_left;
	evtchn_put(evtchn->port);
	free(evtchn);
}

/* Workqueue, spinlock and eventfd stand-ins. Queued work runs on flush. */
static struct workqueue_struct wq_storage;
static struct workqueue_struct *evtchn_eventfd_cleanup_wq = &wq_storage;
static spinlock_t evtchn_eventfds_lock;
static struct srcu_struct evtchn_eventfds_srcu;
static struct list_head evtchn_eventfds_list;
static struct work_struct *queued[NPORTS * 2];
static int nqueued;

#define spin_lock_irqsave(l, f) do { (void)(l); (f) = 0; } while (0)
#define spin_unlock_irqrestore(l, f) do { (void)(l); (void)(f); } while (0)
#define INIT_WORK(w, fn) do { (w)->func = (fn); (w)->pending = false; } while (0)
static void queue_work(struct workqueue_struct *wq, struct work_struct *w)
{
	(void)wq;
	queued[nqueued++] = w;
}
static void flush_workqueue(struct workqueue_struct *wq)
{
	(void)wq;
	while (nqueued) {
		struct work_struct *w = queued[--nqueued];

		w->func(w);
	}
}
static void synchronize_srcu(struct srcu_struct *s) { (void)s; }
static void cancel_work_sync(struct work_struct *w) { (void)w; }
static void eventfd_ctx_remove_wait_queue(struct eventfd_ctx *c,
					  wait_queue_entry_t *w, u64 *cnt)
{
	(void)c; (void)w; *cnt = 0;
}
static void eventfd_ctx_put(struct eventfd_ctx *c)
{
	if (--c->refs == 0)
		free(c);
}

#include "struct_evtchn_eventfd.inc"
#include "evtchn_eventfd_is_active.inc"
#include "evtchn_eventfd_deactivate.inc"
#include "evtchn_eventfd_shutdown.inc"
#include "evtchn_eventfd_release.inc"
#include "evtchn_release.inc"

static long do_unbind(struct per_user_data *u, void *uarg)
{
	long rc = 0;

	switch (IOCTL_EVTCHN_UNBIND) {
#include "evtchn_unbind_case.inc"
	}
	return rc;
}

/* A bound port, and an eventfd registered on it as IOCTL_EVTCHN_EVENTFD does. */
static void bind_port(struct per_user_data *u, evtchn_port_t port)
{
	struct user_evtchn *e = calloc(1, sizeof(*e));

	e->port = port;
	e->user = u;
	e->node.rb_left = u->evtchns.rb_node;
	u->evtchns.rb_node = &e->node;
	info[port].refcnt = 1;
	info[port].open = true;
}

static void assign_eventfd(struct per_user_data *u, evtchn_port_t port)
{
	struct evtchn_eventfd *k = calloc(1, sizeof(*k));

	k->eventfd = calloc(1, sizeof(*k->eventfd));
	k->eventfd->refs = 1;
	k->port = port;
	k->user = u;
	CHECK(evtchn_get(port) == 0, "evtchn_get failed");
	INIT_WORK(&k->shutdown, evtchn_eventfd_shutdown);
	list_add_tail(&k->list, &evtchn_eventfds_list);
}

static int active_eventfds(void)
{
	struct evtchn_eventfd *k;
	int n = 0;

	list_for_each_entry(k, &evtchn_eventfds_list, list)
		n++;
	return n;
}

int main(int argc, char **argv)
{
	struct per_user_data *u = calloc(1, sizeof(*u));
	struct file filp = { u };
	struct ioctl_evtchn_unbind ub = { 7 };
	long rc;

	setvbuf(stdout, NULL, _IONBF, 0);
	if (argc != 2)
		return 2;
	INIT_LIST_HEAD(&evtchn_eventfds_list);
	u->ring = calloc(4, sizeof(*u->ring));
	u->name = strdup("evtchn");
	bind_port(u, 7);
	assign_eventfd(u, 7);
	bind_port(u, 9);
	assign_eventfd(u, 9);

	if (!strcmp(argv[1], "unbind")) {
		rc = do_unbind(u, &ub);
		flush_workqueue(evtchn_eventfd_cleanup_wq);
		CHECK(rc == 0, "UNBIND returned %ld", rc);
		CHECK(!info[7].open, "port 7 is still open after UNBIND (refcnt %d), pinned by its eventfd",
		      info[7].refcnt);
		CHECK(active_eventfds() == 1, "%d eventfds left, want only the one on port 9",
		      active_eventfds());
		CHECK(info[9].open && info[9].refcnt == 2, "port 9 was disturbed");
	} else if (!strcmp(argv[1], "other-port")) {
		ub.port = 9;
		rc = do_unbind(u, &ub);
		flush_workqueue(evtchn_eventfd_cleanup_wq);
		CHECK(rc == 0, "UNBIND returned %ld", rc);
		CHECK(info[7].open && info[7].refcnt == 2, "port 7 was disturbed");
	} else if (!strcmp(argv[1], "unknown")) {
		ub.port = 3;
		rc = do_unbind(u, &ub);
		CHECK(rc == -ENOTCONN, "UNBIND of an unbound port returned %ld", rc);
		CHECK(active_eventfds() == 2, "unrelated eventfds were released");
	} else if (strcmp(argv[1], "close")) {
		return 2;
	}

	/* Closing the file tears down whatever is left. */
	evtchn_release(NULL, &filp);
	flush_workqueue(evtchn_eventfd_cleanup_wq);
	CHECK(active_eventfds() == 0, "%d eventfds survive close", active_eventfds());
	CHECK(!info[7].open && !info[9].open, "ports still open after close (7:%d 9:%d)",
	      info[7].refcnt, info[9].refcnt);

	printf("%s %s\n", harness_failures ? "DEFECT" : "OK", argv[1]);
	return harness_failures ? 1 : 0;
}
