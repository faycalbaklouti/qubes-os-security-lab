/*
 * XE-SRIOV-01 (VF LMEM must be scrubbed before it is mapped to a VF) and
 * XE-SRIOV-04 (LMTT mappings must be dropped, and the drop confirmed, before the
 * VF LMEM is freed), run on the real pf_provision_vf_lmem() / pf_release_vf_config()
 * / pf_sanitize_lmem() / pf_update_vf_lmtt() / pf_reset_vf_lmtt() code of
 * xe_gt_sriov_pf_config.c.
 *
 * The functions come verbatim from the tree under test (see extract.py); the
 * buffer object, its reservation, the migration engine, the LMTT and the GuC back
 * ends are replaced by a model: two tiles with one main GT each, VRAM that starts
 * out filled with stale data, a GPU clear whose fence can fail or complete late,
 * and an LMTT invalidation that can time out.
 *
 * The provisioning mode change (pf_reset_provisioning() and what it calls, from
 * xe_sriov_pf_provision.c) is run on top of the same model.
 */
#include "kshim.h"

#define HZ	250
#define jiffies_to_msecs(j)	((j) * 1000 / HZ)
#define DMA_RESV_USAGE_KERNEL	1

struct dma_fence {
	bool signaled;
	int status;		/* 1 after a successful job, a negative error after a failed one */
	struct xe_bo *target;
};
struct dma_resv { struct dma_fence *tracked; };
struct xe_migrate { int dummy; };
struct xe_lmtt { unsigned int tile_id; };
struct xe_bo {
	unsigned char *mem;
	size_t size;
	unsigned int id;
	bool release_pending;	/* TTM keeps the storage until the fences of the BO are done */
	struct dma_resv resv;
	struct { void *resource; struct { struct dma_resv *resv; } base; } ttm;
};
struct xe_gt_sriov_config { struct xe_bo *lmem_obj; struct xe_bo *lmem_stale; };
struct drm_printer { int dummy; };
struct xe_tile {
	struct xe_migrate *migrate;
	struct xe_gt *primary_gt;
	unsigned int id;
	struct { struct { struct xe_lmtt lmtt; } pf; } sriov;
};
struct xe_device { struct xe_tile tiles[2]; struct xe_gt *gts[2]; };
struct xe_gt { struct xe_tile *tile; struct xe_device *xe; struct xe_gt_sriov_config cfg; };

enum { ttm_bo_type_kernel };
enum { XE_GT_TYPE_MAIN };
#define XE_BO_FLAG_VRAM(x)			0
#define XE_BO_FLAG_NEEDS_2M			0
#define XE_BO_FLAG_PINNED			0
#define XE_BO_FLAG_PINNED_LATE_RESTORE		0
#define XE_BO_FLAG_FORCE_USER_VRAM		0
#define XE_MIGRATE_CLEAR_FLAG_FULL		0
#define IS_DGFX(xe)				true
#define IS_SRIOV_PF(xe)				true
#define xe_gt_assert(gt, cond)			assert(cond)
#define xe_assert(xe, cond)			assert(cond)
#define lockdep_assert_held(l)			do { } while (0)
#define xe_gt_sriov_pf_master_mutex(gt)		NULL
#define xe_gt_sriov_dbg_verbose(...)		do { } while (0)
#define xe_gt_sriov_dbg(...)			do { } while (0)
#define mutex_lock(m)				do { } while (0)
#define mutex_unlock(m)				do { } while (0)
#define IS_ENABLED(x)				0
#define drm_printf(...)				do { } while (0)
#define xe_gt_sriov_notice(...)			do { } while (0)
#define for_each_tile(tile, xe, id) \
	for ((id) = 0; (id) < 2 && ((tile) = &(xe)->tiles[(id)]); (id)++)
#define for_each_gt_with_type(gt, xe, id, mask) \
	for ((id) = 0; (id) < 2 && ((gt) = (xe)->gts[(id)]); (id)++)
#define for_each_gt(gt, xe, id) \
	for ((id) = 0; (id) < 2 && ((gt) = (xe)->gts[(id)]); (id)++)
#define xe_sriov_pf_master_mutex(xe)		NULL
#define xe_sriov_dbg(...)			do { } while (0)
#define PFID					0

