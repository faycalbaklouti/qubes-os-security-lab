// SPDX-License-Identifier: GPL-2.0
#define pr_fmt(fmt) "m401_monitor: " fmt
#include <linux/delay.h>
#include <linux/kthread.h>
#include <linux/module.h>
#include <linux/netdevice.h>
#include <linux/string.h>
#include <xen/interface/xen.h>

struct xenvif_prefix {
	domid_t domid;
	unsigned int handle;
	u8 fe_dev_addr[6];
	struct list_head fe_mcast_addr;
	unsigned int fe_mcast_count;
};

static struct task_struct *monitor_task;

static int monitor(void *unused)
{
	(void)unused;
	while (!kthread_should_stop()) {
		struct net_device *dev;

		rcu_read_lock();
		for_each_netdev(&init_net, dev) {
			struct xenvif_prefix *vif;
			unsigned int count;

			if (strncmp(dev->name, "vif", 3))
				continue;
			vif = netdev_priv(dev);
			count = READ_ONCE(vif->fe_mcast_count);
			if (count > 64) {
				pr_emerg("UNDERFLOW dev=%s domid=%u count=%u (0x%x) tx_queues=%u\n",
					 dev->name, vif->domid, count, count,
					 dev->real_num_tx_queues);
				rcu_read_unlock();
				return 0;
			}
		}
		rcu_read_unlock();
		usleep_range(500, 1000);
	}
	return 0;
}

static int __init m401_monitor_init(void)
{
	struct net_device *dev;

	for_each_netdev(&init_net, dev) {
		if (!strncmp(dev->name, "vif", 3)) {
			struct xenvif_prefix *vif = netdev_priv(dev);

			pr_info("baseline dev=%s domid=%u count=%u tx_queues=%u\n",
				dev->name, vif->domid, vif->fe_mcast_count,
				dev->real_num_tx_queues);
		}
	}
	monitor_task = kthread_run(monitor, NULL, "m401_monitor");
	return PTR_ERR_OR_ZERO(monitor_task);
}

static void __exit m401_monitor_exit(void)
{
	if (!IS_ERR_OR_NULL(monitor_task))
		kthread_stop(monitor_task);
}

module_init(m401_monitor_init);
module_exit(m401_monitor_exit);
MODULE_LICENSE("GPL");
MODULE_DESCRIPTION("M4-01 backend multicast counter monitor");
