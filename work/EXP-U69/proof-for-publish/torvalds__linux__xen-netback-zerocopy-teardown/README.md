# xen-netback: zerocopy completion after the queue is freed (proof)

A net qube that forwards packets from one qube to another completes the zerocopy packets of the sender in the RX kernel thread of the receiving vif. The completion drops the in-flight count and only then wakes the dealloc thread of the queue. If the vif of the sender is torn down in between, the queue memory can be freed before the wake-up, which then writes to freed memory. This page shows where the completion runs on the shipped kernel. It also shows what happens when the gap between the two statements is held open by a test-only delay, with and without the proposed fix.

## Results

| Run | Where | Netback code | Gap held open | Outcome |
|---|---|---|---|---|
| Completion context, local delivery | bare-metal Qubes OS 4.3.2, shipped VM kernel 6.18.66-2 | shipped | no | 20,000 of 20,000 completions in softirq |
| Completion context, to another qube, default firewall | same | shipped | no | 20,000 of 20,000 in softirq |
| Completion context, to another qube, inter-qube rule | same | shipped | no | 20,000 of 20,000 in the receiver's RX thread (task context, preempt count 0) |
| Lab arm 0 | Xen test system in a VM, Linux 6.18.68 + Qubes patches | stock | no | 30 disconnect cycles, no report |
| Lab arm 1 | same | delay only | 300 ms | freed queue detected and written to at the first disconnect: `BUG: unable to handle page fault`, `Oops` |
| Lab arm 2 | same | delay + fix | 300 ms | 30 cycles, 1,829 delayed completions, no report |
| Lab arm 3 | same | delay only (fix reverted) | 300 ms | freed queue at the third cycle, same oops |
| Lab arm 4 | same | the proposed fix alone | no | 30 cycles, all 1,500 datagrams sent, no oops, BUG or WARNING with lockdep on |
| Bare-metal arm 1 | bare-metal Qubes OS 4.3.2, throwaway net qube, 6.18.66-2 with the test netback | delay only | 300 ms | freed queue written to in the first cycle: `Oops: 0002`, `Kernel panic - not syncing: Fatal exception` (the net qube died) |
| Bare-metal arm 2 | same | delay + fix | 300 ms | 30 cycles, 1,500 delayed completions, all 1,500 datagrams sent, no report |
| Bare-metal arm 3 | same | delay only (fix reverted) | 300 ms | freed queue in the first cycle, same oops and panic |

The decisive lines of bare-metal arm 1, from the net qube's console:

```
xen_netback:xenvif_test_widen: exp-u69: queue ffffc900020f5000 unmapped before its dealloc wake-up
BUG: unable to handle page fault for address: ffffc90002103a90
Oops: Oops: 0002 [#1] SMP NOPTI
RIP: 0010:__raw_spin_lock_irqsave+0x1e/0x40
 __wake_up+0x21/0x60
 xenvif_rx_copy_flush+0xdf/0x160 [xen_netback]
 xenvif_kthread_guest_rx+0x1ee/0x380 [xen_netback]
Kernel panic - not syncing: Fatal exception
```

Lines starting `exp-u69:` come from the detector in the test build. After the delay it checks whether the page of the queue is still mapped and prints this line if not. Then it calls `wake_up()` as the real code does, and the page fault that follows is that real call. The delay runs only in task context (`preemptible()`), where a real preemption could stop the thread, and the fix arm uses exactly the same delay and detector.

## What this shows and what it doesn't

- On the shipped code the completion runs where a preemption can stop it. If it is stopped there long enough, the net qube writes to freed memory and panics. The fix (an RCU read-side section around the decrement and the wake-up) keeps the queue alive past the wake-up because every teardown path already waits for a grace period before freeing it.
- It doesn't show a crash of unmodified code: without the delay the gap is two statements, and 30 lab cycles on the stock module hit nothing.
- The configuration is opt-in: the default Qubes firewall drops traffic between qubes in the net qube, so those packets complete in softirq, which the teardown already waits for. The documented rule for networking between two qubes (`nft add rule ip qubes custom-forward ...`) enables the exposed path.
- Not run: bridged vifs and a WireGuard net qube, which by source reading also complete in a task. Linux 7.3.9 was not run either. The functions are byte-identical to 6.18.68.

## Environments

- Bare metal: Qubes OS 4.3.2, `xen-hypervisor-4.19.6-9.fc41`, dom0 kernel 6.18.66-2, KSM off. All test qubes were throwaway AppVMs from `fedora-44-xfce`: a net qube with no uplink (`net-qube`), a sender and two receivers. Only the net qube loaded the test `xen-netback.ko`. It was built against the `kernel-devel` of that package from Linux 6.18.66, the XSA-546 patch that 6.18.66-2 ships and the test patch. The XSA-546 patch is the only netback change in that package. The qubes were removed afterwards.
- Xen test system in a VM, not a Qubes system: Xen 4.19.6-9 from the R4.3 security-testing repository, booted in QEMU/KVM with KSM off on the host. dom0 is PV and runs Linux 6.18.68 with all qubes-linux-kernel stable-6.18 patches. It is built with full preemption and KFENCE, lockdep, DEBUG_LIST, DEBUG_OBJECTS and DEBUG_VM. Netback runs in dom0 and routes between three PV guests, a sender and two receivers, with plain IP forwarding.
- The storm: the sender sends 25 UDP datagrams of 1,400 bytes to each receiver from eight sockets, unbinds and rebinds its own netfront (`/sys/bus/xen/drivers/vif/unbind`, `bind`), and repeats 30 times.

Qube names in the published logs are role names (`net-qube`, `sender`, `receiver1`, `receiver2`). The test host used unique names for them.

## Files

- `harness/`: the test patches (`test-widen.patch`, `test-fix-widen.patch`), the proposed fix (`fix.patch`), the lab and storm scripts and the UDP sender.
- `logs/bare-metal-context/`: the kprobe run with per-phase counts and stack samples.
- `logs/lab/arm0-stock`, `arm1-widen300`, `arm2-fixwiden300`, `arm3-widen300-again`, `arm4-fix`: driver log, dom0 `dmesg`, guest consoles.
- `logs/bare-metal/`: the three bare-metal arms with the net qube's console and the sender's storm log.

Written with AI assistance: Gemini 4 Neon found the pattern by source review, and Claude Opus 5.5 traced the contexts, wrote the test builds, harness and fix, ran every arm and wrote this page.