#define xe_bo_size(bo)				((bo)->size)

static struct xe_tile *gt_to_tile(struct xe_gt *gt) { return gt->tile; }
static struct xe_device *gt_to_xe(struct xe_gt *gt) { return gt->xe; }
static bool xe_gt_is_main_type(UNUSED struct xe_gt *gt) { return true; }
static bool xe_device_has_lmtt(UNUSED struct xe_device *xe) { return true; }
static struct xe_gt_sriov_config *pf_pick_vf_config(struct xe_gt *gt, UNUSED unsigned int vfid)
{
	return &gt->cfg;
}
static u64 pf_get_vf_config_lmem(struct xe_gt *gt, unsigned int vfid)
{
	struct xe_gt_sriov_config *config = pf_pick_vf_config(gt, vfid);

	return config->lmem_obj ? xe_bo_size(config->lmem_obj) : 0;
}
static u64 pf_get_lmem_alignment(UNUSED struct xe_gt *gt) { return XE_PAGE_SIZE; }
static unsigned int xe_sriov_pf_get_totalvfs(UNUSED struct xe_device *xe) { return 1; }
static struct drm_printer xe_gt_dbg_printer(UNUSED struct xe_gt *gt) { return (struct drm_printer){ 0 }; }
static void xe_guc_klv_print(UNUSED const u32 *klvs, UNUSED u32 num, UNUSED struct drm_printer *p) { }
static int pf_send_vf_cfg_reset(UNUSED struct xe_gt *gt, UNUSED unsigned int vfid) { return 0; }
static unsigned int restore_calls;
static int pf_restore_vf_config(UNUSED struct xe_gt *gt, UNUSED unsigned int vfid,
				UNUSED const u32 *klvs, UNUSED size_t num_dwords)
{
	restore_calls++;
	return 0;
}
static int pf_distribute_config_lmem(UNUSED struct xe_gt *gt, UNUSED unsigned int vfid,
				     UNUSED u64 size)
{
	return 0;
}
static int pf_push_vf_cfg_lmem(UNUSED struct xe_gt *gt, UNUSED unsigned int vfid, UNUSED u64 size)
{
	return 0;
}
static void pf_release_vf_config_ggtt(UNUSED struct xe_gt *gt, UNUSED struct xe_gt_sriov_config *c) { }
static void pf_release_config_ctxs(UNUSED struct xe_gt *gt, UNUSED struct xe_gt_sriov_config *c) { }
static void pf_release_config_dbs(UNUSED struct xe_gt *gt, UNUSED struct xe_gt_sriov_config *c) { }
static void pf_reset_config_sched(UNUSED struct xe_gt *gt, UNUSED struct xe_gt_sriov_config *c) { }
static void pf_reset_config_thresholds(UNUSED struct xe_gt *gt, UNUSED struct xe_gt_sriov_config *c) { }

/* ---- model of VRAM, the GPU clear and the LMTT ---- */
enum fence_mode { FENCE_OK, FENCE_ERROR, FENCE_LATE };
static enum fence_mode fence_mode;
static struct dma_fence clear_fence;
static unsigned int lmtt_mapped[2];	/* bitmask of BOs (by tile) that the LMTT of each tile maps */
static bool drop_times_out[2];		/* the invalidation of this tile's LMTT is never confirmed */
static int populate_fails_on_tile = -1;
static bool failed_populate_hangs_tile;	/* the tile stops confirming invalidations when populate fails */
static unsigned int populate_calls;
static int violations;
static bool check_stale = true;
static bool hw_quiesced;	/* SR-IOV is disabled and the driver is being removed: nothing uses the LMEM */

#define VIOLATION(...) \
	do { printf("VIOLATION: " __VA_ARGS__); printf("\n"); violations++; } while (0)

static struct xe_bo *xe_bo_create_pin_range_novm(UNUSED struct xe_device *xe, struct xe_tile *tile,
						 size_t size, UNUSED u64 start, UNUSED u64 end,
						 UNUSED int type, UNUSED unsigned int flags)
{
	struct xe_bo *bo = calloc(1, sizeof(*bo));

	bo->size = size;
	bo->id = tile->id;
	bo->mem = malloc(size);
	bo->ttm.base.resv = &bo->resv;
	memset(bo->mem, 0xAA, size);	/* stale data from an earlier user of this VRAM */
	return bo;
}

