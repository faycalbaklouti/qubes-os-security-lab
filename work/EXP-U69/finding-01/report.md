# xen-netback: a zerocopy completion can wake the dealloc thread of a queue that was already freed [sec:low]

When a net qube forwards packets from one qube to another, the RX kernel thread of the receiving vif completes the zerocopy packets of the sender. If the sender disconnects its vif while such a completion sits between its two statements, netback can free the queues of the sender before the completion calls `wake_up()`. The wake-up then writes to freed memory. With that gap held open by a test-only delay, the net qube oopses and panics, on bare-metal Qubes OS 4.3.2 and in a Xen test system. With the fix proposed here, the same delay causes nothing.

Security grounds. The attacker is the kernel of a compromised qube whose packets its net qube forwards to another qube. It controls its own traffic and the xenbus state of its frontend, so it can disconnect and reconnect its vif at will. The boundary crossed is qube to net qube kernel, for example sys-firewall. The precondition is that the net qube forwards between qubes: the default firewall drops such traffic, and the documented inter-qube rule allows it. The RX thread must also be preempted between two statements, which the attacker can't force. What was shown: on the shipped kernel these completions run in task context with preemption enabled, 20,000 of 20,000 on bare metal. With the gap widened by a test delay, the freed queue is written to and the net qube panics, on bare metal and in the test system, and the fix stops it. A crash without the test delay was not shown.

Under the Qubes rules the outcome seen is a crash of the net qube in an opt-in configuration, so this is not a QSB candidate. It belongs to the same class as XSA-544, a teardown race that lets a guest make the backend touch freed per-device memory. The Xen security team handled that one, so this report goes to them.

## Where it is

Byte-identical in Linux 6.18.68 (Qubes stable-6.18), 7.3.9 and the shipped 6.18.66-2:

- `xenvif_skb_zerocopy_complete()` (`drivers/net/xen-netback/interface.c`) does `atomic_dec(&queue->inflight_packets)` and then `wake_up(&queue->dealloc_wq)`. Its only caller is `xenvif_zerocopy_callback()` (`netback.c`).
- The dealloc thread (`xenvif_dealloc_kthread()`) exits once `kthread_stop()` was called and `inflight_packets` is zero, on any wake-up.
- Teardown: `xenvif_disconnect_queue()` stops the dealloc thread, then calls `netif_napi_del()`, which waits for a grace period, unbinds the IRQs and unmaps the rings. `backend_disconnect()` then waits for another grace period and calls `vfree(vif->queues)`.

## Why the grace periods don't cover it

After the decrement nothing keeps the queue alive. If the dealloc thread is woken in that gap, by another completion's wake-up or by `kthread_stop()`, it sees zero and exits, and the teardown frees `vif->queues` after its grace periods. Those grace periods protect completions that run in softirq, which is where local delivery (`ip_local_deliver_finish()` orphans the fragments) and the default firewall's drops free these packets. They don't protect a completion in a task: a packet forwarded to another vif is queued on that vif's RX queue with the sender's grant-mapped fragments still attached, and its RX thread frees it in `xenvif_rx_copy_flush()` -> `__skb_queue_purge()` with preemption enabled and no RCU read lock. Qubes kernels run with full preemption (`CONFIG_PREEMPT=y`, `PREEMPT_RCU`), so that thread can be preempted between the two statements for as long as the scheduler likes.

## Evidence

