/*
 * virtio-gpu command pool. Compiles the real virtio_gpu_get_vbuf(),
 * free_vbuf(), virtio_gpu_vbuf_to_slab() and virtio_gpu_queue_cursor() on top
 * of a pool that the GPU backend can read and write.
 * usage: h4 hijack|cursor|inline|fill
 */
#include "kshim.h"

struct virtio_gpu_device;
struct virtio_gpu_vbuffer;
struct virtio_gpu_blob_read_req;
struct virtio_gpu_object_array;
typedef void (*virtio_gpu_resp_cb)(struct virtio_gpu_device *vgdev,
				   struct virtio_gpu_vbuffer *vbuf);

struct virtio_gpu_ctrl_hdr {
	u32 type, flags;
	u64 fence_id;
	u32 ctx_id;
	u8 ring_idx;
	u8 padding[3];
};

#include "struct_virtio_gpu_vbuffer.inc"
#include "vbuf_macros.inc"

/* gen_pool over a fixed region, one slot size, with double free detection. */
struct gen_pool {
	unsigned char *base;
	size_t slot, nslots;
	bool *used;
	int in_use;
};

static unsigned long gen_pool_alloc(struct gen_pool *p, size_t size)
{
	size_t i;

	BUG_ON(size != p->slot);
	for (i = 0; i < p->nslots; i++) {
		if (!p->used[i]) {
			p->used[i] = true;
			p->in_use++;
			return (unsigned long)(p->base + i * p->slot);
		}
	}
	return 0;
}

static void gen_pool_free(struct gen_pool *p, unsigned long addr, size_t size)
{
	size_t off = addr - (unsigned long)p->base;

	BUG_ON(size != p->slot || addr < (unsigned long)p->base ||
	       off >= p->nslots * p->slot || off % p->slot || !p->used[off / p->slot]);
	p->used[off / p->slot] = false;
	p->in_use--;
}

struct kmem_cache { size_t size; int live; };
static void *kmem_cache_zalloc(struct kmem_cache *c, gfp_t gfp)
{
	(void)gfp;
	c->live++;
	return calloc(1, c->size);
}
static void kmem_cache_free(struct kmem_cache *c, void *p)
{
	c->live--;
	free(p);
}

struct scatterlist { void *addr; unsigned int len; };
static void sg_init_one(struct scatterlist *sg, void *buf, unsigned int len)
{
	sg->addr = buf;
	sg->len = len;
}
struct virtqueue { int num_free; };
struct spinlock_k { int unused; };
struct virtio_gpu_queue {
	struct virtqueue *vq;
	struct spinlock_k qlock;
	int ack_queue;
	unsigned int seqno;
};
struct drm_device { int unused; };
struct virtio_gpu_cmd_pool {
	void *base;
	struct gen_pool *fixed;
	struct gen_pool *var;
};
struct virtio_gpu_device {
	struct kmem_cache *vbufs;
	bool has_cmd_pool;
	struct virtio_gpu_cmd_pool cmd_pool;
	struct virtio_gpu_queue cursorq;
	struct drm_device *ddev;
	bool vqs_released;
};

/* What the virtqueue records for a queued buffer: its token and the bytes. */
static void *queued_token;
static unsigned char queued_bytes[256];
static unsigned int queued_len;
static void *queued_addr;
static int virtqueue_add_sgs(struct virtqueue *vq, struct scatterlist *sgs[],
			     unsigned int out, unsigned int in, void *token, gfp_t gfp)
{
	(void)vq; (void)out; (void)in; (void)gfp;
	queued_token = token;
	queued_addr = sgs[0]->addr;
	queued_len = sgs[0]->len;
	memcpy(queued_bytes, sgs[0]->addr, sgs[0]->len);
	return 0;
}
#define spin_lock(l) do { (void)(l); } while (0)
#define spin_unlock(l) do { (void)(l); } while (0)
#define drm_dev_enter(d, idx) ({ (void)(d); *(idx) = 0; true; })
#define drm_dev_exit(idx) do { (void)(idx); } while (0)
#define wait_event(q, c) do { } while (0)
#define virtqueue_kick_prepare(vq) (true)
#define virtqueue_notify(vq) do { (void)(vq); } while (0)
#define virtio_gpu_vbuf_ctrl_hdr(v) ((struct virtio_gpu_ctrl_hdr *)(v)->buf)
#define trace_virtio_gpu_cmd_queue(...) do { } while (0)

