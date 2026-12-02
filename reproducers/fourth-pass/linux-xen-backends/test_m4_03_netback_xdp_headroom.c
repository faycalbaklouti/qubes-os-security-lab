/*
 * Standalone ASan/UBSan regression model for M4-03:
 *   drivers/net/xen-netback/xenbus.c:398-414 (read_xenbus_frontend_xdp)
 *   drivers/net/xen-netback/rx.c:355-435, 461-487 (xenvif_rx_next_chunk /
 *       xenvif_rx_data_slot / xenvif_rx_skb)
 *   include/xen/interface/io/netif.h:157 (XEN_NETIF_MAX_XDP_HEADROOM 0x7FFF)
 *   Linux 6.18.63 / 6.18.64 (unpatched upstream)
 *
 * Pre-fix:
 *   - read_xenbus_frontend_xdp() accepts any u16 <= 0x7FFF (32767) even
 *     though XEN_PAGE_SIZE is 4096.
 *   - Case A (xdp-headroom == 4096): XEN_PAGE_SIZE - offset == 0 ->
 *     chunk_len == 0 -> pkt.remaining_len never decreases -> unbreakable
 *     Ring-0 infinite loop in xenvif_rx_skb() (deadlocks xenwatch on stop).
 *   - Case B (xdp-headroom == 4097..32767): XEN_PAGE_SIZE - offset underflows
 *     size_t to ~0UL (caught by UBSan unsigned-integer-overflow) and
 *     (int16_t)offset overflows into negative status.
 *
 * Post-fix:
 *   - read_xenbus_frontend_xdp() rejects headroom >= XEN_PAGE_SIZE
 *     (clamping to 0 / valid < XEN_PAGE_SIZE range).
 */
#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define XEN_PAGE_SIZE 4096UL
#define XEN_NETIF_MAX_XDP_HEADROOM 0x7FFF

struct xenvif {
	uint16_t xdp_headroom;
};

struct xenvif_pkt_state {
	uint8_t *data;
	size_t headlen;
	size_t remaining_len;
	unsigned int frag_offset;
	unsigned int extra_count;
	unsigned int slot;
};

static void read_xenbus_frontend_xdp(struct xenvif *vif, uint16_t headroom)
{
#if VULN_PREFIX
	/* Exact upstream drivers/net/xen-netback/xenbus.c:411-413 */
	if (headroom > XEN_NETIF_MAX_XDP_HEADROOM)
		headroom = XEN_NETIF_MAX_XDP_HEADROOM;
	vif->xdp_headroom = headroom;
#else
	/* Post-fix: reject headroom >= XEN_PAGE_SIZE (must leave room for data) */
	if (headroom >= XEN_PAGE_SIZE) {
		vif->xdp_headroom = 0;
		return;
	}
	vif->xdp_headroom = headroom;
#endif
}

static void xenvif_rx_next_chunk(struct xenvif_pkt_state *pkt,
				 unsigned int offset, size_t *len)
{
	size_t frag_len = pkt->headlen - pkt->frag_offset;
	size_t avail = XEN_PAGE_SIZE - offset; /* UNDERFLOWS when offset > 4096; 0 when offset == 4096 */
	size_t chunk_len = frag_len < avail ? frag_len : avail;

	pkt->frag_offset += (unsigned int)chunk_len;
	*len = chunk_len;
}

static int xenvif_rx_data_slot(struct xenvif *vif, struct xenvif_pkt_state *pkt,
			       int16_t *rsp_status)
{
	unsigned int offset = vif->xdp_headroom;

	do {
		size_t len = 0;

		xenvif_rx_next_chunk(pkt, offset, &len);
		offset += (unsigned int)len;
		pkt->remaining_len -= len;
	} while (offset < XEN_PAGE_SIZE && pkt->remaining_len > 0);

	*rsp_status = (int16_t)offset;
	return 0;
}

static int xenvif_rx_skb(struct xenvif *vif, uint8_t *buf, size_t pkt_len,
			 int16_t *last_status)
{
	struct xenvif_pkt_state pkt = {
		.data = buf,
		.headlen = pkt_len,
		.remaining_len = pkt_len,
		.frag_offset = 0,
		.extra_count = vif->xdp_headroom ? 1 : 0,
		.slot = 0,
	};
	int guard = 0;

	do {
		if (pkt.slot != 0 && pkt.extra_count != 0)
			pkt.extra_count--;
		else
			xenvif_rx_data_slot(vif, &pkt, last_status);
		pkt.slot++;
		if (++guard > 1024) {
			/* Detect non-terminating kernel infinite loop */
			fprintf(stderr,
				"DETECTED INFINITE LOOP: xdp_headroom=%u remaining_len=%zu after %d slots!\n",
				vif->xdp_headroom, pkt.remaining_len, guard);
			return -1;
		}
	} while (pkt.remaining_len > 0 || pkt.extra_count != 0);

	return 0;
}

int main(int argc, char **argv)
{
	struct xenvif vif = { 0 };
	uint8_t pkt[64];
	int16_t status = 0;
	int mode = (argc > 1) ? atoi(argv[1]) : 0;

	memset(pkt, 0x41, sizeof(pkt));

	if (mode == 0 || mode == 1) {
		/* Case A: xdp-headroom = 4096 (== XEN_PAGE_SIZE) */
		read_xenbus_frontend_xdp(&vif, 4096);
		if (xenvif_rx_skb(&vif, pkt, sizeof(pkt), &status) != 0)
			return 2;
		assert(status == (int16_t)sizeof(pkt));
	}

	if (mode == 0 || mode == 2) {
		/* Case B: xdp-headroom = 0x7FFF (32767, max allowed by header) */
		read_xenbus_frontend_xdp(&vif, XEN_NETIF_MAX_XDP_HEADROOM);
		if (xenvif_rx_skb(&vif, pkt, sizeof(pkt), &status) != 0)
			return 3;
		assert(status == (int16_t)sizeof(pkt));
	}

	/* Valid XDP headroom (256 bytes = XDP_PACKET_HEADROOM) still works */
	read_xenbus_frontend_xdp(&vif, 256);
	assert(vif.xdp_headroom == 256);
	assert(xenvif_rx_skb(&vif, pkt, sizeof(pkt), &status) == 0);
	assert(status == 256 + (int16_t)sizeof(pkt));

	printf("M4-03 PASS (post-fix: headroom >= XEN_PAGE_SIZE rejected, 256B XDP works)\n");
	return 0;
}
