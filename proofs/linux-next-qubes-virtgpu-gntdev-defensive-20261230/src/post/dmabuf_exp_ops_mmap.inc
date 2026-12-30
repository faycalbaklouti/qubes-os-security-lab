static int dmabuf_exp_ops_mmap(struct dma_buf *dmabuf, struct vm_area_struct *vma)
{
	struct gntdev_dmabuf *g = dmabuf->priv;
	unsigned long len = vma->vm_end - vma->vm_start;
	unsigned long uaddr = vma->vm_start;
	unsigned long nr_pages = len >> PAGE_SHIFT;
	unsigned long i;
	int ret;

	if (vma->vm_pgoff >= g->nr_pages ||
	    nr_pages > g->nr_pages - vma->vm_pgoff)
		return -EINVAL;

	/* A private mapping would take the COW path on the granted pages. */
	if (!(vma->vm_flags & VM_SHARED))
		return -EINVAL;

	/* vm_insert_page() sets VM_MIXEDMAP, which excludes VM_PFNMAP. */
	vm_flags_set(vma, VM_IO | VM_DONTEXPAND | VM_DONTDUMP);
	if (g->u.exp.map->dma_flags & GNTDEV_DMA_FLAG_WC)
		vma->vm_page_prot = pgprot_writecombine(vma->vm_page_prot);

	for (i = 0; i < nr_pages; i++, uaddr += PAGE_SIZE) {
		ret = vm_insert_page(vma, uaddr,
				     g->pages[vma->vm_pgoff + i]);
		if (ret)
			return ret;
	}
	return 0;
}
