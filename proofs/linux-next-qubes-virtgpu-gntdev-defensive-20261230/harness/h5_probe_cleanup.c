/*
 * virtio_gpu_init() error ladder. Compiles the real cleanup labels and jumps
 * into them from each failing step, as the probe function would.
 * usage: h5 find_vqs|alloc_vbufs|scanouts|late [nopool]
 */
#include "kshim.h"

struct virtio_device;
struct virtio_config_ops { void (*del_vqs)(struct virtio_device *); };
struct virtio_device { const struct virtio_config_ops *config; };
struct drm_device { void *dev_private; };
struct virtio_gpu_device {
	struct virtio_device *vdev;
	bool has_cmd_pool;
};

static int del_vqs_calls, vbufs_freed, modeset_fini_calls, resets, pool_freed;
static int order_del_vqs, order_pool, tick;

static void del_vqs(struct virtio_device *v) { (void)v; del_vqs_calls++; order_del_vqs = ++tick; }
static void virtio_reset_device(struct virtio_device *v) { (void)v; resets++; }
static void virtio_gpu_modeset_fini(struct virtio_gpu_device *v) { (void)v; modeset_fini_calls++; }
static void virtio_gpu_free_vbufs(struct virtio_gpu_device *v) { (void)v; vbufs_freed++; }
/* Same guard as the real virtio_gpu_free_cmd_pool(). */
static void virtio_gpu_free_cmd_pool(struct virtio_gpu_device *v)
{
	if (!v->has_cmd_pool)
		return;
	pool_freed++;
	order_pool = ++tick;
	v->has_cmd_pool = false;
}

static int probe_fails_at(struct drm_device *dev, struct virtio_gpu_device *vgdev,
			  int ret, int stage)
{
	switch (stage) {
	case 0: goto err_vqs;
	case 1: goto err_vbufs;
	case 2: goto err_scanouts;
	case 3: goto err_reset_device;
	}
	return 0;

#include "kms_error_ladder.inc"
}

int main(int argc, char **argv)
{
	static const struct virtio_config_ops ops = { del_vqs };
	struct virtio_device vdev = { &ops };
	struct virtio_gpu_device vg = { &vdev, argc == 3 ? false : true };
	struct drm_device dev = { &vg };
	static const char *const names[] = { "find_vqs", "alloc_vbufs", "scanouts", "late" };
	int stage, ret;
	/* How many cleanup steps each failing step must run. */
	static const int vqs[] = { 0, 1, 1, 1 }, vbufs[] = { 0, 0, 1, 1 };

	setvbuf(stdout, NULL, _IONBF, 0);
	if (argc < 2)
		return 2;
	for (stage = 0; stage < 4 && strcmp(argv[1], names[stage]); stage++)
		;
	if (stage == 4)
		return 2;

	ret = probe_fails_at(&dev, &vg, -ENOMEM, stage);
	CHECK(ret == -ENOMEM, "returned %d", ret);
	CHECK(dev.dev_private == NULL, "dev_private not cleared");
	CHECK(del_vqs_calls == vqs[stage], "del_vqs ran %d times", del_vqs_calls);
	CHECK(vbufs_freed == vbufs[stage], "vbufs freed %d times", vbufs_freed);
	CHECK(pool_freed == (argc == 3 ? 0 : 1),
	      "command pool freed %d times, pool allocated: %s", pool_freed,
	      argc == 3 ? "no" : "yes");
	CHECK(!vg.has_cmd_pool, "command pool still allocated after the error path");
	if (stage > 0 && argc != 3)
		CHECK(order_del_vqs < order_pool, "pool freed before del_vqs");

	printf("%s %s%s\n", harness_failures ? "DEFECT" : "OK", argv[1], argc == 3 ? " nopool" : "");
	return harness_failures ? 1 : 0;
}
