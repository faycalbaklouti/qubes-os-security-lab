/*
 * Standalone ASan/UBSan/TSan regression model for M4-01:
 *   drivers/net/xen-netback/netback.c:847-881 (xenvif_mcast_add / xenvif_mcast_del)
 *   Linux 6.18.63 / 6.18.64 (unpatched upstream)
 *
 * Models the exact kernel doubly-linked RCU list and per-vif counter mutated
 * concurrently by two per-queue NAPI poll contexts (queue 0 and queue 1)
 * without locking in pre-fix code, vs. serialized with vif->fe_mcast_lock and
 * ">= XEN_NETBK_MCAST_MAX" in post-fix code.
 */
#include <assert.h>
#include <errno.h>
#include <pthread.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define XEN_NETBK_MCAST_MAX 64

struct list_head {
	struct list_head *next, *prev;
};

static inline void INIT_LIST_HEAD(struct list_head *list)
{
	list->next = list;
	list->prev = list;
}

static inline void list_add_tail_rcu(struct list_head *new_node,
				     struct list_head *head)
{
	struct list_head *prev = head->prev;

	new_node->next = head;
	new_node->prev = prev;
	prev->next = new_node;
	head->prev = new_node;
}

static inline void list_del_rcu(struct list_head *entry)
{
	entry->next->prev = entry->prev;
	entry->prev->next = entry->next;
	/* Kernel list_del_rcu poisons entry->prev = LIST_POISON2 */
	entry->prev = (struct list_head *)0xdead000000000122UL;
}

struct xenvif_mcast_addr {
	struct list_head entry;
	uint8_t addr[6];
};

struct xenvif {
	struct list_head fe_mcast_addr;
	unsigned int fe_mcast_count;
	pthread_mutex_t fe_mcast_lock;
};

static pthread_barrier_t race_barrier;
static bool use_barrier;

static int xenvif_mcast_add(struct xenvif *vif, const uint8_t *addr)
{
	struct xenvif_mcast_addr *mcast;

#if !VULN_PREFIX
	mcast = calloc(1, sizeof(*mcast));
	if (!mcast)
		return -ENOMEM;
	memcpy(mcast->addr, addr, 6);

	pthread_mutex_lock(&vif->fe_mcast_lock);
	if (vif->fe_mcast_count >= XEN_NETBK_MCAST_MAX) {
		pthread_mutex_unlock(&vif->fe_mcast_lock);
		free(mcast);
		return -ENOSPC;
	}
	list_add_tail_rcu(&mcast->entry, &vif->fe_mcast_addr);
	vif->fe_mcast_count++;
	pthread_mutex_unlock(&vif->fe_mcast_lock);
	return 0;
#else
	/* Exact upstream Linux 6.18.63 drivers/net/xen-netback/netback.c:847-867 */
	if (vif->fe_mcast_count == XEN_NETBK_MCAST_MAX)
		return -ENOSPC;

	mcast = calloc(1, sizeof(*mcast));
	if (!mcast)
		return -ENOMEM;

	memcpy(mcast->addr, addr, 6);
	list_add_tail_rcu(&mcast->entry, &vif->fe_mcast_addr);
	vif->fe_mcast_count++;
	return 0;
#endif
}

static void xenvif_mcast_del(struct xenvif *vif, const uint8_t *addr)
{
	struct list_head *pos;
	struct xenvif_mcast_addr *mcast;

#if !VULN_PREFIX
	pthread_mutex_lock(&vif->fe_mcast_lock);
	for (pos = vif->fe_mcast_addr.next; pos != &vif->fe_mcast_addr;
	     pos = pos->next) {
		mcast = (struct xenvif_mcast_addr *)pos;
		if (memcmp(addr, mcast->addr, 6) == 0) {
			--vif->fe_mcast_count;
			list_del_rcu(&mcast->entry);
			free(mcast);
			break;
		}
	}
	pthread_mutex_unlock(&vif->fe_mcast_lock);
#else
	/* Exact upstream Linux 6.18.63 drivers/net/xen-netback/netback.c:869-881 */
	for (pos = vif->fe_mcast_addr.next; pos != &vif->fe_mcast_addr;
	     pos = pos->next) {
		mcast = (struct xenvif_mcast_addr *)pos;
		if (memcmp(addr, mcast->addr, 6) == 0) {
			if (use_barrier) {
				/* Two NAPI queues match the same node concurrently */
				pthread_barrier_wait(&race_barrier);
			}
			--vif->fe_mcast_count;
			list_del_rcu(&mcast->entry);
			free(mcast); /* models kfree_rcu() double-free */
			break;
		}
	}
#endif
}

