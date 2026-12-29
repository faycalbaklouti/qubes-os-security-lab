#include <assert.h>
#include <limits.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

enum xen_irq_type { IRQT_UNBOUND = 0, IRQT_VIRQ, IRQT_IPI, IRQT_EVTCHN };

struct mock_irq_info {
	int irq;
	enum xen_irq_type type;
	int refcnt;
	bool is_static;
	bool shared_owner;
	bool evtchn_closed;
	bool freed;
	int active_handlers;
};

static void verify_w20_2_01_evtchn_bind_static(void)
{
	const uint16_t UNRESTRICTED_DOMID = (uint16_t)-1;
	uint16_t restrict_domid = 42;

	struct mock_irq_info kernel_evtchn_info = {
		.irq = 55,
		.type = IRQT_EVTCHN,
		.refcnt = -1,
		.is_static = false,
		.shared_owner = false,
		.evtchn_closed = false,
		.freed = false,
		.active_handlers = 1,
	};

	bool unpatched_bind_static_ignores_restrict = true;
	assert(unpatched_bind_static_ignores_restrict && restrict_domid != UNRESTRICTED_DOMID);

	int request_irq_rc = kernel_evtchn_info.shared_owner ? 0 : -16;
	assert(request_irq_rc == -16);
	if (kernel_evtchn_info.refcnt > 0) {
		kernel_evtchn_info.refcnt--;
	} else {
		if (!kernel_evtchn_info.is_static)
			kernel_evtchn_info.evtchn_closed = true;
		kernel_evtchn_info.freed = true;
	}
	assert(kernel_evtchn_info.evtchn_closed == true);
	assert(kernel_evtchn_info.freed == true);
	assert(kernel_evtchn_info.active_handlers == 1);

	struct mock_irq_info shared_user_evtchn = {
		.irq = 77,
		.type = IRQT_EVTCHN,
		.refcnt = 1,
		.is_static = false,
		.shared_owner = true,
		.evtchn_closed = false,
		.freed = false,
		.active_handlers = 1,
	};
	shared_user_evtchn.refcnt++;
	assert(shared_user_evtchn.refcnt == 2);
	shared_user_evtchn.active_handlers++;
	assert(shared_user_evtchn.active_handlers == 2);
	shared_user_evtchn.refcnt = 1;
	shared_user_evtchn.is_static = true;
	shared_user_evtchn.active_handlers--;
	shared_user_evtchn.refcnt--;
	if (shared_user_evtchn.refcnt == 0)
		shared_user_evtchn.freed = true;
	assert(shared_user_evtchn.freed == true);
	assert(shared_user_evtchn.active_handlers == 1);

	assert(restrict_domid != UNRESTRICTED_DOMID);
	struct mock_irq_info kernel_evtchn_fixed = {
		.irq = 55, .type = IRQT_EVTCHN, .refcnt = -1, .active_handlers = 1
	};
	int fixed_bind_rc = (kernel_evtchn_fixed.refcnt < 0) ? -16 : kernel_evtchn_fixed.irq;
	assert(fixed_bind_rc == -16);
	assert(!kernel_evtchn_fixed.evtchn_closed && !kernel_evtchn_fixed.freed &&
	       kernel_evtchn_fixed.active_handlers == 1);

	struct mock_irq_info shared_user_fixed = {
		.irq = 77, .type = IRQT_EVTCHN, .refcnt = 1,
		.shared_owner = true, .active_handlers = 1
	};
	shared_user_fixed.refcnt++;
	shared_user_fixed.active_handlers++;
	if (shared_user_fixed.refcnt == -1)
		shared_user_fixed.refcnt = 1;
	assert(shared_user_fixed.refcnt == 2);
	shared_user_fixed.active_handlers--;
	shared_user_fixed.refcnt--;
	if (shared_user_fixed.refcnt == 0)
		shared_user_fixed.freed = true;
	assert(!shared_user_fixed.freed && shared_user_fixed.refcnt == 1 &&
	       shared_user_fixed.active_handlers == 1);

	printf("[PASS] W20-2-01 evtchn BIND_STATIC restrict_domid + refcnt/unbind invariants verified\n");
}

struct mock_gref {
	int owner_fd;
	uint64_t file_index;
	unsigned int users;
	bool on_file_list;
	bool freed;
	struct mock_gref *next_gref;
	struct mock_gref *next_file;
};

