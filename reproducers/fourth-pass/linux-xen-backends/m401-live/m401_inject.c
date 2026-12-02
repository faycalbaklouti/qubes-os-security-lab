// SPDX-License-Identifier: GPL-2.0
#define pr_fmt(fmt) "m401_inject: " fmt
#include <linux/atomic.h>
#include <asm/xen/page.h>
#include <linux/completion.h>
#include <linux/delay.h>
#include <linux/errno.h>
#include <linux/etherdevice.h>
#include <linux/filter.h>
#include <linux/kthread.h>
#include <linux/module.h>
#include <linux/netdevice.h>
#include <linux/skbuff.h>
#include <linux/spinlock.h>
#include <linux/string.h>
#include <linux/timer.h>
#include <linux/u64_stats_sync.h>
#include <net/page_pool/helpers.h>
#include <net/xdp.h>
#include <xen/events.h>
#include <xen/grant_table.h>
#include <xen/interface/grant_table.h>
#include <xen/interface/io/netif.h>
#include <xen/xenbus.h>

#define QUEUE_NAME_SIZE (IFNAMSIZ + 6)
#define IRQ_NAME_SIZE (QUEUE_NAME_SIZE + 3)
#define NET_TX_RING_SIZE __CONST_RING_SIZE(xen_netif_tx, XEN_PAGE_SIZE)
#define NET_RX_RING_SIZE __CONST_RING_SIZE(xen_netif_rx, XEN_PAGE_SIZE)
#define TX_LINK_NONE 0xffff
#define TX_PENDING 0xfffe

static unsigned int iterations = 100000;
module_param(iterations, uint, 0444);
MODULE_PARM_DESC(iterations, "Race iterations per TX queue");

struct netfront_info;

struct netfront_queue {
	unsigned int id;
	char name[QUEUE_NAME_SIZE];
	struct netfront_info *info;
	struct bpf_prog __rcu *xdp_prog;
	struct napi_struct napi;
	unsigned int tx_evtchn, rx_evtchn;
	unsigned int tx_irq, rx_irq;
	char tx_irq_name[IRQ_NAME_SIZE];
	char rx_irq_name[IRQ_NAME_SIZE];
	spinlock_t tx_lock;
	struct xen_netif_tx_front_ring tx;
	int tx_ring_ref;
	struct sk_buff *tx_skbs[NET_TX_RING_SIZE];
	unsigned short tx_link[NET_TX_RING_SIZE];
	grant_ref_t gref_tx_head;
	grant_ref_t grant_tx_ref[NET_TX_RING_SIZE];
	struct page *grant_tx_page[NET_TX_RING_SIZE];
	unsigned tx_skb_freelist;
	unsigned int tx_pend_queue;
	spinlock_t rx_lock ____cacheline_aligned_in_smp;
	struct xen_netif_rx_front_ring rx;
	int rx_ring_ref;
	struct timer_list rx_refill_timer;
	struct sk_buff *rx_skbs[NET_RX_RING_SIZE];
	grant_ref_t gref_rx_head;
	grant_ref_t grant_rx_ref[NET_RX_RING_SIZE];
	unsigned int rx_rsp_unconsumed;
	spinlock_t rx_cons_lock;
	struct page_pool *page_pool;
	struct xdp_rxq_info xdp_rxq;
};

struct netfront_stats {
	u64 packets;
	u64 bytes;
	struct u64_stats_sync syncp;
};

struct netfront_info {
	struct list_head list;
	struct net_device *netdev;
	struct xenbus_device *xbdev;
	struct netfront_queue *queues;
	struct netfront_stats __percpu *rx_stats;
	struct netfront_stats __percpu *tx_stats;
	bool netback_has_xdp_headroom;
	bool netfront_xdp_enabled;
	bool broken;
	bool bounce;
	atomic_t rx_gso_checksum_fixup;
};

static struct net_device *test_dev;
static atomic_t start_race = ATOMIC_INIT(0);
static atomic_t stop_race = ATOMIC_INIT(0);
static struct completion worker_done[2];
static atomic_t round_count = ATOMIC_INIT(0);
static atomic_t round_seq = ATOMIC_INIT(0);
static const u8 race_mac[ETH_ALEN] = { 0x01, 0x00, 0x5e, 0x00, 0x00, 0x01 };

static void add_id_to_list(unsigned int *head, unsigned short *list,
			   unsigned short id)
{
	list[id] = *head;
	*head = id;
}

static unsigned short get_id_from_list(unsigned int *head,
				       unsigned short *list)
{
	unsigned int id = *head;

	if (id != TX_LINK_NONE) {
		*head = list[id];
		list[id] = TX_LINK_NONE;
	}
	return id;
}

