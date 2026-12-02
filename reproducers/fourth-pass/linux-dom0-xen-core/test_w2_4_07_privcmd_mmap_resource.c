#include <assert.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#define PAGE_SHIFT 12
#define PAGE_SIZE  (1UL << PAGE_SHIFT)

struct page { struct page *zone_device_data; uint64_t pfn; };
struct vm_area_struct {
	unsigned long vm_start, vm_end;
	void *vm_private_data;
};

static struct page *free_list = NULL;

static int alloc_empty_pages(struct vm_area_struct *vma, int numpgs) {
	assert(vma->vm_private_data == NULL);
	struct page **pages = calloc((size_t)numpgs, sizeof(struct page *));
	for (int i = 0; i < numpgs; i++) {
		pages[i] = calloc(1, sizeof(struct page));
		pages[i]->pfn = 0x1000UL + (uint64_t)i;
	}
	vma->vm_private_data = pages;
	return 0;
}

static int privcmd_ioctl_mmap_resource(struct vm_area_struct *vma,
				       unsigned long addr, uint32_t num,
				       int hcall_rc) {
#if PATCHED
	if (vma->vm_private_data != NULL)
		return -22;
	if (addr != vma->vm_start || addr + ((unsigned long)num << PAGE_SHIFT) != vma->vm_end)
		return -22;
#else
	(void)addr;
#endif
	int rc = alloc_empty_pages(vma, (int)num);
	if (rc < 0) return rc;
	if (hcall_rc != 0) {
#if PATCHED
		struct page **pages = vma->vm_private_data;
		for (uint32_t i = 0; i < num; i++) free(pages[i]);
		free(pages);
		vma->vm_private_data = NULL;
#endif
		return hcall_rc;
	}
	return 0;
}

static void privcmd_close(struct vm_area_struct *vma) {
	struct page **pages = vma->vm_private_data;
	int numpgs = (int)((vma->vm_end - vma->vm_start) >> PAGE_SHIFT);
	if (!numpgs || !pages) return;
	/* Pre-fix: numpgs == 16 while pages only has 1 element -> ASan heap-buffer-overflow! */
	for (int i = 0; i < numpgs; i++) {
		pages[i]->zone_device_data = free_list;
		free_list = pages[i];
	}
	free(pages);
}

int main(void) {
	struct vm_area_struct vma = {
		.vm_start = 0x40000000UL,
		.vm_end   = 0x40000000UL + 16 * PAGE_SIZE,
		.vm_private_data = NULL,
	};
	/* Pass num=1 for a 16-page VMA, even with failing hypercall (-EPERM) */
	int rc = privcmd_ioctl_mmap_resource(&vma, vma.vm_start, 1, -1);
#if PATCHED
	assert(rc == -22 && vma.vm_private_data == NULL);
#else
	assert(rc == -1 && vma.vm_private_data != NULL);
#endif
	privcmd_close(&vma);
	printf("W2-4-07 PASS\n");
	return 0;
}