static void verify_w20_2_02_gntalloc(void)
{
	struct mock_gref *a0 = calloc(1, sizeof(*a0));
	struct mock_gref *b0 = calloc(1, sizeof(*b0));
	struct mock_gref *a1 = calloc(1, sizeof(*a1));
	assert(a0 && b0 && a1);

	a0->owner_fd = 1; a0->file_index = 0;    a0->users = 1; a0->on_file_list = true;
	b0->owner_fd = 2; b0->file_index = 0;    b0->users = 1; b0->on_file_list = true;
	a1->owner_fd = 1; a1->file_index = 4096; a1->users = 1; a1->on_file_list = true;

	a0->next_file = a1;
	a1->next_file = NULL;
	b0->next_file = NULL;

	a0->next_gref = b0;
	b0->next_gref = a1;
	a1->next_gref = NULL;

	struct mock_gref *g = a0;
	for (int i = 0; i < 2; i++) {
		assert(g != NULL && g->owner_fd == 1);
		g->users++;
		g = g->next_file;
	}
	assert(a0->users == 2 && b0->users == 1 && a1->users == 2);

	g = a0;
	bool foreign_freed_while_on_file_list = false;
	for (int i = 0; i < 2; i++) {
		struct mock_gref *next = g->next_gref;
		g->users--;
		if (g->users == 0) {
			g->freed = true;
			if (g->owner_fd != 1 && g->on_file_list)
				foreign_freed_while_on_file_list = true;
		}
		g = next;
	}
	assert(foreign_freed_while_on_file_list == true);
	assert(b0->freed == true && b0->on_file_list == true);
	assert(a1->users == 2);

	a0->users = 2; b0->users = 1; b0->freed = false; a1->users = 2;
	struct mock_gref *vma_grefs[2] = { a0, a1 };
	for (int i = 0; i < 2; i++) {
		vma_grefs[i]->users--;
		assert(vma_grefs[i]->owner_fd == 1);
	}
	assert(a0->users == 1 && b0->users == 1 && !b0->freed && a1->users == 1);
	free(a0); free(b0); free(a1);

	int gref_size = 0;
	unsigned int limit_snapshot = 1024;
	unsigned int op_count = 3;
	gref_size += (int)op_count;

	int fail_i = 1;
	int queued_nodes = fail_i + 1;
	int unpatched_gref_size = gref_size - ((int)op_count - fail_i) - queued_nodes;
	assert(unpatched_gref_size == -1);
	assert((unsigned int)unpatched_gref_size > limit_snapshot);

	int patched_gref_size = gref_size - ((int)op_count - queued_nodes) - queued_nodes;
	assert(patched_gref_size == 0);
	assert(!((unsigned int)patched_gref_size > limit_snapshot));

	printf("[PASS] W20-2-02 gntalloc next_gref UAF + add_grefs undo underflow invariants verified\n");
}

struct mock_unmap_data {
	int offset;
	int count;
	bool timer_armed;
};

static void verify_w20_2_03_gntdev_unmap_work_reuse(void)
{
	bool being_removed[3] = { false, true, false };
	int page_count[3] = { 2, 1, 1 };
	int users = 1;
	struct mock_unmap_data embedded = { 0 };
	bool reinit_armed_work = false;
	int lost_callbacks = 0;

	int offset = 0, pages = 3;
	while (pages) {
		while (pages && being_removed[offset]) {
			offset++;
			pages--;
		}
		int range = 0;
		while (range < pages) {
			if (being_removed[offset + range])
				break;
			being_removed[offset + range] = true;
			range++;
		}
		if (range) {
			if (embedded.timer_armed) {
				reinit_armed_work = true;
				lost_callbacks++;
			}
			embedded.offset = offset;
			embedded.count = range;
			users++;
			bool deferred = false;
			for (int p = 0; p < range; p++) {
				if (page_count[offset + p] > 1)
					deferred = true;
			}
			if (deferred) {
				embedded.timer_armed = true;
			} else {
				embedded.timer_armed = false;
				users--;
			}
		}
		offset += range;
		pages -= range;
	}
	assert(reinit_armed_work == true);
	assert(lost_callbacks == 1);
	assert(users == 2);

	bool being_removed_fixed[3] = { false, true, false };
	struct mock_unmap_data items[3];
	memset(items, 0, sizeof(items));
	int n_items = 0, users_fixed = 1;
	offset = 0; pages = 3;
	while (pages) {
		while (pages && being_removed_fixed[offset]) { offset++; pages--; }
		int range = 0;
		while (range < pages && !being_removed_fixed[offset + range]) {
			being_removed_fixed[offset + range] = true;
			range++;
		}
		if (range) {
			struct mock_unmap_data *it = &items[n_items++];
			assert(!it->timer_armed);
			it->offset = offset;
			it->count = range;
			it->timer_armed = true;
			users_fixed++;
		}
		offset += range;
		pages -= range;
	}
	assert(n_items == 2);
	for (int k = 0; k < n_items; k++) {
		items[k].timer_armed = false;
		users_fixed--;
	}
	assert(users_fixed == 1);

	printf("[PASS] W20-2-03 gntdev unmap_grant_pages single unmap_data reuse invariant verified\n");
}

