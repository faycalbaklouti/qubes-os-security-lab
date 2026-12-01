#include <linux/module.h>
#include <linux/stddef.h>
#include <xen/xenbus.h>
#define LAYOUT(name, value) const unsigned long name = (value)
LAYOUT(xd_size, sizeof(struct xenbus_device));
LAYOUT(xd_dev, offsetof(struct xenbus_device, dev));
LAYOUT(xd_nodename, offsetof(struct xenbus_device, nodename));
LAYOUT(xd_otherend, offsetof(struct xenbus_device, otherend));
LAYOUT(xd_event_channels, offsetof(struct xenbus_device, event_channels));
LAYOUT(xd_events, offsetof(struct xenbus_device, events));
LAYOUT(xd_spurious_events, offsetof(struct xenbus_device, spurious_events));
LAYOUT(xd_jiffies_eoi_delayed, offsetof(struct xenbus_device, jiffies_eoi_delayed));
LAYOUT(xd_spurious_threshold, offsetof(struct xenbus_device, spurious_threshold));
MODULE_LICENSE("GPL");
