static int virtio_gpu_queue_ctrl_sgs(struct virtio_gpu_device *vgdev,
				     struct virtio_gpu_vbuffer *vbuf,
				     struct virtio_gpu_fence *fence,
				     int elemcnt,
				     struct scatterlist **sgs,
				     int outcnt,
				     int incnt,
				     bool premapped)
{
	struct virtqueue *vq = vgdev->ctrlq.vq;
	int ret, idx;

	if (!drm_dev_enter(vgdev->ddev, &idx)) {
		if (fence && vbuf->objs)
			virtio_gpu_array_unlock_resv(vbuf->objs);
		free_vbuf(vgdev, vbuf);
		return -ENODEV;
	}

	if (vgdev->has_indirect)
		elemcnt = 1;

again:
	spin_lock(&vgdev->ctrlq.qlock);

	if (vq->num_free < elemcnt) {
		spin_unlock(&vgdev->ctrlq.qlock);
		virtio_gpu_notify(vgdev);
		wait_event(vgdev->ctrlq.ack_queue,
			   vq->num_free >= elemcnt || vgdev->vqs_released);
		/*
		 * Set by virtio_gpu_release_vqs() to unblock
		 * synchronize_srcu() wait in drm_dev_unplug().
		 */
		if (vgdev->vqs_released) {
			if (fence && vbuf->objs)
				virtio_gpu_array_unlock_resv(vbuf->objs);
			free_vbuf(vgdev, vbuf);
			drm_dev_exit(idx);
			return -ENODEV;
		}
		goto again;
	}

	/* now that the position of the vbuf in the virtqueue is known, we can
	 * finally set the fence id
	 */
	if (fence) {
		virtio_gpu_fence_emit(vgdev, virtio_gpu_vbuf_ctrl_hdr(vbuf),
				      fence);
		if (vbuf->objs) {
			virtio_gpu_array_add_fence(vbuf->objs, &fence->f);
			virtio_gpu_array_unlock_resv(vbuf->objs);
		}
	}

	if (premapped)
		ret = virtqueue_add_sgs_premapped(vq, sgs, outcnt, incnt, vbuf,
						  GFP_ATOMIC);
	else
		ret = virtqueue_add_sgs(vq, sgs, outcnt, incnt, vbuf, GFP_ATOMIC);
	if (WARN_ON(ret)) {
		spin_unlock(&vgdev->ctrlq.qlock);
		if (vbuf->objs)
			virtio_gpu_array_put_free_delayed(vgdev, vbuf->objs);
		free_vbuf(vgdev, vbuf);
		drm_dev_exit(idx);
		return ret;
	}

	vbuf->seqno = ++vgdev->ctrlq.seqno;
	trace_virtio_gpu_cmd_queue(vq, virtio_gpu_vbuf_ctrl_hdr(vbuf), vbuf->seqno);

	atomic_inc(&vgdev->pending_commands);

	spin_unlock(&vgdev->ctrlq.qlock);

	drm_dev_exit(idx);
	return 0;
}