| Tier | Environment | Run | Result |
|---|---|---|---|
| Bare metal, stock code, trace only | bare-metal Qubes OS 4.3.2, Xen 4.19.6-9, KSM off, throwaway net qube on the shipped VM kernel 6.18.66-2 | kprobe with stack traces on `xenvif_zerocopy_callback()`, 20,000 1,400-byte UDP datagrams per phase | to the net qube itself: 20,000 in softirq. To another qube, default firewall: 20,000 in softirq. To another qube with the documented inter-qube rule: 20,000 in task context `vif4.0-q0-guest` (RX thread), preempt count 0 |
| Xen test system in a VM (not Qubes), three arms | KVM host (KSM off), Xen 4.19.6-9 from the R4.3 security-testing repository, PV dom0 running 6.18.68 plus the Qubes stable-6.18 patches with KFENCE, lockdep, DEBUG_LIST, DEBUG_OBJECTS, DEBUG_VM. Netback in dom0 routes between three PV guests | sender bursts 25 datagrams to each of two receivers, then unbinds and rebinds its own netfront, 30 cycles, test-only delay of 300 ms between the decrement and the wake-up in task context | stock module: 30 cycles, no report. Delay only: the freed queue is detected and written to at the first disconnect (`BUG: unable to handle page fault`, `Oops`, in `__wake_up` <- `xenvif_rx_copy_flush` <- `xenvif_kthread_guest_rx`). Delay and fix: 30 cycles, 1,829 delayed completions, no report. Delay only again: same oops at the third cycle. The proposed fix alone, no delay: 30 cycles, all bursts sent, no oops, BUG or WARNING |
| Bare metal, three arms | the bare-metal host as above, throwaway net qube on the shipped 6.18.66-2 kernel with only `xen-netback.ko` replaced by the test builds (6.18.66 plus the shipped XSA-546 patch plus the delay, and the same plus the fix) | same storm inside real qubes, documented inter-qube rule | delay only: `Oops: 0002` (a write) and `Kernel panic - not syncing: Fatal exception` in the first cycle, the net qube dies. Delay and fix: 30 cycles, 1,500 delayed completions, no report. Delay only again: same oops and panic in the first cycle |

A first lab run with a 10 ms delay (8 cycles, 2,597 delayed completions) hit nothing: the queue is freed only after the sender's last queue has drained and two grace periods have passed, so the window must outlast those. The real window is the preemption of the RX thread at that point, which has no fixed length.

## Fix (prototype, not submitted because Xen takes bug reports from us, not patches)

```diff
 void xenvif_skb_zerocopy_complete(struct xenvif_queue *queue)
 {
+	/* Once inflight_packets is zero the dealloc thread may exit and the
+	 * queue may be freed. The teardown waits for an RCU grace period
+	 * between stopping the dealloc thread and freeing the queue, so keep
+	 * the wake-up inside an RCU read-side critical section.
+	 */
+	rcu_read_lock();
 	atomic_dec(&queue->inflight_packets);
 
 	/* Wake the dealloc thread _after_ decrementing inflight_packets so
 	 * that if kthread_stop() has already been called, the dealloc thread
 	 * does not wait forever with nothing to wake it.
 	 */
 	wake_up(&queue->dealloc_wq);
+	rcu_read_unlock();
 }
```

Every path that frees the queues stops the dealloc thread and then passes a grace period before `vfree()`: `xenvif_disconnect_queue()` calls `netif_napi_del()` (which calls `synchronize_net()`) right after `kthread_stop()`, also on the error paths of `connect()` and `xenvif_connect_data()`, and `backend_disconnect()` adds its own `synchronize_net()`. So an RCU read-side section around the last two accesses is enough. Moving the wake-up before the decrement would let the dealloc thread miss the last decrement and hang `kthread_stop()`, which is why the code wakes after it. Holding a reference on the queue array, or copying fragments before queuing to another vif, would be a larger change on the fast path.

## Must keep working with the fix

Forwarding between qubes across repeated disconnects: with the fix and the 300 ms delay, 30 disconnect and reconnect cycles passed in the lab and on bare metal, and every burst after a rebind was sent without errors (1,500 of 1,500 datagrams on bare metal). Completions kept flowing in both directions, including the receivers' ICMP replies to the sender (1,829 in the lab, 1,500 on bare metal). The change touches only the zerocopy completion, so disk and PCI back ends are not involved.

## Not covered

- No crash on stock code without the delay. How often an unmodified net qube hits it depends on the RX thread being preempted at that point.
- Bridged vifs and a WireGuard net qube were not run. Source reading suggests both also complete in a task: the bridge path like the inter-qube rule, and WireGuard in its encryption worker.
- 7.3.9 was not run. The functions involved are byte-identical to 6.18.68.

Written with AI assistance: Gemini 4 Neon found the decrement-before-wake pattern by source review, and Claude Opus 5.5 traced the completion contexts on bare metal, built the lab, the test builds and the prototype fix, ran all arms and wrote this report.
