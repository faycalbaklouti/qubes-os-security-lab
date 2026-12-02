/*
 * Standalone ASan/UBSan regression model for M4-02:
 *   drivers/xen/xen-pciback/xenbus.c:67-86 (xen_pcibk_disconnect)
 *   drivers/xen/xen-pciback/pciback_ops.c:397-407 (xen_pcibk_do_op)
 *   drivers/xen/events/events_base.c:313-325, 565-687, 773-786
 *   Linux 6.18.63 / 6.18.64 (unpatched upstream)
 *
 * Pre-fix:
 *   1. xen_pcibk_disconnect() unbinds the event channel IRQ BEFORE flushing
 *      pdev->op_work (xen_pcibk_do_op).
 *   2. xen_pcibk_do_op() invokes xen_irq_lateeoi(irq, 0) concurrently with
 *      unbind_from_irqhandler() -> xen_irq_info_cleanup() -> xen_free_irq().
 *   3. When ctrl->defer_eoi set info->eoi_time != 0 && info->irq_epoch ==
 *      per_cpu(irq_epoch, cpu), xen_irq_lateeoi_locked() reads valid
 *      info->evtchn before cleanup, then calls lateeoi_list_add(info) AFTER
 *      xen_free_irq() checked list_empty(&info->eoi_list) and scheduled
 *      delayed_free_irq().
 *   4. delayed_free_irq() calls kfree(info) while info is still linked on
 *      per_cpu(lateeoi).eoi_list -> xen_irq_lateeoi_worker() triggers
 *      Ring-0 heap-use-after-free read/write on struct irq_info!
 *
 * Post-fix:
 *   1. xen_pcibk_disconnect() marks disconnecting, disables IRQ, flushes
 *      op_work, and ONLY THEN calls unbind_from_irqhandler().
 *   2. events_base.c re-checks VALID_EVTCHN(info->evtchn) inside
 *      lateeoi_list_add() under eoi_list_lock, and delayed_free_irq()
 *      unlinks eoi_list if non-empty before kfree(info).
 */
#include <assert.h>
#include <pthread.h>
#include <stdatomic.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define INVALID_EVTCHN_IRQ (-1)
#define VALID_EVTCHN(chn) ((chn) != 0)
#define MAX_IRQS 64

struct list_head {
	struct list_head *next, *prev;
};

static inline void INIT_LIST_HEAD(struct list_head *list)
{
	list->next = list;
	list->prev = list;
}

static inline bool list_empty(const struct list_head *head)
{
	return head->next == head;
}

static inline void list_add(struct list_head *new_node, struct list_head *head)
{
	struct list_head *next = head->next;

	next->prev = new_node;
	new_node->next = next;
	new_node->prev = head;
	head->next = new_node;
}

static inline void list_del_init(struct list_head *entry)
{
	entry->next->prev = entry->prev;
	entry->prev->next = entry->next;
	INIT_LIST_HEAD(entry);
}

/* Faithful subset of drivers/xen/events/events_base.c struct irq_info */
struct irq_info {
	struct list_head eoi_list;
	unsigned int irq;
	_Atomic uint32_t evtchn;
	unsigned short eoi_cpu;
	unsigned int irq_epoch;
	uint64_t eoi_time;
	uint8_t is_active;
	uint8_t spurious_cnt;
};

struct lateeoi_work {
	pthread_mutex_t eoi_list_lock;
	struct list_head eoi_list;
};

static struct lateeoi_work g_lateeoi;
static struct irq_info *g_irq_chip_data[MAX_IRQS];
static unsigned int g_per_cpu_irq_epoch = 42;
static uint64_t g_jiffies = 1000;

static pthread_barrier_t b_after_evtchn_read;
static pthread_barrier_t b_after_free_irq;

static void lateeoi_list_del(struct irq_info *info)
{
	pthread_mutex_lock(&g_lateeoi.eoi_list_lock);
	list_del_init(&info->eoi_list);
	pthread_mutex_unlock(&g_lateeoi.eoi_list_lock);
}

