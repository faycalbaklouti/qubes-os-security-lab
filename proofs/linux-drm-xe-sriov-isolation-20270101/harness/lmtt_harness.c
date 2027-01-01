/*
 * XE-SRIOV-04 (MERT invalidation on drop, and what happens when an invalidation is not
 * confirmed) and XE-SRIOV-05 (page table unwind on allocation failure), run on the
 * real xe_lmtt.c / xe_lmtt_ml.c code.
 *
 * The LMTT functions and the MERT request and interrupt functions come verbatim from
 * the tree under test (see extract.py); only the buffer object and GuC TLB invalidation
 * back ends and the MERT hardware are replaced. The MERT hardware is a register that
 * stays valid while a request is pending, and an interrupt that the scenario raises
 * when the hardware finishes a request, so that the acknowledgment of an earlier
 * request can arrive at any point of a later invalidation.
 */
#include "kshim.h"
#include "xe_lmtt_types.h"
#define CONFIG_PCI_IOV	1
#include "xe_mert.h"

#define XE_MAX_GT_PER_TILE	2

struct xe_device { int dummy; };
struct xe_mmio { int dummy; };
struct xe_reg { u32 addr; };
struct dma_fence { bool signaled; int status; };
struct xe_tlb_inval { unsigned int gt_id; };
struct xe_gt { struct xe_tlb_inval tlb_inval; };
struct xe_tlb_inval_fence { struct dma_fence base; };
struct xe_tile {
	struct xe_device *xe;
	struct xe_mmio mmio;
	struct xe_mert mert;
	struct xe_gt gts[XE_MAX_GT_PER_TILE];
	struct { struct { struct xe_lmtt lmtt; } pf; } sriov;
};
struct xe_bo { u64 addr; size_t size; };

