# Sampling record (XV-011B), redone 2026-12-21T10:17:47.443Z
ledger_check.py (python3 ledger_check.py X44-<n> LEDGER.tsv): OK for all ten (0094 rows=4, 0095 rows=1, 0097 rows=15, 0098 rows=20, 0099 rows=13, 0100 rows=5, 0101 rows=7, 0102 rows=41, 0103 rows=12, 0104 rows=33).
Command: awk -F'\t' 'NR>1 && $7=="clean"{print $1}' LEDGER.tsv | shuf -n 3 --random-source=<(yes 011B); extra rows: same command on the clean rows minus the first draw.
Session spans (reviewer transcript) vs LEDGER.times:
0094 01:35:37-02:00:45, times 01:40:13-01:54:32, 4 distinct: spread
0095 01:35:40-02:04:06, 1 row 01:58:41: spread (single function)
0097 01:35:44-02:01:25, times 01:40:11-01:52:15, 15 distinct: spread
0098 01:35:48-01:58:40, times 01:41:37-01:53:27, 20 distinct: spread
0099 01:35:52-01:58:21, times 01:38:52-01:49:54, 13 distinct: spread
0100 01:35:55-01:44:21, times 01:38:25-01:41:26, 5 distinct 16-61 s apart: spread (and all 3 clean rows sampled)
0101 01:35:58-01:56:40, times 01:42:47-01:50:33, 7 distinct: spread
0102 01:36:02-01:49:42, times 01:38:51-01:46:11, only 7 distinct timestamps for 41 rows (batches 10,8,3,3,6,6,5): written in one go -> extra sample
0103 01:41:25-01:59:50, times 01:46:18-01:55:12, 12 distinct: spread
0104 01:41:28-02:09:06, times 01:47:00-02:01:47, 20 of 33 rows in four bursts 1 s apart (01:54:30-35, 01:56:44-47, 01:57:32-38, 02:01:44-47): written in one go for those rows -> extra sample
Samples:
0094: grant_to_pte_flags steal_linear_address (2 clean rows only)
0095: none (0 clean rows)
0097: gnttab_grow_table gnttab_prepare_for_transfer unmap_grant_ref
0098: gnttab_copy_claim_buf gnttab_copy_lock_domain do_grant_table_op
0099: gnttab_get_shared_frame_mfn gnttab_map_frame_begin gnttab_map_frame_end
0100: local_events_need_delivery local_event_delivery_enable arch_get_virq_type
0101: evtchn_2l_clear_pending evtchn_2l_init (2 clean rows only)
0102: double_evtchn_unlock clear_global_virq_handlers link_pirq_port
0103: evtchn_move_pirqs alloc_unbound_xen_event_channel evtchn_destroy_final
0104: evtchn_fifo_print_state evtchn_is_busy init_queue
XF44-0102 first: double_evtchn_unlock clear_global_virq_handlers link_pirq_port | extra: evtchn_bind_pirq evtchn_bind_vcpu evtchn_bind_virq
XF44-0104 first: evtchn_fifo_print_state evtchn_is_busy init_queue | extra: cleanup_control_block unmap_guest_page evtchn_port_unmask