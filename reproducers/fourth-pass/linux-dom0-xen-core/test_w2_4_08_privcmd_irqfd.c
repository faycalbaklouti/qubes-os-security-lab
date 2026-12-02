#include <assert.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>

struct list_head { struct list_head *next, *prev; };
static inline void INIT_LIST_HEAD(struct list_head *h) { h->next = h; h->prev = h; }
static inline int list_empty(const struct list_head *h) { return h->next == h; }
static inline void list_add_tail(struct list_head *n, struct list_head *h) {
	n->next = h; n->prev = h->prev; h->prev->next = n; h->prev = n;
}
static inline void list_del_init(struct list_head *e) {
	e->prev->next = e->next; e->next->prev = e->prev; INIT_LIST_HEAD(e);
}

struct privcmd_kernel_irqfd {
	int eventfd_ref;
	struct list_head list;
	bool work_queued;
};

static struct list_head irqfds_list = { &irqfds_list, &irqfds_list };
static struct privcmd_kernel_irqfd *wq_slots[8];
static int wq_head = 0, wq_tail = 0;

static void queue_shutdown(struct privcmd_kernel_irqfd *k) {
	if (!k->work_queued) {
		k->work_queued = true;
		wq_slots[wq_tail++] = k;
	}
}

static void irqfd_deactivate(struct privcmd_kernel_irqfd *k) {
	list_del_init(&k->list);
	queue_shutdown(k);
}

static void irqfd_wakeup_hup(struct privcmd_kernel_irqfd *k) {
#if PATCHED
	if (!list_empty(&k->list))
		irqfd_deactivate(k);
#else
	irqfd_deactivate(k);
#endif
}

static void run_one_shutdown(void (*mid_srcu_hook)(struct privcmd_kernel_irqfd *)) {
	struct privcmd_kernel_irqfd *k = wq_slots[wq_head++];
	/* Kernel workqueue clears PENDING bit BEFORE calling worker function */
	k->work_queued = false;
	/* Worker blocks in synchronize_srcu() BEFORE removing wait queue */
	if (mid_srcu_hook)
		mid_srcu_hook(k);
	/* Worker finishes: eventfd_ctx_put() + kfree(kirqfd) */
	k->eventfd_ref--;
	free(k);
}

static void hook_close_eventfd(struct privcmd_kernel_irqfd *k) {
	irqfd_wakeup_hup(k);
}

int main(void) {
	struct privcmd_kernel_irqfd *k = calloc(1, sizeof(*k));
	k->eventfd_ref = 1;
	INIT_LIST_HEAD(&k->list);
	list_add_tail(&k->list, &irqfds_list);

	/* 1. DEASSIGN deactivates kirqfd and queues shutdown */
	irqfd_deactivate(k);
	/* 2. Worker 1 begins shutdown; while in synchronize_srcu(), eventfd closes (EPOLLHUP) */
	run_one_shutdown(hook_close_eventfd);
	/* 3. Drain any re-queued shutdown work: Pre-fix hits ASan heap-use-after-free + double-free! */
	while (wq_head < wq_tail)
		run_one_shutdown(NULL);

	printf("W2-4-08 PASS\n");
	return 0;
}