static void lateeoi_list_add(struct irq_info *info)
{
	pthread_mutex_lock(&g_lateeoi.eoi_list_lock);
#if !VULN_PREFIX
	if (!VALID_EVTCHN(atomic_load(&info->evtchn))) {
		pthread_mutex_unlock(&g_lateeoi.eoi_list_lock);
		return;
	}
#endif
	list_add(&info->eoi_list, &g_lateeoi.eoi_list);
	pthread_mutex_unlock(&g_lateeoi.eoi_list_lock);
}

static void xen_irq_lateeoi_locked(struct irq_info *info, bool spurious,
				   bool inject_race)
{
	uint32_t evtchn = atomic_load(&info->evtchn);

	if (!VALID_EVTCHN(evtchn) || !list_empty(&info->eoi_list))
		return;

	if (!spurious)
		info->spurious_cnt = 0;

	if (inject_race) {
		/* Synchronize right after reading valid info->evtchn */
		pthread_barrier_wait(&b_after_evtchn_read);
		/* Wait until xen_free_irq() checks list_empty(&info->eoi_list) */
		pthread_barrier_wait(&b_after_free_irq);
	}

	if (info->eoi_time && info->irq_epoch == g_per_cpu_irq_epoch) {
		lateeoi_list_add(info);
		return;
	}

	info->eoi_time = 0;
	info->is_active = 0;
}

static void xen_irq_lateeoi(int irq, bool inject_race)
{
	struct irq_info *info;

	if (irq < 0 || irq >= MAX_IRQS)
		return;
	info = g_irq_chip_data[irq];
	if (info)
		xen_irq_lateeoi_locked(info, false, inject_race);
}

static void delayed_free_irq(struct irq_info *info)
{
	unsigned int irq = info->irq;

#if !VULN_PREFIX
	if (!list_empty(&info->eoi_list))
		lateeoi_list_del(info);
#endif
	g_irq_chip_data[irq] = NULL;
	free(info);
}

static struct irq_info *g_rcu_pending_free;

static void xen_free_irq(struct irq_info *info)
{
	if (!list_empty(&info->eoi_list))
		lateeoi_list_del(info);
	/* Models queue_rcu_work(system_wq, &info->rwork) */
	g_rcu_pending_free = info;
}

static void unbind_from_irqhandler(int irq)
{
	struct irq_info *info = g_irq_chip_data[irq];

	if (!info)
		return;
	/* xen_irq_info_cleanup */
	atomic_store(&info->evtchn, 0);
	xen_free_irq(info);
}

static void xen_irq_lateeoi_worker(void)
{
	while (true) {
		struct irq_info *info;

		pthread_mutex_lock(&g_lateeoi.eoi_list_lock);
		if (list_empty(&g_lateeoi.eoi_list)) {
			pthread_mutex_unlock(&g_lateeoi.eoi_list_lock);
			break;
		}
		info = (struct irq_info *)g_lateeoi.eoi_list.next;
		if (g_jiffies < info->eoi_time) {
			pthread_mutex_unlock(&g_lateeoi.eoi_list_lock);
			break;
		}
		/* Pre-fix: UAF read & write into freed struct irq_info! */
		list_del_init(&info->eoi_list);
		pthread_mutex_unlock(&g_lateeoi.eoi_list_lock);

		info->eoi_time = 0;
		xen_irq_lateeoi_locked(info, false, false);
	}
}

/* Faithful subset of drivers/xen/xen-pciback/pciback.h */
struct xen_pcibk_device {
	int evtchn_irq;
	_Atomic bool eoi_pending;
	_Atomic bool disconnecting;
	_Atomic bool sh_info_pcif_active;
	pthread_t op_work_thread;
	bool op_work_running;
};

static bool xen_pcibk_test_op_pending(struct xen_pcibk_device *pdev)
{
#if !VULN_PREFIX
	if (atomic_load(&pdev->disconnecting))
		return false;
#endif
	return atomic_load(&pdev->sh_info_pcif_active);
}