static void xenvif_mcast_addr_list_free(struct xenvif *vif)
{
	pthread_mutex_lock(&vif->fe_mcast_lock);
	while (vif->fe_mcast_addr.next != &vif->fe_mcast_addr) {
		struct xenvif_mcast_addr *mcast =
			(struct xenvif_mcast_addr *)vif->fe_mcast_addr.next;
		--vif->fe_mcast_count;
		mcast->entry.next->prev = mcast->entry.prev;
		mcast->entry.prev->next = mcast->entry.next;
		free(mcast);
	}
	pthread_mutex_unlock(&vif->fe_mcast_lock);
}

struct worker_arg {
	struct xenvif *vif;
	int queue_id;
};

static const uint8_t mac_a[6] = {0x01, 0x00, 0x5e, 0x00, 0x00, 0x01};

static void *napi_del_worker(void *p)
{
	struct worker_arg *arg = p;

	xenvif_mcast_del(arg->vif, mac_a);
	return NULL;
}

static void *napi_stress_worker(void *p)
{
	struct worker_arg *arg = p;
	uint8_t mac[6] = {0x01, 0x00, 0x5e, 0x00, (uint8_t)arg->queue_id, 0};

	for (int i = 0; i < 500; i++) {
		mac[5] = (uint8_t)(i % 8);
		(void)xenvif_mcast_add(arg->vif, mac);
		xenvif_mcast_del(arg->vif, mac);
	}
	return NULL;
}

int main(void)
{
	struct xenvif vif;
	pthread_t t0, t1;
	struct worker_arg a0 = { .vif = &vif, .queue_id = 0 };
	struct worker_arg a1 = { .vif = &vif, .queue_id = 1 };

	INIT_LIST_HEAD(&vif.fe_mcast_addr);
	vif.fe_mcast_count = 0;
	pthread_mutex_init(&vif.fe_mcast_lock, NULL);

	/* Test 1: Two queues concurrently execute MCAST_DEL on same MAC */
	assert(xenvif_mcast_add(&vif, mac_a) == 0);
	assert(vif.fe_mcast_count == 1);

	pthread_barrier_init(&race_barrier, NULL, 2);
	use_barrier = true;

	pthread_create(&t0, NULL, napi_del_worker, &a0);
	pthread_create(&t1, NULL, napi_del_worker, &a1);
	pthread_join(t0, NULL);
	pthread_join(t1, NULL);

	assert(vif.fe_mcast_count == 0);
	assert(vif.fe_mcast_addr.next == &vif.fe_mcast_addr);
	pthread_barrier_destroy(&race_barrier);
	use_barrier = false;

	/* Test 2: Multi-queue concurrent add/del stress */
	pthread_create(&t0, NULL, napi_stress_worker, &a0);
	pthread_create(&t1, NULL, napi_stress_worker, &a1);
	pthread_join(t0, NULL);
	pthread_join(t1, NULL);

	/* Test 3: Verify XEN_NETBK_MCAST_MAX cap enforcement */
	for (int i = 0; i < XEN_NETBK_MCAST_MAX; i++) {
		uint8_t m[6] = {0x01, 0x00, 0x5e, 0x01, 0x00, (uint8_t)i};
		assert(xenvif_mcast_add(&vif, m) == 0);
	}
	assert(vif.fe_mcast_count == XEN_NETBK_MCAST_MAX);
	assert(xenvif_mcast_add(&vif, mac_a) == -ENOSPC);

	xenvif_mcast_addr_list_free(&vif);
	assert(vif.fe_mcast_count == 0);
	pthread_mutex_destroy(&vif.fe_mcast_lock);

	printf("M4-01 PASS (post-fix: 0 races, 0 double-frees, count exact)\n");
	return 0;
}
