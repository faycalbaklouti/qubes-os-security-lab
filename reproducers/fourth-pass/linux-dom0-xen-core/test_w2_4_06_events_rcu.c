#include <assert.h>
#include <pthread.h>
#include <stdatomic.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

struct list_head { struct list_head *next, *prev; };
static inline void INIT_LIST_HEAD(struct list_head *h) { h->next = h; h->prev = h; }
static inline int list_empty(const struct list_head *h) { return h->next == h; }
static inline void list_add(struct list_head *n, struct list_head *h) {
	n->next = h->next; n->prev = h; h->next->prev = n; h->next = n;
}
static inline void list_del_init(struct list_head *e) {
	e->prev->next = e->next; e->next->prev = e->prev; INIT_LIST_HEAD(e);
}

struct xenbus_device {
	atomic_int refcnt;
	atomic_int events;
};

struct irq_info {
	struct list_head eoi_list;
	unsigned int irq;
	atomic_uint evtchn;
	struct xenbus_device *interdomain;
};

static struct irq_info *irq_table[16];
static struct list_head percpu_eoi_list = { &percpu_eoi_list, &percpu_eoi_list };
static pthread_mutex_t eoi_list_lock = PTHREAD_MUTEX_INITIALIZER;
static atomic_int rcu_readers = 0;

static void rcu_read_lock(void) { atomic_fetch_add(&rcu_readers, 1); }
static void rcu_read_unlock(void) { atomic_fetch_sub(&rcu_readers, 1); }
static void synchronize_rcu_mock(void) {
	while (atomic_load(&rcu_readers) > 0) {}
}

#if PATCHED
static void dev_get(struct xenbus_device *d) { atomic_fetch_add(&d->refcnt, 1); }
#endif
static void dev_put(struct xenbus_device *d) {
	if (atomic_fetch_sub(&d->refcnt, 1) == 1)
		free(d);
}

static void delayed_free_irq(struct irq_info *info) {
	synchronize_rcu_mock();
#if PATCHED
	pthread_mutex_lock(&eoi_list_lock);
	if (!list_empty(&info->eoi_list))
		list_del_init(&info->eoi_list);
	pthread_mutex_unlock(&eoi_list_lock);
#endif
	irq_table[info->irq] = NULL;
#if PATCHED
	if (info->interdomain)
		dev_put(info->interdomain);
#endif
	free(info);
}

static uint32_t evtchn_from_irq_with_hook(unsigned int irq, void (*preempt_hook)(void)) {
#if PATCHED
	rcu_read_lock();
#endif
	struct irq_info *info = irq_table[irq];
	if (!info) {
#if PATCHED
		rcu_read_unlock();
#endif
		return 0;
	}
	if (preempt_hook) preempt_hook();
	uint32_t ch = atomic_load(&info->evtchn);
#if PATCHED
	rcu_read_unlock();
#endif
	return ch;
}

static void lateeoi_list_add(struct irq_info *info) {
	pthread_mutex_lock(&eoi_list_lock);
#if PATCHED
	if (atomic_load(&info->evtchn) == 0 || !list_empty(&info->eoi_list)) {
		pthread_mutex_unlock(&eoi_list_lock);
		return;
	}
#endif
	list_add(&info->eoi_list, &percpu_eoi_list);
	pthread_mutex_unlock(&eoi_list_lock);
}

static struct irq_info *g_info_for_hook;
static void *free_thread_fn(void *arg) {
	struct irq_info *info = arg;
	atomic_store(&info->evtchn, 0);
	delayed_free_irq(info);
	return NULL;
}

static pthread_t g_th;
static void preempt_hook_trigger_free(void) {
	pthread_create(&g_th, NULL, free_thread_fn, g_info_for_hook);
	for (volatile int i = 0; i < 1000000; i++) {}
}

int main(int argc, char **argv) {
	int mode = (argc > 1) ? atoi(argv[1]) : 0;

	if (mode == 0 || mode == 1) {
		/* Sub-test 1: RCU-less evtchn_from_irq() vs delayed_free_irq() */
		struct irq_info *info1 = calloc(1, sizeof(*info1));
		INIT_LIST_HEAD(&info1->eoi_list);
		info1->irq = 1;
		atomic_init(&info1->evtchn, 11);
		irq_table[1] = info1;
		g_info_for_hook = info1;
		(void)evtchn_from_irq_with_hook(1, preempt_hook_trigger_free);
		pthread_join(g_th, NULL);
	}

	if (mode == 0 || mode == 2) {
		/* Sub-test 2: handle_irq_for_port() info->u.interdomain UAF */
		struct xenbus_device *dev = calloc(1, sizeof(*dev));
		atomic_init(&dev->refcnt, 1);
		atomic_init(&dev->events, 0);
		struct irq_info *info2 = calloc(1, sizeof(*info2));
		INIT_LIST_HEAD(&info2->eoi_list);
		info2->irq = 2;
		atomic_init(&info2->evtchn, 22);
		info2->interdomain = dev;
#if PATCHED
		dev_get(dev);
#endif
		irq_table[2] = info2;

		rcu_read_lock();
		struct xenbus_device *d = info2->interdomain;
		atomic_store(&info2->evtchn, 0);
		dev_put(dev);
		atomic_fetch_add(&d->events, 1);
		rcu_read_unlock();
		delayed_free_irq(info2);
	}

	if (mode == 0 || mode == 3) {
		/* Sub-test 3: lateeoi_list_add() vs xen_free_irq() UAF */
		struct irq_info *info3 = calloc(1, sizeof(*info3));
		INIT_LIST_HEAD(&info3->eoi_list);
		info3->irq = 3;
		atomic_init(&info3->evtchn, 33);
		irq_table[3] = info3;

		rcu_read_lock();
		atomic_store(&info3->evtchn, 0);
		assert(list_empty(&info3->eoi_list));
		lateeoi_list_add(info3);
		rcu_read_unlock();
		delayed_free_irq(info3);
		if (!list_empty(&percpu_eoi_list)) {
			struct irq_info *elem = (struct irq_info *)percpu_eoi_list.next;
			(void)atomic_load(&elem->evtchn);
			list_del_init(&elem->eoi_list);
		}
		assert(list_empty(&percpu_eoi_list));
	}

	printf("W2-4-06 mode=%d PASS\n", mode);
	return 0;
}
