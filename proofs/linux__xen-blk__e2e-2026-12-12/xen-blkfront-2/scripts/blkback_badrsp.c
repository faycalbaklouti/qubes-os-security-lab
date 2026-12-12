// SPDX-License-Identifier: GPL-2.0
/*
 * Test module that plays a misbehaving block backend. On load it looks
 * up the xen-blkback device named by "dev" (e.g. vbd-12-51760), moves
 * the shared ring's rsp_prod 1000 entries past the responses that were
 * really produced, and notifies the frontend. For use only inside a
 * throwaway backend qube.
 */
#include <linux/module.h>
#include <linux/namei.h>
#include <linux/kernfs.h>
#include <linux/device.h>
#include <xen/xenbus.h>
#include <xen/events.h>
#include "blkback_common.h"

/* Copy of the private struct in drivers/block/xen-blkback/xenbus.c */
struct backend_info {
	struct xenbus_device	*dev;
	struct xen_blkif	*blkif;
	struct xenbus_watch	backend_watch;
	unsigned		major;
	unsigned		minor;
	char			*mode;
	bool			device_ref;
};

static char *dev = "";
module_param(dev, charp, 0444);
MODULE_PARM_DESC(dev, "xen-backend device name, e.g. vbd-12-51760");

static int __init badrsp_init(void)
{
	char p[128];
	struct path path;
	struct kernfs_node *kn;
	struct device *d;
	struct backend_info *be;
	struct xen_blkif_ring *ring;
	struct blkif_common_sring *sring;
	unsigned long flags;
	unsigned int old;
	int err;

	snprintf(p, sizeof(p), "/sys/bus/xen-backend/devices/%s", dev);
	err = kern_path(p, LOOKUP_FOLLOW, &path);
	if (err) {
		pr_err("blkback_badrsp: %s: %d\n", p, err);
		return err;
	}
	kn = d_inode(path.dentry)->i_private;
	d = container_of((struct kobject *)kn->priv, struct device, kobj);
	path_put(&path);

	be = dev_get_drvdata(d);
	if (!be || !be->blkif || !be->blkif->nr_rings) {
		pr_err("blkback_badrsp: %s is not connected\n", dev);
		return -ENODEV;
	}
	ring = &be->blkif->rings[0];
	sring = ring->blk_rings.common.sring;
	if (!sring || !ring->irq) {
		pr_err("blkback_badrsp: %s has no mapped ring\n", dev);
		return -ENODEV;
	}

	spin_lock_irqsave(&ring->blk_ring_lock, flags);
	old = sring->rsp_prod;
	virt_wmb();
	sring->rsp_prod = old + 1000;
	spin_unlock_irqrestore(&ring->blk_ring_lock, flags);
	notify_remote_via_irq(ring->irq);

	pr_info("blkback_badrsp: %s: rsp_prod %u -> %u, frontend notified\n",
		dev, old, old + 1000);
	return 0;
}

static void __exit badrsp_exit(void)
{
}

module_init(badrsp_init);
module_exit(badrsp_exit);
MODULE_LICENSE("GPL");
MODULE_DESCRIPTION("xen-blkback bogus response test module");
