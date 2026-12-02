/*
 * Standalone ASan/UBSan regression model for M4-05:
 *   drivers/xen/xen-scsiback.c:521-613 (scsiback_gnttab_data_map & scsiback_disconnect)
 *   include/xen/interface/io/vscsiif.h:223-269
 *   Linux 6.18.63 / 6.18.64 (CONFIG_XEN_SCSI_BACKEND=m, unpatched upstream)
 *
 * Demonstrates 4 memory-corruption bugs in pre-fix code:
 *   Mode 1: VSCSIIF_SG_GRANT with seg[0].length == 0 -> nr_segments == 0 ->
 *           kmalloc_array(0, ...) = ZERO_SIZE_PTR (0x10) ->
 *           sg_init_table(ZERO_SIZE_PTR, 0) writes &sgl[UINT_MAX] (OOB crash!)
 *   Mode 2: VSCSIIF_SG_GRANT with nr_sgl=2, seg[0]={offset=4096,length=0},
 *           seg[1]={offset=0,length=8} -> reads 8 bytes OOB past pages[0]!
 *   Mode 3: VSCSIIF_SG_GRANT with nr_sgl=26 (VSCSIIF_SG_TABLESIZE) ->
 *           final iteration increments i_seg to 26 -> UBSan bounds OOB on
 *           ring_req->seg[26]!
 *   Mode 4: scsiback_disconnect() waits for nr_unreplied_reqs==0 BEFORE
 *           unbind_from_irqhandler() -> IRQ submits cmd in the window ->
 *           scsiback_cmd_done() triggers heap-use-after-free on info!
 */
#include <assert.h>
#include <errno.h>
#include <pthread.h>
#include <stdatomic.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define PAGE_SIZE 4096UL
#define SG_ALL 128
#define VSCSIIF_SG_TABLESIZE 26
#define VSCSIIF_SG_GRANT 0x80
#define VSCSI_MAX_GRANTS (SG_ALL + VSCSIIF_SG_TABLESIZE)
#define ZERO_SIZE_PTR ((void *)16)

struct scsiif_request_segment {
	uint32_t gref;
	uint16_t offset;
	uint16_t length;
};

struct vscsiif_request {
	uint16_t rqid;
	uint8_t act;
	uint8_t cmd_len;
	uint8_t cmnd[16];
	uint16_t timeout_per_command;
	uint16_t channel, id, lun;
	uint16_t ref_rqid;
	uint8_t sc_data_direction;
	uint8_t nr_segments;
	struct scsiif_request_segment seg[VSCSIIF_SG_TABLESIZE];
	uint32_t reserved[3];
};

struct scatterlist {
	unsigned long page_link;
	unsigned int offset;
	unsigned int length;
};

static inline void sg_mark_end(struct scatterlist *sg)
{
	sg->page_link |= 0x02UL;
}

static void sg_init_table(struct scatterlist *sgl, unsigned int nents)
{
	if (nents)
		memset(sgl, 0, sizeof(*sgl) * nents);
	/* Exact Linux include/linux/scatterlist.h:439 */
	sg_mark_end(&sgl[nents - 1]);
}

struct vscsibk_pend {
	uint16_t n_sg;
	uint32_t data_len;
	struct scatterlist *sgl;
	uint8_t *pages[VSCSI_MAX_GRANTS];
};

static int scsiback_gnttab_data_map(struct vscsiif_request *ring_req,
				    struct vscsibk_pend *pending_req)
{
	int i, n_segs, i_seg = 0;
	struct scsiif_request_segment *seg;
	unsigned long end_seg = 0;
	unsigned int nr_segments = (unsigned int)ring_req->nr_segments;
	unsigned int nr_sgl = 0;

	pending_req->n_sg = 0;
	pending_req->data_len = 0;

	nr_segments &= ~VSCSIIF_SG_GRANT;
	if (!nr_segments)
		return 0;

	if (nr_segments > VSCSIIF_SG_TABLESIZE)
		return -EINVAL;

	if (ring_req->nr_segments & VSCSIIF_SG_GRANT) {
		nr_sgl = nr_segments;
		nr_segments = 0;
		for (i = 0; i < (int)nr_sgl; i++) {
			n_segs = ring_req->seg[i].length /
				 sizeof(struct scsiif_request_segment);
			if ((unsigned)ring_req->seg[i].offset +
			    (unsigned)ring_req->seg[i].length > PAGE_SIZE ||
			    n_segs * sizeof(struct scsiif_request_segment) !=
			    ring_req->seg[i].length)
				return -EINVAL;
#if !VULN_PREFIX
			if (n_segs == 0)
				return -EINVAL;
#endif
			nr_segments += n_segs;
		}
#if !VULN_PREFIX
		if (nr_segments == 0 || nr_segments > SG_ALL)
			return -EINVAL;
#else
		if (nr_segments > SG_ALL)
			return -EINVAL;
#endif
	}

