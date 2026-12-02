#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#define PAGE_SHIFT 12
#define PAGE_SIZE  (1UL << PAGE_SHIFT)

struct page { int magic; };
struct gntdev_grant_map {
	int count;
	struct page **pages;
	unsigned long pages_vm_start;
};
struct vm_area_struct {
	unsigned long vm_start, vm_end;
	struct gntdev_grant_map *vm_private_data;
	int (*mremap)(struct vm_area_struct *vma);
};

static struct page *gntdev_vma_find_normal_page(struct vm_area_struct *vma,
						unsigned long addr) {
	struct gntdev_grant_map *map = vma->vm_private_data;
#if PATCHED
	if (!map || addr < map->pages_vm_start)
		return NULL;
	unsigned long pgnr = (addr - map->pages_vm_start) >> PAGE_SHIFT;
	if (pgnr >= (unsigned long)map->count)
		return NULL;
	return map->pages[pgnr];
#else
	return map->pages[(addr - map->pages_vm_start) >> PAGE_SHIFT];
#endif
}

#if PATCHED
static int gntdev_vma_mremap(struct vm_area_struct *vma) {
	(void)vma;
	return -22; /* -EINVAL */
}
#endif

int main(void) {
	struct page pg = { .magic = 0x1234 };
	struct gntdev_grant_map *map = calloc(1, sizeof(*map));
	map->count = 1;
	map->pages = calloc(1, sizeof(struct page *));
	map->pages[0] = &pg;
	map->pages_vm_start = 0x20000000UL;

	struct vm_area_struct vma = {
		.vm_start = 0x20000000UL,
		.vm_end = 0x20001000UL,
		.vm_private_data = map,
#if PATCHED
		.mremap = gntdev_vma_mremap,
#else
		.mremap = NULL,
#endif
	};

	/* Simulate mremap(old_addr, PAGE_SIZE, PAGE_SIZE, MREMAP_FIXED, new_addr) */
	unsigned long new_addr = 0x20010000UL; /* +16 pages past pages_vm_start */
	if (vma.mremap) {
		assert(vma.mremap(&vma) == -22);
		/* Even if find_normal_page is called with out-of-range addr, returns NULL */
		assert(gntdev_vma_find_normal_page(&vma, new_addr) == NULL);
		assert(gntdev_vma_find_normal_page(&vma, 0x10000000UL) == NULL);
		assert(gntdev_vma_find_normal_page(&vma, 0x20000000UL) == &pg);
	} else {
		vma.vm_start = new_addr;
		vma.vm_end = new_addr + PAGE_SIZE;
		/* Pre-fix: ASan heap-buffer-overflow reading map->pages[16]! */
		struct page *p = gntdev_vma_find_normal_page(&vma, new_addr);
		printf("oob page=%p\n", (void *)p);
	}
	free(map->pages);
	free(map);
	printf("W2-4-02 PASS\n");
	return 0;
}
