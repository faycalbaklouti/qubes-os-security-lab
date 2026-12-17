// SPDX-License-Identifier: GPL-2.0
/*
 * Test-only probe for a Xen PV domain: walks every pseudo-physical frame
 * below max_pfn and reports direct-map PTEs whose machine frame differs
 * from the p2m entry for that frame. Read /sys/kernel/debug/pvremap_scan.
 */
#include <linux/module.h>
#include <linux/debugfs.h>
#include <linux/seq_file.h>
#include <linux/mm.h>
#include <linux/memblock.h>
#include <linux/page-flags.h>
#include <asm/pgtable.h>
#include <asm/xen/page.h>
#include <xen/xen.h>

static struct dentry *probe_file;
static unsigned long long marker = 0x4b4d303755505845ULL;
module_param(marker, ullong, 0644);

static long find_marker(const u64 *words)
{
	long i;

	for (i = 0; i < PAGE_SIZE / sizeof(u64); i++)
		if (words[i] == marker)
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
		const u64 *words;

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
		words = (const u64 *)va;
		seq_printf(m,
			   "MISMATCH pfn=%#lx va=%#lx pte_mfn=%#lx p2m_mfn=%#lx flags=%pGp refcount=%d slab=%d buddy=%d reserved=%d marker_at=%ld first_words=%016llx %016llx %016llx %016llx\n",
			   pfn, va, pte_frame, p2m, &page->flags.f,
			   page_ref_count(page), PageSlab(page), PageBuddy(page),
			   PageReserved(page), find_marker(words), words[0], words[1],
			   words[2], words[3]);
	}
	seq_printf(m, "present=%lu mismatches=%lu\n", present, mismatches);
	return 0;
}
DEFINE_SHOW_ATTRIBUTE(scan);

static struct dentry *user_file;

static pte_t *user_pte(struct mm_struct *mm, unsigned long uva)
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
	const u64 *words = NULL;

	if (len >= sizeof(tmp) || copy_from_user(tmp, buf, len))
		return -EINVAL;
	if (kstrtoul(strim(tmp), 0, &uva))
		return -EINVAL;
	mmap_read_lock(current->mm);
	uptep = user_pte(current->mm, uva);
	if (!uptep || !pte_present(*uptep)) {
		mmap_read_unlock(current->mm);
		pr_info("pvremap_user: uva=%#lx not mapped\n", uva);
		return len;
	}
	mfn = pte_mfn(*uptep);
	mmap_read_unlock(current->mm);
	kva = (unsigned long)__va(PFN_PHYS(mfn));
	kptep = lookup_address(kva, &level);
	if (kptep && pte_present(*kptep)) {
		kpte_mfn = pte_mfn(*kptep);
		words = (const u64 *)kva;
	}
	p2m = mfn < xen_p2m_size ? __pfn_to_mfn(mfn) : ~0UL;
	pr_info("pvremap_user: uva=%#lx user_pte_mfn=%#lx direct_map_va_of_pfn_equal_to_that_mfn=%#lx kpte_present=%d kpte_level=%u kpte_mfn=%#lx p2m_of_that_pfn=%#lx marker_at=%ld\n",
		uva, mfn, kva, kptep ? pte_present(*kptep) : -1, level, kpte_mfn, p2m,
		words ? find_marker(words) : -2);
	if (mfn < xen_p2m_size && pfn_valid(mfn)) {
		struct page *page = pfn_to_page(mfn);

		pr_info("pvremap_user: dom0 struct page for pfn %#lx: flags=%pGp refcount=%d slab=%d buddy=%d reserved=%d\n",
			mfn, &page->flags.f, page_ref_count(page), PageSlab(page),
			PageBuddy(page), PageReserved(page));
	}
	return len;
}

static const struct file_operations user_fops = {
	.owner = THIS_MODULE,
	.write = user_write,
};

static struct dentry *pfn_file;

static ssize_t pfn_write(struct file *file, const char __user *buf, size_t len, loff_t *off)
{
	char tmp[32] = {};
	unsigned long pfn, kva, kpte_mfn = 0;
	unsigned int level = 0;
	pte_t *kptep;
	const u64 *words = NULL;

	if (len >= sizeof(tmp) || copy_from_user(tmp, buf, len))
		return -EINVAL;
	if (kstrtoul(strim(tmp), 0, &pfn) || pfn >= xen_p2m_size)
		return -EINVAL;
	kva = (unsigned long)__va(PFN_PHYS(pfn));
	kptep = lookup_address(kva, &level);
	if (kptep && pte_present(*kptep)) {
		kpte_mfn = pte_mfn(*kptep);
		words = (const u64 *)kva;
	}
	pr_info("pvremap_pfn: pfn=%#lx va=%#lx kpte_present=%d kpte_mfn=%#lx p2m=%#lx pfn_valid=%d marker_at=%ld\n",
		pfn, kva, kptep ? pte_present(*kptep) : -1, kpte_mfn, __pfn_to_mfn(pfn),
		pfn_valid(pfn), words ? find_marker(words) : -2);
	return len;
}

static const struct file_operations pfn_fops = {
	.owner = THIS_MODULE,
	.write = pfn_write,
};

static struct dentry *fill_file;

static ssize_t fill_write(struct file *file, const char __user *buf, size_t len, loff_t *off)
{
	char tmp[32] = {};
	unsigned long pfn, kva, i;
	unsigned int level = 0;
	pte_t *kptep;
	u64 *words;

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
	words = (u64 *)kva;
	for (i = 0; i < PAGE_SIZE / sizeof(u64); i++)
		words[i] = 0x4f4d30444c4f4c44ULL;
	pr_info("pvremap_fill: filled free dom0 pfn %#lx (machine frame %#lx) with a stand-in pattern\n",
		pfn, pte_mfn(*kptep));
	return len;
}

static const struct file_operations fill_fops = {
	.owner = THIS_MODULE,
	.write = fill_write,
};

static int __init pvremap_probe_init(void)
{
	if (!xen_pv_domain())
		return -ENODEV;
	probe_file = debugfs_create_file("pvremap_scan", 0400, NULL, NULL, &scan_fops);
	user_file = debugfs_create_file("pvremap_user", 0200, NULL, NULL, &user_fops);
	pfn_file = debugfs_create_file("pvremap_pfn", 0200, NULL, NULL, &pfn_fops);
	fill_file = debugfs_create_file("pvremap_fill", 0200, NULL, NULL, &fill_fops);
	return 0;
}

static void __exit pvremap_probe_exit(void)
{
	debugfs_remove(probe_file);
	debugfs_remove(user_file);
	debugfs_remove(pfn_file);
	debugfs_remove(fill_file);
}

module_init(pvremap_probe_init);
module_exit(pvremap_probe_exit);
MODULE_LICENSE("GPL");
MODULE_DESCRIPTION("test probe: direct-map PTE vs p2m in a Xen PV domain");
