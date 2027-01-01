// SPDX-License-Identifier: GPL-2.0 AND MIT

#include <kunit/test.h>

#include "xe_device.h"
#include "xe_gt_sriov_pf.h"
#include "xe_gt_sriov_pf_migration.h"
#include "xe_kunit_helpers.h"
#include "xe_sriov_packet.h"

#define TEST_VF		VFID(1)
#define TEST_RING_SIZE	4

static void free_ring_packet(void *packet)
{
	xe_sriov_packet_free(packet);
}

static void ring_cleanup(void *ring)
{
	ptr_ring_cleanup(ring, free_ring_packet);
}

/* keep the VF workers queued, but never run, so that the tests drive the state machine */
struct held_wq {
	struct xe_gt *gt;
	struct workqueue_struct *wq;
	struct workqueue_struct *orig_wq;
	struct work_struct blocker;
	struct completion started;
	struct completion release;
};

static void held_wq_blocker(struct work_struct *work)
{
	struct held_wq *held = container_of(work, struct held_wq, blocker);

	complete(&held->started);
	wait_for_completion(&held->release);
}

static void held_wq_cleanup(void *arg)
{
	struct held_wq *held = arg;

	cancel_work_sync(&held->gt->sriov.pf.control.worker);
	complete_all(&held->release);
	destroy_workqueue(held->wq);
	gt_to_xe(held->gt)->sriov.wq = held->orig_wq;
}

static void hold_workers(struct kunit *test, struct xe_gt *gt)
{
	struct xe_device *xe = gt_to_xe(gt);
	struct held_wq *held;

	held = kunit_kzalloc(test, sizeof(*held), GFP_KERNEL);
	KUNIT_ASSERT_NOT_NULL(test, held);
	held->gt = gt;
	held->orig_wq = xe->sriov.wq;
	held->wq = alloc_ordered_workqueue("pf-control-test", 0);
	KUNIT_ASSERT_NOT_NULL(test, held->wq);
	INIT_WORK(&held->blocker, held_wq_blocker);
	init_completion(&held->started);
	init_completion(&held->release);
	xe->sriov.wq = held->wq;
	KUNIT_ASSERT_EQ(test, 0, kunit_add_action_or_reset(test, held_wq_cleanup, held));

	queue_work(held->wq, &held->blocker);
	KUNIT_ASSERT_NE(test, 0, wait_for_completion_timeout(&held->started, 5 * HZ));
}

static int pf_control_test_init(struct kunit *test)
{
	struct ptr_ring *ring;
	struct xe_gt *gt;

	xe_kunit_helper_xe_pf_test_init(test);

	gt = xe_root_mmio_gt(test->priv);
	KUNIT_ASSERT_NOT_ERR_OR_NULL(test, gt);

	/* the migration rings are not set up for the fake GuC, do it here */
	ring = &gt->sriov.pf.vfs[TEST_VF].migration.ring;
	KUNIT_ASSERT_EQ(test, 0, ptr_ring_init(ring, TEST_RING_SIZE, GFP_KERNEL));
	KUNIT_ASSERT_EQ(test, 0, kunit_add_action_or_reset(test, ring_cleanup, ring));

	hold_workers(test, gt);

	test->priv = gt;
	return 0;
}

