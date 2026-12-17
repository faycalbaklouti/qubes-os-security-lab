// SPDX-License-Identifier: GPL-2.0
#include <linux/module.h>
#include <linux/debugfs.h>
#include <linux/seq_file.h>
#include <linux/mm.h>
#include <linux/fs.h>
#include <linux/rbtree.h>
#include <linux/page-flags.h>
#include <linux/virtio.h>
#include <linux/virtio_config.h>
#include <linux/virtio_ring.h>
#include <linux/virtio_net.h>
#include <asm/pgtable.h>
#include <asm/xen/page.h>
#include <xen/xen.h>

static struct dentry *d_scan, *d_user, *d_pfn, *d_fill, *d_virtio, *d_immap;
static unsigned long long marker = 0x56455237304d4b52ULL;
static unsigned long long standin = 0x5345435245544430ULL;

static long find_marker(const u64 *w)
{
	long i;

	for (i = 0; i < PAGE_SIZE / sizeof(u64); i++)
		if (w[i] == marker)
			return i * sizeof(u64);
	return -1;
}

static int scan_show(struct seq_file *m, void *v)
{
	unsigned long pfn, present = 0, mismatches = 0;

	seq_printf(m, "xen_p2m_size=%#lx xen_pv=%d\n", xen_p2m_size, xen_pv_domain());
	for (pfn = 0; pfn < xen_p2m_size; pfn++) {
		unsigned long va = (unsigned long)__va(PFN_PHYS(pfn));
		unsigned long p2m, pte_frame;
		unsigned int level;
		pte_t *ptep = lookup_address(va, &level);
		struct page *page;
		const u64 *w;

		if (!ptep || level != PG_LEVEL_4K || !pte_present(*ptep))
			continue;
		present++;
		pte_frame = pte_mfn(*ptep);
		p2m = __pfn_to_mfn(pfn) & ~(FOREIGN_FRAME_BIT | IDENTITY_FRAME_BIT);
		if (p2m == pte_frame)
			continue;
		mismatches++;
		if (mismatches > 16)
			continue;
		page = pfn_to_page(pfn);
		w = (const u64 *)va;
		seq_printf(m,
			   "MISMATCH pfn=%#lx va=%#lx pte_mfn=%#lx p2m_mfn=%#lx ref=%d res=%d marker_at=%ld w=%016llx %016llx %016llx %016llx\n",
			   pfn, va, pte_frame, p2m, page_ref_count(page), PageReserved(page),
			   find_marker(w), w[0], w[1], w[2], w[3]);
	}
	seq_printf(m, "present=%lu mismatches=%lu\n", present, mismatches);
	return 0;
}
DEFINE_SHOW_ATTRIBUTE(scan);

static int virtio_show(struct seq_file *m, void *v)
{
	struct virtio_device vdev = {};
	u64 before, after;

	__virtio_set_bit(&vdev, VIRTIO_F_VERSION_1);
	__virtio_set_bit(&vdev, VIRTIO_F_ACCESS_PLATFORM);
	__virtio_set_bit(&vdev, VIRTIO_NET_F_DEVICE_STATS);
	__virtio_set_bit(&vdev, VIRTIO_NET_F_RSS);
	__virtio_set_bit(&vdev, VIRTIO_F_QUBES_PAYLOAD_POOL);
	before = vdev.features;
	vring_transport_features(&vdev);
	after = vdev.features;
	seq_printf(m, "VIRTIO_TRANSPORT_F_START=%d VIRTIO_TRANSPORT_F_END=%d VIRTIO_F_QUBES_PAYLOAD_POOL=%d\n",
		   VIRTIO_TRANSPORT_F_START, VIRTIO_TRANSPORT_F_END, VIRTIO_F_QUBES_PAYLOAD_POOL);
	seq_printf(m, "before=%#018llx after=%#018llx cleared=%#018llx\n",
		   before, after, before & ~after);
	seq_printf(m, "bit62_payload_pool_kept=%d bit60_net_rss_kept=%d bit50_net_stats_kept=%d bit32_v1_kept=%d bit33_access_plat_kept=%d\n",
		   !!(after & (1ULL << VIRTIO_F_QUBES_PAYLOAD_POOL)),
		   !!(after & (1ULL << VIRTIO_NET_F_RSS)),
		   !!(after & (1ULL << VIRTIO_NET_F_DEVICE_STATS)),
		   !!(after & (1ULL << VIRTIO_F_VERSION_1)),
		   !!(after & (1ULL << VIRTIO_F_ACCESS_PLATFORM)));
	return 0;
}
DEFINE_SHOW_ATTRIBUTE(virtio);

