void dma_free_linear_pages(struct device *dev, size_t size,
		struct page **pages, dma_addr_t dma_handle)
{
	if (WARN_ON_ONCE(!PAGE_ALIGN(size)))
		return;

	trace_dma_free_pages(dev, page_to_virt(pages[0]), dma_handle, size,
			     DMA_BIDIRECTIONAL, 0);
	__dma_free_linear_pages(dev, size, pages, dma_handle);
}