static void pause_wait_guc_does_not_requeue(struct kunit *test)
{
	struct xe_gt *gt = test->priv;
	const u32 pause_done[] = {
		FIELD_PREP(GUC_HXG_MSG_0_ORIGIN, GUC_HXG_ORIGIN_GUC) |
		FIELD_PREP(GUC_HXG_MSG_0_TYPE, GUC_HXG_TYPE_EVENT) |
		FIELD_PREP(GUC_HXG_EVENT_MSG_0_ACTION, GUC_ACTION_GUC2PF_VF_STATE_NOTIFY),
		FIELD_PREP(GUC2PF_VF_STATE_NOTIFY_EVENT_MSG_1_VFID, TEST_VF),
		FIELD_PREP(GUC2PF_VF_STATE_NOTIFY_EVENT_MSG_2_EVENT, GUC_PF_NOTIFY_VF_PAUSE_DONE),
	};

	KUNIT_ASSERT_TRUE(test, pf_enter_vf_state(gt, TEST_VF, XE_GT_SRIOV_STATE_PAUSE_WIP));
	KUNIT_ASSERT_TRUE(test, pf_enter_vf_wip(gt, TEST_VF));
	pf_enter_pause_wait_guc(gt, TEST_VF);

	/* the VF is not queued again, the G2H handler does that when the GuC reports PAUSE_DONE */
	KUNIT_EXPECT_FALSE(test, pf_process_vf_state_machine(gt, TEST_VF));
	KUNIT_EXPECT_FALSE(test, work_pending(&gt->sriov.pf.control.worker));

	KUNIT_ASSERT_EQ(test, 0, xe_gt_sriov_pf_control_process_guc2pf(gt, pause_done,
								       ARRAY_SIZE(pause_done)));
	KUNIT_EXPECT_TRUE(test, work_pending(&gt->sriov.pf.control.worker));
	KUNIT_EXPECT_TRUE(test, pf_process_vf_state_machine(gt, TEST_VF));
	KUNIT_EXPECT_TRUE(test, pf_check_vf_state(gt, TEST_VF, XE_GT_SRIOV_STATE_PAUSED));
}

static int count_wakeup(struct wait_queue_entry *wq_entry, unsigned int mode, int sync, void *key)
{
	(*(unsigned int *)wq_entry->private)++;
	return 0;
}

/* a reader of the save data that waits for something to happen, and counts when it is woken up */
static void watch_reader(struct kunit *test, struct wait_queue_entry *reader, unsigned int *wakeups)
{
	struct xe_gt *gt = test->priv;
	struct wait_queue_head *wq = xe_sriov_pf_migration_waitqueue(gt_to_xe(gt), TEST_VF);

	init_waitqueue_func_entry(reader, count_wakeup);
	reader->private = wakeups;
	add_wait_queue(wq, reader);
}

static void unwatch_reader(struct kunit *test, struct wait_queue_entry *reader)
{
	struct xe_gt *gt = test->priv;
	struct wait_queue_head *wq = xe_sriov_pf_migration_waitqueue(gt_to_xe(gt), TEST_VF);

	remove_wait_queue(wq, reader);
}

static void start_save(struct kunit *test, enum xe_gt_sriov_control_bits data_state)
{
	struct xe_gt *gt = test->priv;

	KUNIT_ASSERT_TRUE(test, pf_enter_vf_state(gt, TEST_VF, XE_GT_SRIOV_STATE_SAVE_WIP));
	KUNIT_ASSERT_TRUE(test, pf_enter_vf_wip(gt, TEST_VF));
	if (data_state)
		KUNIT_ASSERT_TRUE(test, pf_enter_vf_state(gt, TEST_VF, data_state));
}

static void expect_reader_fails(struct kunit *test)
{
	struct xe_gt *gt = test->priv;
	struct xe_sriov_packet *data;

	KUNIT_EXPECT_TRUE(test, xe_gt_sriov_pf_control_check_save_failed(gt, TEST_VF));

	data = xe_gt_sriov_pf_migration_save_consume(gt, TEST_VF);
	KUNIT_EXPECT_TRUE(test, IS_ERR_OR_NULL(data));
	KUNIT_EXPECT_EQ(test, -EIO, PTR_ERR_OR_ZERO(data));
}

static void save_interrupted_by_flr_fails_reader(struct kunit *test)
{
	struct xe_gt *gt = test->priv;
	struct wait_queue_entry reader;
	unsigned int wakeups = 0;

	/* a save that is still producing data when the VF gets reset */
	start_save(test, XE_GT_SRIOV_STATE_SAVE_PROCESS_DATA);

	watch_reader(test, &reader, &wakeups);
	pf_enter_vf_ready(gt, TEST_VF);
	unwatch_reader(test, &reader);

	KUNIT_EXPECT_EQ(test, 1, wakeups);
	expect_reader_fails(test);
}

