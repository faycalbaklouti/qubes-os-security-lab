static void free_vbuf(struct virtio_gpu_device *vgdev,
		      struct virtio_gpu_vbuffer *vbuf)
{
	if (vbuf->resp_size > MAX_INLINE_RESP_SIZE && !vbuf->resp_pool)
		kfree(vbuf->resp_buf);
	if (vbuf->data_buf) {
		if (vbuf->data_pool) {
			gen_pool_free(vgdev->cmd_pool.var,
				      (unsigned long)vbuf->data_buf,
				      vbuf->data_size);
		} else {
			kvfree(vbuf->data_buf);
		}
	}
	if (vbuf->vbuf_pool) {
		gen_pool_free(vgdev->cmd_pool.fixed,
			      (unsigned long)vbuf, POOL_VBUF_SLOT_SIZE);
	} else {
		kmem_cache_free(vgdev->vbufs, vbuf);
	}
}