static pte_t *walk_user_pte(struct mm_struct *mm, unsigned long uva)
{
	pgd_t *pgd = pgd_offset(mm, uva);
	p4d_t *p4d;
	pud_t *pud;
	pmd_t *pmd;

	if (pgd_none(*pgd))
		return NULL;
	p4d = p4d_offset(pgd, uva);
	if (p4d_none(*p4d))
		return NULL;
	pud = pud_offset(p4d, uva);
	if (pud_none(*pud) || pud_leaf(*pud))
		return NULL;
	pmd = pmd_offset(pud, uva);
	if (pmd_none(*pmd) || pmd_leaf(*pmd))
		return NULL;
	return pte_offset_kernel(pmd, uva);
}

static ssize_t user_write(struct file *file, const char __user *buf, size_t len, loff_t *off)
{
	char tmp[32] = {};
	unsigned long uva, mfn, kva, kpte_mfn = 0, p2m;
	unsigned int level = 0;
	pte_t *uptep, *kptep;
	const u64 *w = NULL;

	if (len >= sizeof(tmp) || copy_from_user(tmp, buf, len))
		return -EINVAL;
	if (kstrtoul(strim(tmp), 0, &uva))
		return -EINVAL;
	mmap_read_lock(current->mm);
	uptep = walk_user_pte(current->mm, uva);
	if (!uptep || !pte_present(*uptep)) {
		mmap_read_unlock(current->mm);
		pr_info("ver_user: uva=%#lx not mapped\n", uva);
		return len;
	}
	mfn = pte_mfn(*uptep);
	mmap_read_unlock(current->mm);
	kva = (unsigned long)__va(PFN_PHYS(mfn));
	kptep = lookup_address(kva, &level);
	if (kptep && pte_present(*kptep)) {
		kpte_mfn = pte_mfn(*kptep);
		w = (const u64 *)kva;
	}
	p2m = mfn < xen_p2m_size ? __pfn_to_mfn(mfn) : ~0UL;
	pr_info("ver_user: uva=%#lx user_pte_mfn=%#lx kva=%#lx kpte_present=%d kpte_mfn=%#lx p2m=%#lx marker_at=%ld w=%016llx %016llx\n",
		uva, mfn, kva, kptep ? pte_present(*kptep) : -1, kpte_mfn, p2m,
		w ? find_marker(w) : -2, w ? w[0] : 0ULL, w ? w[1] : 0ULL);
	return len;
}

static const struct file_operations user_fops = {
	.owner = THIS_MODULE,
	.write = user_write,
};

static ssize_t pfn_write(struct file *file, const char __user *buf, size_t len, loff_t *off)
{
	char tmp[32] = {};
	unsigned long pfn, kva, kpte_mfn = 0;
	unsigned int level = 0;
	pte_t *kptep;
	const u64 *w = NULL;

	if (len >= sizeof(tmp) || copy_from_user(tmp, buf, len))
		return -EINVAL;
	if (kstrtoul(strim(tmp), 0, &pfn) || pfn >= xen_p2m_size)
		return -EINVAL;
	kva = (unsigned long)__va(PFN_PHYS(pfn));
	kptep = lookup_address(kva, &level);
	if (kptep && pte_present(*kptep)) {
		kpte_mfn = pte_mfn(*kptep);
		w = (const u64 *)kva;
	}
	pr_info("ver_pfn: pfn=%#lx va=%#lx kpte_present=%d kpte_mfn=%#lx p2m=%#lx pfn_valid=%d marker_at=%ld v0=%016llx %016llx v1=%016llx %016llx\n",
		pfn, kva, kptep ? pte_present(*kptep) : -1, kpte_mfn, __pfn_to_mfn(pfn),
		pfn_valid(pfn), w ? find_marker(w) : -2,
		w ? w[0] : 0ULL, w ? w[1] : 0ULL, w ? w[4] : 0ULL, w ? w[5] : 0ULL);
	return len;
}

static const struct file_operations pfn_fops = {
	.owner = THIS_MODULE,
	.write = pfn_write,
};