static void reap_locked(struct netfront_queue *queue)
{
	RING_IDX prod = READ_ONCE(queue->tx.sring->rsp_prod);
	RING_IDX cons;

	rmb();
	for (cons = queue->tx.rsp_cons; cons != prod; cons++) {
		struct xen_netif_tx_response txrsp;
		unsigned short id;

		RING_COPY_RESPONSE(&queue->tx, cons, &txrsp);
		if (txrsp.status == XEN_NETIF_RSP_NULL)
			continue;
		id = txrsp.id;
		if (id >= RING_SIZE(&queue->tx)) {
			pr_err("invalid response id %u\n", id);
			atomic_set(&stop_race, 1);
			continue;
		}
		if (queue->tx_link[id] != TX_PENDING) {
			pr_err("response for inactive id %u\n", id);
			atomic_set(&stop_race, 1);
			continue;
		}
		if (queue->tx_skbs[id] || queue->grant_tx_page[id] ||
		    queue->grant_tx_ref[id] != INVALID_GRANT_REF) {
			pr_err("unexpected real TX request at id %u\n", id);
			atomic_set(&stop_race, 1);
			continue;
		}
		queue->tx_link[id] = TX_LINK_NONE;
		add_id_to_list(&queue->tx_skb_freelist, queue->tx_link, id);
	}
	queue->tx.rsp_cons = prod;
}

static int send_mcast(struct netfront_queue *queue, u8 type)
{
	struct xen_netif_tx_request *req;
	struct xen_netif_extra_info *extra;
	RING_IDX req_prod;
	unsigned short id;
	int notify;

	spin_lock_bh(&queue->tx_lock);
	reap_locked(queue);
	if (queue->tx.req_prod_pvt - queue->tx.rsp_cons >
	    RING_SIZE(&queue->tx) - 4) {
		spin_unlock_bh(&queue->tx_lock);
		return -EAGAIN;
	}
	id = get_id_from_list(&queue->tx_skb_freelist, queue->tx_link);
	if (id == TX_LINK_NONE) {
		spin_unlock_bh(&queue->tx_lock);
		return -EAGAIN;
	}

	req_prod = queue->tx.req_prod_pvt;
	req = RING_GET_REQUEST(&queue->tx, req_prod++);
	extra = (struct xen_netif_extra_info *)RING_GET_REQUEST(&queue->tx, req_prod++);
	memset(req, 0, sizeof(*req));
	memset(extra, 0, sizeof(*extra));
	req->gref = INVALID_GRANT_REF;
	req->id = id;
	req->flags = XEN_NETTXF_extra_info;
	extra->type = type;
	ether_addr_copy(extra->u.mcast.addr, race_mac);

	queue->tx_skbs[id] = NULL;
	queue->grant_tx_page[id] = NULL;
	queue->grant_tx_ref[id] = INVALID_GRANT_REF;
	queue->tx_link[id] = TX_PENDING;
	queue->tx.req_prod_pvt = req_prod;
	RING_PUSH_REQUESTS_AND_CHECK_NOTIFY(&queue->tx, notify);
	spin_unlock_bh(&queue->tx_lock);

	if (notify)
		notify_remote_via_irq(queue->tx_irq);
	return 0;
}

static int drain_queue(struct netfront_queue *queue)
{
	unsigned int wait;

	for (wait = 0; wait < 5000; wait++) {
		RING_IDX pending;

		spin_lock_bh(&queue->tx_lock);
		reap_locked(queue);
		pending = queue->tx.req_prod_pvt - queue->tx.rsp_cons;
		spin_unlock_bh(&queue->tx_lock);
		if (!pending)
			return 0;
		usleep_range(1000, 2000);
	}
	pr_err("queue %u response drain timed out req_prod=%u rsp_cons=%u\n",
	       queue->id, queue->tx.req_prod_pvt, queue->tx.rsp_cons);
	return -ETIMEDOUT;
}


static void synchronize_queues(void)
{
	int seq = atomic_read(&round_seq);

	if (atomic_inc_return(&round_count) == 2) {
		atomic_set(&round_count, 0);
		smp_wmb();
		atomic_inc(&round_seq);
	} else {
		while (seq == atomic_read(&round_seq) &&
		       !atomic_read(&stop_race))
			cpu_relax();
	}
}

