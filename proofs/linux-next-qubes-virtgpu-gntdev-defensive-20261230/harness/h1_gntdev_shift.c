/*
 * gntdev-dmabuf page count shift. Compiles the real dmabuf_exp_from_pages()
 * and dmabuf_pages_to_sgt() and exports a buffer of COUNT pages.
 * usage: h1 COUNT
 */
#include "kshim.h"

#define KBUILD_MODNAME "xen_gntdev"
#define THIS_MODULE ((struct module *)0x1)
#define O_RDWR 2
#define O_CLOEXEC 02000000

struct module { int unused; };
struct file { int refs; };
struct kref { int refcount; };
struct mutex { int unused; };
struct page { int unused; };
struct sg_table { size_t size; };
struct device_driver { struct module *owner; };
struct device { struct device_driver *driver; };
struct gntdev_priv { struct file *filp; };
struct gntdev_grant_map { int unused; };
struct gntdev_dmabuf_priv {
	struct list_head exp_list;
	struct mutex lock;
	struct file *filp;
};
struct dma_buf { size_t size; struct file *file; };
struct dma_buf_ops { int unused; };
struct dma_buf_export_info {
	const char *exp_name;
	struct module *owner;
	const struct dma_buf_ops *ops;
	size_t size;
	int flags;
	void *priv;
};
#define DEFINE_DMA_BUF_EXPORT_INFO(name) struct dma_buf_export_info name = { 0 }

struct gntdev_dmabuf {
	struct gntdev_dmabuf_priv *priv;
	struct dma_buf *dmabuf;
	struct list_head next;
	int fd;
	union {
		struct {
			struct kref refcount;
			struct gntdev_priv *priv;
			struct gntdev_grant_map *map;
		} exp;
	} u;
	int nr_pages;
	struct page **pages;
};

static const struct dma_buf_ops dmabuf_exp_ops;

struct gntdev_dmabuf_export_args {
	struct gntdev_priv *priv;
	struct gntdev_grant_map *map;
	struct gntdev_dmabuf_priv *dmabuf_priv;
	struct device *dev;
	int count;
	struct page **pages;
	u32 fd;
};

/* Stand-ins for the dma-buf core, the fd table and the sg helpers. */
static struct file exported_file;
static size_t seen_size;
static int fds_in_use;

static void kref_init(struct kref *k) { k->refcount = 1; }
static void mutex_lock(struct mutex *m) { (void)m; }
static void mutex_unlock(struct mutex *m) { (void)m; }
static struct file *get_file(struct file *f) { f->refs++; return f; }
static void fd_install(int fd, struct file *f) { (void)fd; (void)f; fds_in_use--; }
static int shim_get_unused_fd(int flags) { (void)flags; fds_in_use++; return 5; }
static void put_unused_fd_cleanup(int *fd) { if (*fd >= 0) fds_in_use--; }
#define CLASS(name, var) \
	int var __attribute__((cleanup(put_unused_fd_cleanup))) = shim_##name
#define get_unused_fd shim_get_unused_fd
#define take_fd(x) ({ int __t = (x); (x) = -1; __t; })

static struct dma_buf *dma_buf_export(const struct dma_buf_export_info *info)
{
	struct dma_buf *d = calloc(1, sizeof(*d));

	d->size = info->size;
	d->file = &exported_file;
	seen_size = info->size;
	/* dmabuf_exp_ops_release() would free this, the harness frees it. */
	return d;
}

static int sg_alloc_table_from_pages(struct sg_table *sgt, struct page **pages,
				     unsigned int n_pages, unsigned int offset,
				     unsigned long size, gfp_t gfp)
{
	(void)pages; (void)n_pages; (void)offset; (void)gfp;
	sgt->size = size;
	seen_size = size;
	return 0;
}

#include "dmabuf_pages_to_sgt.inc"
#include "dmabuf_exp_from_pages.inc"

int main(int argc, char **argv)
{
	struct device_driver drv = { 0 };
	struct device dev = { &drv };
	struct file filp = { 0 };
	struct gntdev_priv gpriv = { &filp };
	struct gntdev_dmabuf_priv dpriv;
	struct gntdev_dmabuf_export_args args = { 0 };
	struct page *pages[1] = { 0 };
	unsigned int count;
	size_t want;
	int ret;

	setvbuf(stdout, NULL, _IONBF, 0);
	if (argc != 2)
		return 2;
	count = strtoul(argv[1], NULL, 10);
	want = (size_t)count * PAGE_SIZE;
	INIT_LIST_HEAD(&dpriv.exp_list);
	dpriv.filp = &filp;

	args.priv = &gpriv;
	args.dmabuf_priv = &dpriv;
	args.dev = &dev;
	args.count = count;
	args.pages = pages;
	args.fd = -1;

	{
		struct sg_table *sgt = dmabuf_pages_to_sgt(pages, count);

		CHECK(!IS_ERR(sgt), "sgt for %u pages failed", count);
		if (!IS_ERR(sgt)) {
			CHECK(sgt->size == want,
			      "sg table size for %u pages is %#zx, want %#zx",
			      count, sgt->size, want);
			kfree(sgt);
		}
	}

	ret = dmabuf_exp_from_pages(&args);
	CHECK(ret == 0, "export of %u pages returned %d", count, ret);
	CHECK(seen_size == want,
	      "dma-buf size for %u pages is %#zx, want %#zx", count, seen_size, want);

	if (!list_empty(&dpriv.exp_list)) {
		struct gntdev_dmabuf *g = container_of(dpriv.exp_list.next,
						       struct gntdev_dmabuf, next);

		free(g->dmabuf);
		free(g);
	}

	CHECK(fds_in_use == 0, "fd leaked: %d", fds_in_use);
	printf("%s count=%u\n", harness_failures ? "DEFECT" : "OK", count);
	return harness_failures ? 1 : 0;
}
