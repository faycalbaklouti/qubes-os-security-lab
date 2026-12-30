static void virtio_gpu_vbuf_to_slab(struct virtio_gpu_device *vgdev,
				    struct virtio_gpu_vbuffer *vbuf)
{
	char *inl = (char *)vbuf + sizeof(*vbuf);

	memcpy(inl, vbuf->buf, vbuf->size + vbuf->resp_size);
	gen_pool_free(vgdev->cmd_pool.fixed, (unsigned long)vbuf->buf,
		      POOL_VBUF_SLOT_SIZE);
	vbuf->buf = inl;
	vbuf->resp_buf = inl + vbuf->size;
	vbuf->vbuf_pool = false;
}
