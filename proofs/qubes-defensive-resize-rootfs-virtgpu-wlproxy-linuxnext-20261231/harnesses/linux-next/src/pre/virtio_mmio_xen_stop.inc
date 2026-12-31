static void virtio_mmio_xen_stop(struct xenbus_device *dev)
{
	struct virtio_mmio_xen_info *info = dev_get_drvdata(&dev->dev);

	if (info->pdev)
		platform_device_unregister(info->pdev);
	info->pdev = NULL;

	if (info->evtchn) {
		evtchn_put(info->evtchn); /* unbinds irq *and* frees evtchn */
		info->evtchn = 0;
		info->resources[1].start = info->resources[1].end = 0;
	}

	if (info->pa_region) {
		release_resource(info->pa_region);
		kfree(info->pa_region);
		info->pa_region = NULL;
	}
}