#include "virtio_gpu_get_vbuf.inc"
#include "free_vbuf.inc"
#ifdef PRE_FIX
#include "virtio_gpu_pool_slot_free.inc"
#endif
#include "virtio_gpu_vbuf_to_slab.inc"
#include "virtio_gpu_queue_cursor.inc"

/* The attacker: the GPU backend maps the whole pool read-write. */
static bool pwned, legit_ran;
static void legit_cb(struct virtio_gpu_device *v, struct virtio_gpu_vbuffer *b)
{
	(void)v; (void)b;
	legit_ran = true;
}
static void evil_cb(struct virtio_gpu_device *v, struct virtio_gpu_vbuffer *b)
{
	(void)v; (void)b;
	pwned = true;
}

static size_t pool_words(struct virtio_gpu_device *vg)
{
	return POOL_VBUF_SLOTS * POOL_VBUF_SLOT_SIZE / sizeof(uintptr_t);
}

static int backend_leaks(struct virtio_gpu_device *vg, uintptr_t secret)
{
	uintptr_t *w = vg->cmd_pool.base;
	int n = 0;
	size_t i;

	for (i = 0; i < pool_words(vg); i++)
		n += w[i] == secret;
	return n;
}

static void backend_overwrite(struct virtio_gpu_device *vg, uintptr_t from, uintptr_t to)
{
	uintptr_t *w = vg->cmd_pool.base;
	size_t i;

	for (i = 0; i < pool_words(vg); i++)
		if (w[i] == from)
			w[i] = to;
}