static void release_storage(struct xe_bo *bo)
{
	free(bo->mem);
	free(bo);
}

/* what the GPU does when the clear job finally runs */
static void gpu_completes_clear(void)
{
	struct xe_bo *bo = clear_fence.target;

	if (!bo || clear_fence.signaled)
		return;
	memset(bo->mem, 0, bo->size);	/* use after free, if the storage was given back too early */
	clear_fence.signaled = true;
	clear_fence.status = 1;
	if (bo->release_pending)
		release_storage(bo);
}

static void xe_bo_unpin_map_no_vm(struct xe_bo *bo)
{
	unsigned int t;

	for (t = 0; !hw_quiesced && t < 2; t++)
		if (lmtt_mapped[t] & BIT(bo->id))
			VIOLATION("VF LMEM returned to the allocator while the LMTT of tile %u maps it", t);

	if (bo->resv.tracked && !bo->resv.tracked->signaled) {
		bo->release_pending = true;	/* TTM: delayed destroy until the kernel fences signal */
		return;
	}
	if (clear_fence.target == bo && !clear_fence.signaled)
		VIOLATION("VF LMEM returned to the allocator while the GPU clear is still running");
	release_storage(bo);
}

static void xe_bo_lock(UNUSED struct xe_bo *bo, UNUSED bool intr) { }
static void xe_bo_unlock(UNUSED struct xe_bo *bo) { }

static int dma_resv_reserve_fences(UNUSED struct dma_resv *resv, UNUSED unsigned int n)
{
	return 0;
}
static void dma_resv_add_fence(struct dma_resv *resv, struct dma_fence *fence, UNUSED int usage)
{
	resv->tracked = fence;
}

static struct dma_fence *xe_migrate_clear(UNUSED struct xe_migrate *m, struct xe_bo *bo,
					  UNUSED void *res, UNUSED int flags, UNUSED bool intr)
{
	memset(&clear_fence, 0, sizeof(clear_fence));
	clear_fence.target = bo;
	switch (fence_mode) {
	case FENCE_OK:
		gpu_completes_clear();
		break;
	case FENCE_ERROR:		/* the job failed, the scheduler still signals its fence */
		clear_fence.signaled = true;
		clear_fence.status = -EIO;
		break;
	case FENCE_LATE:		/* still queued on the GPU when the wait times out */
		break;
	}
	return &clear_fence;
}
static long dma_fence_wait_timeout(struct dma_fence *f, UNUSED bool intr, long timeout)
{
	return f->signaled ? timeout : 0;
}
static int dma_fence_get_status(struct dma_fence *f)
{
	return f->signaled ? f->status : 0;
}
static void dma_fence_put(UNUSED struct dma_fence *f) { }

static int xe_lmtt_invalidate_hw(struct xe_lmtt *lmtt)
{
	return drop_times_out[lmtt->tile_id] ? -ETIMEDOUT : 0;
}

/* the tables are kept linked if the invalidation is not confirmed, like the real one does */
static int xe_lmtt_drop_pages(struct xe_lmtt *lmtt, UNUSED unsigned int vfid)
{
	if (drop_times_out[lmtt->tile_id])
		return -ETIMEDOUT;
	lmtt_mapped[lmtt->tile_id] = 0;
	return 0;
}

static int xe_lmtt_prepare_pages(UNUSED struct xe_lmtt *lmtt, UNUSED unsigned int vfid,
				 UNUSED u64 range)
{
	return 0;
}

static int xe_lmtt_populate_pages(struct xe_lmtt *lmtt, UNUSED unsigned int vfid,
				  struct xe_bo *bo, UNUSED u64 offset)
{
	size_t i;

	populate_calls++;
	if ((int)lmtt->tile_id == populate_fails_on_tile) {
		if (failed_populate_hangs_tile)
			drop_times_out[lmtt->tile_id] = true;
		return -ENOMEM;
	}

	for (i = 0; check_stale && i < bo->size; i++) {
		if (bo->mem[i]) {
			VIOLATION("VF LMEM mapped to the VF with stale data (offset %zu = %#x)", i,
				  bo->mem[i]);
			break;
		}
	}
	lmtt_mapped[lmtt->tile_id] |= BIT(bo->id);
	return 0;
}