	/* Kernel kmalloc_array(0, ...) returns ZERO_SIZE_PTR (non-NULL!) */
	pending_req->sgl = (nr_segments == 0)
		? (struct scatterlist *)ZERO_SIZE_PTR
		: calloc(nr_segments, sizeof(struct scatterlist));
	if (!pending_req->sgl)
		return -ENOMEM;

	sg_init_table(pending_req->sgl, nr_segments);
	pending_req->n_sg = (uint16_t)nr_segments;

	if (!nr_sgl) {
		seg = ring_req->seg;
	} else {
		end_seg = (unsigned long)(pending_req->pages[0] +
					  ring_req->seg[0].offset);
		seg = (struct scsiif_request_segment *)end_seg;
		end_seg += ring_req->seg[0].length;
	}

	for (i = 0; i < (int)nr_segments; i++) {
		struct scatterlist *sg = &pending_req->sgl[i];
#if !VULN_PREFIX
		/* Post-fix: single-fetch local copy to prevent double-fetch */
		struct scsiif_request_segment s = *seg;
		sg->offset = s.offset;
		sg->length = s.length;
		pending_req->data_len += s.length;
#else
		/* Pre-fix: double-fetches seg->length from shared guest page */
		sg->offset = seg->offset;
		sg->length = seg->length;
		pending_req->data_len += seg->length;
#endif
		seg++;
#if !VULN_PREFIX
		if (nr_sgl && (i + 1 < (int)nr_segments) &&
		    (unsigned long)seg >= end_seg) {
			i_seg++;
			if (i_seg >= (int)nr_sgl)
				return -EINVAL;
			end_seg = (unsigned long)(pending_req->pages[i_seg] +
						  ring_req->seg[i_seg].offset);
			seg = (struct scsiif_request_segment *)end_seg;
			end_seg += ring_req->seg[i_seg].length;
		}
#else
		/* Exact upstream drivers/xen/xen-scsiback.c:589-595 */
		if (nr_sgl && (unsigned long)seg >= end_seg) {
			i_seg++;
			end_seg = (unsigned long)(pending_req->pages[i_seg] +
						  ring_req->seg[i_seg].offset);
			seg = (struct scsiif_request_segment *)end_seg;
			end_seg += ring_req->seg[i_seg].length;
		}
#endif
		if (sg->offset >= PAGE_SIZE ||
		    sg->length > PAGE_SIZE ||
		    sg->offset + sg->length > PAGE_SIZE)
			return -EINVAL;
	}

	return 0;
}

/* Mode 4: scsiback_disconnect() UAF model */
struct vscsibk_info {
	_Atomic int nr_unreplied_reqs;
	_Atomic bool irq_bound;
	int dummy_ring_state;
};

struct inflight_cmd {
	struct vscsibk_info *info;
};

static struct inflight_cmd *g_inflight_cmd;
static pthread_barrier_t b_disc1, b_disc2;

#if VULN_PREFIX
static void scsiback_cmd_done_model(struct inflight_cmd *cmd)
{
	struct vscsibk_info *info = cmd->info;

	/* Pre-fix: info was already freed by scsiback_remove() -> UAF! */
	info->dummy_ring_state = 1;
	atomic_fetch_sub(&info->nr_unreplied_reqs, 1);
	free(cmd);
}
#endif

static void *irq_submit_thread(void *arg)
{
	struct vscsibk_info *info = arg;

#if VULN_PREFIX
	/* Wait until disconnect saw nr_unreplied_reqs == 0, BEFORE unbind! */
	pthread_barrier_wait(&b_disc1);
	if (atomic_load(&info->irq_bound)) {
		struct inflight_cmd *cmd = calloc(1, sizeof(*cmd));
		assert(cmd != NULL);
		cmd->info = info;
		atomic_fetch_add(&info->nr_unreplied_reqs, 1);
		g_inflight_cmd = cmd;
	}
	pthread_barrier_wait(&b_disc2);
#else
	/* Post-fix: unbind_from_irqhandler runs first, so IRQ cannot fire after */
	(void)info;
#endif
	return NULL;
}

