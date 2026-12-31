static void virtio_mmio_xen_disconnect(struct xenbus_device *dev)
{
	virtio_mmio_xen_stop(dev);
	if (dev->state != XenbusStateClosed)
		xenbus_switch_state(dev, XenbusStateInitialising);
}
