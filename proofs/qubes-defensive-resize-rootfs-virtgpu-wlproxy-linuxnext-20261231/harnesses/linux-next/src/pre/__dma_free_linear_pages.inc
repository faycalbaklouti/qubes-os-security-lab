static void __dma_free_linear_pages(struct device *dev, size_t size,
		struct page **pages, dma_addr_t dma_handle)
{
	const struct dma_map_ops *ops = get_dma_ops(dev);

	size = PAGE_ALIGN(size);
	if (ops->free_linear_pages)
		ops->free_linear_pages(dev, size, pages, dma_handle);
}