enum { ttm_bo_type_kernel };
#define HZ				250
#define XE_REG(a)			((struct xe_reg){ .addr = (a) })
#define REG_BIT(n)			BIT(n)
#define SOC_H2DMEMINT_IRQ		BIT(13)
#define xe_assert(xe, cond)		assert(cond)
#define XE_BO_FLAG_VRAM_IF_DGFX(t)	0
#define XE_BO_FLAG_NEEDS_64K		0
#define IS_SRIOV_PF(xe)			true
#define lmtt_assert(lmtt, cond) \
	do { if (!(cond)) { fprintf(stderr, "lmtt_assert failed: %s\n", #cond); abort(); } } while (0)
#define lmtt_debug(lmtt, msg...)	do { } while (0)
#define xe_map_memset(...)		do { } while (0)
#define xe_log_err(...)			do { } while (0)
#define xe_sriov_printk_prefix(xe)	"PF:"
#define xe_bo_is_vram(bo)		true
#define xe_bo_size(bo)			((bo)->size)
#define xe_bo_main_addr(bo, sz)		((bo)->addr)
#define for_each_gt_on_tile(gt, tile, id) \
	for ((id) = 0; (id) < XE_MAX_GT_PER_TILE && ((gt) = &(tile)->gts[(id)]); (id)++)

extern const struct xe_lmtt_ops lmtt_ml_ops;

static struct xe_tile *lmtt_to_tile(struct xe_lmtt *lmtt)
{
	return container_of(lmtt, struct xe_tile, sriov.pf.lmtt);
}
static struct xe_device *lmtt_to_xe(struct xe_lmtt *lmtt) { return lmtt_to_tile(lmtt)->xe; }

#include "extracted_mert_defines.h"

/* ---- fake back ends ---- */
static unsigned int bo_allocs, bo_live, fail_bo_alloc_at;
static unsigned int guc_invalidations;
static unsigned int mert_mmio_writes;
static int guc_timeout_on_gt = -1;	/* this GuC never answers, its fence signals with an error */
static u64 hw_pde[64];

/* MERT: the VALID bit of the request register stays set until the hardware is done with it */
static bool hw_inv_pending;
static unsigned int mert_mmio_writes_since_pde_clear;
static unsigned int waits;		/* waits for the MERT completion since the scenario reset it */
static enum {
	HW_ACKS_ALL,			/* the hardware finishes a request as soon as it is waited for */
	HW_ACKS_NOTHING,		/* it never answers */
	HW_ACKS_FIRST_WAIT,		/* it answers the request that is pending at the first wait only */
} hw_mode;
static struct xe_tile tile;
static struct xe_lmtt *lmtt = &tile.sriov.pf.lmtt;

static struct xe_bo *xe_bo_create_pin_map_novm(UNUSED struct xe_device *xe, UNUSED struct xe_tile *tile,
					       size_t size, UNUSED int type, UNUSED unsigned int flags,
					       UNUSED bool intr)
{
	struct xe_bo *bo;

	if (fail_bo_alloc_at && ++bo_allocs == fail_bo_alloc_at)
		return ERR_PTR(-ENOMEM);
	if (!fail_bo_alloc_at)
		bo_allocs++;
	bo = calloc(1, sizeof(*bo));
	bo_live++;
	bo->size = size;
	bo->addr = 0x100000ULL * bo_allocs;
	return bo;
}

static void xe_bo_unpin_map_no_vm(struct xe_bo *bo)
{
	bo_live--;
	free(bo);
}

static void lmtt_write_pte(struct xe_lmtt *lmtt, struct xe_lmtt_pt *pt, u64 pte, unsigned int idx)
{
	if (pt == lmtt->pd) {
		hw_pde[idx] = pte;
		if (pte == LMTT_PTE_INVALID)
			mert_mmio_writes_since_pde_clear = 0;
	}
}

static void xe_tlb_inval_fence_init(UNUSED struct xe_tlb_inval *tlb_inval,
				    struct xe_tlb_inval_fence *fence, UNUSED bool stack)
{
	memset(fence, 0, sizeof(*fence));
}
static int xe_tlb_inval_all(struct xe_tlb_inval *tlb_inval, struct xe_tlb_inval_fence *fence)
{
	guc_invalidations++;
	/* like the real timeout handler: the fence is signaled, with an error */
	fence->base.status = (int)tlb_inval->gt_id == guc_timeout_on_gt ? -ETIME : 1;
	return 0;
}
static void xe_tlb_inval_fence_wait(struct xe_tlb_inval_fence *fence)
{
	fence->base.signaled = true;
}
static int dma_fence_get_status(struct dma_fence *f)
{
	return f->signaled ? f->status : 0;
}
static bool xe_device_has_mert(UNUSED struct xe_device *xe) { return true; }
static bool xe_tile_is_root(UNUSED struct xe_tile *tile) { return true; }
static struct xe_tile *xe_device_get_root_tile(UNUSED struct xe_device *xe) { return &tile; }
static void mert_handle_cat_error(UNUSED struct xe_device *xe) { }

static void xe_mmio_write32(UNUSED struct xe_mmio *mmio, struct xe_reg reg, u32 val)
{
	if (reg.addr == MERT_TLB_INV_DESC_A.addr && (val & MERT_TLB_INV_DESC_A_VALID)) {
		hw_inv_pending = true;
		mert_mmio_writes_since_pde_clear++;
		mert_mmio_writes++;
	}
}
static u32 xe_mmio_read32(UNUSED struct xe_mmio *mmio, struct xe_reg reg)
{
	return reg.addr == MERT_TLB_INV_DESC_A.addr && hw_inv_pending ? MERT_TLB_INV_DESC_A_VALID : 0;
}

void xe_mert_irq_handler(struct xe_device *xe, u32 master_ctl);

/* the hardware finishes the request that is pending, and raises its interrupt */
static void hw_finishes_request(void)
{
	if (!hw_inv_pending)
		return;
	hw_inv_pending = false;
	xe_mert_irq_handler(tile.xe, SOC_H2DMEMINT_IRQ);
}

static long wait_for_completion_timeout(struct completion *c, long timeout)
{
	waits++;
	if (hw_mode == HW_ACKS_ALL || (hw_mode == HW_ACKS_FIRST_WAIT && waits == 1))
		hw_finishes_request();
	return c->done ? timeout : 0;
}

/* ---- code under test, copied verbatim from the tree ---- */
#include "extracted_mert.h"
#include "extracted_lmtt.h"

static void setup(void)
{
	static struct xe_device xe;

	tile.xe = &xe;
	spin_lock_init(&tile.mert.lock);
	init_completion(&tile.mert.tlb_inv_done);
	tile.gts[0].tlb_inval.gt_id = 0;
	tile.gts[1].tlb_inval.gt_id = 1;
	lmtt->ops = &lmtt_ml_ops;
	lmtt->pd = lmtt_pt_alloc(lmtt, lmtt->ops->lmtt_root_pd_level());
	assert(!IS_ERR(lmtt->pd));
}

static u64 range_of_leaves(unsigned int n)
{
	return n * BIT_ULL(lmtt->ops->lmtt_pte_shift(1));
}

/* the unfixed xe_lmtt_drop_pages() and xe_lmtt_invalidate_hw() do not report anything */
static int drop_pages(unsigned int vfid)
{
#ifdef DROP_REPORTS_RESULT
	return xe_lmtt_drop_pages(lmtt, vfid);
#else
	xe_lmtt_drop_pages(lmtt, vfid);
	return 0;
#endif
}

static int invalidate_hw(void)
{
#ifdef DROP_REPORTS_RESULT
	return xe_lmtt_invalidate_hw(lmtt);
#else
	xe_lmtt_invalidate_hw(lmtt);
	return 0;
#endif
}

#define CHECK(cond) \
	do { if (!(cond)) { printf("FAIL %s:%d: %s\n", __FILE__, __LINE__, #cond); failed = 1; } } while (0)

/* an invalidation that is not confirmed: the tables stay, and the VF can't get others */
static void check_timeout_keeps_tables(unsigned int *failed_out)
{
	int failed = *failed_out;
	unsigned int live;
	int err;

	CHECK(xe_lmtt_prepare_pages(lmtt, 2, range_of_leaves(1)) == 0);
	live = bo_live;
	CHECK(live > 1);

	err = drop_pages(2);
	CHECK(err != 0);
	CHECK(hw_pde[2] == LMTT_PTE_INVALID);		/* the PDE is invalid in any case */
	CHECK(lmtt->pd->entries[2] != NULL);		/* but the tables are not freed... */
	CHECK(bo_live == live);
	CHECK(xe_lmtt_prepare_pages(lmtt, 2, range_of_leaves(1)) == -ENOTEMPTY);	/* ...or replaced */

	/* the hardware answers again, and the same call finishes the job */
	guc_timeout_on_gt = -1;
	hw_mode = HW_ACKS_ALL;
	err = drop_pages(2);
	CHECK(err == 0);
	CHECK(lmtt->pd->entries[2] == NULL);
	CHECK(bo_live == live - 2);			/* the top table and the leaf */
	CHECK(xe_lmtt_prepare_pages(lmtt, 2, range_of_leaves(1)) == 0);
	CHECK(drop_pages(2) == 0);

	*failed_out = failed;
}

/*
 * The invalidation after an update of the VF never gets an answer, and the VF update
 * is rolled back by clearing the PDE. The late acknowledgment of the first request
 * arrives while the rollback waits for its own invalidation: it says nothing about
 * the cleared PDE, so it must not let the drop free the tables.
 */
static void check_late_ack(unsigned int *failed_out, bool fresh_request_answered)
{
	int failed = *failed_out;
	unsigned int live;
	int err;

	CHECK(xe_lmtt_prepare_pages(lmtt, 2, range_of_leaves(1)) == 0);
	live = bo_live;

	/* update one: its invalidation times out, and the request stays pending */
	hw_mode = HW_ACKS_NOTHING;
	CHECK(invalidate_hw() != 0);
	CHECK(hw_inv_pending);

	/* update two: the PDE is cleared, and the old acknowledgment arrives while it waits */
	hw_mode = fresh_request_answered ? HW_ACKS_ALL : HW_ACKS_FIRST_WAIT;
	waits = 0;
	err = drop_pages(2);

	CHECK(hw_pde[2] == LMTT_PTE_INVALID);
	CHECK(mert_mmio_writes_since_pde_clear >= 1);	/* a request that was made after the PDE change */
	if (fresh_request_answered) {
		CHECK(err == 0);
		CHECK(lmtt->pd->entries[2] == NULL);
		CHECK(bo_live == live - 2);
	} else {
		CHECK(err != 0);
		CHECK(lmtt->pd->entries[2] != NULL);	/* only the old request was answered: keep the tables */
		CHECK(bo_live == live);
	}

	/* nothing is left pending at the end of the fresh row, the next update starts a request */
	hw_mode = HW_ACKS_ALL;
	CHECK(drop_pages(2) == 0);
	CHECK(bo_live == 1);

	*failed_out = failed;
}

int main(int argc, char **argv)
{
	unsigned int failed = 0;

	setup();
	assert(argc == 2);

	if (!strcmp(argv[1], "alloc_failure")) {
		unsigned int live_before = bo_live;
		int err;

		/* root + top page table + first leaf succeed, the second leaf fails */
		fail_bo_alloc_at = bo_allocs + 3;
		err = xe_lmtt_prepare_pages(lmtt, 1, range_of_leaves(3));
		CHECK(err == -ENOMEM);
		fail_bo_alloc_at = 0;

		/* it cleaned up after itself */
		CHECK(lmtt->pd->entries[1] == NULL);
		CHECK(hw_pde[1] == LMTT_PTE_INVALID);
		CHECK(bo_live == live_before);

		/* the caller (pf_update_vf_lmtt() fail path) drops the pages as well: nothing left to free */
		CHECK(drop_pages(1) == 0);
		CHECK(bo_live == live_before);	/* nothing leaked */
	} else if (!strcmp(argv[1], "mert_invalidate")) {
		int err = xe_lmtt_prepare_pages(lmtt, 2, range_of_leaves(1));

		CHECK(err == 0);
		guc_invalidations = mert_mmio_writes = 0;

		CHECK(drop_pages(2) == 0);

		CHECK(guc_invalidations == 2);		/* both GuCs of the tile */
		CHECK(mert_mmio_writes == 1);		/* MERT caches LMTT translations too */
	} else if (!strcmp(argv[1], "mert_invalidation_timeout")) {
		hw_mode = HW_ACKS_NOTHING;
		check_timeout_keeps_tables(&failed);
	} else if (!strcmp(argv[1], "fini_frees_kept_tables")) {
		CHECK(xe_lmtt_prepare_pages(lmtt, 2, range_of_leaves(2)) == 0);
		CHECK(bo_live > 2);

		/* the hardware never confirms the drop, so the tables stay linked */
		hw_mode = HW_ACKS_NOTHING;
		CHECK(drop_pages(2) != 0);
		CHECK(lmtt->pd->entries[2] != NULL);

		/* the LMTT is removed: nothing leaks, the kept tables go with it */
		lmtt_fini_pd(lmtt);
		CHECK(lmtt->pd == NULL);
		CHECK(bo_live == 0);
	} else if (!strcmp(argv[1], "mert_late_ack_keeps_tables")) {
		check_late_ack(&failed, false);
	} else if (!strcmp(argv[1], "mert_fresh_request_after_pde_frees_tables")) {
		check_late_ack(&failed, true);
	} else if (!strcmp(argv[1], "guc_invalidation_timeout")) {
		/* only the second GuC of the tile times out, the first one confirms */
		guc_timeout_on_gt = 1;
		check_timeout_keeps_tables(&failed);
	} else {
		return 2;
	}

	printf("%s: %s\n", argv[1], failed ? "FAIL" : "PASS");
	return failed;
}