static ssize_t fill_write(struct file *file, const char __user *buf, size_t len, loff_t *off)
{
	char tmp[32] = {};
	unsigned long pfn, kva, i;
	unsigned int level = 0;
	pte_t *kptep;
	u64 *w;

	if (len >= sizeof(tmp) || copy_from_user(tmp, buf, len))
		return -EINVAL;
	if (kstrtoul(strim(tmp), 0, &pfn) || pfn >= xen_p2m_size || !pfn_valid(pfn))
		return -EINVAL;
	kva = (unsigned long)__va(PFN_PHYS(pfn));
	kptep = lookup_address(kva, &level);
	if (!kptep || !pte_present(*kptep) ||
	    pte_mfn(*kptep) != (__pfn_to_mfn(pfn) & ~(FOREIGN_FRAME_BIT | IDENTITY_FRAME_BIT)) ||
	    page_ref_count(pfn_to_page(pfn)) != 0)
		return -EBUSY;
	w = (u64 *)kva;
	for (i = 0; i < PAGE_SIZE / sizeof(u64); i++)
		w[i] = standin;
	pr_info("ver_fill: filled free pfn=%#lx mfn=%#lx pattern=%#llx\n",
		pfn, pte_mfn(*kptep), standin);
	return len;
}

static const struct file_operations fill_fops = {
	.owner = THIS_MODULE,
	.write = fill_write,
};

static ssize_t immap_write(struct file *file, const char __user *buf, size_t len, loff_t *off)
{
	char tmp[32] = {};
	unsigned long uva;
	struct vm_area_struct *vma, *cur;
	struct address_space *mapping;
	struct rb_node *node;
	pgoff_t prev_start = 0;
	bool have_prev = false;
	unsigned long count = 0, order_bad = 0, sublast_bad = 0;

	if (len >= sizeof(tmp) || copy_from_user(tmp, buf, len))
		return -EINVAL;
	if (kstrtoul(strim(tmp), 0, &uva))
		return -EINVAL;
	mmap_read_lock(current->mm);
	vma = vma_lookup(current->mm, uva);
	if (!vma || !vma->vm_file || !vma->vm_file->f_mapping) {
		mmap_read_unlock(current->mm);
		pr_info("ver_immap: uva=%#lx no file mapping\n", uva);
		return len;
	}
	mapping = vma->vm_file->f_mapping;
	i_mmap_lock_read(mapping);
	for (node = rb_first(&mapping->i_mmap.rb_root); node; node = rb_next(node)) {
		pgoff_t start, last, expected;

		cur = rb_entry(node, struct vm_area_struct, shared.rb);
		start = cur->vm_pgoff;
		last = cur->vm_pgoff + vma_pages(cur) - 1;
		expected = last;
		if (node->rb_left) {
			struct vm_area_struct *l = rb_entry(node->rb_left, struct vm_area_struct, shared.rb);
			if (l->shared.rb_subtree_last > expected)
				expected = l->shared.rb_subtree_last;
		}
		if (node->rb_right) {
			struct vm_area_struct *r = rb_entry(node->rb_right, struct vm_area_struct, shared.rb);
			if (r->shared.rb_subtree_last > expected)
				expected = r->shared.rb_subtree_last;
		}
		if (have_prev && start < prev_start)
			order_bad++;
		if (cur->shared.rb_subtree_last != expected)
			sublast_bad++;
		pr_info("ver_immap_node[%lu]: vma=%px pgoff=%#lx last=%#lx rb_subtree_last=%#lx expected_sublast=%#lx\n",
			count, cur, start, last, cur->shared.rb_subtree_last, expected);
		prev_start = start;
		have_prev = true;
		count++;
	}
	pr_info("ver_immap_summary: nodes=%lu order_violations=%lu subtree_last_violations=%lu\n",
		count, order_bad, sublast_bad);
	i_mmap_unlock_read(mapping);
	mmap_read_unlock(current->mm);
	return len;
}

static const struct file_operations immap_fops = {
	.owner = THIS_MODULE,
	.write = immap_write,
};

static int __init ver_probe_init(void)
{
	if (!xen_pv_domain())
		return -ENODEV;
	d_scan = debugfs_create_file("ver_scan", 0400, NULL, NULL, &scan_fops);
	d_user = debugfs_create_file("ver_user", 0200, NULL, NULL, &user_fops);
	d_pfn = debugfs_create_file("ver_pfn", 0200, NULL, NULL, &pfn_fops);
	d_fill = debugfs_create_file("ver_fill", 0200, NULL, NULL, &fill_fops);
	d_virtio = debugfs_create_file("ver_virtio", 0400, NULL, NULL, &virtio_fops);
	d_immap = debugfs_create_file("ver_immap", 0200, NULL, NULL, &immap_fops);
	return 0;
}

static void __exit ver_probe_exit(void)
{
	debugfs_remove(d_scan);
	debugfs_remove(d_user);
	debugfs_remove(d_pfn);
	debugfs_remove(d_fill);
	debugfs_remove(d_virtio);
	debugfs_remove(d_immap);
}

module_init(ver_probe_init);
module_exit(ver_probe_exit);
MODULE_LICENSE("GPL");
