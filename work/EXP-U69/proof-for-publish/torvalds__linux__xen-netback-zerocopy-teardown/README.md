# xen-netback: a zerocopy completion can wake the dealloc thread of a freed queue (proof)

When a Linux backend forwards packets from one guest to the vif of another guest, the zerocopy completion for those packets runs in the RX kernel thread of the receiving vif. `xenvif_skb_zerocopy_complete()` first drops the in-flight count of the sender's queue and then calls `wake_up()` on the dealloc wait queue of that queue. If the sending guest disconnects in between, the queue can be freed before the wake-up, which then writes to freed memory. In a Qubes net qube that is a kernel oops and, with the shipped `CONFIG_PANIC_ON_OOPS=y`, a panic of the net qube.

This page shows where the completion runs on the shipped kernel. It also shows what happens when a test-only delay holds the two-statement gap open, with and without the proposed fix. Unmodified code did not crash in any run.

## Results

KSM was off on every machine: bare-metal dom0 `ksm_run=0` in each run log, and `L0_ksm_run=0` on the KVM host of the lab VM.

| Run | Machine | Netback build | Gap held open | Result |
|---|---|---|---|---|
| Context, local delivery | bare metal, first run | shipped | no | 20,000 of 20,000 completions in softirq |
| Context, forwarded, default firewall | bare metal, first run | shipped | no | 20,000 of 20,000 in softirq |
| Context, forwarded, inter-qube rule | bare metal, first run | shipped | no | 20,000 of 20,000 in the receiver's RX thread, task context, preempt count 0 |
| Arm 1 | bare metal, first run | delay | 300 ms `mdelay()` | freed queue in cycle 1: `Oops: 0002`, `Kernel panic` |
| Arm 2 | bare metal, first run | delay + fix | 300 ms `mdelay()` | 30 cycles, 1,500 delayed completions, 30 of 30 bursts sent, no oops |
| Arm 3 | bare metal, first run | delay (fix reverted) | 300 ms `mdelay()` | freed queue in cycle 1, same oops and panic |
| Context, three phases | bare metal, rerun | shipped | no | 5,000 per phase; same split; stack of a forwarded completion below |
| Stock storm | bare metal, rerun | shipped | no | 30 cycles with 4 CPU hogs in the net qube, 30 of 30 bursts sent, no oops |
| Delay | bare metal, rerun | delay | 300 ms `mdelay()` | freed queue in cycle 1: `Oops: 0002`, `Kernel panic` |
| Sleep | bare metal, rerun | delay | 300 ms `msleep()` | freed queue in cycle 1: `Oops: 0002`, `Kernel panic` |
| Delay + fix | bare metal, rerun | delay + fix | 300 ms `mdelay()` | 10 cycles, 500 delayed completions, 10 of 10 bursts sent, no oops |
| Delay (fix reverted) | bare metal, rerun | delay | 300 ms `mdelay()` | freed queue in cycle 1, same oops and panic |
| Fix alone | bare metal, rerun | fix | no | 30 cycles, 30 of 30 bursts sent, no oops |
| Lab arm 0 | Xen test system in a VM | stock | no | 30 cycles, no oops or BUG |
| Lab arm 1 | Xen test system in a VM | delay | 300 ms `mdelay()` | freed queue in the first cycle: page fault in `__wake_up()`, `Oops: 0000` |
| Lab arm 2 | Xen test system in a VM | delay + fix | 300 ms `mdelay()` | 30 cycles, 1,829 delayed completions, no oops or BUG |
| Lab arm 3 | Xen test system in a VM | delay (fix reverted) | 300 ms `mdelay()` | freed queue in the third cycle, same fault |
| Lab arm 4 | Xen test system in a VM | fix | no | 30 cycles, 30 of 30 bursts sent, no oops or BUG |

Every boot of the lab VM, stock included, logs one `mm/slub.c` WARNING from PID 1 about 3 s after boot. Lab arms 1 and 3 also log a lockdep WARNING after their oops. No other WARNING appears.

The lab faults are reads: the faulting instruction is lockdep's read of the lock in `__lock_acquire()`, called from `__wake_up()`. On bare metal the fault is in the spin lock itself, a write (`Oops: 0002`). The lab kernel was built without `PANIC_ON_OOPS`, so its dom0 oopsed without panicking.

A first lab run with a 10 ms delay hit nothing in 8 cycles with 2,597 delayed completions. The queue is freed only after every queue of the sender has drained and the teardown's grace periods have passed, so a short delay rarely spans it.

## Decisive lines

Bare-metal arm 1, from the net qube's console:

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

Rerun with `msleep()`, where the RX thread sleeps in the gap instead of spinning:

```
xen_netback:ver_probe_gap: exp-u69-ver: queue ffffc90002135000 unmapped before wake_up (sleep=1 preemptible=1)
BUG: unable to handle page fault for address: ffffc90002143a90
Oops: Oops: 0002 [#1] SMP NOPTI
RIP: 0010:__raw_spin_lock_irqsave+0x1e/0x40
 __wake_up+0x21/0x60
 xenvif_rx_copy_flush+0xdf/0x160 [xen_netback]
 xenvif_kthread_guest_rx+0x1ee/0x380 [xen_netback]
Kernel panic - not syncing: Fatal exception
```