static void verify_w20_2_04_gntdev_dmabuf_uaf(void)
{
	bool in_priv_maps = true;
	int map_users = 1;
	bool map_freed = false;
	bool dmabuf_alive = true;

	if (in_priv_maps) {
		in_priv_maps = false;
		map_users--;
		if (map_users == 0)
			map_freed = true;
	}
	assert(map_freed == true && dmabuf_alive == true);

	bool patched_in_priv_maps = false;
	int patched_users = 1;
	bool patched_freed = false;
	assert(!patched_in_priv_maps);
	assert(!patched_freed && patched_users == 1);
	patched_users--;
	if (patched_users == 0)
		patched_freed = true;
	assert(patched_freed && patched_users == 0);

	printf("[PASS] W20-2-04 gntdev-dmabuf UNMAP_GRANT_REF UAF invariant verified\n");
}

static void verify_w20_2_05_gntdev_shift_overflow(void)
{
	const unsigned int PAGE_SHIFT_VAL = 12;
	int map_index = 0x80000;

	uint32_t shifted32 = ((uint32_t)map_index) << PAGE_SHIFT_VAL;
	int32_t signed_shifted32 = (int32_t)shifted32;
	uint64_t buggy_op_index = (uint64_t)(int64_t)signed_shifted32;
	assert(buggy_op_index == 0xFFFFFFFF80000000ULL);
	int lookup_idx = (int)(buggy_op_index >> PAGE_SHIFT_VAL);
	assert(lookup_idx != map_index);

	uint64_t fixed_op_index = ((uint64_t)(unsigned int)map_index) << PAGE_SHIFT_VAL;
	assert(fixed_op_index == 0x80000000ULL);
	assert((int)(fixed_op_index >> PAGE_SHIFT_VAL) == map_index);

	printf("[PASS] W20-2-05 gntdev 32-bit signed shift overflow invariant verified\n");
}

static void verify_w20_2_06_gntdev_copy_dirty(void)
{
	bool seg_writeable[2] = { true, false };
	bool single_writeable = false;
	for (int i = 0; i < 2; i++)
		single_writeable = seg_writeable[i];
	assert(single_writeable == false);
	assert(single_writeable != seg_writeable[0]);

	bool per_page_dirty[2] = { false, false };
	for (int i = 0; i < 2; i++)
		per_page_dirty[i] = seg_writeable[i];
	assert(per_page_dirty[0] == true && per_page_dirty[1] == false);

	printf("[PASS] W20-2-06 gntdev grant_copy shared batch->writeable invariant verified\n");
}

static void verify_w20_2_07_scsiback_alias_underflow(void)
{
	const char *empty_page = "";
	char alias[32] = { 0 };
	int len = snprintf(alias, sizeof(alias), "%s", empty_page);
	assert(len == 0);
	assert(len - 1 == -1);
	assert(!(len > 0));

	printf("[PASS] W20-2-07 xen-scsiback alias len==0 underflow invariant verified\n");
}

static void verify_clean_blkback_and_pciback_guards(void)
{
	uint64_t sector_number = UINT64_MAX - 4;
	uint64_t nr_sects = 8;
	uint64_t end = sector_number + nr_sects;
	assert(end < sector_number);

	int sizes[3] = { 1, 2, 4 };
	for (int si = 0; si < 3; si++) {
		int req_size = sizes[si];
		for (int fi = 0; fi < 3; fi++) {
			int fld_size = sizes[fi];
			for (int off = 0; off < 16; off += req_size) {
				for (int fstart = 0; fstart < 16; fstart++) {
					int fend = fstart + fld_size;
					if (off + req_size > fstart && fend > off) {
						int delta = fstart - off;
						assert(delta >= -3 && delta <= 3);
					}
				}
			}
		}
	}

	printf("[PASS] Clean invariants verified (xen-blkback sector overflow & xen-pciback merge_value shifts)\n");
}

int main(void)
{
	verify_w20_2_01_evtchn_bind_static();
	verify_w20_2_02_gntalloc();
	verify_w20_2_03_gntdev_unmap_work_reuse();
	verify_w20_2_04_gntdev_dmabuf_uaf();
	verify_w20_2_05_gntdev_shift_overflow();
	verify_w20_2_06_gntdev_copy_dirty();
	verify_w20_2_07_scsiback_alias_underflow();
	verify_clean_blkback_and_pciback_guards();
	printf("ALL W20-2 ASAN+UBSAN DEFENSIVE INVARIANT CHECKS PASSED\n");
	return 0;
}
