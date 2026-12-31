void virtio_gpu_reclaim_vbufs(struct virtio_gpu_device *vgdev)
{
	struct virtio_gpu_vbuffer *vbuf;

	while ((vbuf = virtqueue_detach_unused_buf(vgdev->ctrlq.vq))) {
		if (vbuf->objs)
			virtio_gpu_array_put_free(vbuf->objs);
		if (vbuf->resp_cb_data)
			virtio_gpu_cleanup_object(vbuf->resp_cb_data);
		if (vbuf->blob_read) {
			vbuf->blob_read->ret = -ENODEV;
			complete(&vbuf->blob_read->done);
		}
		free_vbuf(vgdev, vbuf);
	}
	while ((vbuf = virtqueue_detach_unused_buf(vgdev->cursorq.vq)))
		free_vbuf(vgdev, vbuf);
}
