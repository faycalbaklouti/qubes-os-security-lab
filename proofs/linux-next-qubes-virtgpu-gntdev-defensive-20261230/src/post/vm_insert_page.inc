int vm_insert_page(struct vm_area_struct *vma, unsigned long addr,
			struct page *page)
{
	if (addr < vma->vm_start || addr >= vma->vm_end)
		return -EFAULT;
	if (!vma_test(vma, VMA_MIXEDMAP_BIT)) {
		mmap_assert_write_locked(vma->vm_mm);
		VM_WARN_ON_ONCE(vma_test(vma, VMA_PFNMAP_BIT));
		vma_start_write(vma);
		vma_set_flags(vma, VMA_MIXEDMAP_BIT);
	}
	return insert_page(vma, addr, page, vma->vm_page_prot, false);
}