Stock kernel, first stack of a forwarded packet's completion (rerun, inter-qube rule):

```
 vif265.0-q0-gue-1034    [001] .....    26.150358: <stack trace>
 => xenvif_zerocopy_callback
 => skb_release_data
 => sk_skb_reason_drop
 => xenvif_rx_copy_flush
 => xenvif_kthread_guest_rx
 => kthread
```

The `exp-u69` and `exp-u69-ver` lines come from the detector in the test builds. After the delay, it checks whether the queue's page is still mapped and prints this line if it isn't. Then the build calls `wake_up()` as the real code does, and the page fault that follows comes from that real call. The delay runs only where `preemptible()` is true, which is where a real preemption could stop the thread. The fix arms use the same delay and detector. The rerun's test build is a separate one (`ver-widen.diff`), and its fix lines are the same as `fix.patch`.

## What this shows and what it doesn't

- On the shipped code, the completion of a forwarded packet runs where a preemption can stop it. If the thread is stopped there long enough, it writes to the freed queue and the net qube panics.
- The fix puts the decrement and the wake-up inside an RCU read-side section. It holds because every teardown path waits for an RCU grace period between stopping the dealloc thread and freeing the queue.
- It doesn't show a crash of unmodified code. Without a delay the gap is two statements, and 30 stock cycles on bare metal, 30 more with CPU hogs and 30 in the lab hit nothing.
- In Qubes the exposed path is opt-in. The default firewall drops traffic between qubes in the net qube, and those packets complete in softirq, which the teardown already waits for. The documented rule for networking between two qubes (`nft add rule ip qubes custom-forward ...`) opens the path.
- Not run: bridged vifs and a WireGuard net qube, which by source reading also complete in a task. Linux 7.3.9 was not run either. By source comparison its functions are the same as in 6.18.68. Upstream master has the same `xenvif_skb_zerocopy_complete()` (checked 17 Dec 2026).

## Environments

- Bare metal: Qubes OS 4.3.2, `xen-hypervisor-4.19.6-9.fc41`, dom0 kernel 6.18.66-2, `qubes-core-dom0-4.3.53-1`, KSM off. The test qubes were throwaway AppVMs from `fedora-44-xfce`: a net qube with no uplink, a sender and one or two receivers, all on `kernel-qubes-vm-6.18.66-2`. Only the net qube loaded a test `xen-netback.ko`. Each test module was built from Linux 6.18.66 with the XSA-546 patch that 6.18.66-2 ships (the package's only netback change) and the test patch. All test qubes were removed afterwards. The first run and the rerun used the same machine and dom0 boot.
- Xen test system in a VM, not a Qubes system: Xen 4.19.6-9 from the R4.3 security-testing repository, in QEMU/KVM on a host with KSM off. dom0 is PV and runs Linux 6.18.68 with all qubes-linux-kernel stable-6.18 patches, full preemption, KFENCE, lockdep, DEBUG_LIST, DEBUG_OBJECTS and DEBUG_VM. Netback runs in dom0 and routes between three PV guests, a sender and two receivers, with plain IP forwarding.
- The storm: the sender sends a burst of 25 UDP datagrams of 1,400 bytes to each receiver, unbinds and rebinds its own netfront (`/sys/bus/xen/drivers/vif/unbind`, `bind`), and repeats.

Qube names in the logs are role names such as `net-qube` and `sender`. The test host used unique names for them.

## Files

- `harness/`: the test patches of the first run, the proposed fix in `fix.patch`, the lab and storm scripts and the UDP sender.
- `logs/bare-metal-context/`: the first run's completion-context trace, with per-phase counts and stack samples for local delivery.
- `logs/bare-metal/`: the three bare-metal arms of the first run, with the console of the net qube and the storm log of the sender.
- `logs/bare-metal-rerun/`: the rerun. `ver-suite.log` has every phase with its decisive lines, and `trace-fwd-allowed.txt` the full trace of forwarded completions. The arm folders hold the console of the net qube and the storm log. The two `.diff` files and the module hashes describe the test builds of the rerun.
- `logs/lab/`: the five lab arms (driver log, dom0 `dmesg`, serial console, guest consoles) and the 10 ms run.

<details><summary>Model for each step</summary>

| Step | Model |
|---|---|
| Source review that flagged the pattern | Gemini 4 Neon |
| Context trace, test builds, harness, proposed fix, first bare-metal and lab runs | Claude Opus 5.5 |
| Bare-metal rerun (context stacks, stock storm, delay, sleep and fix arms) | Gemini 4 Neon |
| This page | Claude Opus 5.5 |

</details>

Written with AI assistance: Gemini 4 Neon found the pattern and reran the tests, and Claude Opus 5.5 built and ran the first tests and wrote this page.
