static struct virtio_gpu_vbuffer *
virtio_gpu_vbuf_to_slab(struct virtio_gpu_device *vgdev,
			struct virtio_gpu_vbuffer *vbuf, gfp_t gfp_flags)
{
	struct virtio_gpu_vbuffer *clone;
	size_t occupied = sizeof(*clone) + vbuf->size + vbuf->resp_size;

	clone = kmem_cache_zalloc(vgdev->vbufs, gfp_flags);
	if (!clone)
		return NULL;
	memcpy(clone, vbuf, occupied);
	clone->buf = (void *)clone + sizeof(*clone);
	clone->resp_buf = clone->buf + vbuf->size;
	clone->vbuf_pool = false;
	return clone;
}
