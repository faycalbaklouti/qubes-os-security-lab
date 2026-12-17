# PATCH-SPEC for EXP-U69-05 (for Claude patch writer)

Read `drivers/net/xen-netback/rx.c` (`xenvif_have_rx_work`, `xenvif_kthread_guest_rx`) and `drivers/net/xen-netback/interface.c` (`xenvif_disconnect_queue`).

## Required fix (in words)
- In `xenvif_have_rx_work()` (`drivers/net/xen-netback/rx.c:544`), only return true on `queue->vif->disabled` when `queue->id == 0`, OR in `xenvif_kthread_guest_rx()` (`:647-650`), let queues with `queue->id > 0` either break out of the loop as well (note: check `get_task_struct(task)` at `interface.c:740` — every queue's `task` already takes a reference for `kthread_stop_put()`, so exiting cleanly on `vif->disabled` after purging `rx_queue` is safe for all queues; `xenvif_carrier_off(vif)` still runs only on `queue->id == 0`).
- Verify `xenvif_start_xmit()` already drops packets when `vif->disabled` is true (`xenvif_schedulable()` returns false) and `xenvif_disconnect_queue()` handles an already-exited `queue->task` via `kthread_stop_put()`.
