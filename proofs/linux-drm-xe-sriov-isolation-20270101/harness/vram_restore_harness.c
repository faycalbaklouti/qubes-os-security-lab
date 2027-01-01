/*
 * XE-SRIOV-08B: a VRAM migration packet with a zero size in its header has no backing
 * BO, and must be rejected before it is queued instead of being dereferenced by the
 * restore worker; the empty trailer and a real VRAM packet must keep working.
 * XE-SRIOV-08E: once a restore packet is in the ring, the ring owns it: the writer must
 * not free it again when the consumer already failed and freed the ring.
 *
 * Runs the real xe_sriov_packet_write_single() and its helpers (xe_sriov_packet.c),
 * xe_sriov_pf_migration_restore_produce() (xe_sriov_pf_migration.c) and
 * xe_gt_sriov_pf_migration_restore_produce(), pf_restore_vf_vram_mig_data() and
 * __pf_save_restore_vram() (xe_gt_sriov_pf_migration.c). Userspace memory, BOs, the ring,
 * the VRAM copy engine, locks and the control worker are models. A restore that
 * returns 0 is checked against the bytes that were written, in the model only.
 */
#include <sys/types.h>
#include "kshim.h"
#include "xe_sriov_packet_types.h"

#define HZ			250
#define __user
#define GFP_KERNEL		0
#define XE_BO_FLAG_SYSTEM	0
#define XE_BO_FLAG_PINNED	0
#define kzalloc(s, g)		calloc(1, (s))
#define kzalloc_obj(x)		calloc(1, sizeof(x))
#define kvzalloc(s, g)		calloc(1, (s))
#define kvfree(p)		free(p)
#define IS_ERR_OR_NULL(p)	(!(p) || IS_ERR(p))
#define IS_SRIOV_PF(xe)		true
#define PFID			0
#define xe_assert(xe, c)	assert(c)
#define xe_gt_assert(gt, c)	assert(c)
#define lockdep_assert_held(l)	do { } while (0)
#define KUNIT_STATIC_STUB_REDIRECT(...)	do { } while (0)	/* test hook of pkt_init() */
#define xe_sriov_err_ratelimited(...)	do { } while (0)
#define xe_gt_sriov_err(...)	do { } while (0)
#define xe_sriov_pf_get_totalvfs(xe)	1
#define copy_from_user(to, from, n)	(memcpy((to), (from), (n)), 0)
/* only reached when the ring is full, which the model ring never is */
#define wait_event_interruptible(wq, cond)	({ assert(!"ring full"); 0; })
#define xe_sriov_pf_migration_waitqueue(xe, vfid)	NULL
enum { ttm_bo_type_kernel };
enum { XE_MIGRATE_COPY_TO_SRAM, XE_MIGRATE_COPY_TO_VRAM };

struct drm_gem_object { int locked; };
struct xe_bo {
	struct { void *vaddr; } vmap;
	struct { struct drm_gem_object base; } ttm;
	unsigned char *mem;
	size_t size;
};
struct xe_tile { unsigned int id; };
struct ptr_ring { struct xe_sriov_packet *slot[4]; unsigned int n; };
struct xe_gt_sriov_migration_data { struct ptr_ring ring; };
struct xe_gt {
	struct xe_tile *tile;
	struct { unsigned int id; } info;
	struct xe_gt_sriov_migration_data migration;
};
struct xe_device { struct xe_gt gt0; struct xe_tile tile0; struct xe_sriov_packet *pending; };
struct dma_fence { int dummy; };
struct drm_exec { int dummy; };

#define drm_exec_init(e, a, b)			do { } while (0)
#define drm_exec_fini(e)			do { } while (0)
#define drm_exec_until_all_locked(e)		for (int once_ = 0; once_ < 1; once_++)
#define drm_exec_retry_on_contention(e)		do { } while (0)
static int drm_exec_lock_obj(UNUSED struct drm_exec *e, struct drm_gem_object *obj)
{
	obj->locked++;		/* dereferences the object, as the real helper does */
	return 0;
}

static struct xe_device *the_xe;
static struct xe_device *gt_to_xe(UNUSED struct xe_gt *gt) { return the_xe; }
static struct xe_gt *xe_device_get_gt(struct xe_device *xe, unsigned int id)
{
	return id == 0 ? &xe->gt0 : NULL;
}
static struct xe_sriov_packet **pf_pick_pending(struct xe_device *xe, UNUSED unsigned int vfid)
{
	return &xe->pending;
}
static struct xe_gt_sriov_migration_data *pf_pick_gt_migration(struct xe_gt *gt, UNUSED unsigned int vfid)
{
	return &gt->migration;
}
static int ptr_ring_produce(struct ptr_ring *r, struct xe_sriov_packet *ptr)
{
	if (r->n >= ARRAY_SIZE(r->slot))
		return -ENOSPC;
	r->slot[r->n++] = ptr;
	return 0;
}

