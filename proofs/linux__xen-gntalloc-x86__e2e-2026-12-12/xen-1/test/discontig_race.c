// SPDX-License-Identifier: GPL-2.0
/*
 * Test module for "x86/xen: free the unused discontig frames array with its
 * own order".  Runs in a throwaway Xen PV domU.
 *
 * xen_create_contiguous_region() is not exported, so its address is looked
 * up through kallsyms (found via a kprobe).  The module calls the real,
 * unmodified function of the running kernel.
 *
 * mode=race:   two kthreads, bound to vCPU 0 and vCPU 1, meet at a spinning
 *              barrier and call xen_create_contiguous_region() at the same
 *              moment with order 11 (thread A) and order 10 (thread B).  Both
 *              are above the boot-time discontig_frames_order (9), so both may
 *              enter alloc_discontig_frames().  Only one race per boot is
 *              possible: afterwards discontig_frames_order is 11.
 * mode=single: one thread, one call with order=<order> (regression check).
 *
 * A kprobe on free_pages() records, for each test thread, the order passed
 * to free_pages() from inside xen_create_contiguous_region().  Thread B
 * allocated its array with order 10 - 9 = 1.  If thread B loses the race,
 * it must free that array with order 1; the bug frees it with order 2.
 */
#include <linux/module.h>
#include <linux/kernel.h>
#include <linux/kthread.h>
#include <linux/kprobes.h>
#include <linux/gfp.h>
#include <linux/mm.h>
#include <linux/delay.h>
#include <linux/completion.h>
#include <linux/atomic.h>

static char *mode = "race";
module_param(mode, charp, 0444);
static int order = 10;
module_param(order, int, 0444);

typedef int (*create_fn)(phys_addr_t, unsigned int, unsigned int, dma_addr_t *);
typedef void (*destroy_fn)(phys_addr_t, unsigned int);
static create_fn p_create;
static destroy_fn p_destroy;

#define MAX_BLOCKS 96
#define BLK_ORDER 10

struct tstate {
	const char *name;
	int cpu;
	unsigned int order;
	unsigned long region;		/* direct-map address of the region */
	struct task_struct *task;
	int rc;
	int nfree;
	unsigned int free_order[4];
	unsigned long free_addr[4];
	struct completion done;
};

static struct tstate ts[2];
static int nthreads;
static atomic_t arrive;

static int free_pages_pre(struct kprobe *p, struct pt_regs *regs)
{
	int i;

	for (i = 0; i < nthreads; i++) {
		struct tstate *t = &ts[i];

		if (current == t->task && t->nfree < 4) {
			t->free_addr[t->nfree] = regs->di;
			t->free_order[t->nfree] = (unsigned int)regs->si;
			t->nfree++;
		}
	}
	return 0;
}

static struct kprobe kp_free = {
	.symbol_name = "free_pages",
	.pre_handler = free_pages_pre,
};

static unsigned long lookup(const char *name)
{
	typedef unsigned long (*kln_t)(const char *);
	static kln_t kln;

	if (!kln) {
		struct kprobe kp = { .symbol_name = "kallsyms_lookup_name" };

		if (register_kprobe(&kp) < 0)
			return 0;
		kln = (kln_t)kp.addr;
		unregister_kprobe(&kp);
	}
	return kln(name);
}

static int worker(void *arg)
{
	struct tstate *t = arg;
	dma_addr_t handle;

	if (nthreads == 2) {
		atomic_inc(&arrive);
		while (atomic_read(&arrive) < 2)
			cpu_relax();
	}
	t->rc = p_create(__pa(t->region), t->order, 64, &handle);
	if (t->rc == 0)
		p_destroy(__pa(t->region), t->order);
	complete(&t->done);
	while (!kthread_should_stop())
		msleep(10);
	return 0;
}

static unsigned long blocks[MAX_BLOCKS];
static int nblocks;
static unsigned long run_start;	/* first block of the 2-block run */

static void free_blocks(void)
{
	int i;

	for (i = 0; i < nblocks; i++)
		free_pages(blocks[i], BLK_ORDER);
	nblocks = 0;
}

