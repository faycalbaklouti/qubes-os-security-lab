/*
 * virtio_gpu_queue_ctrl_sgs() when virtqueue_add_sgs() fails, called the way
 * virtio_gpu_resource_read_blob_ioctl() calls it. A caller that gets 0 waits
 * for req.done, so 0 with an unqueued vbuf is a hang.
 * Built with -DPRE_FIX against the code before the fix.
 */
#include "kshim.h"

struct completion { int done; };
struct virtio_gpu_blob_read_req { struct completion done; int ret; };
struct dma_fence { int unused; };
struct virtio_gpu_fence { struct dma_fence f; };
struct virtio_gpu_ctrl_hdr { u32 flags; };
struct scatterlist { int unused; };
struct drm_device { int unused; };
struct virtqueue { unsigned int num_free; };
struct virtio_gpu_vbuffer {
	void *objs;
	struct virtio_gpu_blob_read_req *blob_read;
	u64 seqno;
};
struct virtio_gpu_device {
	struct drm_device *ddev;
	struct { struct virtqueue *vq; int locked; u64 seqno; int ack_queue; } ctrlq;
	bool has_indirect, vqs_released;
	int pending_commands;
};

static struct virtio_gpu_device *cur;
static int add_sgs_result;
static int vbuf_freed, objs_put, fence_added, add_calls, dev_exited;

#define spin_lock(l) do { BUG_ON(vgdev->ctrlq.locked); vgdev->ctrlq.locked = 1; } while (0)
#define spin_unlock(l) do { vgdev->ctrlq.locked = 0; } while (0)
#define atomic_inc(p) ((*(p))++)
#define wait_event(q, cond) BUG_ON(!(cond))
#define trace_virtio_gpu_cmd_queue(...) do { } while (0)

static bool drm_dev_enter(struct drm_device *d, int *idx) { (void)d; *idx = 0; return true; }
static void drm_dev_exit(int idx) { (void)idx; dev_exited = 1; }
static void virtio_gpu_notify(struct virtio_gpu_device *v) { (void)v; }
static struct virtio_gpu_ctrl_hdr hdr;
static struct virtio_gpu_ctrl_hdr *virtio_gpu_vbuf_ctrl_hdr(struct virtio_gpu_vbuffer *v) { (void)v; return &hdr; }
static void virtio_gpu_fence_emit(struct virtio_gpu_device *v, struct virtio_gpu_ctrl_hdr *h,
				  struct virtio_gpu_fence *f) { (void)v; (void)h; (void)f; }
static void virtio_gpu_array_add_fence(void *objs, struct dma_fence *f) { (void)objs; (void)f; fence_added++; }
static void virtio_gpu_array_unlock_resv(void *objs) { (void)objs; }
static void free_vbuf(struct virtio_gpu_device *v, struct virtio_gpu_vbuffer *vbuf)
{
	(void)v; (void)vbuf;
	BUG_ON(dev_exited);
	vbuf_freed++;
}

/* The real one only queues the objects for a work item. */
__attribute__((unused)) static void virtio_gpu_array_put_free_delayed(struct virtio_gpu_device *v, void *objs)
{
	(void)v; (void)objs;
	BUG_ON(cur->ctrlq.locked);
	objs_put++;
}

static int virtqueue_add_sgs(struct virtqueue *vq, struct scatterlist **sgs, unsigned int out,
			     unsigned int in, void *data, gfp_t gfp)
{
	(void)vq; (void)sgs; (void)out; (void)in; (void)data; (void)gfp;
	add_calls++;
	return add_sgs_result;
}
#define virtqueue_add_sgs_premapped virtqueue_add_sgs

#include "virtio_gpu_queue_ctrl_sgs.inc"

static struct virtqueue vq = { 8 };
static struct drm_device ddev;

static void reset(struct virtio_gpu_device *vg, int add_result)
{
	memset(vg, 0, sizeof(*vg));
	cur = vg;
	vg->ddev = &ddev;
	vg->ctrlq.vq = &vq;
	add_sgs_result = add_result;
	vbuf_freed = objs_put = fence_added = add_calls = dev_exited = 0;
}

int main(void)
{
	struct virtio_gpu_device vg;
	struct virtio_gpu_vbuffer vbuf = {};
	struct virtio_gpu_blob_read_req req = {};
	struct virtio_gpu_fence fence = {};
	struct scatterlist *sgs[1] = { NULL };
	char objs[1];
	int ret;

	setvbuf(stdout, NULL, _IONBF, 0);
	puts("== read blob command, the virtqueue rejects it");
	reset(&vg, -ENOSPC);
	vbuf.blob_read = &req;
	ret = virtio_gpu_queue_ctrl_sgs(&vg, &vbuf, NULL, 1, sgs, 1, 0, false);
	CHECK(ret == -ENOSPC, "returned %d, the caller would wait_for_completion() forever for a command that is in no virtqueue", ret);
	CHECK(vbuf_freed == 1, "vbuf freed %d times", vbuf_freed);
	CHECK(!vg.ctrlq.locked, "queue lock still held");
	CHECK(vg.pending_commands == 0, "pending_commands counts a command that was never queued");
	CHECK(vg.ctrlq.seqno == 0, "seqno advanced for a command that was never queued");

	puts("== fenced command with objects, the virtqueue rejects it");
	reset(&vg, -EIO);
	memset(&vbuf, 0, sizeof(vbuf));
	vbuf.objs = objs;
	ret = virtio_gpu_queue_ctrl_sgs(&vg, &vbuf, &fence, 1, sgs, 1, 0, false);
	CHECK(ret == -EIO, "returned %d", ret);
	CHECK(vbuf_freed == 1, "vbuf freed %d times", vbuf_freed);
	CHECK(objs_put == 1, "objects released %d times", objs_put);
	CHECK(!vg.ctrlq.locked, "queue lock still held");

	puts("== command that is queued");
	reset(&vg, 0);
	memset(&vbuf, 0, sizeof(vbuf));
	vbuf.blob_read = &req;
	ret = virtio_gpu_queue_ctrl_sgs(&vg, &vbuf, NULL, 1, sgs, 1, 0, false);
	CHECK(ret == 0, "returned %d", ret);
	CHECK(add_calls == 1 && vbuf_freed == 0, "vbuf freed although it is in the virtqueue");
	CHECK(vg.ctrlq.seqno == 1 && vg.pending_commands == 1, "queued command not counted");
	CHECK(!vg.ctrlq.locked, "queue lock still held");

	printf("%s\n", harness_failures ? "DEFECT" : "OK");
	return harness_failures ? 1 : 0;
}