static struct xe_bo *xe_bo_create_pin_map_novm(UNUSED struct xe_device *xe, UNUSED struct xe_tile *tile,
					       size_t size, UNUSED int type, UNUSED unsigned int flags,
					       UNUSED bool intr)
{
	struct xe_bo *bo = calloc(1, sizeof(*bo));

	bo->size = size;
	bo->mem = calloc(1, size);
	bo->vmap.vaddr = bo->mem;
	return bo;
}
static void xe_bo_unpin_map_no_vm(struct xe_bo *bo)
{
	if (!bo)
		return;
	free(bo->mem);
	free(bo);
}

/* the control worker and the descriptor/trailer handlers */
static bool worker_fails_after_enqueue;
static bool xe_gt_sriov_pf_control_check_restore_failed(UNUSED struct xe_gt *gt, UNUSED unsigned int vfid)
{
	return false;
}
static void xe_sriov_packet_free(struct xe_sriov_packet *data);
static void xe_gt_sriov_pf_migration_ring_free(struct xe_gt *gt, unsigned int vfid)
{
	struct ptr_ring *r = &pf_pick_gt_migration(gt, vfid)->ring;

	while (r->n)
		xe_sriov_packet_free(r->slot[--r->n]);
}
/* the worker consumed the packet, failed to restore it, and left the VF in RESTORE_FAILED */
static int xe_gt_sriov_pf_control_process_restore_data(struct xe_gt *gt, unsigned int vfid)
{
	if (worker_fails_after_enqueue) {
		xe_gt_sriov_pf_migration_ring_free(gt, vfid);
		return -EIO;
	}
	return 0;
}
static int pf_handle_descriptor(UNUSED struct xe_device *xe, UNUSED unsigned int vfid,
				struct xe_sriov_packet *data)
{
	xe_sriov_packet_free(data);
	return 0;
}
static int pf_handle_trailer(UNUSED struct xe_device *xe, UNUSED unsigned int vfid,
			     struct xe_sriov_packet *data)
{
	if (data->hdr.offset != 0 || data->hdr.size != 0 || data->buff || data->bo)
		return -EINVAL;
	xe_sriov_packet_free(data);
	return 0;
}

/* the VRAM of the VF, the copy engine and the fences */
static struct xe_bo vram_bo;
static struct xe_bo *xe_gt_sriov_pf_config_get_lmem_obj(UNUSED struct xe_gt *gt, UNUSED unsigned int vfid)
{
	return &vram_bo;
}
static size_t xe_bo_size(struct xe_bo *bo) { return bo->size; }
static void xe_bo_put(UNUSED struct xe_bo *bo) { }
static struct dma_fence the_fence;
static struct dma_fence *xe_migrate_vram_copy_chunk(struct xe_bo *vram, u64 vram_off,
						    struct xe_bo *sysmem, u64 sys_off,
						    size_t size, int dir)
{
	if (dir == XE_MIGRATE_COPY_TO_VRAM)
		memcpy(vram->mem + vram_off, sysmem->mem + sys_off, size);
	else
		memcpy(sysmem->mem + sys_off, vram->mem + vram_off, size);
	return &the_fence;
}
static long dma_fence_wait_timeout(UNUSED struct dma_fence *f, UNUSED bool intr, long timeout)
{
	return timeout;
}
static void dma_fence_put(UNUSED struct dma_fence *f) { }
static void pf_dump_mig_data(UNUSED struct xe_gt *gt, UNUSED unsigned int vfid,
			     UNUSED struct xe_sriov_packet *data, UNUSED const char *what) { }

int xe_gt_sriov_pf_migration_restore_produce(struct xe_gt *gt, unsigned int vfid,
					     struct xe_sriov_packet *data);
int xe_sriov_pf_migration_restore_produce(struct xe_device *xe, unsigned int vfid,
					  struct xe_sriov_packet *data);

#include "extracted_packet_defines.h"
#include "extracted_vram_defines.h"
/* kernel code: kbuild builds it with -Wno-unused-parameter, keep the rest of the file at -Wextra */
#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wunused-parameter"
#include "extracted_packet.h"
#include "extracted_vram.h"
#pragma GCC diagnostic pop