static void save_interrupted_while_waiting_for_space_fails_reader(struct kunit *test)
{
	struct xe_gt *gt = test->priv;
	struct wait_queue_entry reader;
	unsigned int wakeups = 0;

	/* the ring is full, and the worker waits for the reader to take from it */
	start_save(test, XE_GT_SRIOV_STATE_SAVE_WAIT_DATA);

	watch_reader(test, &reader, &wakeups);
	pf_enter_vf_ready(gt, TEST_VF);
	unwatch_reader(test, &reader);

	KUNIT_EXPECT_EQ(test, 1, wakeups);
	expect_reader_fails(test);
	KUNIT_EXPECT_FALSE(test, pf_check_vf_state(gt, TEST_VF, XE_GT_SRIOV_STATE_SAVE_WAIT_DATA));
}

static void save_interrupted_between_data_states_fails_reader(struct kunit *test)
{
	struct xe_gt *gt = test->priv;
	struct wait_queue_entry reader;
	unsigned int wakeups = 0;

	/* the consumer cleared WAIT_DATA and did not set PROCESS_DATA yet */
	start_save(test, 0);

	watch_reader(test, &reader, &wakeups);
	pf_enter_vf_ready(gt, TEST_VF);
	unwatch_reader(test, &reader);

	KUNIT_EXPECT_EQ(test, 1, wakeups);
	expect_reader_fails(test);
}

static void save_interrupted_with_unread_data_fails_reader(struct kunit *test)
{
	struct xe_gt *gt = test->priv;
	struct xe_sriov_packet *data;

	/* all the data was produced, and the reader did not take it all yet */
	start_save(test, XE_GT_SRIOV_STATE_SAVE_DATA_DONE);
	data = xe_sriov_packet_alloc(gt_to_xe(gt));
	KUNIT_ASSERT_NOT_NULL(test, data);
	KUNIT_ASSERT_EQ(test, 0, ptr_ring_produce(&gt->sriov.pf.vfs[TEST_VF].migration.ring,
						  data));

	pf_enter_vf_ready(gt, TEST_VF);

	/* this is neither the data nor the end of it */
	KUNIT_EXPECT_TRUE(test, xe_gt_sriov_pf_migration_ring_empty(gt, TEST_VF));
	expect_reader_fails(test);
}

static void save_failure_stays_after_another_reset(struct kunit *test)
{
	struct xe_gt *gt = test->priv;
	struct wait_queue_entry reader;
	unsigned int wakeups = 0;

	start_save(test, XE_GT_SRIOV_STATE_SAVE_PROCESS_DATA);
	pf_enter_vf_ready(gt, TEST_VF);

	/* the VF is reset again before the reader that was woken up looks */
	watch_reader(test, &reader, &wakeups);
	pf_enter_vf_ready(gt, TEST_VF);
	unwatch_reader(test, &reader);

	KUNIT_EXPECT_EQ(test, 0, wakeups);
	expect_reader_fails(test);
}

static void finished_save_is_not_a_failure(struct kunit *test)
{
	struct xe_gt *gt = test->priv;
	struct wait_queue_entry reader;
	unsigned int wakeups = 0;

	start_save(test, XE_GT_SRIOV_STATE_SAVE_DATA_DONE);
	KUNIT_ASSERT_TRUE(test, pf_enter_vf_state(gt, TEST_VF, XE_GT_SRIOV_STATE_PAUSED));

	/* no more data: the reader gets the end of it, not an error */
	KUNIT_EXPECT_NULL(test, xe_gt_sriov_pf_migration_save_consume(gt, TEST_VF));

	watch_reader(test, &reader, &wakeups);
	KUNIT_EXPECT_EQ(test, 0, xe_gt_sriov_pf_control_finish_save_vf(gt, TEST_VF));
	unwatch_reader(test, &reader);

	KUNIT_EXPECT_EQ(test, 0, wakeups);
	KUNIT_EXPECT_TRUE(test, pf_check_vf_state(gt, TEST_VF, XE_GT_SRIOV_STATE_SAVED));
	KUNIT_EXPECT_FALSE(test, pf_check_vf_state(gt, TEST_VF, XE_GT_SRIOV_STATE_SAVE_WIP));
	KUNIT_EXPECT_FALSE(test, xe_gt_sriov_pf_control_check_save_failed(gt, TEST_VF));
}