int main(int argc, char **argv)
{
	struct kmem_cache cache = { VBUFFER_SIZE, 0 };
	struct gen_pool fixed = { 0 };
	struct virtio_gpu_device vg = { 0 };
	struct virtqueue vq = { 8 };
	struct drm_device ddev;
	char *resp_extra;
	struct virtio_gpu_vbuffer *vbuf;
	size_t pool_size = POOL_VBUF_SLOTS * POOL_VBUF_SLOT_SIZE;

	setvbuf(stdout, NULL, _IONBF, 0);
	if (argc != 2)
		return 2;

	fixed.base = calloc(1, pool_size);
	fixed.slot = POOL_VBUF_SLOT_SIZE;
	fixed.nslots = POOL_VBUF_SLOTS;
	fixed.used = calloc(POOL_VBUF_SLOTS, sizeof(bool));
	vg.vbufs = &cache;
	vg.cmd_pool.base = fixed.base;
	vg.cmd_pool.fixed = &fixed;
	vg.cursorq.vq = &vq;
	vg.ddev = &ddev;
	vg.has_cmd_pool = true;

	if (!strcmp(argv[1], "hijack")) {
		int copies;

		vbuf = virtio_gpu_get_vbuf(&vg, 40, 24, NULL, legit_cb);
		vbuf->resp_cb_data = &fixed;
		CHECK(vbuf->vbuf_pool, "vbuf did not take a pool slot");

		copies = backend_leaks(&vg, (uintptr_t)legit_cb) +
			 backend_leaks(&vg, (uintptr_t)&fixed);
		CHECK(copies == 0, "backend can read %d kernel pointers in the pool", copies);

		backend_overwrite(&vg, (uintptr_t)legit_cb, (uintptr_t)evil_cb);
		/* virtio_gpu_dequeue_ctrl_func() calls resp_cb for the returned vbuf. */
		vbuf->resp_cb(&vg, vbuf);
		CHECK(!pwned, "backend redirected resp_cb to attacker code");
		CHECK(legit_ran, "legitimate callback did not run");
		free_vbuf(&vg, vbuf);
	} else if (!strcmp(argv[1], "cursor")) {
		unsigned int i;

		vbuf = virtio_gpu_get_vbuf(&vg, 40, 24, NULL, NULL);
		CHECK(vbuf->vbuf_pool, "vbuf did not take a pool slot");
		for (i = 0; i < 40; i++)
			vbuf->buf[i] = (char)(i + 1);
		virtio_gpu_queue_cursor(&vg, vbuf);

		CHECK(queued_len == 40, "queued %u bytes", queued_len);
		for (i = 0; i < 40; i++)
			CHECK(queued_bytes[i] == (unsigned char)(i + 1), "byte %u corrupted", i);
		CHECK((unsigned char *)queued_addr < fixed.base ||
		      (unsigned char *)queued_addr >= fixed.base + pool_size,
		      "cursor command still points into the pool");
		CHECK((unsigned char *)queued_token < fixed.base ||
		      (unsigned char *)queued_token >= fixed.base + pool_size,
		      "virtqueue token is inside the pool");
		CHECK(fixed.in_use == 0, "%d pool slots still held after queueing", fixed.in_use);
		free_vbuf(&vg, queued_token);
	} else if (!strcmp(argv[1], "inline")) {
		/* No pool, or a response too big for the slot: everything in the slab. */
		vg.has_cmd_pool = false;
		vbuf = virtio_gpu_get_vbuf(&vg, 96, 24, NULL, NULL);
		CHECK(!vbuf->vbuf_pool && vbuf->buf == (char *)vbuf + sizeof(*vbuf),
		      "no-pool vbuf is not inline");
		memset(vbuf->buf, 0xaa, 96);
		memset(vbuf->resp_buf, 0xbb, 24);
		free_vbuf(&vg, vbuf);

		vg.has_cmd_pool = true;
		resp_extra = calloc(1, 64);	/* free_vbuf() kfree()s it */
		vbuf = virtio_gpu_get_vbuf(&vg, 40, 64, resp_extra, NULL);
		CHECK(!vbuf->vbuf_pool, "big response vbuf took a pool slot");
		CHECK(vbuf->resp_buf == resp_extra, "response buffer not kept");
		memset(vbuf->buf, 0xcc, 40);
		free_vbuf(&vg, vbuf);
		CHECK(fixed.in_use == 0, "pool slots leaked");
	} else if (!strcmp(argv[1], "fill")) {
		/* Largest command and response in every slot, up to the pool end. */
		struct virtio_gpu_vbuffer *all[POOL_VBUF_SLOTS + 1];
		int n = 0, i;

		while (n <= POOL_VBUF_SLOTS) {
			all[n] = virtio_gpu_get_vbuf(&vg, MAX_INLINE_CMD_SIZE,
						     MAX_INLINE_RESP_SIZE, NULL, legit_cb);
			if (!all[n]->vbuf_pool)
				break;
			memset(all[n]->buf, n, MAX_INLINE_CMD_SIZE);
			memset(all[n]->resp_buf, n, MAX_INLINE_RESP_SIZE);
			n++;
		}
		CHECK(n == POOL_VBUF_SLOTS, "pool gave %d slots, want %d", n, POOL_VBUF_SLOTS);
		for (i = 0; i < n; i++)
			CHECK(all[i]->buf[0] == (char)i && all[i]->resp_cb == legit_cb,
			      "slot %d lost its data", i);
		for (i = 0; i <= n && i < POOL_VBUF_SLOTS + 1; i++)
			if (all[i])
				free_vbuf(&vg, all[i]);
		CHECK(fixed.in_use == 0 && cache.live == 0, "leak: slots %d, vbufs %d",
		      fixed.in_use, cache.live);
	} else {
		return 2;
	}

	free(fixed.base);
	free(fixed.used);
	printf("%s %s\n", harness_failures ? "DEFECT" : "OK", argv[1]);
	return harness_failures ? 1 : 0;
}
