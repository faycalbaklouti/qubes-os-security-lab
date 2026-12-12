// SPDX-License-Identifier: GPL-2.0
/*
 * Test-only xen-netback control-ring frontend.
 *
 * Linux xen-netfront does not create the optional control ring. This module
 * creates one in a throwaway frontend qube so the real xen-netback control
 * interrupt handler can be exercised. Userspace reconnects the vif after
 * loading the module, then writes "normal" or "fault <delta>" to the debugfs
 * command file.
 */
#include <linux/module.h>
#include <linux/netdevice.h>
#include <linux/debugfs.h>
#include <linux/seq_file.h>
#include <linux/uaccess.h>
#include <xen/xenbus.h>
#include <xen/events.h>
#include <xen/page.h>
#include <xen/grant_table.h>
#include <xen/interface/io/netif.h>

static char *ifname = "eth0";
module_param(ifname, charp, 0444);

static struct net_device *target_dev;
static struct xenbus_device *xbdev;
static struct xen_netif_ctrl_front_ring ctrl;
static grant_ref_t ring_ref = INVALID_GRANT_REF;
static evtchn_port_t evtchn;
static bool evtchn_valid;
static struct dentry *debug_dir;

static unsigned long normal_sent;
static unsigned long normal_responses;
static unsigned long fault_sent;
static u32 fault_base;
static u32 fault_target;
static u32 last_rsp_id;
static u32 last_rsp_type;
static u32 last_rsp_status;
static u32 last_rsp_data;

static void collect_responses(void)
{
	RING_IDX prod = READ_ONCE(ctrl.sring->rsp_prod);

	while (ctrl.rsp_cons != prod) {
		struct xen_netif_ctrl_response *rsp =
			RING_GET_RESPONSE(&ctrl, ctrl.rsp_cons);

		last_rsp_id = READ_ONCE(rsp->id);
		last_rsp_type = READ_ONCE(rsp->type);
		last_rsp_status = READ_ONCE(rsp->status);
		last_rsp_data = READ_ONCE(rsp->data);
		ctrl.rsp_cons++;
		normal_responses++;
	}
}

static int send_normal(void)
{
	RING_IDX idx = ctrl.req_prod_pvt;
	struct xen_netif_ctrl_request *req;

	if (idx != READ_ONCE(ctrl.sring->req_prod))
		return -EBUSY;

	req = RING_GET_REQUEST(&ctrl, idx);
	req->id = 0x47580000 | (idx & 0xffff);
	req->type = XEN_NETIF_CTRL_TYPE_SET_HASH_ALGORITHM;
	req->data[0] = XEN_NETIF_CTRL_HASH_ALGORITHM_TOEPLITZ;
	ctrl.req_prod_pvt = idx + 1;
	RING_PUSH_REQUESTS(&ctrl);
	notify_remote_via_evtchn(evtchn);
	normal_sent++;
	return 0;
}

static int send_fault(u32 delta)
{
	u32 base = ctrl.req_prod_pvt;

	if (!delta || base != READ_ONCE(ctrl.sring->req_prod))
		return -EINVAL;

	fault_base = base;
	fault_target = base + delta;
	WRITE_ONCE(ctrl.sring->req_prod, fault_target);
	smp_wmb();
	notify_remote_via_evtchn(evtchn);
	fault_sent++;
	return 0;
}

static int stats_show(struct seq_file *m, void *v)
{
	/* Never walk the bogus response range during the fault test. */
	if (!fault_sent &&
	    READ_ONCE(ctrl.sring->rsp_prod) - ctrl.rsp_cons <= RING_SIZE(&ctrl))
		collect_responses();
	seq_printf(m,
		   "ifname=%s ring_ref=%u evtchn=%u req_prod_pvt=%u shared_req_prod=%u shared_rsp_prod=%u rsp_cons=%u normal_sent=%lu normal_responses=%lu last_rsp=(id=%#x,type=%u,status=%u,data=%u) fault_sent=%lu fault_base=%u fault_target=%u fault_delta=%u\n",
		   ifname, ring_ref, evtchn, ctrl.req_prod_pvt,
		   READ_ONCE(ctrl.sring->req_prod),
		   READ_ONCE(ctrl.sring->rsp_prod), ctrl.rsp_cons,
		   normal_sent, normal_responses, last_rsp_id, last_rsp_type,
		   last_rsp_status, last_rsp_data, fault_sent, fault_base,
		   fault_target, fault_target - fault_base);
	return 0;
}
DEFINE_SHOW_ATTRIBUTE(stats);

