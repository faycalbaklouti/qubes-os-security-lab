# xen-netback zerocopy completion can access freed queue memory on disconnect

An unprivileged qube can race zerocopy packet completion against a virtual network disconnect so that its net qube frees the queue array before the completion callback wakes the deallocation waitqueue. Under Qubes OS's default preemptible kernel configuration, that late wake-up touches unmapped vmalloc memory in the net qube, which panics the net qube or corrupts a reused vmalloc mapping.

Security grounds: any unprivileged qube controls both transmit zerocopy packets sent to its net qube and its own XenStore state node for the virtual interface. The race crosses the guest-to-NetVM Ring-0 kernel boundary in a default Qubes OS 4.3.2 or R4.4 install with `CONFIG_PREEMPT_RCU=y` and `CONFIG_PANIC_ON_OOPS=y`. This report rests on static source analysis of Linux 6.18.68 and 7.3.9. No live crash harness ran.

## Root cause

In `drivers/net/xen-netback/interface.c` (lines 59-68 on both 6.18.68 and 7.3.9), `xenvif_skb_zerocopy_complete()` decrements the inflight packet counter before waking the deallocation waitqueue.

When a guest sends a packet longer than 128 bytes to a local TCP or UDP socket in the net qube, the backend maps the fragment grants and increments the inflight packet count. Later, the net qube socket frees that packet in ordinary preemptible process context. In `net/core/skbuff.c` (line 7554), `skb_attempt_defer_free()` skips deferral for zerocopy packets, so the completion callback runs immediately without an RCU read lock.

If the scheduler preempts that task after `atomic_dec()` drops the inflight count to zero and before `wake_up()` runs, the deallocation kthread exits. `backend_disconnect()` in `drivers/net/xen-netback/xenbus.c` (lines 250-280) then returns from stopping that kthread and calls `synchronize_net()`. Under `CONFIG_PREEMPT_RCU=y`, `synchronize_net()` does not wait for ordinary process context outside an RCU read lock, so `vfree()` frees the queue array. When the preempted task resumes at line 67 of `interface.c`, `wake_up()` locks the waitqueue inside freed vmalloc memory.

## Affected versions

- Linux `v6.18.68` on Qubes `stable-6.18` (`bca48be27d32`)
- Linux `v7.3.9` on Qubes `main` (`869282ab7274`)
- Upstream `linux-next` (`3d13cb0c61f3`)

## Duplicate check

Absent from existing tracker advisories, submission records, and xenbits advisories through XSA-552.

Written with AI assistance: Gemini 4 Neon performed the static source audit of Linux 6.18.68 and 7.3.9 and verified Qubes kernel configuration without running a live crash test.
