err_reset_device:
	virtio_reset_device(vgdev->vdev);
	virtio_gpu_modeset_fini(vgdev);
err_scanouts:
	virtio_gpu_free_vbufs(vgdev);
err_vbufs:
	vgdev->vdev->config->del_vqs(vgdev->vdev);
	virtio_gpu_free_cmd_pool(vgdev);
err_vqs:
	dev->dev_private = NULL;
	return ret;