static ssize_t command_write(struct file *file, const char __user *ubuf,
			     size_t count, loff_t *ppos)
{
	char buf[64];
	u32 delta;
	int err;

	if (count >= sizeof(buf))
		return -EINVAL;
	if (copy_from_user(buf, ubuf, count))
		return -EFAULT;
	buf[count] = '\0';

	if (!strcmp(strim(buf), "normal")) {
		err = send_normal();
	} else if (sscanf(buf, "fault %u", &delta) == 1) {
		err = send_fault(delta);
	} else {
		return -EINVAL;
	}

	return err ? err : count;
}

static const struct file_operations command_fops = {
	.owner = THIS_MODULE,
	.write = command_write,
	.llseek = noop_llseek,
};

static int __init nf_ctrl_fault_init(void)
{
	void *ring = NULL;
	int err;

	target_dev = dev_get_by_name(&init_net, ifname);
	if (!target_dev)
		return -ENODEV;
	if (!target_dev->dev.parent) {
		err = -EINVAL;
		goto err_dev;
	}
	xbdev = to_xenbus_device(target_dev->dev.parent);
	get_device(&xbdev->dev);
	dev_put(target_dev);
	target_dev = NULL;

	err = xenbus_setup_ring(xbdev, GFP_KERNEL, &ring, 1, &ring_ref);
	if (err)
		goto err_dev;
	SHARED_RING_INIT((struct xen_netif_ctrl_sring *)ring);
	FRONT_RING_INIT(&ctrl, (struct xen_netif_ctrl_sring *)ring,
			XEN_PAGE_SIZE);

	err = xenbus_alloc_evtchn(xbdev, &evtchn);
	if (err)
		goto err_ring;
	evtchn_valid = true;

	err = xenbus_printf(XBT_NIL, xbdev->nodename, "ctrl-ring-ref",
			    "%u", ring_ref);
	if (err)
		goto err_evtchn;
	err = xenbus_printf(XBT_NIL, xbdev->nodename, "event-channel-ctrl",
			    "%u", evtchn);
	if (err)
		goto err_keys;

	debug_dir = debugfs_create_dir("nf_ctrl_fault", NULL);
	debugfs_create_file("stats", 0444, debug_dir, NULL, &stats_fops);
	debugfs_create_file("command", 0200, debug_dir, NULL, &command_fops);
	pr_info("control ring ready: ref=%u evtchn=%u; reconnect vif before use\n",
		ring_ref, evtchn);
	return 0;

err_keys:
	xenbus_rm(XBT_NIL, xbdev->nodename, "ctrl-ring-ref");
	xenbus_rm(XBT_NIL, xbdev->nodename, "event-channel-ctrl");
err_evtchn:
	xenbus_free_evtchn(xbdev, evtchn);
	evtchn_valid = false;
err_ring:
	xenbus_teardown_ring(&ring, 1, &ring_ref);
	ctrl.sring = NULL;
err_dev:
	if (target_dev)
		dev_put(target_dev);
	if (xbdev)
		put_device(&xbdev->dev);
	target_dev = NULL;
	xbdev = NULL;
	return err;
}

static void __exit nf_ctrl_fault_exit(void)
{
	debugfs_remove_recursive(debug_dir);
	xenbus_rm(XBT_NIL, xbdev->nodename, "ctrl-ring-ref");
	xenbus_rm(XBT_NIL, xbdev->nodename, "event-channel-ctrl");
	if (evtchn_valid)
		xenbus_free_evtchn(xbdev, evtchn);
	if (ctrl.sring) {
		void *ring = ctrl.sring;

		ctrl.sring = NULL;
		xenbus_teardown_ring(&ring, 1, &ring_ref);
	}
	if (target_dev)
		dev_put(target_dev);
	if (xbdev)
		put_device(&xbdev->dev);
	xbdev = NULL;
}

module_init(nf_ctrl_fault_init);
module_exit(nf_ctrl_fault_exit);
MODULE_LICENSE("GPL");
MODULE_DESCRIPTION("Test-only Xen network control-ring fault injector");