#define CHECK(cond) \
	do { if (!(cond)) { printf("FAIL %s:%d: %s\n", __FILE__, __LINE__, #cond); failed = 1; } } while (0)

static struct xe_device xe;

static ssize_t write_bytes(const void *bytes, size_t len, size_t chunk)
{
	const unsigned char *p = bytes;
	ssize_t ret = 0, n;

	while (len) {
		size_t now = len < chunk ? len : chunk;

		n = xe_sriov_packet_write_single(&xe, 1, (const char *)p, now);
		if (n < 0)
			return n;
		p += n;
		len -= n;
		ret += n;
	}
	return ret;
}

int main(int argc, char **argv)
{
	struct xe_sriov_packet_hdr hdr = { .version = 1 };
	unsigned char payload[64];
	ssize_t ret;
	int failed = 0;

	assert(argc == 2);
	the_xe = &xe;
	xe.gt0.tile = &xe.tile0;
	xe.gt0.info.id = 0;
	xe.tile0.id = 0;
	xe.pending = NULL;
	xe.gt0.migration.ring.n = 0;
	vram_bo.size = SZ_2M;
	vram_bo.mem = calloc(1, vram_bo.size);
	memset(payload, 0x5c, sizeof(payload));

	if (!strcmp(argv[1], "empty_packet")) {
		/* what userspace can send: size 0, so no BO is created for the packet */
		hdr.type = XE_SRIOV_PACKET_TYPE_VRAM;
		ret = write_bytes(&hdr, sizeof(hdr), sizeof(hdr));
		CHECK(ret == -EINVAL);
		CHECK(xe.pending == NULL);
		CHECK(xe.gt0.migration.ring.n == 0);		/* nothing was queued for the worker */

		/* whatever did get queued is what the restore worker takes next */
		if (xe.gt0.migration.ring.n) {
			struct xe_sriov_packet *data = xe.gt0.migration.ring.slot[0];

			(void)pf_restore_vf_vram_mig_data(&xe.gt0, 1, data);
			xe_sriov_packet_free(data);
			xe.gt0.migration.ring.n = 0;
		}
	} else if (!strcmp(argv[1], "empty_trailer")) {
		hdr.type = XE_SRIOV_PACKET_TYPE_TRAILER;
		ret = write_bytes(&hdr, sizeof(hdr), sizeof(hdr));
		CHECK(ret == (ssize_t)sizeof(hdr));
		CHECK(xe.pending == NULL);
	} else if (!strcmp(argv[1], "valid_packet")) {
		unsigned char *all = malloc(sizeof(hdr) + sizeof(payload));
		struct xe_sriov_packet *data;

		hdr.type = XE_SRIOV_PACKET_TYPE_VRAM;
		hdr.offset = SZ_4K;
		hdr.size = sizeof(payload);
		memcpy(all, &hdr, sizeof(hdr));
		memcpy(all + sizeof(hdr), payload, sizeof(payload));

		/* in small pieces, the way a stream arrives */
		ret = write_bytes(all, sizeof(hdr) + sizeof(payload), 7);
		free(all);
		CHECK(ret == (ssize_t)(sizeof(hdr) + sizeof(payload)));
		CHECK(xe.pending == NULL);
		CHECK(xe.gt0.migration.ring.n == 1);

		if (xe.gt0.migration.ring.n == 1) {
			data = xe.gt0.migration.ring.slot[0];
			CHECK(pf_restore_vf_vram_mig_data(&xe.gt0, 1, data) == 0);
			CHECK(!memcmp(vram_bo.mem + SZ_4K, payload, sizeof(payload)));	/* model only */
			xe_sriov_packet_free(data);
			xe.gt0.migration.ring.n = 0;
		}
	} else if (!strcmp(argv[1], "produce_ownership")) {
		unsigned char *all = malloc(sizeof(hdr) + sizeof(payload));

		/* the consumer fails the restore right after the packet is in the ring, and frees it */
		worker_fails_after_enqueue = true;
		hdr.type = XE_SRIOV_PACKET_TYPE_GGTT;
		hdr.size = sizeof(payload);
		memcpy(all, &hdr, sizeof(hdr));
		memcpy(all + sizeof(hdr), payload, sizeof(payload));

		ret = write_bytes(all, sizeof(hdr) + sizeof(payload), sizeof(hdr) + sizeof(payload));
		free(all);
		/* the unfixed code frees the packet a second time here, and AddressSanitizer stops it */
		CHECK(ret >= 0);
		CHECK(xe.pending == NULL);
		CHECK(xe.gt0.migration.ring.n == 0);
	} else {
		return 2;
	}

	free(vram_bo.mem);
	printf("%s: %s\n", argv[1], failed ? "FAIL" : "PASS");
	return failed;
}
