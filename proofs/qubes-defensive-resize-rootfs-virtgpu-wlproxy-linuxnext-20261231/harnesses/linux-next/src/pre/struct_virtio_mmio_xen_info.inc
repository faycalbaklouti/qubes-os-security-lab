struct virtio_mmio_xen_info {
	struct resource resources[2];
	struct resource *pa_region;
	struct platform_device *pdev;
	evtchn_port_t evtchn;
};
