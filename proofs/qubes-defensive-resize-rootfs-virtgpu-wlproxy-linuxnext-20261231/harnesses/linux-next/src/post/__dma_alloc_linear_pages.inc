static struct page **__dma_alloc_linear_pages(struct device *dev, size_t size,
		dma_addr_t *dma_handle, gfp_t gfp)
{
	const struct dma_map_ops *ops = get_dma_ops(dev);

	if (WARN_ON_ONCE(!dev->coherent_dma_mask))
		return NULL;
	if (WARN_ON_ONCE(gfp & (__GFP_DMA | __GFP_DMA32 | __GFP_HIGHMEM)))
		return NULL;
	if (WARN_ON_ONCE(gfp & __GFP_COMP))
		return NULL;

	size = PAGE_ALIGN(size);
	if (WARN_ON_ONCE(!size))
		return NULL;
	if (!ops->alloc_linear_pages)
		return NULL;
	return ops->alloc_linear_pages(dev, size, dma_handle, gfp);
}