static void produce_packet(struct kunit *test)
{
	struct xe_gt *gt = test->priv;
	struct xe_sriov_packet *data = xe_sriov_packet_alloc(gt_to_xe(gt));

	KUNIT_ASSERT_NOT_NULL(test, data);
	KUNIT_ASSERT_EQ(test, 0, ptr_ring_produce(&gt->sriov.pf.vfs[TEST_VF].migration.ring, data));
}

static void save_consumer_resumed_after_abort_does_not_requeue(struct kunit *test)
{
	struct xe_gt *gt = test->priv;

	/* the ring was full, and the consumer took a packet from it */
	start_save(test, XE_GT_SRIOV_STATE_SAVE_WAIT_DATA);

	/* the VF is reset before the consumer tells the worker that there is space */
	pf_enter_vf_ready(gt, TEST_VF);

	KUNIT_EXPECT_EQ(test, -EIO, xe_gt_sriov_pf_control_process_save_data(gt, TEST_VF));
	KUNIT_EXPECT_FALSE(test, pf_check_vf_state(gt, TEST_VF,
						   XE_GT_SRIOV_STATE_SAVE_PROCESS_DATA));
	KUNIT_EXPECT_FALSE(test, work_pending(&gt->sriov.pf.control.worker));
	KUNIT_EXPECT_FALSE(test, pf_process_vf_state_machine(gt, TEST_VF));
	KUNIT_EXPECT_TRUE(test, xe_gt_sriov_pf_control_check_save_failed(gt, TEST_VF));
}

static void save_abort_after_consumer_handoff_drops_the_work(struct kunit *test)
{
	struct xe_gt *gt = test->priv;

	start_save(test, XE_GT_SRIOV_STATE_SAVE_WAIT_DATA);

	/* this time the consumer is first, and the worker is queued again */
	KUNIT_ASSERT_EQ(test, 0, xe_gt_sriov_pf_control_process_save_data(gt, TEST_VF));
	KUNIT_EXPECT_TRUE(test, pf_check_vf_state(gt, TEST_VF,
						  XE_GT_SRIOV_STATE_SAVE_PROCESS_DATA));
	KUNIT_EXPECT_TRUE(test, work_pending(&gt->sriov.pf.control.worker));

	pf_enter_vf_ready(gt, TEST_VF);

	/* the work that was queued finds nothing to do */
	KUNIT_EXPECT_FALSE(test, pf_check_vf_state(gt, TEST_VF,
						   XE_GT_SRIOV_STATE_SAVE_PROCESS_DATA));
	KUNIT_EXPECT_FALSE(test, pf_process_vf_state_machine(gt, TEST_VF));
	KUNIT_EXPECT_TRUE(test, xe_gt_sriov_pf_control_check_save_failed(gt, TEST_VF));
}

static void save_read_after_abort_gets_no_packet(struct kunit *test)
{
	struct xe_gt *gt = test->priv;
	struct xe_sriov_packet *data;

	start_save(test, XE_GT_SRIOV_STATE_SAVE_PROCESS_DATA);
	pf_enter_vf_ready(gt, TEST_VF);

	/* a packet that the worker was still producing when the save was aborted */
	produce_packet(test);
	KUNIT_ASSERT_FALSE(test, xe_gt_sriov_pf_migration_ring_empty(gt, TEST_VF));

	/* the reader does not get it, and does not queue the worker for it */
	data = xe_gt_sriov_pf_migration_save_consume(gt, TEST_VF);
	KUNIT_EXPECT_EQ(test, -EIO, PTR_ERR_OR_ZERO(data));
	KUNIT_EXPECT_FALSE(test, work_pending(&gt->sriov.pf.control.worker));
	KUNIT_EXPECT_TRUE(test, xe_gt_sriov_pf_migration_ring_empty(gt, TEST_VF));
}

