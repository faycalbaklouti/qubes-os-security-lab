struct page **dma_alloc_linear_pages(struct device *dev, size_t size,
		dma_addr_t *dma_handle, gfp_t gfp)
{
	struct page **pages = __dma_alloc_linear_pages(dev, size, dma_handle, gfp);

	if (pages) {
		trace_dma_alloc_pages(dev, page_to_virt(pages[0]),
				      *dma_handle, size, DMA_BIDIRECTIONAL, gfp, 0);
	} else {
		trace_dma_alloc_pages(dev, NULL, 0, size, DMA_BIDIRECTIONAL,
				      gfp, 0);
	}
	return pages;
}