/* Allocate order-10 blocks until two of them are adjacent. */
static int find_regions(unsigned long *big, unsigned long *small, bool need_big)
{
	unsigned long sz = PAGE_SIZE << BLK_ORDER;
	int i, j;

	for (i = 0; i < MAX_BLOCKS; i++) {
		blocks[i] = __get_free_pages(GFP_KERNEL | __GFP_NOWARN, BLK_ORDER);
		if (!blocks[i])
			break;
		nblocks++;
		if (!need_big)
			break;
		for (j = 0; j < i; j++) {
			if (blocks[j] + sz == blocks[i] || blocks[i] + sz == blocks[j]) {
				run_start = min(blocks[i], blocks[j]);
				goto found;
			}
		}
	}
	if (!need_big && nblocks) {
		*small = blocks[0];
		return 0;
	}
	return -ENOMEM;
found:
	*big = run_start;
	for (i = 0; i < nblocks; i++) {
		if (blocks[i] != run_start && blocks[i] != run_start + sz) {
			*small = blocks[i];
			return 0;
		}
	}
	/* Need a third block for thread B. */
	if (nblocks < MAX_BLOCKS) {
		blocks[nblocks] = __get_free_pages(GFP_KERNEL, BLK_ORDER);
		if (blocks[nblocks]) {
			*small = blocks[nblocks++];
			return 0;
		}
	}
	return -ENOMEM;
}

static int __init discontig_race_init(void)
{
	unsigned long big = 0, small = 0;
	bool race = !strcmp(mode, "race");
	int i, ret;

	p_create = (create_fn)lookup("xen_create_contiguous_region");
	p_destroy = (destroy_fn)lookup("xen_destroy_contiguous_region");
	if (!p_create || !p_destroy) {
		pr_err("discontig_race: symbols not found\n");
		return -ENOENT;
	}

	if (race || order > BLK_ORDER)
		ret = find_regions(&big, &small, true);
	else
		ret = find_regions(&big, &small, false);
	if (ret) {
		pr_err("discontig_race: could not find regions (%d blocks)\n", nblocks);
		free_blocks();
		return ret;
	}

	memset(ts, 0, sizeof(ts));
	if (race) {
		nthreads = 2;
		ts[0] = (struct tstate){ .name = "A", .cpu = 0, .order = 11, .region = big };
		ts[1] = (struct tstate){ .name = "B", .cpu = 1, .order = 10, .region = small };
	} else {
		nthreads = 1;
		ts[0] = (struct tstate){ .name = "S", .cpu = 0, .order = order,
					 .region = order > BLK_ORDER ? big : small };
	}

	ret = register_kprobe(&kp_free);
	if (ret) {
		pr_err("discontig_race: kprobe free_pages failed %d\n", ret);
		free_blocks();
		return ret;
	}

	atomic_set(&arrive, 0);
	for (i = 0; i < nthreads; i++) {
		init_completion(&ts[i].done);
		ts[i].task = kthread_create(worker, &ts[i], "dcrace-%s", ts[i].name);
		if (IS_ERR(ts[i].task)) {
			ret = PTR_ERR(ts[i].task);
			while (i--)
				kthread_stop(ts[i].task);
			unregister_kprobe(&kp_free);
			free_blocks();
			return ret;
		}
		kthread_bind(ts[i].task, ts[i].cpu);
	}
	for (i = 0; i < nthreads; i++)
		wake_up_process(ts[i].task);
	for (i = 0; i < nthreads; i++)
		wait_for_completion(&ts[i].done);
	unregister_kprobe(&kp_free);
	for (i = 0; i < nthreads; i++)
		kthread_stop(ts[i].task);

	for (i = 0; i < nthreads; i++) {
		struct tstate *t = &ts[i];
		int k;

		pr_info("discontig_race: mode=%s thread=%s cpu=%d order=%u rc=%d frees=%d\n",
			mode, t->name, t->cpu, t->order, t->rc, t->nfree);
		for (k = 0; k < t->nfree; k++)
			pr_info("discontig_race:   thread=%s free_pages(order=%u)\n",
				t->name, t->free_order[k]);
	}

	if (race) {
		struct tstate *b = &ts[1];
		const char *res;

		if (b->nfree == 0)
			res = "NO_OVERLAP";	/* B saw A's array and skipped alloc */
		else if (b->free_order[0] == 0)
			res = "B_FIRST";	/* B installed first, A replaced it */
		else if (b->free_order[0] == 10 - 9)
			res = "B_LOST_RIGHT_ORDER";
		else
			res = "B_LOST_WRONG_ORDER";
		pr_info("discontig_race: RESULT %s (B allocated its array with order 1, freed with order %d)\n",
			res, b->nfree ? (int)b->free_order[0] : -1);
	}

	free_blocks();
	return 0;
}

static void __exit discontig_race_exit(void)
{
}

module_init(discontig_race_init);
module_exit(discontig_race_exit);
MODULE_LICENSE("GPL");
MODULE_DESCRIPTION("test: concurrent xen_create_contiguous_region() callers");
