/*
 * dma_alloc_linear_pages() and dma_free_linear_pages() with size 0, on top of
 * an operation that returns what xen_grant_dma_alloc_linear_pages() returns
 * for 0 pages: the ZERO_SIZE_PTR of kmalloc_objs().
 * Built with -DPRE_FIX against the code before the fix.
 */
#include "kshim.h"

typedef u64 dma_addr_t;
struct page { char data[PAGE_SIZE]; };
struct device;
struct dma_map_ops {
	struct page **(*alloc_linear_pages)(struct device *, size_t, u64 *, gfp_t);
	void (*free_linear_pages)(struct device *, size_t, struct page **, u64);
};
struct device {
	u64 coherent_dma_mask;
	const struct dma_map_ops *ops;
};
enum dma_data_direction { DMA_BIDIRECTIONAL = 0 };

static int ops_alloc_calls, ops_free_calls;

#define __GFP_DMA 8u
#define __GFP_DMA32 16u
#define __GFP_HIGHMEM 32u
#define __GFP_COMP 64u

#define get_dma_ops(dev) ((dev)->ops)
#define page_to_virt(p) ((void *)(p))
#define trace_dma_alloc_pages(...) do { } while (0)
#define trace_dma_free_pages(...) do { } while (0)

/* An enabled tracepoint reads its arguments, here pages[0] of the array. */
static void trace_args(void *virt) { __asm__ volatile("" : : "r"(virt) : "memory"); }
#undef trace_dma_alloc_pages
#undef trace_dma_free_pages
#define trace_dma_alloc_pages(dev, virt, ...) trace_args(virt)
#define trace_dma_free_pages(dev, virt, ...) trace_args(virt)

#include "__dma_alloc_linear_pages.inc"
#include "dma_alloc_linear_pages.inc"
#include "__dma_free_linear_pages.inc"
#include "dma_free_linear_pages.inc"

/* Like the xen grant operations: n_pages = size / PAGE_SIZE, then kmalloc_objs(). */
static struct page **fake_alloc(struct device *dev, size_t size, u64 *handle, gfp_t gfp)
{
	size_t n = size / PAGE_SIZE, i;
	struct page **pages;

	(void)dev; (void)gfp;
	ops_alloc_calls++;
	pages = n ? malloc(n * sizeof(*pages)) : ZERO_SIZE_PTR;
	for (i = 0; i < n; i++)
		pages[i] = calloc(1, sizeof(**pages));
	*handle = 0x1000;
	return pages;
}

static void fake_free(struct device *dev, size_t size, struct page **pages, u64 handle)
{
	size_t i;

	(void)dev; (void)handle;
	ops_free_calls++;
	for (i = 0; i < size / PAGE_SIZE; i++)
		free(pages[i]);
	if (pages != ZERO_SIZE_PTR)
		free(pages);
}

static const struct dma_map_ops ops = { fake_alloc, fake_free };
static struct device dev = { ~0ull, &ops };

static int alloc_size_zero(void)
{
	u64 handle = 0;
	struct page **pages = dma_alloc_linear_pages(&dev, 0, &handle, GFP_KERNEL);

	return pages != NULL;
}

static int free_size_zero(void)
{
	dma_free_linear_pages(&dev, 0, ZERO_SIZE_PTR, 0);
	return ops_free_calls != 0;
}

static int alloc_size_that_rounds_to_zero(void)
{
	u64 handle = 0;
	struct page **pages = dma_alloc_linear_pages(&dev, (size_t)-1, &handle, GFP_KERNEL);

	return pages != NULL || ops_alloc_calls != 0;
}

static int free_size_that_rounds_to_zero(void)
{
	dma_free_linear_pages(&dev, (size_t)-1, ZERO_SIZE_PTR, 0);
	return ops_free_calls != 0;
}

static int alloc_and_free_pages(void)
{
	u64 handle = 0;
	struct page **pages = dma_alloc_linear_pages(&dev, 2 * PAGE_SIZE, &handle, GFP_KERNEL);

	if (!pages || handle != 0x1000)
		return 1;
	dma_free_linear_pages(&dev, 2 * PAGE_SIZE, pages, handle);
	return ops_free_calls != 1;
}

int main(void)
{
	int failed = 0;

	setvbuf(stdout, NULL, _IONBF, 0);
	failed += run_case("an allocation of size 0 fails", alloc_size_zero);
	failed += run_case("a free of size 0 does nothing", free_size_zero);
	failed += run_case("an allocation of a size that rounds up to 0 fails", alloc_size_that_rounds_to_zero);
	failed += run_case("a free of a size that rounds up to 0 does nothing", free_size_that_rounds_to_zero);
	failed += run_case("pages of a normal size are allocated and freed", alloc_and_free_pages);
	printf("%s\n", failed ? "DEFECT" : "OK");
	return failed != 0;
}
