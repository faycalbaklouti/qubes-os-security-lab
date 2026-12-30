static int verify_blob(struct virtio_gpu_device *vgdev,
		       struct virtio_gpu_fpriv *vfpriv,
		       struct virtio_gpu_object_params *params,
		       struct drm_virtgpu_resource_create_blob *rc_blob,
		       bool *guest_blob, bool *host3d_blob)
{
	if (!vgdev->has_resource_blob)
		return -EINVAL;

	if (rc_blob->blob_flags & ~VIRTGPU_BLOB_FLAG_USE_MASK)
		return -EINVAL;

	if (rc_blob->blob_flags & VIRTGPU_BLOB_FLAG_USE_CROSS_DEVICE) {
		if (!vgdev->has_resource_assign_uuid)
			return -EINVAL;
	}

	switch (rc_blob->blob_mem) {
	case VIRTGPU_BLOB_MEM_GUEST:
		*guest_blob = true;
		break;
	case VIRTGPU_BLOB_MEM_HOST3D_GUEST:
		*guest_blob = true;
		fallthrough;
	case VIRTGPU_BLOB_MEM_HOST3D:
		*host3d_blob = true;
		break;
	default:
		return -EINVAL;
	}

	if (*host3d_blob) {
		if (!vgdev->has_virgl_3d)
			return -EINVAL;

		/* Must be dword aligned. */
		if (rc_blob->cmd_size % 4 != 0)
			return -EINVAL;
	} else {
		if (rc_blob->blob_id != 0)
			return -EINVAL;

		if (rc_blob->cmd_size != 0)
			return -EINVAL;
	}

	if (*host3d_blob ||
	    (vgdev->has_blob_ctx_id_fix && vgdev->has_virgl_3d)) {
		params->ctx_id = vfpriv->ctx_id;
		params->blob_id = rc_blob->blob_id;
	}

	params->blob_mem = rc_blob->blob_mem;
	params->size = rc_blob->size;
	params->blob = true;
	params->blob_flags = rc_blob->blob_flags;
	params->blob_hints = rc_blob->blob_hints;

	/*
	 * Blob sizes always implicitly rounded up to PAGE_SIZE by the
	 * driver, userspace may be unaware of the host's alignment.
	 * Round up to the larger of the host and guest page sizes.
	 */
	if (*host3d_blob && vgdev->has_blob_alignment) {
		u32 align = max_t(u32, vgdev->blob_alignment, PAGE_SIZE);
		unsigned long size;

		if (check_add_overflow(params->size, align - 1, &size))
			return -EINVAL;
		params->size = ALIGN_DOWN(size, align);
	}

	return 0;
}
