static void virtio_gpu_pool_slot_free(struct virtio_gpu_device *vgdev,
				      struct virtio_gpu_vbuffer *vbuf)
{
	gen_pool_free(vgdev->cmd_pool.fixed, (unsigned long)vbuf,
		      POOL_VBUF_SLOT_SIZE);
}