static int race_worker(void *data)
{
	struct netfront_queue *queue = data;
	unsigned long sent = 0;
	unsigned int i = 0;
	int rc;

	rc = send_mcast(queue, XEN_NETIF_EXTRA_TYPE_MCAST_ADD);
	if (!rc)
		rc = drain_queue(queue);
	if (rc)
		pr_err("queue %u seed add failed: %d\n", queue->id, rc);

	while (!atomic_read(&start_race)) {
		if (kthread_should_stop())
			return 0;
		cond_resched();
	}

	while (i < iterations && !atomic_read(&stop_race) &&
	       !kthread_should_stop()) {
		u8 type = (i & 1) ? XEN_NETIF_EXTRA_TYPE_MCAST_ADD :
				    XEN_NETIF_EXTRA_TYPE_MCAST_DEL;

		rc = send_mcast(queue, type);
		if (!rc)
			rc = drain_queue(queue);
		if (!rc) {
			sent++;
			i++;
		} else if (rc != -EAGAIN) {
			pr_err("queue %u send/drain failed: %d\n", queue->id, rc);
			atomic_set(&stop_race, 1);
			break;
		}
		synchronize_queues();
		if (!(i & 63))
			cond_resched();
		else
			cpu_relax();
	}

	spin_lock_bh(&queue->tx_lock);
	reap_locked(queue);
	spin_unlock_bh(&queue->tx_lock);
	pr_info("queue %u sent=%lu iterations=%u\n", queue->id, sent, i);
	complete(&worker_done[queue->id]);
	return 0;
}

static int __init m401_init(void)
{
	struct netfront_info *info;
	struct task_struct *workers[2] = { NULL, NULL };
	unsigned int i;
	int rc = 0;

	test_dev = dev_get_by_name(&init_net, "eth0");
	if (!test_dev) {
		pr_err("eth0 not found\n");
		return -ENODEV;
	}
	if (test_dev->real_num_tx_queues < 2) {
		pr_err("need at least two TX queues, got %u\n",
		       test_dev->real_num_tx_queues);
		rc = -EINVAL;
		goto out_dev;
	}
	info = netdev_priv(test_dev);
	if (info->netdev != test_dev || !info->queues) {
		pr_err("netfront layout validation failed\n");
		rc = -EINVAL;
		goto out_dev;
	}
	netif_tx_stop_all_queues(test_dev);
	for (i = 0; i < 2; i++) {
		struct netfront_queue *q = &info->queues[i];

		if (q->id != i || q->info != info || !q->tx.sring || !q->tx_irq) {
			pr_err("queue %u layout validation failed\n", i);
			rc = -EINVAL;
			goto out_dev;
		}
		pr_info("queue=%u tx_irq=%u tx_ring_ref=%d req_prod=%u rsp_cons=%u\n",
			q->id, q->tx_irq, q->tx_ring_ref, q->tx.req_prod_pvt,
			q->tx.rsp_cons);
		napi_disable(&q->napi);
		disable_irq(q->tx_irq);
	}

	for (i = 0; i < 2; i++) {
		workers[i] = kthread_create(race_worker, &info->queues[i],
					    "m401_q%u", i);
		if (IS_ERR(workers[i])) {
			rc = PTR_ERR(workers[i]);
			workers[i] = NULL;
			goto out_workers;
		}
		kthread_bind(workers[i], i);
	}
	for (i = 0; i < 2; i++)
		init_completion(&worker_done[i]);
	atomic_set(&stop_race, 0);
	atomic_set(&start_race, 0);
	for (i = 0; i < 2; i++)
		wake_up_process(workers[i]);
	msleep(100);
	atomic_set(&start_race, 1);
	for (i = 0; i < 2; i++) {
		if (wait_for_completion_timeout(&worker_done[i], msecs_to_jiffies(150000))) {
			workers[i] = NULL;
		} else {
			pr_err("queue %u timed out\n", i);
			rc = -ETIMEDOUT;
			atomic_set(&stop_race, 1);
		}
	}

out_workers:
	for (i = 0; i < 2; i++) {
		if (workers[i])
			kthread_stop(workers[i]);
	}
	for (i = 0; i < 2; i++)
		drain_queue(&info->queues[i]);
	for (i = 0; i < 2; i++) {
		enable_irq(info->queues[i].tx_irq);
		napi_enable(&info->queues[i].napi);
	}
	netif_tx_start_all_queues(test_dev);
out_dev:
	dev_put(test_dev);
	test_dev = NULL;
	pr_info("finished rc=%d\n", rc);
	return rc;
}

static void __exit m401_exit(void) { }

module_init(m401_init);
module_exit(m401_exit);
MODULE_LICENSE("GPL");
MODULE_DESCRIPTION("M4-01 isolated multi-queue multicast race injector");