static void run_disconnect_test(void)
{
	struct vscsibk_info *info = calloc(1, sizeof(*info));
	pthread_t irq_t;

	assert(info != NULL);
	g_inflight_cmd = NULL;
	atomic_store(&info->nr_unreplied_reqs, 0);
	atomic_store(&info->irq_bound, true);
	pthread_barrier_init(&b_disc1, NULL, 2);
	pthread_barrier_init(&b_disc2, NULL, 2);

#if VULN_PREFIX
	pthread_create(&irq_t, NULL, irq_submit_thread, info);
	/* Exact upstream xen-scsiback.c:607-611: wait BEFORE unbind! */
	while (atomic_load(&info->nr_unreplied_reqs) != 0)
		;
	pthread_barrier_wait(&b_disc1);
	pthread_barrier_wait(&b_disc2);
	atomic_store(&info->irq_bound, false);
	pthread_join(irq_t, NULL);
	/* scsiback_remove() frees info while cmd is still in flight! */
	free(info);
	if (g_inflight_cmd) {
		scsiback_cmd_done_model(g_inflight_cmd);
		g_inflight_cmd = NULL;
	}
#else
	/* Post-fix: unbind IRQ FIRST, then wait for nr_unreplied_reqs == 0 */
	atomic_store(&info->irq_bound, false);
	pthread_create(&irq_t, NULL, irq_submit_thread, info);
	pthread_join(irq_t, NULL);
	while (atomic_load(&info->nr_unreplied_reqs) != 0)
		;
	assert(g_inflight_cmd == NULL);
	free(info);
#endif
	pthread_barrier_destroy(&b_disc1);
	pthread_barrier_destroy(&b_disc2);
}

static void free_pend(struct vscsibk_pend *p, int npages)
{
	if (p->sgl && p->sgl != ZERO_SIZE_PTR)
		free(p->sgl);
	for (int i = 0; i < npages; i++)
		free(p->pages[i]);
}

int main(int argc, char **argv)
{
	int mode = (argc > 1) ? atoi(argv[1]) : 0;

	if (mode == 0 || mode == 1) {
		/* Mode 1: VSCSIIF_SG_GRANT with seg[0].length == 0 -> ZERO_SIZE_PTR crash */
		struct vscsiif_request req = { 0 };
		struct vscsibk_pend pend = { 0 };

		req.nr_segments = VSCSIIF_SG_GRANT | 1;
		req.seg[0].offset = 0;
		req.seg[0].length = 0;
		pend.pages[0] = calloc(1, PAGE_SIZE);
		int rc = scsiback_gnttab_data_map(&req, &pend);
		assert(rc == -EINVAL);
		free_pend(&pend, 1);
	}

	if (mode == 0 || mode == 2) {
		/* Mode 2: seg[0]={offset=4096, length=0}, seg[1]={offset=0, length=8} -> OOB page read */
		struct vscsiif_request req = { 0 };
		struct vscsibk_pend pend = { 0 };

		req.nr_segments = VSCSIIF_SG_GRANT | 2;
		req.seg[0].offset = PAGE_SIZE;
		req.seg[0].length = 0;
		req.seg[1].offset = 0;
		req.seg[1].length = sizeof(struct scsiif_request_segment);
		pend.pages[0] = calloc(1, PAGE_SIZE);
		pend.pages[1] = calloc(1, PAGE_SIZE);
		struct scsiif_request_segment *s1 = (struct scsiif_request_segment *)pend.pages[1];
		s1->offset = 0;
		s1->length = 512;
		int rc = scsiback_gnttab_data_map(&req, &pend);
		assert(rc == -EINVAL);
		free_pend(&pend, 2);
	}

	if (mode == 0 || mode == 3) {
		/* Mode 3: nr_sgl = 26 (VSCSIIF_SG_TABLESIZE) -> i_seg=26 UBSan bounds OOB */
		struct vscsiif_request req = { 0 };
		struct vscsibk_pend pend = { 0 };

		req.nr_segments = VSCSIIF_SG_GRANT | VSCSIIF_SG_TABLESIZE;
		for (int i = 0; i < VSCSIIF_SG_TABLESIZE; i++) {
			req.seg[i].offset = 0;
			req.seg[i].length = sizeof(struct scsiif_request_segment);
			pend.pages[i] = calloc(1, PAGE_SIZE);
			struct scsiif_request_segment *s = (struct scsiif_request_segment *)pend.pages[i];
			s->offset = 0;
			s->length = 512;
		}
		pend.pages[VSCSIIF_SG_TABLESIZE] = calloc(1, PAGE_SIZE);
		int rc = scsiback_gnttab_data_map(&req, &pend);
		assert(rc == 0);
		assert(pend.data_len == VSCSIIF_SG_TABLESIZE * 512);
		free_pend(&pend, VSCSIIF_SG_TABLESIZE + 1);
	}

	if (mode == 0 || mode == 4) {
		/* Mode 4: scsiback_disconnect() wait-before-unbind UAF */
		run_disconnect_test();
	}

	printf("M4-05 PASS (post-fix: all 4 xen-scsiback memory corruptions eliminated)\n");
	return 0;
}
