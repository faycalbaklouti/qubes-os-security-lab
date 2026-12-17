# xen-netback: after a frontend is disabled, the RX threads of its other queues spin at full CPU [bug:low]

When a frontend sends a malformed transmit request, netback disables the vif. Only queue 0 handles that by stopping, while the RX kernel thread of every other queue keeps finding "work" and loops without sleeping until the frontend disconnects. A qube can do this to its own vif in its net qube and keep one net qube vCPU busy per extra queue. This costs CPU time for every other qube behind that net qube, and it is a denial of service only, so it stays in the tracker.

## Where it is

Identical in Linux 6.18.68, 7.3.9 and the shipped 6.18.66-2 (`drivers/net/xen-netback/rx.c`):

- `xenvif_have_rx_work()` returns true whenever `queue->vif->disabled` is set, for every queue.
- `xenvif_kthread_guest_rx()` acts on `disabled` only for `queue->id == 0` (carrier off, then it leaves the loop). Any other queue returns from `xenvif_wait_for_rx_work()` at once, finds nothing to do, calls `cond_resched()` and repeats.

The flag comes from the XSA-90 fix, which moved the disabling into the RX thread of queue 0. Multi-queue support then made the wake-up condition true for every queue.

A queue thread must be awake, or sleeping with a timeout, when the flag is set. A later notification doesn't reach it, because queue 0 disables all the IRQs of the vif when it turns the carrier off. In practice that means traffic is on its way to the guest at that moment, which a qube can arrange by starting a download.

## What was run

Xen test system in a VM (not Qubes): Xen 4.19.6-9, PV dom0 running Linux 6.18.68 with the qubes-linux-kernel stable-6.18 patches and netback in dom0. The hostile guest has two queues and loads a test module that queues one transmit request crossing a page boundary on queue 0, which netback treats as fatal. dom0 sends UDP to the guest on 16 ports during the test. CPU time of each netback thread of that vif is read from `/proc` over 10 s after the error. A second, well-behaved guest is pinged before and after.

| Arm | netback | Error logged | RX thread of queue 1, 10 s | Other guest, 5 pings before / after |
|---|---|---|---|---|
| 1 | stock | `Cross page boundary ... fatal error; disabling device` | 1,006 ticks (one CPU fully busy) | 5/5, 5/5 |
| 2 | fix below | same | 0 ticks | 5/5, 5/5 |
| 3 | stock again | same | 1,006 ticks | 5/5, 5/5 |

A first run without traffic toward the guest showed 0 ticks on stock as well: the RX notification sent after the error never reached the thread, as described above.

## Fix (test-only prototype)

```diff
 		(test_kthread && kthread_should_stop()) ||
-		queue->vif->disabled;
+		(queue->vif->disabled && queue->id == 0);
 }
```

With it, only the thread that acts on the flag wakes for it, and the other queues sleep until there is work or the frontend disconnects. The vif stays disabled either way. Not checked: whether maintainers would rather stop the other threads instead.

Written with AI assistance: Gemini 4 Neon found the loop by source review, and Claude Opus 5.5 wrote the test module and the fix, ran the three arms in the test system and wrote this note.
