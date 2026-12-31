/*
 * virtio_mmio_xen_disconnect() in each xenbus state of the frontend, with a
 * platform device, an event channel and an address range that are still set up.
 * Built with -DPRE_FIX against the code before the fix.
 */
#include "kshim.h"

enum xenbus_state { XenbusStateInitialising = 1, XenbusStateConnected = 4, XenbusStateClosed = 6 };
struct resource { u64 start, end; };
struct platform_device { int unused; };
typedef unsigned int evtchn_port_t;
struct xenbus_device {
	struct { void *drvdata; } dev;
	enum xenbus_state state;
};

#define dev_get_drvdata(d) ((d)->drvdata)

static int pdev_unregistered, evtchn_released, region_released, switched_to;

static void platform_device_unregister(struct platform_device *p) { (void)p; pdev_unregistered++; }
static void evtchn_put(evtchn_port_t port) { (void)port; evtchn_released++; }
static void release_resource(struct resource *r) { (void)r; region_released++; }
static void xenbus_switch_state(struct xenbus_device *dev, enum xenbus_state state)
{
	switched_to = state;
	dev->state = state;
}

#include "struct_virtio_mmio_xen_info.inc"
#include "virtio_mmio_xen_stop.inc"
#include "virtio_mmio_xen_disconnect.inc"

static void run(enum xenbus_state state, const char *name, bool expect_switch)
{
	struct virtio_mmio_xen_info *info = calloc(1, sizeof(*info));
	struct xenbus_device dev = { { info }, state };
	struct platform_device pdev;

	pdev_unregistered = evtchn_released = region_released = switched_to = 0;
	info->pdev = &pdev;
	info->evtchn = 17;
	info->pa_region = malloc(sizeof(struct resource));
	printf("== %s\n", name);
	virtio_mmio_xen_disconnect(&dev);
	CHECK(pdev_unregistered == 1 && info->pdev == NULL, "platform device not unregistered");
	CHECK(evtchn_released == 1 && info->evtchn == 0, "event channel not released");
	CHECK(region_released == 1 && info->pa_region == NULL, "address range not released");
	CHECK(expect_switch == (switched_to == XenbusStateInitialising), "state switch is %d", switched_to);
	CHECK(expect_switch || dev.state == XenbusStateClosed, "state left Closed");
	free(info);
}

int main(void)
{
	setvbuf(stdout, NULL, _IONBF, 0);
	run(XenbusStateConnected, "state Connected", true);
	run(XenbusStateClosed, "state Closed", false);
	printf("%s\n", harness_failures ? "DEFECT" : "OK");
	return harness_failures ? 1 : 0;
}
