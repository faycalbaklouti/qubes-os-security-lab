// SPDX-License-Identifier: GPL-2.0
/*
 * Passive read-only kprobe observer on gro_receive_skb() in e2e-gx-nf.
 * Records frag offset/size on multi-frag SKBs arriving on eth0 so we can
 * verify whether xen-netfront accepted an out-of-page offset/length.
 */
#include <linux/module.h>
#include <linux/kprobes.h>
#include <linux/skbuff.h>
#include <linux/netdevice.h>
#include <linux/debugfs.h>
#include <linux/seq_file.h>
#include <linux/atomic.h>

static char *ifname = "eth0";
module_param(ifname, charp, 0444);

static atomic_long_t total_skbs;
static atomic_long_t multi_frag_skbs;
static atomic_long_t total_frags_checked;
static atomic_long_t oob_hits;
static atomic_long_t valid_logged;

static unsigned int last_oob_off;
static unsigned int last_oob_size;
static unsigned int last_oob_idx;
static unsigned int last_oob_nr;

static struct dentry *dbg_file;

static int handler_pre(struct kprobe *p, struct pt_regs *regs)
{
	struct sk_buff *skb = (struct sk_buff *)regs->si;
	struct skb_shared_info *shinfo;
	unsigned int nr, i;

	if (!skb || !skb->dev)
		return 0;
	if (ifname && ifname[0] && strcmp(skb->dev->name, ifname) != 0)
		return 0;

	atomic_long_inc(&total_skbs);
	shinfo = skb_shinfo(skb);
	nr = shinfo->nr_frags;
	if (nr < 2)
		return 0;

	atomic_long_inc(&multi_frag_skbs);

	for (i = 0; i < nr; i++) {
		const skb_frag_t *f = &shinfo->frags[i];
		unsigned int off = skb_frag_off(f);
		unsigned int sz = skb_frag_size(f);

		atomic_long_inc(&total_frags_checked);

		if (off >= PAGE_SIZE || sz > PAGE_SIZE || off + sz > PAGE_SIZE) {
			long h = atomic_long_inc_return(&oob_hits);

			WRITE_ONCE(last_oob_off, off);
			WRITE_ONCE(last_oob_size, sz);
			WRITE_ONCE(last_oob_idx, i);
			WRITE_ONCE(last_oob_nr, nr);

			if (h <= 10) {
				pr_warn("nf_rx_probe: OOB hit #%ld frag[%u/%u] off=%u size=%u (off+size=%u > PAGE_SIZE=%lu) skb_len=%u data_len=%u\n",
					h, i, nr, off, sz, off + sz,
					PAGE_SIZE, skb->len, skb->data_len);
			}
		} else if (i == 1 && atomic_long_inc_return(&valid_logged) <= 3) {
			pr_info("nf_rx_probe: valid multi-frag sample frag[1/%u] off=%u size=%u (off+size=%u <= PAGE_SIZE=%lu) skb_len=%u\n",
				nr, off, sz, off + sz, PAGE_SIZE, skb->len);
		}
	}

	return 0;
}

static struct kprobe kp = {
	.symbol_name = "gro_receive_skb",
	.pre_handler = handler_pre,
};

static int stats_show(struct seq_file *m, void *v)
{
	seq_printf(m, "ifname=%s total_skbs=%ld multi_frag_skbs=%ld total_frags_checked=%ld oob_hits=%ld last_oob_idx=%u last_oob_nr=%u last_oob_off=%u last_oob_size=%u\n",
		   ifname,
		   atomic_long_read(&total_skbs),
		   atomic_long_read(&multi_frag_skbs),
		   atomic_long_read(&total_frags_checked),
		   atomic_long_read(&oob_hits),
		   READ_ONCE(last_oob_idx),
		   READ_ONCE(last_oob_nr),
		   READ_ONCE(last_oob_off),
		   READ_ONCE(last_oob_size));
	return 0;
}
DEFINE_SHOW_ATTRIBUTE(stats);

static int __init nf_rx_probe_init(void)
{
	int err = register_kprobe(&kp);

	if (err < 0) {
		pr_err("nf_rx_probe: register_kprobe(gro_receive_skb) failed: %d\n", err);
		return err;
	}
	dbg_file = debugfs_create_file("nf_rx_probe", 0444, NULL, NULL, &stats_fops);
	pr_info("nf_rx_probe: attached to gro_receive_skb for ifname=%s\n", ifname);
	return 0;
}

static void __exit nf_rx_probe_exit(void)
{
	debugfs_remove(dbg_file);
	unregister_kprobe(&kp);
	pr_info("nf_rx_probe: summary ifname=%s total_skbs=%ld multi_frag_skbs=%ld total_frags_checked=%ld oob_hits=%ld last_oob=(off=%u,size=%u)\n",
		ifname,
		atomic_long_read(&total_skbs),
		atomic_long_read(&multi_frag_skbs),
		atomic_long_read(&total_frags_checked),
		atomic_long_read(&oob_hits),
		READ_ONCE(last_oob_off),
		READ_ONCE(last_oob_size));
}

module_init(nf_rx_probe_init);
module_exit(nf_rx_probe_exit);
MODULE_LICENSE("GPL");
MODULE_DESCRIPTION("Test-only xen-netfront RX fragment observer");
