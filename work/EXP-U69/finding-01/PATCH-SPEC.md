# PATCH-SPEC for EXP-U69-01 (for Claude patch writer)

Do not copy prose blindly; read `drivers/net/xen-netback/interface.c` and `drivers/net/xen-netback/netback.c` in full first.

## Owner and invariant
`struct xenvif_queue` (owned by `vif->queues`, freed by `vfree()` in `backend_disconnect()` and `connect():err`) must remain alive until `xenvif_skb_zerocopy_complete()` has finished `wake_up(&queue->dealloc_wq)`.

## Required fix (in words)
Option 1 (smallest, cleanest, matches standard Linux waitqueue-teardown synchronization):
- In `xenvif_skb_zerocopy_complete()` (`drivers/net/xen-netback/interface.c:59-68`), acquire `queue->dealloc_wq.lock` with `spin_lock_irqsave()`, perform `atomic_dec(&queue->inflight_packets)` (or check whether `atomic_dec_and_test` / unconditional wake is needed because normal non-teardown packets also need to wake `dealloc_task` to unmap `dealloc_ring`), call `wake_up_locked(&queue->dealloc_wq)` while still holding `queue->dealloc_wq.lock`, and then release the lock.
- In `xenvif_dealloc_kthread()` (`drivers/net/xen-netback/netback.c:1609-1629`), right before returning `0` after the main loop and final `xenvif_tx_dealloc_action(queue)`, take and immediately release `queue->dealloc_wq.lock` with `spin_lock_irq()` / `spin_unlock_irq()`. That empty lock/unlock pair acts as a barrier ensuring any in-flight `xenvif_skb_zerocopy_complete()` that decremented `inflight_packets` to zero has finished `wake_up_locked()` and dropped `dealloc_wq.lock` before `xenvif_dealloc_kthread()` exits and `kthread_stop()` returns.
- Note on ordering: keep `atomic_dec_return` or `smp_mb__before_atomic()` so `dealloc_prod++` in `xenvif_zerocopy_callback()` is also visible on non-x86 architectures before `inflight_packets` hits zero.

Option 2 (alternative):
- Wrap both `atomic_dec(&queue->inflight_packets)` and `wake_up(&queue->dealloc_wq)` in `rcu_read_lock()` / `rcu_read_unlock()` inside `xenvif_skb_zerocopy_complete()`, because both `backend_disconnect()` (`xenbus.c:268`) and `connect():err` (`xenbus.c:845`) already call `synchronize_net()` before `vfree(vif->queues)`. Verify that no path frees `vif->queues` without calling `synchronize_net()` first (also check `xenvif_free()` at `interface.c:842-856`, where `unregister_netdev()` runs first and `backend_disconnect()` has already freed `queues`).

Option 1 is stronger because it does not rely on callers remembering `synchronize_net()` and guarantees `queue->dealloc_wq` is quiescent before `kthread_stop(queue->dealloc_task)` even returns.

## Must-keep-working checks
- Normal TCP and UDP traffic (single-queue and multi-queue) through `sys-firewall`, `sys-net`, and `sys-whonix`.
- Normal guest shutdown, restart, and live vif reconnect / queue-count changes without stalling `kthread_stop(queue->dealloc_task)`.
- Lockdep clean under `CONFIG_PROVE_LOCKING=y` (note `xenvif_zerocopy_callback` can run in hardirq/softirq or process context, so use `spin_lock_irqsave` in `xenvif_skb_zerocopy_complete` and `spin_lock_irq` in `xenvif_dealloc_kthread`).
