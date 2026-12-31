static void virtio_mmio_xen_disconnect(struct xenbus_device *dev)
{
	if (dev->state == XenbusStateClosed)
		return;

	virtio_mmio_xen_stop(dev);
	xenbus_switch_state(dev, XenbusStateInitialising);
}
