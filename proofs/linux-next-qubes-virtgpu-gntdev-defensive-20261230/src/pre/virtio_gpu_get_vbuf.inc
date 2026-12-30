static struct virtio_gpu_vbuffer*
virtio_gpu_get_vbuf(struct virtio_gpu_device *vgdev,
		    int size, int resp_size, void *resp_buf,
		    virtio_gpu_resp_cb resp_cb)
{
	struct virtio_gpu_vbuffer *vbuf;
	unsigned long addr = 0;

	if (vgdev->has_cmd_pool && resp_size <= MAX_INLINE_RESP_SIZE)
		addr = gen_pool_alloc(vgdev->cmd_pool.fixed,
				      POOL_VBUF_SLOT_SIZE);
	if (addr) {
		vbuf = (struct virtio_gpu_vbuffer *)addr;
		memset(vbuf, 0, POOL_VBUF_SLOT_SIZE);
		vbuf->vbuf_pool = true;
	} else {
		vbuf = kmem_cache_zalloc(vgdev->vbufs,
					 GFP_KERNEL | __GFP_NOFAIL);
	}

	BUG_ON(size > MAX_INLINE_CMD_SIZE ||
	       size < sizeof(struct virtio_gpu_ctrl_hdr));
	vbuf->buf = (void *)vbuf + sizeof(*vbuf);
	vbuf->size = size;

	vbuf->resp_cb = resp_cb;
	vbuf->resp_size = resp_size;
	if (resp_size <= MAX_INLINE_RESP_SIZE)
		vbuf->resp_buf = (void *)vbuf->buf + size;
	else
		vbuf->resp_buf = resp_buf;
	BUG_ON(!vbuf->resp_buf);
	return vbuf;
}
