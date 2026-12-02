/*
 * Standalone ASan/LSan/UBSan regression model for M4-04:
 *   drivers/net/xen-netback/interface.c:817-830 (xenvif_disconnect_ctrl)
 *   drivers/net/xen-netback/hash.c:245-288, 453-467 (xenvif_init_hash / deinit)
 *   drivers/net/xen-netback/xenbus.c:250-280 (backend_disconnect)
 *   Linux 6.18.63 / 6.18.64 (unpatched upstream)
 *
 * Pre-fix:
 *   1. Guest connects WITH ctrl-ring -> enables Toeplitz hash (alg=1, flags=IPV4).
 *   2. Guest disconnects (XenbusStateClosed, online=1) -> xenvif_disconnect_ctrl()
 *      flushes hash cache and clears ctrl_irq=0, but LEAVES hash.alg=1 and
 *      hash.flags=IPV4 intact.
 *   3. Guest reconnects WITHOUT ctrl-ring-ref (ctrl_irq stays 0).
 *   4. Backend transmits 1 IPv4 packet -> xenvif_select_queue() sees stale
 *      hash.alg==1 -> xenvif_add_hash() allocates cache entry (count=1).
 *   5. Guest disconnects -> xenvif_disconnect_ctrl() checks if (vif->ctrl_irq),
 *      which is 0, and SKIPS xenvif_deinit_hash()!
 *   6a. Guest reconnects WITH ctrl-ring -> xenvif_init_hash() hits
 *       BUG_ON(vif->hash.cache.count) -> Ring-0 kernel panic!
 *   6b. Or if device is removed instead -> LeakSanitizer catches leaked slab!
 *
 * Post-fix:
 *   - xenvif_deinit_hash() resets alg/flags/size and flushes cache, and is
 *     called unconditionally on disconnect even when ctrl_irq == 0.
 */
#include <assert.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define XEN_NETIF_CTRL_HASH_ALGORITHM_NONE     0
#define XEN_NETIF_CTRL_HASH_ALGORITHM_TOEPLITZ 1
#define XEN_NETIF_CTRL_HASH_TYPE_IPV4          (1u << 0)

struct list_head {
	struct list_head *next, *prev;
};

static inline void INIT_LIST_HEAD(struct list_head *l)
{
	l->next = l;
	l->prev = l;
}

static inline void list_add(struct list_head *n, struct list_head *h)
{
	n->next = h->next;
	n->prev = h;
	h->next->prev = n;
	h->next = n;
}

static inline void list_del(struct list_head *e)
{
	e->next->prev = e->prev;
	e->prev->next = e->next;
}

struct xenvif_hash_cache_entry {
	struct list_head link;
	uint8_t tag[40];
	unsigned int len;
	uint32_t val;
};

struct xenvif_hash {
	unsigned int alg;
	uint32_t flags;
	unsigned int size;
	struct {
		struct list_head list;
		unsigned int count;
		bool initialized;
	} cache;
};

struct xenvif {
	unsigned int ctrl_irq;
	unsigned int num_queues;
	struct xenvif_hash hash;
};

static void xenvif_flush_hash(struct xenvif *vif)
{
	if (!vif->hash.cache.initialized)
		return;
	while (vif->hash.cache.list.next != &vif->hash.cache.list) {
		struct xenvif_hash_cache_entry *e =
			(struct xenvif_hash_cache_entry *)vif->hash.cache.list.next;
		list_del(&e->link);
		vif->hash.cache.count--;
		free(e);
	}
}

static int xenvif_init_hash(struct xenvif *vif)
{
	/* Exact upstream drivers/net/xen-netback/hash.c:458: BUG_ON(vif->hash.cache.count); */
	if (vif->hash.cache.count != 0) {
		fprintf(stderr, "KERNEL BUG at drivers/net/xen-netback/hash.c:458! BUG_ON(vif->hash.cache.count == %u)\n",
			vif->hash.cache.count);
		return -1;
	}
	INIT_LIST_HEAD(&vif->hash.cache.list);
	vif->hash.cache.initialized = true;
	return 0;
}

static void xenvif_deinit_hash(struct xenvif *vif)
{
	xenvif_flush_hash(vif);
#if !VULN_PREFIX
	vif->hash.alg = XEN_NETIF_CTRL_HASH_ALGORITHM_NONE;
	vif->hash.flags = 0;
	vif->hash.size = 0;
#endif
}

static int xenvif_connect_ctrl(struct xenvif *vif)
{
	vif->ctrl_irq = 100;
	return xenvif_init_hash(vif);
}

static void xenvif_disconnect_ctrl(struct xenvif *vif)
{
#if VULN_PREFIX
	/* Exact upstream drivers/net/xen-netback/interface.c:819-823 */
	if (vif->ctrl_irq) {
		xenvif_deinit_hash(vif);
		vif->ctrl_irq = 0;
	}
#else
	if (vif->ctrl_irq)
		vif->ctrl_irq = 0;
	xenvif_deinit_hash(vif);
#endif
}

static void xenvif_select_queue_tx_ipv4(struct xenvif *vif)
{
	if (vif->num_queues < 1)
		return;
	if (vif->hash.alg == XEN_NETIF_CTRL_HASH_ALGORITHM_NONE)
		return;
	if (!(vif->hash.flags & XEN_NETIF_CTRL_HASH_TYPE_IPV4))
		return;

	struct xenvif_hash_cache_entry *e = calloc(1, sizeof(*e));
	assert(e != NULL);
	e->len = 8;
	e->val = 0x12345678;
	list_add(&e->link, &vif->hash.cache.list);
	vif->hash.cache.count++;
}

int main(int argc, char **argv)
{
	struct xenvif vif = { 0 };
	int leak_mode = (argc > 1 && atoi(argv[1]) == 2);

	/* 1. Connect WITH ctrl ring and enable Toeplitz IPv4 hashing */
	assert(xenvif_connect_ctrl(&vif) == 0);
	vif.num_queues = 1;
	vif.hash.alg = XEN_NETIF_CTRL_HASH_ALGORITHM_TOEPLITZ;
	vif.hash.flags = XEN_NETIF_CTRL_HASH_TYPE_IPV4;

	/* 2. Disconnect (XenbusStateClosed, online=1) */
	vif.num_queues = 0;
	xenvif_disconnect_ctrl(&vif);
	assert(vif.ctrl_irq == 0);

	/* 3. Reconnect WITHOUT ctrl-ring-ref (ctrl_irq stays 0) */
	vif.num_queues = 1;
	/* 4. Single IPv4 packet transmitted from backend to guest */
	xenvif_select_queue_tx_ipv4(&vif);

	/* 5. Disconnect again */
	vif.num_queues = 0;
	xenvif_disconnect_ctrl(&vif);

	if (leak_mode) {
		/* 6b. Device removed -> LSan detects leaked xenvif_hash_cache_entry */
		return 0;
	}

	/* 6a. Reconnect WITH ctrl ring -> hits BUG_ON(vif->hash.cache.count) pre-fix */
	if (xenvif_connect_ctrl(&vif) != 0)
		return 2;

	/* Clean teardown */
	xenvif_disconnect_ctrl(&vif);
	assert(vif.hash.cache.count == 0);
	printf("M4-04 PASS (post-fix: hash state reset & cache flushed unconditionally)\n");
	return 0;
}