static void save_finished_after_abort_fails(struct kunit *test)
{
	struct xe_gt *gt = test->priv;

	/* all the data was produced, and the VF is reset before the save is finished */
	start_save(test, XE_GT_SRIOV_STATE_SAVE_DATA_DONE);
	KUNIT_ASSERT_TRUE(test, pf_enter_vf_state(gt, TEST_VF, XE_GT_SRIOV_STATE_PAUSED));
	pf_enter_vf_ready(gt, TEST_VF);

	KUNIT_EXPECT_EQ(test, -EIO, xe_gt_sriov_pf_control_finish_save_vf(gt, TEST_VF));
	KUNIT_EXPECT_FALSE(test, pf_check_vf_state(gt, TEST_VF, XE_GT_SRIOV_STATE_SAVED));
	KUNIT_EXPECT_TRUE(test, xe_gt_sriov_pf_control_check_save_failed(gt, TEST_VF));
}

/* old tip: the lock section of the old pf_enter_vf_saved(), which left SAVE_WIP set */
static bool pf_commit_vf_saved(struct xe_gt *gt, unsigned int vfid)
{
	struct xe_gt_sriov_pf_control *pfc = &gt->sriov.pf.control;
	bool saved;

	spin_lock(&pfc->save_lock);
	saved = pf_check_vf_state(gt, vfid, XE_GT_SRIOV_STATE_SAVE_WIP) &&
		pf_exit_vf_state(gt, vfid, XE_GT_SRIOV_STATE_SAVE_DATA_DONE);
	if (saved && !pf_enter_vf_state(gt, vfid, XE_GT_SRIOV_STATE_SAVED))
		pf_enter_vf_state_machine_bug(gt, vfid);
	spin_unlock(&pfc->save_lock);

	return saved;
}

static void save_reset_right_after_finish_keeps_the_save_saved(struct kunit *test)
{
	struct xe_gt *gt = test->priv;
	struct wait_queue_entry reader;
	unsigned int wakeups = 0;

	/* all the data was produced and taken, and finishing the save records the outcome */
	start_save(test, XE_GT_SRIOV_STATE_SAVE_DATA_DONE);
	KUNIT_ASSERT_TRUE(test, pf_enter_vf_state(gt, TEST_VF, XE_GT_SRIOV_STATE_PAUSED));
	KUNIT_ASSERT_TRUE(test, pf_commit_vf_saved(gt, TEST_VF));

	/* the VF is reset before finishing is done with it: the save stays saved, not aborted */
	watch_reader(test, &reader, &wakeups);
	pf_enter_vf_ready(gt, TEST_VF);
	unwatch_reader(test, &reader);

	KUNIT_EXPECT_EQ(test, 0, wakeups);
	KUNIT_EXPECT_FALSE(test, pf_check_vf_state(gt, TEST_VF, XE_GT_SRIOV_STATE_SAVE_WIP));
	KUNIT_EXPECT_FALSE(test, xe_gt_sriov_pf_control_check_save_failed(gt, TEST_VF));
}

static struct kunit_case pf_control_test_cases[] = {
	KUNIT_CASE(pause_wait_guc_does_not_requeue),
	KUNIT_CASE(save_interrupted_by_flr_fails_reader),
	KUNIT_CASE(save_interrupted_while_waiting_for_space_fails_reader),
	KUNIT_CASE(save_interrupted_between_data_states_fails_reader),
	KUNIT_CASE(save_interrupted_with_unread_data_fails_reader),
	KUNIT_CASE(save_failure_stays_after_another_reset),
	KUNIT_CASE(finished_save_is_not_a_failure),
	KUNIT_CASE(save_consumer_resumed_after_abort_does_not_requeue),
	KUNIT_CASE(save_abort_after_consumer_handoff_drops_the_work),
	KUNIT_CASE(save_read_after_abort_gets_no_packet),
	KUNIT_CASE(save_finished_after_abort_fails),
	KUNIT_CASE(save_reset_right_after_finish_keeps_the_save_saved),
	{}
};

static struct kunit_suite pf_control_suite = {
	.name = "pf_control",
	.test_cases = pf_control_test_cases,
	.init = pf_control_test_init,
};

kunit_test_suite(pf_control_suite);