/* ---- code under test, copied verbatim from the tree ---- */
#include "extracted_defines.h"
#include "extracted_config.h"

#define CHECK(cond) \
	do { if (!(cond)) { printf("FAIL %s:%d: %s\n", __FILE__, __LINE__, #cond); violations++; } } while (0)

static struct xe_device xe;
static struct xe_gt gts[2];

/* ---- model of the PF policy and the provisioning mode change ---- */
static unsigned int reprovision_calls;
static unsigned int xe_sriov_pf_num_vfs(UNUSED struct xe_device *xe) { return 0; }
static int xe_gt_sriov_pf_policy_set_sched_if_idle_locked(UNUSED struct xe_gt *gt, UNUSED bool enable)
{
	reprovision_calls++;
	return 0;
}
static int xe_gt_sriov_pf_config_set_exec_quantum_locked(UNUSED struct xe_gt *gt,
							  UNUSED unsigned int vfid, UNUSED u32 q)
{
	return 0;
}
static int xe_gt_sriov_pf_config_set_preempt_timeout_locked(UNUSED struct xe_gt *gt,
							     UNUSED unsigned int vfid, UNUSED u32 t)
{
	return 0;
}

#include "extracted_provision.h"

static void setup(void)
{
	unsigned int t;

	for (t = 0; t < 2; t++) {
		xe.tiles[t].migrate = calloc(1, sizeof(struct xe_migrate));
		xe.tiles[t].primary_gt = &gts[t];
		xe.tiles[t].id = t;
		xe.tiles[t].sriov.pf.lmtt.tile_id = t;
		gts[t].tile = &xe.tiles[t];
		gts[t].xe = &xe;
		xe.gts[t] = &gts[t];
	}
}

/* the unfixed pf_release_vf_config() does not report anything */
static int release_vf_config(struct xe_gt *gt, unsigned int vfid)
{
#ifdef RELEASE_REPORTS
	return pf_release_vf_config(gt, vfid);
#else
	pf_release_vf_config(gt, vfid);
	return 0;
#endif
}

static void drain(void)
{
	/* the GPU finishes whatever it still had */
	gpu_completes_clear();
}

int main(int argc, char **argv)
{
	const char *name;
	int err;

	assert(argc == 2);
	name = argv[1];
	/* only the provisioning scenarios are about the data in the LMEM */
	check_stale = !strncmp(name, "provision_clears", 16) || !strncmp(name, "provision_fails", 15) ||
		      !strncmp(name, "provision_timeout", 17);
	setup();

	if (!strcmp(name, "provision_clears_lmem")) {
		err = pf_provision_vf_lmem(&gts[0], 1, SZ_2M);
		CHECK(err == 0);
		CHECK(gts[0].cfg.lmem_obj);
		/* the stale data check is in xe_lmtt_populate_pages(), when the VF gets its mapping */
	} else if (!strcmp(name, "provision_fails_on_error_fence")) {
		/* the clear job failed: the memory is not clean and must not be mapped to the VF */
		fence_mode = FENCE_ERROR;
		err = pf_provision_vf_lmem(&gts[0], 1, SZ_2M);
		CHECK(err == -EIO);
		CHECK(!gts[0].cfg.lmem_obj);
		CHECK(populate_calls == 0);
		CHECK(lmtt_mapped[0] == 0 && lmtt_mapped[1] == 0);
	} else if (!strcmp(name, "provision_timeout_keeps_memory_until_clear_done")) {
		/* the clear is still queued on the GPU when the wait gives up, and the BO is released */
		fence_mode = FENCE_LATE;
		err = pf_provision_vf_lmem(&gts[0], 1, SZ_2M);
		CHECK(err == -ETIMEDOUT);
		CHECK(!gts[0].cfg.lmem_obj);
		CHECK(populate_calls == 0);
		drain();
		CHECK(clear_fence.signaled);
	} else if (!strcmp(name, "release_unmaps_before_free")) {
		struct xe_bo *bo1;

		CHECK(pf_provision_vf_lmem(&gts[0], 1, SZ_2M) == 0);
		CHECK(pf_provision_vf_lmem(&gts[1], 1, SZ_2M) == 0);
		bo1 = gts[1].cfg.lmem_obj;
		CHECK(lmtt_mapped[0] == (BIT(0) | BIT(1)) && lmtt_mapped[1] == (BIT(0) | BIT(1)));

		CHECK(release_vf_config(&gts[0], 1) == 0);

		CHECK(!gts[0].cfg.lmem_obj);
		/* the LMEM of the other tile is still provisioned, and the LMTT of every tile maps it */
		CHECK(gts[1].cfg.lmem_obj == bo1);
		CHECK(lmtt_mapped[0] == BIT(1) && lmtt_mapped[1] == BIT(1));

		CHECK(release_vf_config(&gts[1], 1) == 0);
		CHECK(!gts[1].cfg.lmem_obj);
		CHECK(lmtt_mapped[0] == 0 && lmtt_mapped[1] == 0);
	} else if (!strcmp(name, "release_keeps_lmem_if_invalidation_times_out")) {
		CHECK(pf_provision_vf_lmem(&gts[0], 1, SZ_2M) == 0);
		CHECK(pf_provision_vf_lmem(&gts[1], 1, SZ_2M) == 0);

		/* the LMTT of tile 1 is not confirmed to be invalid */
		drop_times_out[1] = true;
		CHECK(release_vf_config(&gts[0], 1) != 0);	/* the caller is told */
		/* it can still be used by the hardware: kept, but not provisioned to the VF any more */
		CHECK(!gts[0].cfg.lmem_obj);
		CHECK(gts[0].cfg.lmem_stale);
		CHECK(pf_get_vf_config_lmem(&gts[0], 1) == 0);
		CHECK(gts[1].cfg.lmem_obj);

		/* the hardware recovered, the same call finishes the job */
		drop_times_out[1] = false;
		CHECK(release_vf_config(&gts[0], 1) == 0);
		CHECK(!gts[0].cfg.lmem_obj && !gts[0].cfg.lmem_stale);
		CHECK(release_vf_config(&gts[1], 1) == 0);
		CHECK(!gts[1].cfg.lmem_obj);
		CHECK(lmtt_mapped[0] == 0 && lmtt_mapped[1] == 0);
	} else if (!strcmp(name, "provision_rebuild_failure_on_second_tile")) {
		CHECK(pf_provision_vf_lmem(&gts[0], 1, SZ_2M) == 0);

		/* tile 0 was populated, tile 1 fails: the partial mapping goes away, and so does the BO */
		populate_fails_on_tile = 1;
		err = pf_provision_vf_lmem(&gts[1], 1, SZ_2M);
		CHECK(err == -ENOMEM);
		CHECK(!gts[1].cfg.lmem_obj);
		CHECK(lmtt_mapped[0] == 0 && lmtt_mapped[1] == 0);

		populate_fails_on_tile = -1;
		CHECK(release_vf_config(&gts[0], 1) == 0);
	} else if (!strcmp(name, "provision_keeps_lmem_if_unmap_fails")) {
		CHECK(pf_provision_vf_lmem(&gts[0], 1, SZ_2M) == 0);

		/* the rebuild fails on tile 1, and cleaning up after it is not confirmed either */
		populate_fails_on_tile = 1;
		failed_populate_hangs_tile = true;
		err = pf_provision_vf_lmem(&gts[1], 1, SZ_2M);
		CHECK(err == -ENOMEM);
		CHECK(!gts[1].cfg.lmem_obj);	/* not provisioned... */
		CHECK(gts[1].cfg.lmem_stale);	/* ...but may still be mapped: kept */

		populate_fails_on_tile = -1;
		failed_populate_hangs_tile = false;
		drop_times_out[1] = false;
		CHECK(release_vf_config(&gts[1], 1) == 0);
		CHECK(release_vf_config(&gts[0], 1) == 0);
		CHECK(!gts[0].cfg.lmem_obj && !gts[1].cfg.lmem_obj);
		CHECK(!gts[0].cfg.lmem_stale && !gts[1].cfg.lmem_stale);
		CHECK(lmtt_mapped[0] == 0 && lmtt_mapped[1] == 0);
	} else if (!strcmp(name, "release_and_provision_report_a_kept_lmem")) {
		CHECK(pf_provision_vf_lmem(&gts[0], 1, SZ_2M) == 0);
		drop_times_out[0] = true;

		/* the public release tells the caller, also when it is forced */
		CHECK(xe_gt_sriov_pf_config_release_locked(&gts[0], 1, false) != 0);
		CHECK(!gts[0].cfg.lmem_obj && gts[0].cfg.lmem_stale);
		CHECK(xe_gt_sriov_pf_config_release_locked(&gts[0], 1, true) != 0);
		CHECK(gts[0].cfg.lmem_stale);

		/* the kept memory is not provisioned: a new provisioning fails until it is released */
		CHECK(pf_provision_vf_lmem(&gts[0], 1, SZ_2M) != 0);
		CHECK(!gts[0].cfg.lmem_obj && gts[0].cfg.lmem_stale);

		drop_times_out[0] = false;
		CHECK(pf_provision_vf_lmem(&gts[0], 1, SZ_2M) == 0);
		CHECK(gts[0].cfg.lmem_obj && !gts[0].cfg.lmem_stale);
		CHECK(xe_gt_sriov_pf_config_release_locked(&gts[0], 1, false) == 0);
		CHECK(!gts[0].cfg.lmem_obj && !gts[0].cfg.lmem_stale);
	} else if (!strcmp(name, "restore_does_not_start_after_a_kept_lmem")) {
		const u32 klvs[1] = { 0 };

		CHECK(pf_provision_vf_lmem(&gts[0], 1, SZ_2M) == 0);
		drop_times_out[0] = true;

		CHECK(xe_gt_sriov_pf_config_restore(&gts[0], 1, klvs, sizeof(klvs)) != 0);
		CHECK(restore_calls == 0);

		drop_times_out[0] = false;
		CHECK(xe_gt_sriov_pf_config_restore(&gts[0], 1, klvs, sizeof(klvs)) == 0);
		CHECK(restore_calls == 1);
		CHECK(!gts[0].cfg.lmem_obj && !gts[0].cfg.lmem_stale);
	} else if (!strcmp(name, "reset_provisioning_reports_a_kept_lmem")) {
		CHECK(pf_provision_vf_lmem(&gts[0], 1, SZ_2M) == 0);
		CHECK(pf_provision_vf_lmem(&gts[1], 1, SZ_2M) == 0);

		/* the switch back to automatic provisioning, the LMTT drop of tile 0 is not confirmed */
		drop_times_out[0] = true;
		err = pf_reset_provisioning(&xe);
		printf("reset provisioning: ret=%d stale=%d active=%d\n", err,
		       !!gts[0].cfg.lmem_stale + !!gts[1].cfg.lmem_stale,
		       !!gts[0].cfg.lmem_obj + !!gts[1].cfg.lmem_obj);
		CHECK(err == -ETIMEDOUT);	/* the mode change must not go on */
		/* every release was tried, and every one of them kept its LMEM on the side */
		CHECK(!gts[0].cfg.lmem_obj && !gts[1].cfg.lmem_obj);
		CHECK(gts[0].cfg.lmem_stale && gts[1].cfg.lmem_stale);
		/* the PF defaults were restored anyway */
		CHECK(reprovision_calls == 2);

		drop_times_out[0] = false;
		CHECK(pf_reset_provisioning(&xe) == 0);
		CHECK(!gts[0].cfg.lmem_stale && !gts[1].cfg.lmem_stale);
		CHECK(lmtt_mapped[0] == 0 && lmtt_mapped[1] == 0);
	} else if (!strcmp(name, "fini_releases_a_kept_lmem")) {
		CHECK(pf_provision_vf_lmem(&gts[0], 1, SZ_2M) == 0);

		/* the hardware never confirms, and the driver is removed after SR-IOV was disabled */
		drop_times_out[0] = true;
		CHECK(release_vf_config(&gts[0], 1) != 0);
		CHECK(gts[0].cfg.lmem_stale);

		hw_quiesced = true;
		fini_config(&gts[0]);
		CHECK(!gts[0].cfg.lmem_obj && !gts[0].cfg.lmem_stale);
	} else {
		return 2;
	}

	drain();
	printf("%s: %s\n", name, violations ? "FAIL" : "PASS");
	return violations != 0;
}
