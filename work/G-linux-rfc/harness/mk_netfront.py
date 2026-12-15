#!/usr/bin/env python3
import os, subprocess, sys
WT = sys.argv[1]
ENV = dict(os.environ, GIT_AUTHOR_NAME="faycalbaklouti", GIT_AUTHOR_EMAIL="uugzozefng@proton.me",
           GIT_COMMITTER_NAME="faycalbaklouti", GIT_COMMITTER_EMAIL="uugzozefng@proton.me",
           GIT_AUTHOR_DATE="2026-12-12T09:00:00+0000", GIT_COMMITTER_DATE="2026-12-12T09:00:00+0000")
def rep(path, old, new):
    p = os.path.join(WT, path); t = open(p).read()
    assert t.count(old) == 1, (path, old[:80], t.count(old))
    open(p, "w").write(t.replace(old, new, 1))
def commit(msg):
    subprocess.run(["git", "-C", WT, "commit", "-qa", "-F", "-"], input=msg, text=True, env=ENV, check=True)
F = "drivers/net/xen-netfront.c"
rep(F, """		rcu_read_unlock();

		__skb_queue_tail(list, skb);
""", """		rcu_read_unlock();

		/* xennet_fill_frags() uses these, not a new copy of the slot */
		skb_frag_off_set(&skb_shinfo(skb)->frags[0], rx->offset);
		skb_frag_size_set(&skb_shinfo(skb)->frags[0], rx->status);
		__skb_queue_tail(list, skb);
""")
rep(F, """	while ((nskb = __skb_dequeue(list))) {
		struct xen_netif_rx_response rx;
		skb_frag_t *nfrag = &skb_shinfo(nskb)->frags[0];

		RING_COPY_RESPONSE(&queue->rx, ++cons, &rx);
""", """	while ((nskb = __skb_dequeue(list))) {
		skb_frag_t *nfrag = &skb_shinfo(nskb)->frags[0];

		cons++;
""")
rep(F, """				skb_frag_page(nfrag),
				rx.offset, rx.status, PAGE_SIZE);""", """				skb_frag_page(nfrag), skb_frag_off(nfrag),
				skb_frag_size(nfrag), PAGE_SIZE);""")
commit("""xen-netfront: do not read RX responses twice

xennet_get_responses() copies each RX response from the shared ring
and checks that offset + status fits in the granted page. For every
slot after the first, xennet_fill_frags() then copies the response
from the ring again and builds the fragment from that second copy,
which was never checked. The backend can rewrite the slot in between,
so the fragment can start or end far beyond the page (offset is 16
bits, status up to 32767), and the frontend's network stack then reads
memory past the page as packet data.

Record the checked offset and size in the slot's fragment in
xennet_get_responses() and use them in xennet_fill_frags().

Fixes: 8446066bf8c1 ("xen/netfront: read response from backend only once")
""")
rep(F, """	spin_lock_init(&queue->rx_cons_lock);
""", """	spin_lock_init(&queue->rx_cons_lock);

	/* xennet_disconnect_backend() may see queues setup_netfront() skipped */
	queue->tx_ring_ref = INVALID_GRANT_REF;
	queue->rx_ring_ref = INVALID_GRANT_REF;
""")
commit("""xen-netfront: mark ring references of a new queue as invalid

xennet_create_queues() allocates the queues zeroed, so tx_ring_ref and
rx_ring_ref of a queue stay 0 until setup_netfront() runs for it. If
setup_netfront() fails for one queue, talk_to_netback() calls
xennet_disconnect_backend(), which walks all queues and calls
xennet_end_access() for every reference that is not INVALID_GRANT_REF.
For the queues that were never set up that is
gnttab_end_foreign_access(0, virt_to_page(NULL)). Grant reference 0 is
the reserved console reference, not ours: it gets revoked and put on the
free list, and put_page() is called on a page derived from NULL.

Initialise both references to INVALID_GRANT_REF in xennet_init_queue().

Fixes: 50ee60611bf0 ("xen-netfront: Add support for multiple queues")
""")