static void *xen_pcibk_do_op(void *arg)
{
	struct xen_pcibk_device *pdev = arg;
	int iters = 0;

	do {
		/* Model xen_pcibk_do_one_op finishing PCI op */
		atomic_store(&pdev->sh_info_pcif_active, false);
		iters++;
	} while (xen_pcibk_test_op_pending(pdev) && iters < 10);

	if (atomic_exchange(&pdev->eoi_pending, false)) {
		/* Pre-fix: runs concurrently with unbind_from_irqhandler() */
		xen_irq_lateeoi(pdev->evtchn_irq, VULN_PREFIX ? true : false);
	}
	return NULL;
}

static void xen_pcibk_disconnect(struct xen_pcibk_device *pdev)
{
#if VULN_PREFIX
	/* Exact upstream Linux 6.18.63 xen-pciback/xenbus.c:71-79:
	 * unbind_from_irqhandler() runs BEFORE flush_work(&pdev->op_work)! */
	pthread_barrier_wait(&b_after_evtchn_read);
	if (pdev->evtchn_irq != INVALID_EVTCHN_IRQ) {
		unbind_from_irqhandler(pdev->evtchn_irq);
		pdev->evtchn_irq = INVALID_EVTCHN_IRQ;
	}
	pthread_barrier_wait(&b_after_free_irq);
	/* flush_work(&pdev->op_work) */
	if (pdev->op_work_running) {
		pthread_join(pdev->op_work_thread, NULL);
		pdev->op_work_running = false;
	}
#else
	/* Post-fix: mark disconnecting, stop/flush op_work BEFORE unbinding IRQ */
	atomic_store(&pdev->disconnecting, true);
	if (pdev->op_work_running) {
		pthread_join(pdev->op_work_thread, NULL);
		pdev->op_work_running = false;
	}
	if (pdev->evtchn_irq != INVALID_EVTCHN_IRQ) {
		unbind_from_irqhandler(pdev->evtchn_irq);
		pdev->evtchn_irq = INVALID_EVTCHN_IRQ;
	}
#endif
}

int main(void)
{
	struct irq_info *info;
	struct xen_pcibk_device pdev;

	pthread_mutex_init(&g_lateeoi.eoi_list_lock, NULL);
	INIT_LIST_HEAD(&g_lateeoi.eoi_list);
	pthread_barrier_init(&b_after_evtchn_read, NULL, 2);
	pthread_barrier_init(&b_after_free_irq, NULL, 2);

	/* Allocate irq_info with defer_eoi active (eoi_time = now + 10) */
	info = calloc(1, sizeof(*info));
	assert(info != NULL);
	INIT_LIST_HEAD(&info->eoi_list);
	info->irq = 17;
	atomic_store(&info->evtchn, 42);
	info->eoi_cpu = 0;
	info->irq_epoch = g_per_cpu_irq_epoch;
	info->eoi_time = g_jiffies + 10;
	info->is_active = 1;
	g_irq_chip_data[17] = info;

	memset(&pdev, 0, sizeof(pdev));
	pdev.evtchn_irq = 17;
	atomic_store(&pdev.eoi_pending, true);
	atomic_store(&pdev.sh_info_pcif_active, true);
	pdev.op_work_running = true;

	/* Start op_work (xen_pcibk_do_op) concurrently with xen_pcibk_disconnect */
	pthread_create(&pdev.op_work_thread, NULL, xen_pcibk_do_op, &pdev);
	xen_pcibk_disconnect(&pdev);

	/* RCU grace period elapses -> delayed_free_irq() frees struct irq_info */
	assert(g_rcu_pending_free != NULL);
	delayed_free_irq(g_rcu_pending_free);
	g_rcu_pending_free = NULL;

	/* 10 jiffies later, xen_irq_lateeoi_worker fires on eoi_list */
	g_jiffies += 15;
	xen_irq_lateeoi_worker();

	assert(list_empty(&g_lateeoi.eoi_list));
	pthread_barrier_destroy(&b_after_evtchn_read);
	pthread_barrier_destroy(&b_after_free_irq);
	pthread_mutex_destroy(&g_lateeoi.eoi_list_lock);

	printf("M4-02 PASS (post-fix: op_work flushed before unbind & eoi_list clean)\n");
	return 0;
}
