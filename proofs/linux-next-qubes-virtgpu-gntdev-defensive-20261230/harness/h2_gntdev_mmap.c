/*
 * gntdev-dmabuf mmap VMA flags. Compiles the real dmabuf_exp_ops_mmap() and
 * the real vm_insert_page() and maps a three page buffer.
 * usage: h2 shared|private
 */
#include "kshim.h"

#define VM_READ 0x1UL
#define VM_WRITE 0x2UL
#define VM_SHARED 0x8UL
#define VM_IO 0x4000UL
#define VM_DONTEXPAND 0x40000UL
#define VM_DONTDUMP 0x4000000UL
#define VM_PFNMAP 0x400UL
#define VM_MIXEDMAP 0x10000000UL
#define VMA_PFNMAP_BIT 10
#define VMA_MIXEDMAP_BIT 28
#define GNTDEV_DMA_FLAG_WC 1

typedef unsigned long pgprot_t;
struct mm_struct { int unused; };
struct page { int unused; };
struct vm_area_struct {
	unsigned long vm_start, vm_end, vm_pgoff, vm_flags;
	pgprot_t vm_page_prot;
	struct mm_struct *vm_mm;
};
struct gntdev_grant_map { int dma_flags; };
struct gntdev_dmabuf {
	union {
		struct {
			struct gntdev_grant_map *map;
		} exp;
	} u;
	int nr_pages;
	struct page **pages;
};
struct dma_buf { void *priv; };

/* mm/memory.c helpers that vm_insert_page() calls. */
static int vm_warnings;
static int inserted;
#define VM_WARN_ON_ONCE(c) do { \
	if (c) { \
		vm_warnings++; \
		printf("WARN VM_WARN_ON_ONCE(%s)\n", #c); \
	} \
} while (0)
#define vma_test(v, b) (((v)->vm_flags >> (b)) & 1UL)
#define vma_set_flags(v, b) ((v)->vm_flags |= 1UL << (b))
#define mmap_assert_write_locked(mm) do { } while (0)
#define vma_start_write(v) do { } while (0)
static int insert_page(struct vm_area_struct *vma, unsigned long addr,
		       struct page *page, pgprot_t prot, bool mkwrite)
{
	(void)vma; (void)addr; (void)page; (void)prot; (void)mkwrite;
	inserted++;
	return 0;
}
static void vm_flags_set(struct vm_area_struct *vma, unsigned long flags)
{
	vma->vm_flags |= flags;
}
static pgprot_t pgprot_writecombine(pgprot_t p) { return p; }

#include "vm_insert_page.inc"
#include "dmabuf_exp_ops_mmap.inc"

int main(int argc, char **argv)
{
	struct page pages[3];
	struct page *page_ptrs[3] = { &pages[0], &pages[1], &pages[2] };
	struct gntdev_grant_map map = { 0 };
	struct gntdev_dmabuf g = { { { &map } }, 3, page_ptrs };
	struct dma_buf dmabuf = { &g };
	struct vm_area_struct vma = { 0x7f0000000000UL, 0x7f0000003000UL, 0, 0, 0, NULL };
	int ret;

	setvbuf(stdout, NULL, _IONBF, 0);
	if (argc != 2)
		return 2;
	vma.vm_flags = VM_READ | VM_WRITE | (strcmp(argv[1], "shared") ? 0 : VM_SHARED);

	ret = dmabuf_exp_ops_mmap(&dmabuf, &vma);

	if (!strcmp(argv[1], "shared")) {
		CHECK(ret == 0, "shared mapping returned %d", ret);
		CHECK(inserted == 3, "inserted %d pages, want 3", inserted);
		CHECK(vm_warnings == 0, "vm_insert_page warned %d times", vm_warnings);
		CHECK(!((vma.vm_flags & VM_PFNMAP) && (vma.vm_flags & VM_MIXEDMAP)),
		      "VMA has both VM_PFNMAP and VM_MIXEDMAP (flags %#lx)", vma.vm_flags);
		CHECK(vma.vm_flags & (VM_IO | VM_DONTEXPAND | VM_DONTDUMP),
		      "missing VM_IO/DONTEXPAND/DONTDUMP");
	} else {
		CHECK(ret == -EINVAL, "private mapping returned %d, want -EINVAL", ret);
		CHECK(inserted == 0, "private mapping inserted %d granted pages", inserted);
	}

	/* A range past the end of the buffer is refused either way. */
	vma.vm_pgoff = 1;
	vma.vm_flags |= VM_SHARED;
	CHECK(dmabuf_exp_ops_mmap(&dmabuf, &vma) == -EINVAL, "out of range accepted");

	printf("%s %s\n", harness_failures ? "DEFECT" : "OK", argv[1]);
	return harness_failures ? 1 : 0;
}
